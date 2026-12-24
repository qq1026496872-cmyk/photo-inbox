import SwiftUI

struct TrashView: View {
    @EnvironmentObject var store: PhotoStore
    @State private var confirming = false
    @State private var deleting = false
    @State private var doneMessage: String?

    var body: some View {
        ZStack {
            AuroraBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("TRASH").font(.caption.weight(.bold)).kerning(2.2)
                        .foregroundStyle(Theme.accent)
                    Text("待删箱").font(.system(size: 25, weight: .bold))
                    Text("\(store.trashAssets.count) 张 · 约 \(byteText(store.estimatedBytes(for: store.trashAssets)))")
                        .foregroundStyle(.secondary)

                    if store.trashAssets.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "trash.slash.fill")
                                .font(.system(size: 52))
                                .foregroundStyle(.secondary)
                            Text("待删箱是空的").font(.headline)
                            Text("左滑标记的照片会先到这里，确认后才真删。")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 60)
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 9), count: 3), spacing: 9) {
                            ForEach(store.trashAssets, id: \.localIdentifier) { asset in
                                ZStack(alignment: .topTrailing) {
                                    AssetImage(asset: asset, targetSize: CGSize(width: 360, height: 450))
                                        .aspectRatio(0.8, contentMode: .fill)
                                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    Button {
                                        store.unmarkTrash(asset)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.caption.weight(.heavy))
                                            .foregroundStyle(.white)
                                            .frame(width: 25, height: 25)
                                            .background(.black.opacity(0.5), in: Circle())
                                    }
                                    .padding(7)
                                }
                            }
                        }

                        Text("点 ✕ 可逐张恢复。确认后进系统「最近删除」，30 天内可恢复；开了 iCloud 照片会同步删所有设备，真正释放空间要清空最近删除之后。")
                            .font(.caption).foregroundStyle(.secondary)
                            .lineSpacing(4)

                        Button(role: .destructive) {
                            confirming = true
                        } label: {
                            if deleting { ProgressView() }
                            else { Text("确认删除 \(store.trashAssets.count) 张") }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.danger)
                        .frame(maxWidth: .infinity)
                        .disabled(deleting)
                    }

                    if let doneMessage {
                        Text(doneMessage)
                            .font(.subheadline)
                            .foregroundStyle(Theme.accent)
                    }
                    if let err = store.lastError {
                        Text(err).font(.subheadline).foregroundStyle(Theme.warm)
                    }
                }
                .padding(20)
            }
        }
        .confirmationDialog("删除这 \(store.trashAssets.count) 张照片？",
                            isPresented: $confirming, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                deleting = true
                Task {
                    let ok = await store.deleteTrashed()
                    deleting = false
                    doneMessage = ok ? "已移到系统「最近删除」，30 天内可恢复。" : nil
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("系统还会再弹一次确认。删后进「最近删除」保留 30 天，iCloud 照片会同步到所有设备。")
        }
    }

    private func byteText(_ bytes: Int64) -> String {
        if bytes <= 0 { return "未知大小" }
        let f = ByteCountFormatter()
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }
}
