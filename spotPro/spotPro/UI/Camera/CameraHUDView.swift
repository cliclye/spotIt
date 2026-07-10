import SwiftUI

/// VR-style heads-up display: center reticle, horizon band, and lock ring on the leader.
struct CameraHUDView: View {
    var skyBlend: Double
    var leaderScreenPoint: CGPoint?
    var leaderAccent: Color = .white
    var resolution: CGSize = CameraIntrinsics.defaultWide.resolution

    var body: some View {
        GeometryReader { geometry in
            let scale = CGSize(
                width: geometry.size.width / max(resolution.width, 1),
                height: geometry.size.height / max(resolution.height, 1)
            )

            ZStack {
                if skyBlend > 0.08 {
                    horizonBand(in: geometry.size)
                    centerReticle
                        .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
                }
                if let leaderScreenPoint, skyBlend > 0.45 {
                    leaderLockRing(at: leaderScreenPoint, scale: scale, in: geometry.size)
                }
            }
            .opacity(skyBlend * 0.9)
        }
        .allowsHitTesting(false)
    }

    private var centerReticle: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 1)
                .frame(width: 44, height: 44)
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: 4, height: 4)
            Rectangle()
                .fill(Color.white.opacity(0.5))
                .frame(width: 1, height: 12)
            Rectangle()
                .fill(Color.white.opacity(0.5))
                .frame(width: 12, height: 1)
        }
        .frame(width: 44, height: 44)
    }

    private func horizonBand(in size: CGSize) -> some View {
        let y = size.height * 0.86
        return Path { path in
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: size.width, y: y))
        }
        .stroke(
            LinearGradient(
                colors: [
                    Color.white.opacity(0),
                    Color.white.opacity(0.35),
                    Color.white.opacity(0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            ),
            lineWidth: 1
        )
    }

    private func leaderLockRing(at point: CGPoint, scale: CGSize, in size: CGSize) -> some View {
        let scaled = CGPoint(x: point.x * scale.width, y: point.y * scale.height)
        return Circle()
            .strokeBorder(leaderAccent.opacity(0.85), lineWidth: 2)
            .shadow(color: leaderAccent.opacity(0.5), radius: 8)
            .frame(width: 52, height: 52)
            .position(scaled)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        CameraHUDView(skyBlend: 1, leaderScreenPoint: CGPoint(x: 200, y: 300))
    }
}
