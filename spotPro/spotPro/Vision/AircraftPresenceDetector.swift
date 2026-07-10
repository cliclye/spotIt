import CoreGraphics
import CoreVideo
import Vision

struct AircraftPresenceDetector {
    func detectRegions(
        in pixelBuffer: CVPixelBuffer,
        near points: [CGPoint],
        searchRadius: CGFloat = 120
    ) async throws -> [CGRect] {
        let request = VNDetectRectanglesRequest()
        request.minimumAspectRatio = 1.5
        request.maximumAspectRatio = 8.0
        request.minimumSize = 0.05
        request.maximumObservations = 10

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        let width = CGFloat(CVPixelBufferGetWidth(pixelBuffer))
        let height = CGFloat(CVPixelBufferGetHeight(pixelBuffer))

        var regions: [CGRect] = []
        for point in points {
            let normalized = CGPoint(x: point.x / width, y: 1 - point.y / height)
            let searchNorm = searchRadius / width
            if let match = observations.first(where: { obs in
                let box = obs.boundingBox
                return abs(box.midX - normalized.x) < searchNorm && abs(box.midY - normalized.y) < searchNorm
            }) {
                regions.append(match.boundingBox)
            }
        }
        return regions
    }
}
