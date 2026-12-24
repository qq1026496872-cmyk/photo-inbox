import SwiftUI
import Photos

struct ContentView: View {
    @EnvironmentObject var store: PhotoStore
    @State private var selection = 0

    var body: some View {
        Group {
            switch store.authorization {
            case .authorized, .limited:
                TabView(selection: $selection) {
                    InboxView(selection: $selection)
                        .tabItem { Label("收件箱", systemImage: "tray.full.fill") }
                        .tag(0)
                    SwipeView()
                        .tabItem { Label("滑动", systemImage: "rectangle.stack.fill") }
                        .tag(1)
                    BurstView()
                        .tabItem { Label("连拍PK", systemImage: "trophy.fill") }
                        .tag(2)
                    TrashView()
                        .tabItem { Label("待删箱", systemImage: "trash.fill") }
                        .badge(store.trashIDs.count)
                        .tag(3)
                    WidgetView()
                        .tabItem { Label("小组件", systemImage: "square.grid.2x2.fill") }
                        .tag(4)
                }
                .tint(Theme.accent)
            case .denied, .restricted:
                PermissionView(denied: true)
            default:
                PermissionView(denied: false)
            }
        }
        .task { await store.bootstrap() }
    }
}

struct PermissionView: View {
    @EnvironmentObject var store: PhotoStore
    let denied: Bool

    var body: some View {
        ZStack {
            AuroraBackground()
            VStack(spacing: 18) {
                Image(systemName: "photo.stack.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(Theme.accent)
                Text("相册收件箱")
                    .font(.system(size: 28, weight: .bold))
                Text("左滑删、右滑留，每周 3 分钟清完。\n全部在本机处理，照片不上传；\n删除先进待删箱，你确认后才真删。")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .lineSpacing(5)
                if denied {
                    Text("相册权限被关了，去系统设置里打开「照片」权限再回来。")
                        .font(.footnote)
                        .foregroundStyle(Theme.warm)
                    Button("打开系统设置") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .buttonStyle(.glassProminent)
                } else {
                    Button("授权相册，开始整理") {
                        Task { await store.requestAccess() }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Theme.accent)
                }
            }
            .padding(28)
        }
    }
}
