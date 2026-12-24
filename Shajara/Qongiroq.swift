import AVFoundation
import CallKit
import PushKit
import UIKit

final class Qongiroq: NSObject {
  static let nusxa = Qongiroq()

  private final class Holat {
    let id: Int64
    let uuid: UUID
    var kimdan: Int64?
    var javobBerildi = false
    var topshirildi = false
    var xabarchi: Xabarchi?
    init(_ id: Int64) { self.id = id; self.uuid = Qongiroq.uuid(id) }
  }

  private static let engKopSoniya: TimeInterval = 75
  private let provayder: CXProvider
  private var reyestr: PKPushRegistry?
  private var faol: Holat?
  #if DEBUG
  private var sinovda = false
  #endif

  private override init() {
    let c = CXProviderConfiguration()
    c.supportsVideo = true
    c.maximumCallGroups = 1
    c.maximumCallsPerCallGroup = 1
    c.supportedHandleTypes = [.generic]
    c.includesCallsInRecents = false
    provayder = CXProvider(configuration: c)
    super.init()
    provayder.setDelegate(self, queue: .main)
  }

  func yoq() {
    let r = reyestr ?? PKPushRegistry(queue: .main)
    if reyestr == nil { reyestr = r; r.delegate = self }
    let kerak: Set<PKPushType> = Seans.token == nil ? [] : [.voIP]
    if (r.desiredPushTypes ?? []) != kerak { r.desiredPushTypes = kerak }
  }

  static func uuid(_ id: Int64) -> UUID {
    let h = String(format: "%016llX", id)
    return UUID(uuidString: "5A4A5241-0000-4000-\(h.prefix(4))-\(h.suffix(12))") ?? UUID()
  }

  func keldi(_ payload: [AnyHashable: Any], tugadi: @escaping () -> Void) {
    let id = Int64(String(describing: payload["id"] ?? "")) ?? 0
    let h = Holat(id)
    let u = CXCallUpdate()
    u.remoteHandle = CXHandle(type: .generic, value: "Shajara")
    u.localizedCallerName = "Shajara"
    u.hasVideo = false
    u.supportsHolding = false
    u.supportsGrouping = false
    u.supportsUngrouping = false
    u.supportsDTMF = false
    provayder.reportNewIncomingCall(with: h.uuid, update: u) { [weak self] xato in
      DispatchQueue.main.async {
        defer { tugadi() }
        NSLog("[shajara] qo'ng'iroq oynasi: \(id) \(xato.map { "XATO \($0)" } ?? "ochildi")")
        guard let self = self else { return }
        if let x = xato {

          if (x as NSError).code != CXErrorCodeIncomingCallError.Code.callUUIDAlreadyExists.rawValue { self.uygondi(h, jiringlaydi: false, urinish: 1) }
          return
        }
        guard id > 0, self.faol == nil else { self.provayder.reportCall(with: h.uuid, endedAt: nil, reason: .failed); return }
        self.faol = h
        self.uygondi(h, jiringlaydi: true, urinish: 1)
        h.xabarchi = Xabarchi { [weak self, weak h] x in if let h = h { self?.xabar(h, x) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + Qongiroq.engKopSoniya) { [weak self, weak h] in
          if let h = h { self?.tugat(h, .unanswered) }
        }
      }
    }
  }

  private func uygondi(_ h: Holat, jiringlaydi: Bool, urinish: Int) {
    let bild = jiringlaydi ? "1" : "0"
    Server.post("/qongiroq/uygondi", ["id": String(h.id), "xizmat": bild, "bild": bild]) { [weak self] n in
      guard let self = self, jiringlaydi, self.faol === h else { return }
      switch n {
      case .javob(let j):
        if let x = j["jiringla"] as? [String: Any] { self.kimligi(h, x) } else { self.tugat(h, .remoteEnded) }
      case .rad:
        self.tugat(h, .failed)
      case .tarmoqYoq:
        guard urinish < 8 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + min(0.5 * Double(urinish), 3)) { [weak self] in
          if self?.faol === h { self?.uygondi(h, jiringlaydi: true, urinish: urinish + 1) }
        }
      }
    }
  }

  private func kimligi(_ h: Holat, _ x: [String: Any]) {
    guard h.kimdan == nil, let k = x["kimdan"] as? [String: Any], let kid = (k["id"] as? NSNumber)?.int64Value else { return }
    h.kimdan = kid
    let u = CXCallUpdate()
    if let nom = k["nom"] as? String, !nom.isEmpty { u.localizedCallerName = nom }
    u.hasVideo = (x["video"] as? Bool) == true
    provayder.reportCall(with: h.uuid, updated: u)
    NSLog("[shajara] qo'ng'iroq: kimligi aniqlandi")
    davom(h)
  }

  private func xabar(_ h: Holat, _ x: [String: Any]) {
    guard faol === h, (x["id"] as? NSNumber)?.int64Value == h.id else { return }
    switch x["tur"] as? String {
    case "jiringla": kimligi(h, x)
    case "tugadi":
      let sabab = x["sabab"] as? String
      tugat(h, sabab == "boshqa" ? .answeredElsewhere : sabab == "rad" ? .declinedElsewhere : sabab == "javobsiz" ? .unanswered : .remoteEnded)
    default: break
    }
  }

  private func tugat(_ h: Holat, _ sabab: CXCallEndedReason) {
    guard faol === h, !h.topshirildi else { return }
    faol = nil
    h.xabarchi?.yop()
    provayder.reportCall(with: h.uuid, endedAt: nil, reason: sabab)
    NSLog("[shajara] qo'ng'iroq oynasi yopildi: \(sabab.rawValue)")
  }

  private func davom(_ h: Holat) {
    guard faol === h, h.javobBerildi, !h.topshirildi, let kimdan = h.kimdan, UIApplication.shared.applicationState == .active,
          let url = URL(string: "\(Sayt.asos)/qongiroq/\(kimdan)?qabul=\(h.id)") else { return }
    h.topshirildi = true
    provayder.reportCall(with: h.uuid, endedAt: nil, reason: .answeredElsewhere)

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      h.xabarchi?.yop()
      if self?.faol === h { self?.faol = nil }
      NSLog("[shajara] qo'ng'iroq: suhbat sahifasi ochilyapti")
      Asosiy.och(url)
    }
  }

  func ilovaFaol() { if let h = faol { davom(h) } }

  fileprivate func javob(_ uuid: UUID) -> Bool {
    guard let h = faol, h.uuid == uuid else { return false }
    h.javobBerildi = true
    h.xabarchi?.yubor(["tur": "olmoqda", "id": h.id])
    davom(h)
    return true
  }

  #if DEBUG

  func sinov(id: String) {
    sinovda = true
    keldi(["tur": "qongiroq", "id": id]) { NSLog("[shajara] sinov: xabar qabul qilindi") }
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
      guard let self = self, let h = self.faol else { return }
      NSLog("[shajara] sinov: javob berildi \(self.javob(h.uuid))")
    }
  }
  #endif
}

extension Qongiroq: PKPushRegistryDelegate {
  func pushRegistry(_ registry: PKPushRegistry, didUpdate pushCredentials: PKPushCredentials, for type: PKPushType) {
    if type == .voIP { Belgi.keldi("apns-voip", pushCredentials.token) }
  }

  func pushRegistry(_ registry: PKPushRegistry, didInvalidatePushTokenFor type: PKPushType) {
    Belgi.ketdi("apns-voip")
  }

  func pushRegistry(_ registry: PKPushRegistry, didReceiveIncomingPushWith payload: PKPushPayload, for type: PKPushType,
                    completion: @escaping () -> Void) {
    keldi(payload.dictionaryPayload, tugadi: completion)
  }
}

extension Qongiroq: CXProviderDelegate {
  func providerDidReset(_ provider: CXProvider) {
    faol?.xabarchi?.yop()
    faol = nil
  }

  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
    action.fulfill()
    _ = javob(action.callUUID)
  }

  func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
    action.fulfill()
    guard let h = faol, h.uuid == action.callUUID, !h.topshirildi else { return }
    #if DEBUG

    if sinovda { NSLog("[shajara] sinov: simulyator oynani o'zi yopdi"); return }
    #endif
    faol = nil
    h.xabarchi?.yop()
    Server.post("/qongiroq/uygondi", ["id": String(h.id), "xizmat": "0", "bild": "0", "rad": "1"]) { _ in }
  }
}
