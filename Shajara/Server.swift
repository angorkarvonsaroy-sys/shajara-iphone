import Security
import UIKit

enum Seans {
  static let nom = "kirish"
  private static let xizmat = "uz.abrorxatib.shajara.seans"

  private static var asos: [String: Any] {
    [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: xizmat, kSecAttrAccount as String: nom]
  }

  private static var xotira: String??

  static var token: String? {
    if let x = xotira { return x }
    let (t, aniq) = oqi()
    if aniq { xotira = .some(t) }
    return t
  }

  private static func oqi() -> (String?, Bool) {
    #if DEBUG
    let t0 = CFAbsoluteTimeGetCurrent()
    defer { NSLog("[shajara] tezlik: kalit o'qildi %.1f ms", (CFAbsoluteTimeGetCurrent() - t0) * 1000) }
    #endif
    var s = asos
    s[kSecReturnData as String] = true
    s[kSecMatchLimit as String] = kSecMatchLimitOne
    var javob: CFTypeRef?
    let n = SecItemCopyMatching(s as CFDictionary, &javob)
    guard n == errSecSuccess, let d = javob as? Data else { return (nil, n == errSecItemNotFound) }
    let t = String(data: d, encoding: .utf8) ?? ""
    return (t.isEmpty ? nil : t, true)
  }

  @discardableResult
  static func qoy(_ yangi: String?) -> Bool {
    let toza = (yangi ?? "").isEmpty ? nil : yangi
    if toza == token { return false }
    SecItemDelete(asos as CFDictionary)
    xotira = nil
    if let t = toza {
      var s = asos
      s[kSecValueData as String] = Data(t.utf8)
      s[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
      SecItemAdd(s as CFDictionary, nil)
    }
    return true
  }
}

enum Server {

  static var ua: String { "ShajaraIOS/\(Sayt.versiya)" }

  private final class Yonaltirmas: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
      completionHandler(nil)
    }
  }

  static let seans: URLSession = {
    let c = URLSessionConfiguration.ephemeral
    c.httpShouldSetCookies = false
    c.httpCookieAcceptPolicy = .never
    c.timeoutIntervalForRequest = 8
    c.waitsForConnectivity = false
    return URLSession(configuration: c, delegate: Yonaltirmas(), delegateQueue: nil)
  }()

  enum Natija {
    case javob([String: Any])
    case rad
    case tarmoqYoq
  }

  static func post(_ yol: String, _ maydonlar: [String: String], tugadi: @escaping (Natija) -> Void) {
    let ayt: (Natija) -> Void = { n in DispatchQueue.main.async { tugadi(n) } }
    guard var r = sorov(yol) else { ayt(.rad); return }
    r.httpMethod = "POST"
    r.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
    r.setValue(Sayt.asos, forHTTPHeaderField: "Origin")
    r.httpBody = Data(forma(maydonlar).utf8)
    yubor(r, ayt)
  }

  static func ol(_ yol: String, tugadi: @escaping (Natija) -> Void) {
    let ayt: (Natija) -> Void = { n in DispatchQueue.main.async { tugadi(n) } }
    guard let r = sorov(yol) else { ayt(.rad); return }
    yubor(r, ayt)
  }

  static func rasm(_ yol: String, tugadi: @escaping (UIImage?) -> Void) {
    guard let r = sorov(yol) else { tugadi(nil); return }
    seans.dataTask(with: r) { d, _, _ in
      let x = d.flatMap { UIImage(data: $0) }
      DispatchQueue.main.async { tugadi(x) }
    }.resume()
  }

  private static func sorov(_ yol: String) -> URLRequest? {
    guard let token = Seans.token, let url = URL(string: Sayt.asos + yol) else { return nil }
    var r = URLRequest(url: url)
    r.setValue("\(Seans.nom)=\(token)", forHTTPHeaderField: "Cookie")
    r.setValue(ua, forHTTPHeaderField: "User-Agent")
    return r
  }

  private static func yubor(_ r: URLRequest, _ ayt: @escaping (Natija) -> Void) {
    seans.dataTask(with: r) { data, response, _ in
      guard let h = response as? HTTPURLResponse else { ayt(.tarmoqYoq); return }
      if h.statusCode == 200, let d = data,
         let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], (j["ok"] as? Bool) == true {
        ayt(.javob(j))
      } else {
        ayt(h.statusCode >= 500 ? .tarmoqYoq : .rad)
      }
    }.resume()
  }

  static func forma(_ m: [String: String]) -> String {
    var ruxsat = CharacterSet.alphanumerics
    ruxsat.insert(charactersIn: "-._~")
    return m.map { k, v in "\(k)=\(v.addingPercentEncoding(withAllowedCharacters: ruxsat) ?? "")" }.sorted().joined(separator: "&")
  }
}

enum Belgi {
  private static let qaytaSoniya: TimeInterval = 12 * 60 * 60
  private static var belgilar: [String: String] = [:]
  private static var yuborilgan: [String: (iz: String, vaqt: Date)] = [:]
  private static var yolda: Set<String> = []

  static func keldi(_ tur: String, _ data: Data) {
    belgilar[tur] = tur + ":" + data.map { String(format: "%02x", $0) }.joined()
    tekshir()
  }

  static func ketdi(_ tur: String) { belgilar[tur] = nil }

  static func tekshir() {
    guard let token = Seans.token else { yuborilgan = [:]; return }
    for (tur, belgi) in belgilar {

      let ruxsat = tur == "apns" && Bildirishnoma.ruxsat ? "1" : "0"
      let iz = "\(belgi)|\(ruxsat)|\(token.hashValue)"
      if let y = yuborilgan[tur], y.iz == iz, Date().timeIntervalSince(y.vaqt) < qaytaSoniya { continue }
      if yolda.contains(iz) { continue }
      yolda.insert(iz)
      Server.post("/qongiroq/fcm", ["belgi": belgi, "qurilma": Sayt.qurilma, "ilova": "ios/\(Sayt.versiya)", "ruxsat": ruxsat]) { n in
        yolda.remove(iz)
        if case .javob = n { yuborilgan[tur] = (iz, Date()) }
      }
    }
  }
}

final class Xabarchi {
  var keldi: ([String: Any]) -> Void
  var uzildi: (() -> Void)?
  var qaytaUlandi: (() -> Void)?
  private let xizmat: Bool
  private var vazifa: URLSessionWebSocketTask?
  private var navbat: [String] = []
  private var yopiq = false
  private var soat: Timer?
  private var oxirgi = Date()

  private static let seans: URLSession = {
    let c = URLSessionConfiguration.ephemeral
    c.httpShouldSetCookies = false
    c.httpCookieAcceptPolicy = .never
    c.timeoutIntervalForRequest = 90
    return URLSession(configuration: c)
  }()

  init(xizmat: Bool, _ keldi: @escaping ([String: Any]) -> Void) {
    self.xizmat = xizmat
    self.keldi = keldi
    ulan(qayta: false)
    soat = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.tekshir() }
  }

  private func ulan(qayta: Bool) {
    guard !yopiq, let token = Seans.token,
          let url = URL(string: Sayt.asos.replacingOccurrences(of: "http", with: "ws", options: .anchored) + "/qongiroq/ws") else { return }
    var r = URLRequest(url: url)
    r.setValue("\(Seans.nom)=\(token)", forHTTPHeaderField: "Cookie")
    r.setValue(Server.ua, forHTTPHeaderField: "User-Agent")
    if xizmat { r.setValue("xizmat", forHTTPHeaderField: "x-shajara-ilova") }
    let v = Xabarchi.seans.webSocketTask(with: r)
    vazifa = v
    oxirgi = Date()
    v.resume()
    tingla(v)
    if qayta { qaytaUlandi?() }
    let n = navbat
    navbat = []
    for s in n { v.send(.string(s)) { _ in } }
  }

  private func tingla(_ v: URLSessionWebSocketTask) {
    v.receive { [weak self] natija in
      DispatchQueue.main.async {
        guard let self = self, !self.yopiq, self.vazifa === v else { return }
        switch natija {
        case .success(let x):
          self.oxirgi = Date()
          var matn: String?
          if case .string(let s) = x { matn = s } else if case .data(let d) = x { matn = String(data: d, encoding: .utf8) }
          if let m = matn, let j = (try? JSONSerialization.jsonObject(with: Data(m.utf8))) as? [String: Any] { self.keldi(j) }
          self.tingla(v)
        case .failure:

          self.vazifa = nil
          self.uzildi?()
          DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            if self?.vazifa == nil { self?.ulan(qayta: true) }
          }
        }
      }
    }
  }

  private func tekshir() {
    guard let v = vazifa else { return }
    if Date().timeIntervalSince(oxirgi) > 25 { v.cancel() } else { yubor(["tur": "ping"]) }
  }

  func yubor(_ x: [String: Any], keyin: (() -> Void)? = nil) {
    guard let d = try? JSONSerialization.data(withJSONObject: x), let s = String(data: d, encoding: .utf8) else { return }
    guard let v = vazifa else { navbat.append(s); keyin?(); return }
    v.send(.string(s)) { _ in if let k = keyin { DispatchQueue.main.async(execute: k) } }
  }

  func yop() {
    yopiq = true
    soat?.invalidate()
    vazifa?.cancel(with: .normalClosure, reason: nil)
    vazifa = nil
  }
}
