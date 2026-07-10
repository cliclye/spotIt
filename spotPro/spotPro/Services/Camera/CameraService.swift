import AVFoundation
import Combine
import CoreGraphics
import Foundation
import UIKit

@MainActor
final class CameraService: NSObject, ObservableObject {
    @Published private(set) var intrinsics: CameraIntrinsics = .defaultWide
    @Published private(set) var isRunning = false
    @Published private(set) var permissionDenied = false
    @Published private(set) var latestPixelBuffer: CVPixelBuffer?

    let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private(set) var captureDevice: AVCaptureDevice?
    private var zoomObservation: NSKeyValueObservation?

    func requestPermissionAndConfigure() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSession()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                configureSession()
            } else {
                permissionDenied = true
            }
        default:
            permissionDenied = true
        }
    }

    func start() {
        guard !session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.startRunning()
            Task { @MainActor in
                self?.isRunning = true
            }
        }
    }

    func stop() {
        guard session.isRunning else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
            Task { @MainActor in
                self?.isRunning = false
            }
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        captureDevice = device

        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "spotPro.camera.frames"))

        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }

        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
        }

        session.commitConfiguration()
        updateIntrinsics()

        zoomObservation = device.observe(\.videoZoomFactor, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in
                self?.updateIntrinsics()
            }
        }
    }

    private func updateIntrinsics() {
        guard let device = captureDevice else { return }
        // Match SwiftUI overlay coordinates (points), not raw sensor pixels.
        let resolution = UIScreen.main.bounds.size
        intrinsics = CameraFOVCalculator.intrinsics(for: device, resolution: resolution)
    }
}

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        Task { @MainActor in
            self.latestPixelBuffer = buffer
        }
    }
}
