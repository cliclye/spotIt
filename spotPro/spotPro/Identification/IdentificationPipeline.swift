import Combine
import CoreGraphics
import CoreLocation
import Foundation

@MainActor
final class IdentificationPipeline: ObservableObject {
    @Published private(set) var trackedAircraft: [TrackedAircraft] = []
    @Published private(set) var nearbyAircraft: [Aircraft] = []
    @Published private(set) var debugState: PipelineDebugState = .empty
    @Published private(set) var adsbWarning: String?
    @Published private(set) var isSkyFacing = true
    @Published private(set) var skyBlend: Double = 0
    @Published private(set) var adsbLastPoll: Date?
    @Published private(set) var visibleAirports: [AirportMarker] = []
    @Published private(set) var mapScopeLabel: String = ADSBScope.map.displayLabel
    @Published private(set) var isLoadingADSB = false

    private let geometryEngine = GeometryEngine()
    private let projectionEngine = ProjectionEngine()
    private var confidenceScorer = ConfidenceScorer()
    private let aircraftTracker = AircraftTracker()
    private var leaderHysteresis = LeaderHysteresis()
    private let visionVerifier = VisionVerifier()
    private let fpsCounter = FPSCounter()
    private let skyController = SkyOrientationController()
    private let trailStore = AircraftTrailStore()

    private let adsbProvider: ADSBProvider
    private var cachedAircraft: [Aircraft] = []
    private var adsbPollTask: Task<Void, Never>?
    private var geometryTask: Task<Void, Never>?
    private var frameIndex = 0
    private var adsbScope: ADSBScope = .camera
    private var rateLimitCooldownUntil: Date?
    private var lastPollAttemptAt: Date?
    private var mapViewportQuery: MapViewportQuery?

    private weak var locationService: LocationService?
    private weak var motionService: MotionService?
    private weak var cameraService: CameraService?

    /// True while the camera geometry loop is running (Sky Spot mode).
    private(set) var isCameraModeActive = false

    var providerName: String { adsbProvider.providerName }
    var activeAdsbScope: ADSBScope { adsbScope }

    func trail(for aircraft: Aircraft) -> [AircraftTrailPoint] {
        trailStore.trail(for: aircraft.icao24)
    }

    func trailCoordinates(for aircraft: Aircraft) -> [CLLocationCoordinate2D] {
        trailStore.coordinates(for: aircraft.icao24)
    }

    func updateMapViewport(_ query: MapViewportQuery) {
        guard adsbScope == .map else { return }

        let shouldRepoll: Bool = {
            guard let previous = mapViewportQuery else { return true }
            let moved = GeoMath.haversineDistanceMeters(from: previous.center, to: query.center) > 12_000
            let radiusChange = abs(previous.radiusKm - query.radiusKm) / max(previous.radiusKm, 1)
            return moved || radiusChange > 0.18
        }()

        mapViewportQuery = query
        mapScopeLabel = query.displayLabel

        if shouldRepoll {
            Task { _ = await pollADSB() }
        }
    }

    init(adsbProvider: ADSBProvider? = nil) {
        if let adsbProvider {
            self.adsbProvider = adsbProvider
        } else if AppConfiguration.useSimulatorMocks {
            self.adsbProvider = MockADSBProvider()
        } else {
            self.adsbProvider = FallbackADSBProvider(
                primary: ADSBLolProvider(),
                fallback: OpenSkyProvider()
            )
        }
    }

    func configure(
        locationService: LocationService,
        motionService: MotionService,
        cameraService: CameraService
    ) {
        self.locationService = locationService
        self.motionService = motionService
        self.cameraService = cameraService

        motionService.setHeadingProvider { [weak locationService] in
            locationService?.trueHeading ?? 0
        }
    }

    func startMapOnly() {
        geometryTask?.cancel()
        isCameraModeActive = false
        adsbScope = .map
        publishCachedAircraftIfFresh()
        startADSBPolling()
    }

    func stopMapOnly() {
        adsbPollTask?.cancel()
        geometryTask?.cancel()
        isCameraModeActive = false
        adsbScope = .camera
        mapViewportQuery = nil
        mapScopeLabel = ADSBScope.map.displayLabel
    }

    func start() {
        adsbPollTask?.cancel()
        geometryTask?.cancel()
        isCameraModeActive = true
        adsbScope = .camera
        if AppConfiguration.useSimulatorMocks {
            skyController.presetSkyFacing()
        }
        publishCachedAircraftIfFresh()
        startADSBPolling()
        startGeometryLoop()
    }

    func stop() {
        adsbPollTask?.cancel()
        geometryTask?.cancel()
        isCameraModeActive = false
        adsbScope = .camera
        skyController.reset()
        aircraftTracker.reset()
        trackedAircraft = []
        skyBlend = 0
    }

    private func startADSBPolling() {
        adsbPollTask?.cancel()
        adsbPollTask = Task { [weak self] in
            guard let self else { return }
            _ = await self.pollADSB(bypassThrottle: true)

            while !Task.isCancelled {
                if let until = self.rateLimitCooldownUntil, Date() < until {
                    let wait = until.timeIntervalSinceNow
                    try? await Task.sleep(nanoseconds: UInt64(max(wait, 1) * 1_000_000_000))
                    continue
                }

                let waitSeconds = await self.pollADSB()
                let interval = self.nearbyAircraft.isEmpty
                    ? AppConfiguration.adsbFastPollIntervalSeconds
                    : waitSeconds
                try? await Task.sleep(nanoseconds: UInt64(max(interval, 1) * 1_000_000_000))
            }
        }
    }

    private func publishCachedAircraftIfFresh() {
        guard !cachedAircraft.isEmpty else { return }
        if let adsbLastPoll,
           Date().timeIntervalSince(adsbLastPoll) <= AppConfiguration.adsbCacheReuseMaxAgeSeconds {
            nearbyAircraft = cachedAircraft
        }
    }

    private func startGeometryLoop() {
        geometryTask?.cancel()
        let interval = 1.0 / AppConfiguration.geometryUpdateHz
        geometryTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.tick()
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
            }
        }
    }

    /// Poll ADS-B and return seconds to wait before the next attempt.
    @discardableResult
    private func pollADSB(bypassThrottle: Bool = false) async -> Double {
        let pose = currentUserPose()

        if adsbScope == .camera,
           !AppConfiguration.useSimulatorMocks,
           abs(pose.latitude) < 0.01,
           abs(pose.longitude) < 0.01 {
            adsbWarning = "Waiting for GPS…"
            return AppConfiguration.adsbFastPollIntervalSeconds
        }

        if !bypassThrottle, let lastPollAttemptAt {
            let elapsed = Date().timeIntervalSince(lastPollAttemptAt)
            let minGap = nearbyAircraft.isEmpty
                ? AppConfiguration.adsbFastPollIntervalSeconds
                : AppConfiguration.adsbPollIntervalSeconds
            if elapsed < minGap {
                return minGap - elapsed
            }
        }
        lastPollAttemptAt = Date()

        let queryCoordinate: CLLocationCoordinate2D
        let queryRadiusKm: Double
        if adsbScope == .map, let viewport = mapViewportQuery {
            queryCoordinate = viewport.center
            queryRadiusKm = viewport.radiusKm
        } else {
            queryCoordinate = pose.coordinate
            queryRadiusKm = adsbScope.radiusKm
        }

        isLoadingADSB = true
        defer { isLoadingADSB = false }

        do {
            let aircraft = try await adsbProvider.fetchAircraft(
                near: queryCoordinate,
                radiusKm: queryRadiusKm
            )
            cachedAircraft = aircraft
            nearbyAircraft = aircraft
            if adsbScope == .map {
                trailStore.record(aircraft, at: Date())
            }
            adsbLastPoll = Date()
            if let fallback = adsbProvider as? FallbackADSBProvider, fallback.usedFallbackLastFetch {
                adsbWarning = "Primary feed unavailable — using OpenSky backup."
            } else {
                adsbWarning = nil
            }
            rateLimitCooldownUntil = nil
            return AppConfiguration.adsbPollIntervalSeconds
        } catch {
            if ADSBProviderError.isRateLimit(error) {
                let cooldown = AppConfiguration.adsbRateLimitCooldownSeconds
                rateLimitCooldownUntil = Date().addingTimeInterval(cooldown)
                if nearbyAircraft.isEmpty {
                    adsbWarning = "Rate limit — retrying in \(Int(cooldown))s."
                } else {
                    adsbWarning = "Rate limit — showing \(nearbyAircraft.count) cached aircraft. Retry in \(Int(cooldown))s."
                }
                return cooldown
            }

            adsbWarning = error.localizedDescription
            return AppConfiguration.adsbPollIntervalSeconds
        }
    }

    private func tick() async {
        frameIndex += 1
        let pose = currentUserPose()
        let intrinsics = cameraService?.intrinsics ?? .defaultWide
        let now = Date()
        let sky = skyController.update(
            gravity: pose.gravity,
            lookElevationDegrees: pose.lookElevationDegrees
        )
        isSkyFacing = sky.isActive
        skyBlend = sky.blend

        guard sky.isActive else {
            trackedAircraft = []
            visibleAirports = []
            let inRange = CameraDisplayPolicy.filterInScanRange(
                cachedAircraft.map { $0.interpolated(at: now) },
                user: pose
            )
            debugState = PipelineDebugState(
                userPose: pose,
                intrinsics: intrinsics,
                nearbyAircraftCount: inRange.count,
                fovFilteredCount: 0,
                candidates: [],
                pipelineFPS: fpsCounter.tick(),
                visionStatus: .idle,
                adsbProviderName: adsbProvider.providerName,
                adsbLastPoll: adsbLastPoll,
                adsbWarning: adsbWarning,
                isSkyFacing: false
            )
            return
        }

        let interpolated = cachedAircraft.map { $0.interpolated(at: now) }
        let inRange = CameraDisplayPolicy.filterInScanRange(interpolated, user: pose)
        visibleAirports = computeVisibleAirports(userPose: pose, intrinsics: intrinsics)

        let geometryResults = geometryEngine.evaluateAll(
            aircraft: inRange,
            userPose: pose,
            intrinsics: intrinsics
        )
        let displayable = geometryResults.filter(\.passesDisplay)
        let fovFiltered = geometryResults.filter(\.passesFOV)
        let inRangeCount = geometryResults.filter(\.passesInRange).count

        var visionTypeScores: [String: Double] = [:]
        var visionStatus: VisionStatus = .idle

        if fovFiltered.count > 1, let buffer = cameraService?.latestPixelBuffer {
            await visionVerifier.updateMotion(
                pitch: pose.lookElevationDegrees,
                yaw: pose.lookBearingDegrees,
                at: now
            )
            visionStatus = .running

            var preliminaryCandidates: [AircraftCandidate] = []
            for geo in fovFiltered {
                guard let screen = projectionEngine.project(
                    userPose: pose,
                    aircraft: geo.aircraft,
                    intrinsics: intrinsics
                ) else { continue }
                let breakdown = confidenceScorer.score(
                    geometry: geo,
                    screenPoint: screen,
                    intrinsics: intrinsics,
                    visionTypeMatch: nil
                )
                preliminaryCandidates.append(AircraftCandidate(
                    aircraft: geo.aircraft,
                    relativeBearingDegrees: geo.relativeBearingDegrees,
                    relativePitchDegrees: geo.relativePitchDegrees,
                    elevationAngleDegrees: geo.elevationAngleDegrees,
                    distanceMeters: geo.distanceMeters,
                    screenPoint: screen,
                    confidence: breakdown.total,
                    breakdown: breakdown
                ))
            }

            let (results, status) = await visionVerifier.verify(
                pixelBuffer: buffer,
                candidates: preliminaryCandidates
            )
            visionStatus = status
            for result in results {
                visionTypeScores[result.icao24] = result.typeMatchScore
            }
        }

        var candidates: [AircraftCandidate] = []
        for geo in displayable {
            guard let screen = projectionEngine.project(
                userPose: pose,
                aircraft: geo.aircraft,
                intrinsics: intrinsics
            ) else { continue }
            let breakdown = confidenceScorer.score(
                geometry: geo,
                screenPoint: screen,
                intrinsics: intrinsics,
                visionTypeMatch: visionTypeScores[geo.aircraft.icao24]
            )
            candidates.append(AircraftCandidate(
                aircraft: geo.aircraft,
                relativeBearingDegrees: geo.relativeBearingDegrees,
                relativePitchDegrees: geo.relativePitchDegrees,
                elevationAngleDegrees: geo.elevationAngleDegrees,
                distanceMeters: geo.distanceMeters,
                screenPoint: screen,
                confidence: breakdown.total,
                breakdown: breakdown
            ))
        }

        candidates.sort { $0.confidence > $1.confidence }
        let leader = leaderHysteresis.selectLeader(from: candidates, at: now)
        trackedAircraft = aircraftTracker.track(candidates: candidates, leader: leader, at: now)

        let fps = fpsCounter.tick()
        debugState = PipelineDebugState(
            userPose: pose,
            intrinsics: intrinsics,
            nearbyAircraftCount: inRangeCount,
            fovFilteredCount: displayable.count,
            candidates: candidates,
            pipelineFPS: fps,
            visionStatus: visionStatus,
            adsbProviderName: adsbProvider.providerName,
            adsbLastPoll: adsbLastPoll,
            adsbWarning: adsbWarning,
            isSkyFacing: sky.isActive
        )
    }

    private func currentUserPose() -> UserPose {
        if AppConfiguration.useSimulatorMocks {
            return SimulatedUserPose.approachScenario(frameIndex: frameIndex)
        }

        let location = locationService?.latestLocation
        let coordinate = locationService?.bestCoordinate
        let motion = motionService
        let heading = locationService?.trueHeading ?? 0
        let timestamp = Date()

        let cameraFrame = motion?.cameraFrame ?? .skyFacingPortrait
        let attitude = motion?.attitude ?? DeviceAttitude.fromCameraFrame(cameraFrame)
        let filtered = motion?.filteredOrientation(heading: heading, timestamp: timestamp)
            ?? (pitch: 0.0, roll: 0.0, yaw: 0.0, heading: heading, lookBearing: heading, lookElevation: 45.0)

        return UserPose(
            latitude: coordinate?.latitude ?? location?.coordinate.latitude ?? 0,
            longitude: coordinate?.longitude ?? location?.coordinate.longitude ?? 0,
            altitudeMeters: location?.altitude ?? 0,
            ellipsoidalAltitudeMeters: location?.ellipsoidalAltitude,
            headingDegrees: filtered.heading,
            pitchDegrees: filtered.pitch,
            rollDegrees: filtered.roll,
            yawDegrees: filtered.yaw,
            gravity: motion?.gravity ?? .skyFacingPortrait,
            attitude: attitude,
            cameraFrame: cameraFrame,
            lookBearingDegrees: CameraAttitude.bearingDegrees(from: cameraFrame.forward),
            lookElevationDegrees: CameraAttitude.elevationDegrees(from: cameraFrame.forward),
            timestamp: timestamp
        )
    }

    private func computeVisibleAirports(userPose: UserPose, intrinsics: CameraIntrinsics) -> [AirportMarker] {
        guard abs(userPose.latitude) > 0.01 || abs(userPose.longitude) > 0.01 else {
            return []
        }

        let maxDistance = CameraDisplayPolicy.radiusMeters
        let candidates = MajorAirportDatabase.airports(
            near: userPose.coordinate,
            maxDistanceMeters: maxDistance,
            limit: 12
        )

        let displayH = intrinsics.effectiveHorizontalFOV / 2
            * (1 + AppConfiguration.cameraDisplayFovMarginPercent)
        let displayV = intrinsics.effectiveVerticalFOV / 2
            * (1 + AppConfiguration.cameraDisplayFovMarginPercent)

        var markers: [AirportMarker] = []
        for airport in candidates {
            let angles = SkyProjection.cameraAngles(
                user: userPose,
                latitude: airport.latitude,
                longitude: airport.longitude,
                elevationMeters: airport.elevationMeters
            )
            guard angles.depth > 0,
                  abs(angles.relativeBearingDegrees) <= displayH,
                  abs(angles.relativePitchDegrees) <= displayV else {
                continue
            }

            guard let screen = SkyProjection.projectGround(
                user: userPose,
                latitude: airport.latitude,
                longitude: airport.longitude,
                elevationMeters: airport.elevationMeters,
                intrinsics: intrinsics
            ) else {
                continue
            }

            let distance = GeoMath.haversineDistanceMeters(
                from: userPose.coordinate,
                to: airport.coordinate
            )
            markers.append(
                AirportMarker(
                    airport: airport,
                    screenPoint: screen,
                    distanceMeters: distance,
                    relativeBearingDegrees: angles.relativeBearingDegrees,
                    relativePitchDegrees: angles.relativePitchDegrees
                )
            )
        }

        return markers.sorted { $0.distanceMeters < $1.distanceMeters }
    }
}
