import SwiftUI
import Photos
import UIKit

@MainActor
final class PhotoStore: ObservableObject {
    @Published var authorization: PHAuthorizationStatus = .notDetermined
    @Published var recentAssets: [PHAsset] = []
    @Published var screenshotAssets: [PHAsset] = []
    @Published var burstGroups: [[PHAsset]] = []
    @Published var trashIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(trashIDs), forKey: "trashIDs") }
    }
    @Published var keptIDs: Set<String> = [] {
        didSet { UserDefaults.standard.set(Array(keptIDs), forKey: "keptIDs") }
    }
    @Published var isLoading = false
    @Published var lastError: String?

    private let imageManager = PHImageManager.default()

    init() {
        trashIDs = Set(UserDefaults.standard.stringArray(forKey: "trashIDs") ?? [])
        keptIDs = Set(UserDefaults.standard.stringArray(forKey: "keptIDs") ?? [])
        authorization = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    var trashAssets: [PHAsset] {
        guard !trashIDs.isEmpty else { return [] }
        let result = PHAsset.fetchAssets(withLocalIdentifiers: Array(trashIDs), options: nil)
        var assets: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in assets.append(asset) }
        return assets.sorted { ($0.creationDate ?? .distantPast) > ($1.creationDate ?? .distantPast) }
    }

    func bootstrap() async {
        authorization = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if authorization == .authorized || authorization == .limited {
            reload()
        }
    }

    func requestAccess() async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        authorization = status
        if status == .authorized || status == .limited {
            reload()
        }
    }

    func reload() {
        guard authorization == .authorized || authorization == .limited else { return }
        isLoading = true
        defer { isLoading = false }

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 600
        if let since = Calendar.current.date(byAdding: .day, value: -30, to: Date()) {
            options.predicate = NSPredicate(format: "mediaType == %d AND creationDate >= %@",
                                            PHAssetMediaType.image.rawValue, since as NSDate)
        } else {
            options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        }

        let fetched = PHAsset.fetchAssets(with: options)
        var all: [PHAsset] = []
        fetched.enumerateObjects { asset, _, _ in all.append(asset) }

        let handled = trashIDs.union(keptIDs)
        let pending = all.filter { !handled.contains($0.localIdentifier) }

        screenshotAssets = pending.filter { $0.mediaSubtypes.contains(.photoScreenshot) }
        recentAssets = pending.filter { !$0.mediaSubtypes.contains(.photoScreenshot) }

        var byBurst: [String: [PHAsset]] = [:]
        for asset in all {
            if let burstID = asset.burstIdentifier {
                byBurst[burstID, default: []].append(asset)
            }
        }
        burstGroups = byBurst.values
            .filter { $0.count >= 3 }
            .map { $0.sorted { ($0.creationDate ?? .distantPast) < ($1.creationDate ?? .distantPast) } }
            .sorted { ($0.first?.creationDate ?? .distantPast) > ($1.first?.creationDate ?? .distantPast) }
            .prefix(10)
            .map { $0 }
    }

    func markTrash(_ asset: PHAsset) {
        trashIDs.insert(asset.localIdentifier)
        keptIDs.remove(asset.localIdentifier)
    }

    func unmarkTrash(_ asset: PHAsset) {
        trashIDs.remove(asset.localIdentifier)
    }

    func markKept(_ asset: PHAsset) {
        keptIDs.insert(asset.localIdentifier)
        trashIDs.remove(asset.localIdentifier)
    }

    func deleteTrashed() async -> Bool {
        let assets = trashAssets
        guard !assets.isEmpty else { return false }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.deleteAssets(assets as NSArray)
            }
            trashIDs.removeAll()
            lastError = nil
            reload()
            return true
        } catch {
            lastError = "删除失败：\(error.localizedDescription)"
            return false
        }
    }

    func favorite(_ asset: PHAsset) async {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetChangeRequest(for: asset)
                request.isFavorite = true
            }
        } catch {
            lastError = "收藏失败：\(error.localizedDescription)"
        }
    }

    func image(for asset: PHAsset, size: CGSize) async -> UIImage? {
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .highQualityFormat
        options.resizeMode = .fast
        return await withCheckedContinuation { continuation in
            var resumed = false
            imageManager.requestImage(for: asset, targetSize: size,
                                      contentMode: .aspectFill, options: options) { image, info in
                let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if degraded { return }
                if !resumed {
                    resumed = true
                    continuation.resume(returning: image)
                }
            }
        }
    }

    func estimatedBytes(for assets: [PHAsset]) -> Int64 {
        var total: Int64 = 0
        for asset in assets {
            for resource in PHAssetResource.assetResources(for: asset) {
                if let size = resource.value(forKey: "fileSize") as? Int64 {
                    total += size
                } else if let size = resource.value(forKey: "fileSize") as? NSNumber {
                    total += size.int64Value
                }
            }
        }
        return total
    }
}
