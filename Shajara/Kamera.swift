import AVFoundation
import QuartzCore
import WebRTC

final class Kamera {
  let yol: RTCVideoTrack
  private(set) var old = true
  private let manba: RTCVideoSource
  private let oluvchi: RTCVideoCapturer
  private static let kadr = 24
  private var hozirgi: AVCaptureDevice?
  private(set) var zoom: CGFloat = 1

  init(_ zavod: RTCPeerConnectionFactory) {
    manba = zavod.videoSource()
    yol = zavod.videoTrack(with: manba, trackId: "kamera")
    #if targetEnvironment(simulator)
    oluvchi = SoxtaKamera(delegate: manba)
    #else
    oluvchi = RTCCameraVideoCapturer(delegate: manba)
    #endif
  }

  static func ruxsatSora(_ keyin: @escaping (Bool) -> Void) {
    #if targetEnvironment(simulator)
    keyin(true)
    #else
    AVCaptureDevice.requestAccess(for: .video) { bor in DispatchQueue.main.async { keyin(bor) } }
    #endif
  }

  func yoq(_ keyin: @escaping (Bool) -> Void) {
    #if targetEnvironment(simulator)
    (oluvchi as? SoxtaKamera)?.yoq(old: old)
    zoomQoy(1)
    keyin(true)
    #else
    guard let k = oluvchi as? RTCCameraVideoCapturer, let q = qurilma(), let f = shakl(q) else { keyin(false); return }
    let eng = f.videoSupportedFrameRateRanges.map { $0.maxFrameRate }.max() ?? 30
    k.startCapture(with: q, format: f, fps: min(Kamera.kadr, Int(eng))) { xato in
      if let x = xato { NSLog("[shajara] kamera ochilmadi: \(x)") }
      DispatchQueue.main.async {
        if xato == nil { self.hozirgi = q; self.zoomQoy(1) }
        keyin(xato == nil)
      }
    }
    #endif
  }

  func ochir(_ keyin: (() -> Void)? = nil) {
    #if targetEnvironment(simulator)
    (oluvchi as? SoxtaKamera)?.ochir()
    keyin?()
    #else
    hozirgi = nil
    zoom = 1
    guard let k = oluvchi as? RTCCameraVideoCapturer else { keyin?(); return }
    k.stopCapture { DispatchQueue.main.async { keyin?() } }
    #endif
  }

  var zoomEng: CGFloat {
    #if targetEnvironment(simulator)
    return 5
    #else
    return max(1, min(5, hozirgi?.activeFormat.videoMaxZoomFactor ?? 1))
    #endif
  }

  func zoomQoy(_ n: CGFloat) {
    let z = max(1, min(zoomEng, n))
    #if targetEnvironment(simulator)
    (oluvchi as? SoxtaKamera)?.zoom = z
    zoom = z
    #else
    guard let q = hozirgi else { return }
    do {
      try q.lockForConfiguration()
      q.videoZoomFactor = z
      q.unlockForConfiguration()
      zoom = z
    } catch { NSLog("[shajara] yaqinlashtirish: \(error)") }
    #endif
  }

  func almash(_ keyin: @escaping (Bool) -> Void) {
    ochir { [weak self] in
      guard let s = self else { return }
      s.old.toggle()
      s.yoq { ok in
        guard !ok else { keyin(true); return }
        s.ochir {
          s.old.toggle()
          s.yoq(keyin)
        }
      }
    }
  }

  private func qurilma() -> AVCaptureDevice? {
    let hammasi = RTCCameraVideoCapturer.captureDevices()
    let shu = hammasi.filter { $0.position == (old ? .front : .back) }
    return (old ? nil : shu.first { $0.deviceType == .builtInWideAngleCamera }) ?? shu.first ?? hammasi.first
  }

  private func shakl(_ q: AVCaptureDevice) -> AVCaptureDevice.Format? {
    let hammasi = RTCCameraVideoCapturer.supportedFormats(for: q)
    let mos = hammasi.filter { $0.isMultiCamSupported }
    return (mos.isEmpty ? hammasi : mos).min { a, b in farq(a) < farq(b) }
  }

  private func farq(_ f: AVCaptureDevice.Format) -> Int32 {
    let o = CMVideoFormatDescriptionGetDimensions(f.formatDescription)
    return abs(o.width - 640) + abs(o.height - 480)
  }
}

#if targetEnvironment(simulator)

final class SoxtaKamera: RTCVideoCapturer {
  private var soat: Timer?
  private var n = 0
  private var old = true
  var zoom: CGFloat = 1

  func yoq(old o: Bool) {
    precondition(soat == nil, "kamera to'xtatilmay boshqasi ochildi")
    old = o
    soat = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.chiz() }
  }

  func ochir() {
    soat?.invalidate()
    soat = nil
  }

  private func chiz() {
    n += 1
    var b: CVPixelBuffer?
    let xossa = [kCVPixelBufferIOSurfacePropertiesKey: [:] as [String: Any]] as CFDictionary
    guard CVPixelBufferCreate(nil, 480, 640, kCVPixelFormatType_32BGRA, xossa, &b) == kCVReturnSuccess, let p = b else { return }
    CVPixelBufferLockBaseAddress(p, [])
    if let a = CVPixelBufferGetBaseAddress(p) {
      let qator = CVPixelBufferGetBytesPerRow(p)
      let kv = min(240, Int(24 * zoom))
      for y in 0..<640 {
        let r = UInt32((y + n * 8) % 640) * 255 / 640
        let rang: UInt32 = old ? (0xFF00_4060 | (r << 8)) : (0xFF60_0040 | (r << 8))
        let s = (a + y * qator).assumingMemoryBound(to: UInt32.self)
        for x in 0..<480 { s[x] = abs(y - 320) < kv && abs(x - 240) < kv ? 0xFFFF_FFFF : rang }
      }
    }
    CVPixelBufferUnlockBaseAddress(p, [])
    let k = RTCVideoFrame(buffer: RTCCVPixelBuffer(pixelBuffer: p), rotation: ._0, timeStampNs: Int64(CACurrentMediaTime() * 1_000_000_000))
    delegate?.capturer(self, didCapture: k)
  }
}
#endif
