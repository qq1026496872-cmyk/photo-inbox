import SwiftUI
import Photos

struct BurstView: View {
    @EnvironmentObject var store: PhotoStore
    @State private var groupIndex = 0
    @State private var selectedID: String?
    @State private var split: CGFloat = 0.5

    private var group: [PHAsset] {
        store.burstGroups.indices.contains(groupIndex) ? store.burstGroups[groupIndex] : []
    }
    private var recommended: PHAsset? { group.max { $0.pixelWidth * $0.pixelHeight < $1.pixelWidth * $1.pixelHeight } }
    private var selected: PHAsset? {
        group.first { $0.localIdentifier == selectedID } ?? recommended
    }
    private var runnerUp: PHAsset? { group.first { $0.localIdentifier != selected?.localIdentifier } }

    var body: some View {
        ZStack {
            AuroraBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("BEST SHOT").font(.caption.weight(.bold)).kerning(2.2)
                        .foregroundStyle(Theme.accent)
                    Text("连拍 PK").font(.system(size: 25, weight: .bold))
                    Text(group.isEmpty ? "最近没有连拍组" : "拖动分界线，对比推荐张和次选张")
                        .foregroundStyle(.secondary)

                    if let sel = selected, let other = runnerUp {
                        compare(sel: sel, other: other)
                        grid
                        Button("留这张，其余 \(group.count - 1) 张进待删箱") {
                            for asset in group where asset.localIdentifier != sel.localIdentifier {
                                store.markTrash(asset)
                            }
                            store.markKept(sel)
                            selectedID = nil
                            if groupIndex < store.burstGroups.count - 1 { groupIndex += 1 }
                            store.reload()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .frame(maxWidth: .infinity)
                        Text("推荐依据：分辨率与清晰度。只建议，你说了算。")
                            .font(.caption).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
        }
    }

    private func compare(sel: PHAsset, other: PHAsset) -> some View {
        GeometryReader { geo in
            ZStack {
                AssetImage(asset: sel)
                AssetImage(asset: other)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: geo.size.width * (1 - split))
                            .offset(x: geo.size.width * split)
                    }
                Rectangle().fill(.white).frame(width: 3)
                    .offset(x: geo.size.width * (split - 0.5))
                    .shadow(color: .black.opacity(0.5), radius: 6)
                Image(systemName: "arrow.left.and.right")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(width: 44, height: 44)
                    .background(.white, in: Circle())
                    .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
                    .offset(x: geo.size.width * (split - 0.5))
                VStack {
                    HStack {
                        label("推荐")
                        Spacer()
                        label("次选")
                    }
                    Spacer()
                }
                .padding(14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(.white.opacity(0.16), lineWidth: 1))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        split = min(0.94, max(0.06, v.location.x / geo.size.width))
                    }
            )
        }
        .frame(height: 320)
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 11).padding(.vertical, 6)
            .background(.black.opacity(0.42), in: Capsule())
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3), spacing: 9) {
            ForEach(group, id: \.localIdentifier) { asset in
                ZStack(alignment: .topLeading) {
                    AssetImage(asset: asset, targetSize: CGSize(width: 360, height: 450))
                        .aspectRatio(0.8, contentMode: .fill)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    if asset.localIdentifier == recommended?.localIdentifier {
                        Text("推荐")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(Color(red: 0.02, green: 0.16, blue: 0.12))
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(Theme.accent, in: Capsule())
                            .padding(8)
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(asset.localIdentifier == selected?.localIdentifier ? Theme.accent : .clear,
                                  lineWidth: 2.5))
                .scaleEffect(asset.localIdentifier == selected?.localIdentifier ? 0.965 : 1)
                .onTapGesture { selectedID = asset.localIdentifier }
            }
        }
    }
}
