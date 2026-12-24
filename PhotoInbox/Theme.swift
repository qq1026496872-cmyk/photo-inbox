import SwiftUI
import Photos

enum Theme {
    static let bg = Color(red: 0.043, green: 0.043, blue: 0.063)          // #0B0B10
    static let accent = Color(red: 0.247, green: 0.851, blue: 0.761)      // #3FD9C2
    static let accentHi = Color(red: 0.608, green: 0.953, blue: 0.894)    // #9BF3E4
    static let accentDeep = Color(red: 0.118, green: 0.431, blue: 0.392)  // #1E6E64
    static let warm = Color(red: 1.0, green: 0.541, blue: 0.357)          // #FF8A5B
    static let danger = Color(red: 0.937, green: 0.267, blue: 0.369)
}

struct AuroraBackground: View {
    var body: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.accent.opacity(0.22), .clear],
                           center: UnitPoint(x: 0.85, y: -0.05),
                           startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Theme.warm.opacity(0.14), .clear],
                           center: UnitPoint(x: 1.1, y: 0.95),
                           startRadius: 0, endRadius: 400)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(.white.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 16, y: 10)
    }
}

struct AssetImage: View {
    @EnvironmentObject var store: PhotoStore
    let asset: PHAsset
    var targetSize: CGSize = CGSize(width: 900, height: 1200)
    @State private var image: UIImage?

    var body: some View {
        Color.white.opacity(0.06)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    ProgressView().tint(Theme.accent)
                }
            }
            .clipped()
        .task(id: asset.localIdentifier) {
            image = await store.image(for: asset, size: targetSize)
        }
    }
}

