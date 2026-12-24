import SwiftUI
import Photos

struct SwipeView: View {
    @EnvironmentObject var store: PhotoStore
    @State private var index = 0
    @State private var drag: CGSize = .zero
    @State private var peeking = false
    @State private var dissolving = false
    @State private var history: [Int] = []
    @State private var albumCount = 0

    private var queue: [PHAsset] { store.recentAssets + store.screenshotAssets }
    private var current: PHAsset? { index < queue.count ? queue[index] : nil }

    var body: some View {
        ZStack {
            AuroraBackground()
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SWIPE").font(.caption.weight(.bold)).kerning(2.2)
                            .foregroundStyle(Theme.accent)
                        Text("滑动整理").font(.system(size: 25, weight: .bold))
                        Text(queue.isEmpty ? "没有待处理的照片" : "第 \(min(index + 1, queue.count)) / \(queue.count) 张")
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("待删 \(store.trashIDs.count)")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Theme.danger.opacity(0.18), in: Capsule())
                        .foregroundStyle(Color(red: 1, green: 0.63, blue: 0.66))
                }

                ProgressView(value: queue.isEmpty ? 1 : Double(index) / Double(queue.count))
                    .tint(Theme.accent)

                ZStack {
                    if let asset = current {
                        card(asset)
                    } else {
                        VStack(spacing: 14) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 64))
                                .foregroundStyle(Theme.accent)
                            Text("这一批清完了").font(.title2.bold())
                            Text("待删 \(store.trashIDs.count) 张 · 精选 \(albumCount) 张")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                HStack(spacing: 18) {
                    roundButton(icon: "xmark", color: Theme.danger, size: 62) { act(-1) }
                    roundButton(icon: "arrow.uturn.backward", color: .white.opacity(0.85), size: 52) { undo() }
                    roundButton(icon: "checkmark", color: Color(red: 0.02, green: 0.16, blue: 0.12),
                                size: 74, filled: Theme.accent) { act(1) }
                }
                .frame(maxWidth: .infinity)

                HStack(spacing: 8) {
                    hint("← 化灰删除"); hint("→ 飞入精选"); hint("↑ 收藏"); hint("长按 看细节")
                }
                .frame(maxWidth: .infinity)
            }
            .padding(20)
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 11).padding(.vertical, 6)
            .background(.white.opacity(0.08), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.10), lineWidth: 1))
    }

    private func roundButton(icon: String, color: Color, size: CGFloat,
                             filled: Color? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(filled ?? .white.opacity(0.08), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(filled == nil ? 0.14 : 0), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func card(_ asset: PHAsset) -> some View {
        ZStack(alignment: .bottomLeading) {
            AssetImage(asset: asset)
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))

            LinearGradient(colors: [.clear, .black.opacity(0.62)],
                           startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title(for: asset)).font(.headline)
                Text(subtitle(for: asset)).font(.subheadline).opacity(0.85)
            }
            .foregroundStyle(.white)
            .padding(20)

            if peeking {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title(for: asset)).font(.subheadline.bold())
                    Text(detail(for: asset)).font(.caption).foregroundStyle(.white.opacity(0.8))
                }
                .padding(14)
                .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(.white.opacity(0.16), lineWidth: 1))
                .padding(14)
                .padding(.bottom, 64)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            stamp("删除", color: .white, bg: Theme.danger.opacity(0.9),
                  opacity: min(1, max(0, -drag.width / 80)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(18)
            stamp("保留", color: Theme.accentHi, bg: .black.opacity(0.28),
                  opacity: min(1, max(0, drag.width / 80)), border: Theme.accent)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(18)
            stamp("收藏进精选", color: Color(red: 0.27, green: 0.10, blue: 0.01),
                  bg: Color(red: 0.98, green: 0.75, blue: 0.14).opacity(0.95),
                  opacity: min(1, max(0, -drag.height / 80)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 96)
        }
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous)
            .strokeBorder(.white.opacity(peeking ? 0.28 : 0.16), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 24, y: 14)
        .scaleEffect(peeking ? 1.045 : 1)
        .opacity(dissolving ? 0 : 1)
        .blur(radius: dissolving ? 6 : 0)
        .saturation(dissolving ? 0 : 1)
        .offset(x: drag.width, y: drag.height * 0.55)
        .rotationEffect(.degrees(Double(drag.width) / 16))
        .rotation3DEffect(.degrees(Double(drag.width) / 22), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .gesture(
            DragGesture(minimumDistance: 4)
                .onChanged { v in
                    if !peeking { drag = v.translation }
                }
                .onEnded { v in
                    if peeking { return }
                    let dx = v.translation.width, dy = v.translation.height
                    if dy < -88 && abs(dy) > abs(dx) { act(2) }
                    else if abs(dx) > 88 { act(dx > 0 ? 1 : -1) }
                    else { withAnimation(.spring(response: 0.4, dampingFraction: 0.72)) { drag = .zero } }
                }
        )
        .onLongPressGesture(minimumDuration: 0.34, pressing: { pressing in
            withAnimation(.easeInOut(duration: 0.22)) { peeking = pressing }
        }) {}
        .animation(.easeInOut(duration: 0.22), value: peeking)
    }

    private func stamp(_ text: String, color: Color, bg: Color, opacity: Double,
                       border: Color? = nil) -> some View {
        Text(text)
            .font(.headline)
            .kerning(1)
            .foregroundStyle(color)
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(bg, in: Capsule())
            .overlay(Capsule().strokeBorder(border ?? .clear, lineWidth: 1.5))
            .opacity(opacity)
    }

    private func act(_ dir: Int) {
        guard let asset = current else { return }
        history.append(dir)
        if dir < 0 {
            store.markTrash(asset)
            withAnimation(.easeIn(duration: 0.38)) { dissolving = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                dissolving = false; drag = .zero; index += 1
            }
        } else {
            store.markKept(asset)
            albumCount += 1
            if dir == 2 { Task { await store.favorite(asset) } }
            withAnimation(.easeIn(duration: 0.3)) {
                drag = CGSize(width: dir == 2 ? 0 : 520, height: dir == 2 ? -560 : -36)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                drag = .zero; index += 1
            }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func undo() {
        guard let dir = history.popLast(), index > 0 else { return }
        index -= 1
        let asset = queue[index]
        if dir < 0 { store.unmarkTrash(asset) } else { albumCount = max(0, albumCount - 1) }
    }

    private func title(for asset: PHAsset) -> String {
        if asset.mediaSubtypes.contains(.photoScreenshot) { return "截图" }
        if asset.burstIdentifier != nil { return "连拍照片" }
        return "照片"
    }

    private func subtitle(for asset: PHAsset) -> String {
        let f = DateFormatter()
        f.dateFormat = "M月d日 HH:mm"
        let date = asset.creationDate.map { f.string(from: $0) } ?? ""
        return "\(date) · \(asset.pixelWidth)×\(asset.pixelHeight)"
    }

    private func detail(for asset: PHAsset) -> String {
        var parts: [String] = []
        if asset.mediaSubtypes.contains(.photoScreenshot) { parts.append("截图类，建议优先清理") }
        if asset.isFavorite { parts.append("已收藏") }
        if let loc = asset.location {
            parts.append(String(format: "位置 %.3f, %.3f", loc.coordinate.latitude, loc.coordinate.longitude))
        }
        parts.append("左滑进待删箱，确认后才真删")
        return parts.joined(separator: "\n")
    }
}
