import SwiftUI

final class SciFiHoverState: ObservableObject {
    @Published var isHovered = false
}

struct SciFiButton: View {
    let title: String
    let systemImage: String?
    let showsTitle: Bool
    let isDestructive: Bool
    let isDisabled: Bool
    let height: CGFloat?
    let action: () -> Void

    @StateObject private var hoverState = SciFiHoverState()

    init(
        title: String,
        systemImage: String? = nil,
        showsTitle: Bool = true,
        isDestructive: Bool = false,
        isDisabled: Bool = false,
        height: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.showsTitle = showsTitle
        self.isDestructive = isDestructive
        self.isDisabled = isDisabled
        self.height = height
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                if showsTitle {
                    Text(title)
                }
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(isDestructive ? Color.red.opacity(0.9) : hoverState.isHovered ? Color.cyan : Color.white)
            .padding(.horizontal, showsTitle ? 12 : 9)
            .padding(.vertical, 7)
            .frame(height: height)
            .background(
                LinearGradient(
                    colors: hoverState.isHovered
                        ? [Color.cyan.opacity(0.16), Color.purple.opacity(0.10)]
                        : [Color.white.opacity(0.055), Color.white.opacity(0.025)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 8)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        hoverState.isHovered ? Color.cyan.opacity(0.65) : Color.white.opacity(0.09),
                        lineWidth: 1
                    )
            }
            .shadow(color: hoverState.isHovered ? Color.cyan.opacity(0.18) : .clear, radius: 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.4 : 1)
        .onHover { hoverState.isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: hoverState.isHovered)
        .help(title)
        .accessibilityLabel(title)
    }
}

struct SciFiTabButton: View {
    let title: String
    let systemImage: String
    let isSelected: Bool
    let action: () -> Void

    @StateObject private var hoverState = SciFiHoverState()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .allowsHitTesting(false)
                Text(title)
                    .allowsHitTesting(false)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(isSelected ? Color.white : hoverState.isHovered ? Color.cyan : Color.white.opacity(0.72))
            .frame(width: 116, height: 32)
            .contentShape(Rectangle())
            .background(
                isSelected
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [Color.cyan.opacity(0.42), Color.blue.opacity(0.32)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    : AnyShapeStyle(Color.white.opacity(hoverState.isHovered ? 0.06 : 0.015)),
                in: RoundedRectangle(cornerRadius: 8)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        isSelected ? Color.cyan.opacity(0.65) : hoverState.isHovered ? Color.cyan.opacity(0.3) : .clear,
                        lineWidth: 1
                    )
            }
            .shadow(color: isSelected ? Color.cyan.opacity(0.18) : .clear, radius: 7)
        }
        .buttonStyle(.plain)
        .onHover { hoverState.isHovered = $0 }
        .animation(.easeOut(duration: 0.14), value: hoverState.isHovered)
        .accessibilityLabel(title)
    }
}
