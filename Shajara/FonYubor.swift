import UIKit

final class FonYubor: NSObject, URLSessionTaskDelegate {
  static let nusxa = FonYubor()
  static let seansNomi = "uz.abrorxatib.shajara.fon"

  var tizimgaAyt: (() -> Void)?

  private struct Yozuv: Codable { let yol: String; let tur: String }
  private let ish: OperationQueue = { let n = OperationQueue(); n.maxConcurrentOperationCount = 1; n.qualityOfService = .utility; return n }()

  private var kelyapti: [String: (fayl: FileHandle, yozuv: Yozuv)] = [:]
  private var token: String?
  private var seans: URLSession?

  private static let papka = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("fon", isDirectory: true)
  private static func tana(_ kalit: String) -> URL { papka.appendingPathComponent(kalit + ".tana") }
  private static func haqida(_ kalit: String) -> URL { papka.appendingPathComponent(kalit + ".json") }
  private static func mos(_ s: String, _ qolip: String) -> Bool { s.range(of: qolip, options: .regularExpression) != nil }

  func xabar(_ x: [String: Any]) {
    guard let amal = x["amal"] as? String, let kalit = x["kalit"] as? String, FonYubor.mos(kalit, "^[0-9a-f]{32}$") else { return }
    ish.addOperation { [self] in
      switch amal {
      case "boshla":
        guard let yol = x["yol"] as? String, FonYubor.mos(yol, "^/xatlar/[0-9]{1,15}/(ovoz|fayl)\\?men=[0-9]{1,15}$"),
              let tur = x["tur"] as? String, FonYubor.mos(tur, "^multipart/form-data; boundary=[0-9A-Za-z-]{1,70}$") else { return }
        boshla(kalit, Yozuv(yol: yol, tur: tur))
      case "qism":
        guard let k = kelyapti[kalit] else { return }
        if let d = (x["b64"] as? String).flatMap({ Data(base64Encoded: $0) }), (try? k.fayl.write(contentsOf: d)) != nil { return }
        ol(kalit)
      case "tayyor":
        guard let k = kelyapti.removeValue(forKey: kalit) else { return }
        try? k.fayl.close()
        guard let j = try? JSONEncoder().encode(k.yozuv), (try? j.write(to: FonYubor.haqida(kalit), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil else { ol(kalit); return }
        if let t = token { yubor(kalit, t) }
      case "olib":
        ol(kalit)
      default: break
      }
    }
  }

  func orqagaKetdi() {
    guard let t = Seans.token else { return }
    var vazifa = UIBackgroundTaskIdentifier.invalid
    let tugat = { if vazifa != .invalid { UIApplication.shared.endBackgroundTask(vazifa); vazifa = .invalid } }
    vazifa = UIApplication.shared.beginBackgroundTask(withName: "xabar", expirationHandler: tugat)
    ish.addOperation { [self] in
      token = t
      eskilarniOl()
      for k in kalitlar() { yubor(k, t) }
    }
    kut(tugat)
  }

  private func kut(_ tugat: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [self] in
      ish.addOperation { [self] in
        let band = token != nil && !kelyapti.isEmpty
        DispatchQueue.main.async { [self] in if band { kut(tugat) } else { tugat() } }
      }
    }
  }

  func qaytdi() {
    ish.addOperation { [self] in
      guard token != nil || !kalitlar().isEmpty else { return }
      token = nil
      seansOl().getAllTasks { $0.forEach { $0.cancel() } }
    }
  }

  func tozala() {
    ish.addOperation { [self] in
      guard !kelyapti.isEmpty || !kalitlar().isEmpty else { return }
      kelyapti.values.forEach { try? $0.fayl.close() }
      kelyapti = [:]
      seansOl().getAllTasks { $0.forEach { $0.cancel() } }
      try? FileManager.default.removeItem(at: FonYubor.papka)
    }
  }

  func uygondi() { ish.addOperation { [self] in _ = seansOl() } }

  private func boshla(_ kalit: String, _ y: Yozuv) {
    ol(kalit)
    let fm = FileManager.default
    var p = FonYubor.papka
    if !fm.fileExists(atPath: p.path) {
      guard (try? fm.createDirectory(at: p, withIntermediateDirectories: true)) != nil else { return }
      var q = URLResourceValues()
      q.isExcludedFromBackup = true
      try? p.setResourceValues(q)
    }
    guard fm.createFile(atPath: FonYubor.tana(kalit).path, contents: nil, attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication]),
          let f = try? FileHandle(forWritingTo: FonYubor.tana(kalit)) else { return }
    kelyapti[kalit] = (f, y)
  }

  private func kalitlar() -> [String] {
    ((try? FileManager.default.contentsOfDirectory(atPath: FonYubor.papka.path)) ?? []).filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.sorted()
  }

  private func ol(_ kalit: String) {
    if let k = kelyapti.removeValue(forKey: kalit) { try? k.fayl.close() }
    seans?.getAllTasks { $0.filter { $0.taskDescription == kalit }.forEach { $0.cancel() } }
    try? FileManager.default.removeItem(at: FonYubor.haqida(kalit))
    try? FileManager.default.removeItem(at: FonYubor.tana(kalit))
  }

  private func eskilarniOl() {
    let fayllar = (try? FileManager.default.contentsOfDirectory(at: FonYubor.papka, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
    for f in fayllar {
      guard let v = (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, Date().timeIntervalSince(v) > 48 * 3600 else { continue }
      try? FileManager.default.removeItem(at: f)
    }
  }

  private func seansOl() -> URLSession {
    if let s = seans { return s }
    let c = URLSessionConfiguration.background(withIdentifier: FonYubor.seansNomi)
    c.httpShouldSetCookies = false
    c.httpCookieAcceptPolicy = .never
    c.urlCache = nil
    c.isDiscretionary = false
    c.sessionSendsLaunchEvents = true
    c.timeoutIntervalForResource = 24 * 3600
    let s = URLSession(configuration: c, delegate: self, delegateQueue: ish)
    seans = s
    return s
  }

  private func yubor(_ kalit: String, _ token: String) {
    guard let d = try? Data(contentsOf: FonYubor.haqida(kalit)), let y = try? JSONDecoder().decode(Yozuv.self, from: d),
          let url = URL(string: Sayt.asos + y.yol) else { ol(kalit); return }
    let s = seansOl()
    s.getAllTasks { bor in
      if bor.contains(where: { $0.taskDescription == kalit && $0.state == .running }) { return }
      var r = URLRequest(url: url)
      r.httpMethod = "POST"
      r.setValue("\(Seans.nom)=\(token)", forHTTPHeaderField: "Cookie")
      r.setValue(Server.ua, forHTTPHeaderField: "User-Agent")
      r.setValue(Sayt.asos, forHTTPHeaderField: "Origin")
      r.setValue(y.tur, forHTTPHeaderField: "Content-Type")
      r.setValue("application/json", forHTTPHeaderField: "Accept")
      let v = s.uploadTask(with: r, fromFile: FonYubor.tana(kalit))
      v.taskDescription = kalit
      v.resume()
    }
  }

  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
    #if DEBUG
    NSLog("[shajara] sinov: fondan yuborildi — %d %@", (task.response as? HTTPURLResponse)?.statusCode ?? 0, error?.localizedDescription ?? "")
    #endif

    guard error == nil, let kalit = task.taskDescription, (task.response as? HTTPURLResponse)?.statusCode == 200 else { return }
    ol(kalit)
  }

  func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
    DispatchQueue.main.async { [self] in tizimgaAyt?(); tizimgaAyt = nil }
  }
}
