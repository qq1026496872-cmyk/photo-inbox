import SwiftUI

struct WidgetView: View {
    @EnvironmentObject var store: PhotoStore

    var body: some View {
        ZStack {
            AuroraBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("WIDGET").font(.caption.weight(.bold)).kerning(2.2)
                        .foregroundStyle(Theme.accent)
                    Text("桌面小组件").font(.system(size: 25, weight: .bold))
                    Text("不催人，只报数").foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("相册收件箱").foregroundStyle(.white.opacity(0.78))
                        Text("\(store.recentAssets.count + store.screenshotAssets.count) 张待清")
                            .font(.system(size: 42, weight: .heavy))
                        Text("本周约 3 分钟 · 点开直接滑")
                            .foregroundStyle(.white.opacity(0.88))
                    }
                    .padding(22)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(colors: [Theme.accent.opacity(0.30),
                                                .white.opacity(0.06),
                                                Theme.warm.opacity(0.20)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 30, style: .continuous)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .strokeBorder(.white.opacity(0.20), lineWidth: 1))

                    GlassCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("提醒规则").font(.headline)
                            Text("有新批次才提醒，时间你定（默认周日 20:00）。没新照片就不打扰，通知不显示照片内容。")
                                .font(.subheadline).foregroundStyle(.secondary).lineSpacing(5)
                        }
                    }

                    GlassCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("隐私承诺").font(.headline)
                            Text("全部在本机处理，不登录、不联网、不上传。删除必须你逐批确认，系统确认框绕不过，我们也不绕。")
                                .font(.subheadline).foregroundStyle(.secondary).lineSpacing(5)
                        }
                    }
                }
                .padding(20)
            }
        }
    }
}
