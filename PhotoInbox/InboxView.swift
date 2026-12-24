import SwiftUI

struct InboxView: View {
    @EnvironmentObject var store: PhotoStore
    @Binding var selection: Int

    private var pending: Int { store.recentAssets.count + store.screenshotAssets.count }

    var body: some View {
        ZStack {
            AuroraBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("INBOX")
                        .font(.caption.weight(.bold))
                        .kerning(2.2)
                        .foregroundStyle(Theme.accent)
                    Text("本周收件箱")
                        .font(.system(size: 28, weight: .bold))
                    Text("约 3 分钟清完 · 本地不上传")
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)

                    GlassCard {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle().stroke(.white.opacity(0.13), lineWidth: 7)
                                Circle()
                                    .trim(from: 0, to: progress)
                                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text("\(Int(progress * 100))%").font(.headline)
                            }
                            .frame(width: 74, height: 74)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("待处理 \(pending) 张").font(.headline)
                                Text("待删箱 \(store.trashIDs.count) 张 · 已保留 \(store.keptIDs.count) 张")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }

                    Button { selection = 1 } label: {
                        entry(icon: "photo.fill", title: "新照片",
                              sub: "最近 30 天 \(store.recentAssets.count) 张")
                    }.buttonStyle(.plain)
                    Button { selection = 2 } label: {
                        entry(icon: "rectangle.stack.fill", title: "连拍组 · \(store.burstGroups.count) 组",
                              sub: "拖分界线对比，选最佳")
                    }.buttonStyle(.plain)
                    Button { selection = 1 } label: {
                        entry(icon: "doc.text.fill", title: "截图",
                              sub: "\(store.screenshotAssets.count) 张，多为取件码和订单")
                    }.buttonStyle(.plain)

                    GlassCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("本月账单").font(.subheadline).foregroundStyle(.secondary)
                            HStack {
                                Text("\(store.keptIDs.count + store.trashIDs.count)")
                                    .font(.system(size: 34, weight: .heavy))
                                Text("张已处理").foregroundStyle(.secondary)
                                Spacer()
                                Text(byteText(store.estimatedBytes(for: store.trashAssets)))
                                    .font(.system(size: 34, weight: .heavy))
                                Text("待释放").foregroundStyle(.secondary)
                            }
                            Text("真正释放空间要等清空系统「最近删除」之后。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(20)
            }
            .refreshable { store.reload() }
        }
    }

    private var progress: CGFloat {
        let done = store.keptIDs.count + store.trashIDs.count
        let total = max(1, done + pending)
        return CGFloat(done) / CGFloat(total)
    }

    private func entry(icon: String, title: String, sub: String) -> some View {
        GlassCard {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [Color(red: 0.11, green: 0.11, blue: 0.15),
                                                      Color(red: 0.075, green: 0.075, blue: 0.10)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 50, height: 50)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(.white.opacity(0.10), lineWidth: 1))
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundStyle(.white.opacity(0.88))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    Text(sub).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func byteText(_ bytes: Int64) -> String {
        if bytes <= 0 { return "0" }
        let f = ByteCountFormatter()
        f.countStyle = .file
        return f.string(fromByteCount: bytes)
    }
}
