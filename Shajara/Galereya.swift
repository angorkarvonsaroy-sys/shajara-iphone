import Photos
import UniformTypeIdentifiers

enum Galereya {
  enum Natija { case saqlandi, ruxsatYoq, xato }

  static func turi(_ fayl: URL) -> PHAssetResourceType? {
    guard let t = UTType(filenameExtension: fayl.pathExtension.lowercased()) else { return nil }
    return t.conforms(to: .image) ? .photo : t.conforms(to: .movie) ? .video : nil
  }

  static func qoy(_ fayl: URL, _ tur: PHAssetResourceType, _ keyin: @escaping (Natija) -> Void) {
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { r in
      guard r == .authorized || r == .limited else { DispatchQueue.main.async { keyin(.ruxsatYoq) }; return }
      PHPhotoLibrary.shared().performChanges({
        PHAssetCreationRequest.forAsset().addResource(with: tur, fileURL: fayl, options: nil)
      }, completionHandler: { ok, x in
        if let x = x { NSLog("[shajara] galereya: \(x)") }
        DispatchQueue.main.async { keyin(ok ? .saqlandi : .xato) }
      })
    }
  }
}
