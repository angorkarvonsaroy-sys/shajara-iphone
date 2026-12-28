import AVFoundation
import CallKit
import PushKit
import UIKit

final class Qongiroq: NSObject {
  static let nusxa = Qongiroq()

  private final class Holat {
    let id: Int64
    let uuid: UUID
    let chiquvchi: Bool
    var kimdan: Int64?
    var nom = "Shajara"
    var video = false
    var kamera = true
    var javobBerildi = false
    var topshirildi = false
    var sahifada = false
    var tizimsiz = false
    var tizimTugatdi = false
    var xabarchi: Xabarchi?
    var malumot: SuhbatMalumot?
    var suhbat: Suhbat?
    var tayyor: Suhbat?
    init(_ id: Int64, chiquvchi: Bool = false) { self.id = id; self.chiquvchi = chiquvchi; self.uuid = chiquvchi ? UUID() : Qongiroq.uuid(id) }
  }

  private static let engKopSoniya: TimeInterval = 75
  private let provayder: CXProvider
  private let boshqaruv = CXCallController()
  private var reyestr: PKPushRegistry?
  private var faol: Holat? {
    didSet { if let e = oldValue, e !== faol, e.suhbat == nil { e.tayyor?.tashla(); e.tayyor = nil } }
  }
  private var ekran: SuhbatEkran?
  private var ovozFaol = false
  private var soralmoqda = false
  private var otkaz: String?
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

  func keldi(_ payload: [AnyHashable: Any], sahifadan: ((String) -> Void)? = nil, tugadi: @escaping () -> Void) {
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
          let kod = (x as NSError).code
          let bor = kod == CXErrorCodeIncomingCallError.Code.callUUIDAlreadyExists.rawValue
          if let s = sahifadan { s(bor ? "ha" : kod == CXErrorCodeIncomingCallError.Code.filteredByDoNotDisturb.rawValue ? "jim" : "yoq"); return }

          if !bor { self.uygondi(h, jiringlaydi: false, urinish: 1) }
          return
        }
        guard id > 0, self.faol == nil else { self.provayder.reportCall(with: h.uuid, endedAt: nil, reason: .failed); sahifadan?("yoq"); return }
        self.faol = h
        sahifadan?("ha")
        self.uygondi(h, jiringlaydi: true, urinish: 1)
        h.xabarchi = Xabarchi(xizmat: true) { [weak self, weak h] x in if let h = h { self?.xabar(h, x) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + Qongiroq.engKopSoniya) { [weak self, weak h] in
          if let h = h, h.suhbat == nil { self?.tugat(h, .unanswered) }
        }
      }
    }
  }

  func sahifadanJiringla(_ id: Int64, _ javob: @escaping (String) -> Void) {
    #if targetEnvironment(simulator)
    javob("yoq")
    #else
    guard id > 0, faol == nil || faol?.id == id, !soralmoqda else { javob("yoq"); return }
    if faol?.id == id { javob("ha"); return }
    keldi(["id": id], sahifadan: javob) {}
    #endif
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
    if let nom = k["nom"] as? String, !nom.isEmpty { h.nom = nom }
    h.video = (x["video"] as? Bool) == true
    u.localizedCallerName = h.nom
    u.hasVideo = h.video
    provayder.reportCall(with: h.uuid, updated: u)
    NSLog("[shajara] qo'ng'iroq: kimligi aniqlandi")
    malumotOl(h, 1)
  }

  private func malumotOl(_ h: Holat, _ urinish: Int) {
    Server.ol("/qongiroq/nativ/\(h.kimdan ?? 0)?qabul=\(h.id)") { [weak self] n in
      guard let self = self, self.faol === h else { return }
      switch n {
      case .javob(let j):
        h.malumot = SuhbatMalumot(j)
        h.sahifada = h.malumot == nil
        self.tayyorla(h)
      case .rad: h.sahifada = true
      case .tarmoqYoq:
        if urinish < 10 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in if self?.faol === h { self?.malumotOl(h, urinish + 1) } }; return }
        h.sahifada = true
      }
      self.davom(h)
    }
  }

  private func tayyorla(_ h: Holat) {
    guard !h.javobBerildi, OvozYoli.ruxsat, h.malumot != nil else { return }
    Suhbat.isit { [weak self, weak h] in
      guard let self = self, let h = h, self.faol === h, !h.javobBerildi, h.tayyor == nil, let m = h.malumot, let k = h.kimdan, let x = h.xabarchi else { return }
      let s = Suhbat(kimga: k, id: h.id, malumot: m, xabarchi: x, video: h.video, kamera: h.kamera, kutish: true)
      h.tayyor = s
      s.tayyorla()
    }
  }

  private func xabar(_ h: Holat, _ x: [String: Any]) {
    guard faol === h, h.suhbat == nil, (x["id"] as? NSNumber)?.int64Value == h.id else { return }
    switch x["tur"] as? String {
    case "jiringla": kimligi(h, x)
    case "sdp", "ice": h.tayyor?.oldinXabar(x)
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

  private func davom(_ h: Holat, faollashdi: Bool = false) {
    guard faol === h, h.javobBerildi, h.suhbat == nil, !h.topshirildi, let kimdan = h.kimdan else { return }
    if !h.sahifada, OvozYoli.ruxsat {
      if let m = h.malumot { suhbatBoshla(h, m, kimdan) }
      return
    }
    guard faollashdi || UIApplication.shared.applicationState == .active else {
      let u = CXCallUpdate()
      u.localizedCallerName = "\(h.nom) · \(Matn.shajaraniOching)"
      provayder.reportCall(with: h.uuid, updated: u)
      return
    }
    guard let url = URL(string: "\(Sayt.asos)/qongiroq/\(kimdan)?qabul=\(h.id)") else { return }
    h.topshirildi = true
    provayder.reportCall(with: h.uuid, endedAt: nil, reason: .answeredElsewhere)

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      h.xabarchi?.yop()
      if self?.faol === h { self?.faol = nil }
      NSLog("[shajara] qo'ng'iroq: suhbat sahifasi ochilyapti")
      Asosiy.och(url)
    }
  }

  func ilovaFaol() {
    guard let h = faol else { return }
    if h.suhbat != nil { ekranOch(faollashdi: true) } else { davom(h, faollashdi: true) }
  }

  private func suhbatBoshla(_ h: Holat, _ m: SuhbatMalumot, _ kimga: Int64) {
    h.tayyor?.kameraIstakQoy(h.kamera)
    let s = h.tayyor ?? Suhbat(kimga: kimga, id: h.chiquvchi && h.id == 0 ? nil : h.id, malumot: m, xabarchi: h.xabarchi, video: h.video, kamera: h.kamera)
    h.suhbat = s
    let e = SuhbatEkran(s)
    ekran = e
    e.tugat = { [weak self] in self?.tugatIstak() }
    e.ovozsiz = { [weak self] x in self?.ovozsizIstak(x) }
    e.qayta = { if let u = URL(string: "\(Sayt.asos)/qongiroq/\(kimga)\(h.video ? "?video=1" : "")") { Asosiy.och(u) } }
    e.xatga = { ovozli in Asosiy.nusxa?.xatgaOch(kimga, ovozli: ovozli) }
    s.videoBoldi = { [weak self] in
      guard !h.tizimsiz else { return }
      let u = CXCallUpdate()
      u.hasVideo = true
      self?.provayder.reportCall(with: h.uuid, updated: u)
    }
    s.ozgardi = { [weak e] in e?.yangila() }
    s.ulandiXabar = { [weak self] in
      if h.chiquvchi, !h.tizimsiz { self?.provayder.reportOutgoingCall(with: h.uuid, connectedAt: Date()) }
      #if DEBUG
      if let v = Asosiy.sinovArgument("-sinov-jim").flatMap(Double.init) { DispatchQueue.main.asyncAfter(deadline: .now() + v) { OvozYoli.sinovToxta() } }
      if let v = Asosiy.sinovArgument("-sinov-video").flatMap(Double.init) { DispatchQueue.main.asyncAfter(deadline: .now() + v) { [weak s] in s?.kameraBos() } }
      if let v = Asosiy.sinovArgument("-sinov-almash").flatMap(Double.init) {
        for (n, ish) in ["a", "a", "a", "k", "k", "a", "aa", "k", "k", "a", "a"].enumerated() {
          DispatchQueue.main.asyncAfter(deadline: .now() + v + Double(n) * 0.7) { [weak s] in
            for x in ish { if x == "a" { s?.kameraAlmash() } else { s?.kameraBos() } }
            NSLog("[shajara] almash \(n + 1) \(ish): yoniq \(s?.kameraYoniq == true), old \(s?.kamera?.old == true)")
          }
        }
      }
      #endif
    }
    s.tugadiXabar = { [weak self] sabab, kutish in
      DispatchQueue.main.asyncAfter(deadline: .now() + kutish) { self?.suhbatTugadi(h, sabab) }
    }
    #if targetEnvironment(simulator)
    h.tizimsiz = true
    #endif
    if h.tizimsiz { ovozniOzim(h) } else if ovozFaol { s.ovozTayyor() }
    s.boshla()
    ekranOch()
    NSLog("[shajara] suhbat ilovaning o'zida boshlandi")
  }

  private func ovozniOzim(_ h: Holat) {
    OvozYoli.sozla()
    OvozYoli.ozim(true)
    h.suhbat?.ovozTayyor()
  }

  private func ekranOch(faollashdi: Bool = false) {
    if let e = ekran, faollashdi || UIApplication.shared.applicationState == .active { Asosiy.nusxa?.ekranKorsat(e) }
  }

  private func suhbatTugadi(_ h: Holat, _ sabab: String) {
    guard faol === h else { return }
    faol = nil
    Asosiy.nusxa?.tasmaOl()
    if h.tizimsiz { OvozYoli.ozim(false) } else if !h.tizimTugatdi {
      let s: CXCallEndedReason = sabab == "javobsiz" ? .unanswered : sabab == "boshqa" ? .answeredElsewhere : ["ulanmadi", "uzildi", "xato"].contains(sabab) ? .failed : .remoteEnded
      provayder.reportCall(with: h.uuid, endedAt: Date(), reason: s)
    }
    ekran = nil
  }

  private func tugatIstak() {
    guard let h = faol, let s = h.suhbat else { return }
    if h.tizimsiz { s.tugat(); return }
    boshqaruv.request(CXTransaction(action: CXEndCallAction(call: h.uuid))) { x in if x != nil { DispatchQueue.main.async { s.tugat() } } }
  }

  private func ovozsizIstak(_ x: Bool) {
    guard let h = faol, let s = h.suhbat else { return }
    if h.tizimsiz { s.ovozsizQoy(x); return }
    boshqaruv.request(CXTransaction(action: CXSetMutedCallAction(call: h.uuid, muted: x))) { e in if e != nil { DispatchQueue.main.async { s.ovozsizQoy(x) } } }
  }

  func sahifadan(_ url: URL) -> Bool {
    if otkaz == url.absoluteString { otkaz = nil; return false }
    guard let c = URLComponents(url: url, resolvingAgainstBaseURL: false), let r = c.path.range(of: "^/qongiroq/[0-9]+$", options: .regularExpression),
          r == c.path.startIndex..<c.path.endIndex, let kimga = Int64(c.path.dropFirst(10)) else { return false }
    let q = Dictionary((c.queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { a, _ in a })
    if q["kutish"] != nil { return false }
    let video = q["video"] != nil
    if faol?.suhbat != nil { ekranOch(); return true }
    if soralmoqda { return true }
    let qabul = Int64(q["qabul"] ?? "")
    if let h = faol {
      guard h.id == qabul || (qabul == nil && h.kimdan == kimga) else { return false }
      if h.id == qabul { h.kamera = q["kamera"] != nil }
      boshqaruv.request(CXTransaction(action: CXAnswerCallAction(call: h.uuid))) { x in if x != nil { DispatchQueue.main.async { _ = self.javob(h.uuid) } } }
      return true
    }
    soralmoqda = true
    Server.ol("/qongiroq/nativ/\(kimga)" + (qabul.map { "?qabul=\($0)" } ?? "")) { [weak self] n in
      guard let self = self else { return }
      self.soralmoqda = false
      guard case .javob(let j) = n, let m = SuhbatMalumot(j), m.vm || !video else { self.sahifada(url); return }
      OvozYoli.ruxsatSora { bor in
        if bor, self.faol == nil { self.ichkaridan(kimga, qabul, m, video: video || m.video, kamera: video || q["kamera"] != nil) } else if !bor { Asosiy.nusxa?.mikrofonYoq(m.matn) }
      }
    }
    return true
  }

  private func sahifada(_ url: URL) {
    otkaz = url.absoluteString
    Asosiy.och(url)
  }

  private func ichkaridan(_ kimga: Int64, _ qabul: Int64?, _ m: SuhbatMalumot, video: Bool, kamera: Bool) {
    let h = Holat(qabul ?? 0, chiquvchi: true)
    h.video = video
    h.kamera = kamera
    h.kimdan = kimga
    h.nom = m.nom
    h.javobBerildi = true
    faol = h
    #if !targetEnvironment(simulator)
    let a = CXStartCallAction(call: h.uuid, handle: CXHandle(type: .generic, value: m.nom))
    a.isVideo = video
    boshqaruv.request(CXTransaction(action: a)) { [weak self] x in
      guard let x = x else { return }
      DispatchQueue.main.async {
        NSLog("[shajara] tizim qo'ng'irog'i ochilmadi: \(x)")
        if let self = self, self.faol === h { h.tizimsiz = true; self.ovozniOzim(h) }
      }
    }
    #endif
    suhbatBoshla(h, m, kimga)
  }

  fileprivate func javob(_ uuid: UUID) -> Bool {
    guard let h = faol, h.uuid == uuid else { return false }
    guard !h.javobBerildi else { return true }
    h.javobBerildi = true
    h.xabarchi?.yubor(["tur": "olmoqda", "id": h.id])
    davom(h)
    return true
  }

  #if DEBUG

  func sinov(id: String) {
    sinovda = true

    keldi(["tur": "qongiroq", "id": id]) {
      NSLog("[shajara] sinov: xabar qabul qilindi")
      if Asosiy.sinovBormi("-sinov-javobsiz") { return }
      DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
        guard let self = self, let h = self.faol else { return }
        NSLog("[shajara] sinov: javob berildi \(self.javob(h.uuid))")
      }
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
    if let s = faol?.suhbat { faol?.tizimTugatdi = true; s.tugat() }
    faol?.xabarchi?.yop()
    faol = nil
  }

  func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
    OvozYoli.sozla()
    action.fulfill()
    provider.reportOutgoingCall(with: action.callUUID, startedConnectingAt: Date())
    let u = CXCallUpdate()
    u.localizedCallerName = faol?.nom
    u.hasVideo = faol?.video == true
    u.supportsHolding = false
    u.supportsGrouping = false
    u.supportsUngrouping = false
    u.supportsDTMF = false
    provider.reportCall(with: action.callUUID, updated: u)
  }

  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
    OvozYoli.sozla()
    action.fulfill()
    _ = javob(action.callUUID)
  }

  func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction) {
    faol?.suhbat?.ovozsizQoy(action.isMuted)
    action.fulfill()
  }

  func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
    ovozFaol = true
    NSLog("[shajara] tizim ovozni berdi")
    OvozYoli.yoqildi(audioSession)
    faol?.suhbat?.ovozTayyor()
  }

  func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
    ovozFaol = false
    OvozYoli.ochdi(audioSession)
  }

  func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
    action.fulfill()
    guard let h = faol, h.uuid == action.callUUID, !h.topshirildi else { return }
    #if DEBUG

    if sinovda { NSLog("[shajara] sinov: simulyator oynani o'zi yopdi"); return }
    #endif
    h.tizimTugatdi = true
    if let s = h.suhbat { s.tugat(); return }
    faol = nil
    h.xabarchi?.yop()
    Server.post("/qongiroq/uygondi", ["id": String(h.id), "xizmat": "0", "bild": "0", "rad": "1"]) { _ in }
  }
}
