import SwiftUI

struct DesktopLyricsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isHovering = false

    var body: some View {
        GeometryReader { proxy in
            let fontSize = responsiveFontSize(for: proxy.size)

            ZStack {
                VStack(spacing: max(2, fontSize * 0.18)) {
                    if proxy.size.height >= 108, let subtitle = model.trackSubtitle {
                        Text(subtitle)
                            .font(.system(size: max(9, fontSize * 0.42), weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.42))
                            .lineLimit(1)
                    }

                    Text(model.currentLine)
                        .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.interpolate)
                        .id(model.currentLine)
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 4)),
                            removal: .opacity.combined(with: .offset(y: -4))
                        ))

                    if proxy.size.height >= 76, let nextLine = model.nextLine {
                        Text(nextLine)
                            .font(.system(size: max(9, fontSize * 0.56), weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.30))
                            .multilineTextAlignment(.center)
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                    }
                }
                .padding(.horizontal, max(18, proxy.size.width * 0.05))
                .padding(.vertical, max(6, proxy.size.height * 0.08))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                VStack {
                    HStack {
                        Spacer()
                        Button {
                            model.closeOverlay()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14, weight: .medium))
                                .symbolRenderingMode(.hierarchical)
                        }
                        .buttonStyle(.plain)
                        .help("关闭桌面歌词")
                    }
                    Spacer()
                    HStack {
                        Spacer()
                        ResizeHandle()
                    }
                }
                .foregroundStyle(.white.opacity(isHovering ? 0.72 : 0.24))
                .padding(7)
            }
            .background { background(for: proxy.size) }
        }
        .onHover { isHovering = $0 }
        .animation(.smooth(duration: 0.35), value: model.currentLine)
        .animation(.easeOut(duration: 0.15), value: isHovering)
    }

    private func responsiveFontSize(for size: CGSize) -> CGFloat {
        let heightLimit = max(11, size.height * 0.23)
        let widthLimit = max(11, size.width / 21)
        return min(model.fontSize, heightLimit, widthLimit)
    }

    @ViewBuilder
    private func background(for size: CGSize) -> some View {
        if model.showBackground {
            let radius = min(16, size.height * 0.18)
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.black.opacity(model.backgroundOpacity))
                .background {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial.opacity(0.22))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(.white.opacity(0.07), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.10), radius: 10, y: 4)
        }
    }
}

private struct ResizeHandle: View {
    var body: some View {
        Image(systemName: "arrow.down.right.and.arrow.up.left")
            .font(.system(size: 10, weight: .bold))
            .frame(width: 20, height: 20)
            .contentShape(Rectangle())
            .help("拖动调整歌词窗口大小")
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        OverlayPanelController.shared.updateResize(translation: value.translation)
                    }
                    .onEnded { _ in
                        OverlayPanelController.shared.endResize()
                    }
            )
    }
}
