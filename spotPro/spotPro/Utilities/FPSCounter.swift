import Foundation
import QuartzCore

final class FPSCounter {
    private var frameTimestamps: [CFTimeInterval] = []
    private let windowSize: Int

    init(windowSize: Int = 30) {
        self.windowSize = windowSize
    }

    func tick(at timestamp: CFTimeInterval = CACurrentMediaTime()) -> Double {
        frameTimestamps.append(timestamp)
        if frameTimestamps.count > windowSize {
            frameTimestamps.removeFirst(frameTimestamps.count - windowSize)
        }
        guard frameTimestamps.count >= 2 else { return 0 }
        let elapsed = frameTimestamps.last! - frameTimestamps.first!
        guard elapsed > 0 else { return 0 }
        return Double(frameTimestamps.count - 1) / elapsed
    }

    var currentFPS: Double {
        guard frameTimestamps.count >= 2 else { return 0 }
        let elapsed = frameTimestamps.last! - frameTimestamps.first!
        guard elapsed > 0 else { return 0 }
        return Double(frameTimestamps.count - 1) / elapsed
    }
}
