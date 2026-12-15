import SwiftUI

struct SciFiBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.025, green: 0.04, blue: 0.075),
                    Color(red: 0.045, green: 0.035, blue: 0.085),
                    Color(red: 0.025, green: 0.055, blue: 0.085)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Canvas { context, size in
                let spacing: CGFloat = 32
                let color = Color.cyan.opacity(0.035)
                for x in stride(from: CGFloat.zero, through: size.width, by: spacing) {
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(path, with: .color(color), lineWidth: 0.5)
                }
                for y in stride(from: CGFloat.zero, through: size.height, by: spacing) {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(color), lineWidth: 0.5)
                }
            }

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.cyan.opacity(0.13), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 260
                    )
                )
                .frame(width: 520, height: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .offset(x: -160, y: -180)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.purple.opacity(0.12), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 280
                    )
                )
                .frame(width: 560, height: 560)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .offset(x: 180, y: 160)
        }
    }
}

struct SciFiDivider: View {
    var body: some View {
        LinearGradient(
            colors: [.clear, Color.cyan.opacity(0.25), Color.purple.opacity(0.18), .clear],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(height: 1)
    }
}
