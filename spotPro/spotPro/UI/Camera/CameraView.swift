import AVFoundation
import QuartzCore
import SwiftUI
import UIKit

/// Portrait-only camera preview — fixed 90° rotation so the feed matches sky-spot overlays.
struct CameraView: UIViewRepresentable {
    let session: AVCaptureSession
    var captureDevice: AVCaptureDevice?

    private static let portraitRotationAngle: CGFloat = 90

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        context.coordinator.applyRotation(
            previewLayer: view.previewLayer,
            session: session
        )
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer.session = session
        context.coordinator.applyRotation(
            previewLayer: uiView.previewLayer,
            session: session
        )
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        func applyRotation(
            previewLayer: AVCaptureVideoPreviewLayer,
            session: AVCaptureSession
        ) {
            setPortraitRotation(on: previewLayer.connection)

            if let captureConnection = session.outputs
                .compactMap({ $0 as? AVCaptureVideoDataOutput })
                .first?
                .connection(with: .video) {
                setPortraitRotation(on: captureConnection)
            }
        }

        private func setPortraitRotation(on connection: AVCaptureConnection?) {
            guard let connection else { return }
            let angle = CameraView.portraitRotationAngle
            guard connection.isVideoRotationAngleSupported(angle) else { return }
            if connection.videoRotationAngle != angle {
                connection.videoRotationAngle = angle
            }
        }
    }
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = bounds
        CATransaction.commit()
    }
}
