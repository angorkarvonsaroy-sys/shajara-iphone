import AVFoundation
import UIKit
import WebRTC

struct SuhbatMalumot {
  let nom: String
  let harf: String
  let rasm: String?
  let video: Bool
  let vm: Bool
  let matn: [String: String]
  let ice: [RTCIceServer]

  init?(_ j: [String: Any]) {
    guard let nom = j["nom"] as? String, let matn = j["matn"] as? [String: String] else { return nil }
    self.nom = nom
    self.matn = matn
    harf = j["harf"] as? String ?? ""
    rasm = j["rasm"] as? String
    video = (j["video"] as? Bool) == true
    vm = (j["vm"] as? Bool) == true
    ice = (j["iceServers"] as? [[String: Any]] ?? []).compactMap { x in
      guard let u = x["urls"] as? [String] else { return nil }
      return RTCIceServer(urlStrings: u, username: x["username"] as? String, credential: x["credential"] as? String)
    }
  }
}

enum OvozYoli {
  private static var tayyor = false

  static var ushla = false { didSet { if ushla != oldValue, berilgan { RTCAudioSession.sharedInstance().isAudioEnabled = !ushla } } }

  static func qolda() {
    guard !tayyor else { return }
    tayyor = true
    let s = RTCAudioSession.sharedInstance()
    s.useManualAudio = true
    s.isAudioEnabled = false
  }

  static func sozla() {
    qolda()
    let s = RTCAudioSession.sharedInstance()
    let c = RTCAudioSessionConfiguration.webRTC()
    c.category = AVAudioSession.Category.playAndRecord.rawValue
    c.mode = AVAudioSession.Mode.voiceChat.rawValue
    c.categoryOptions = [.allowBluetooth]
    RTCAudioSessionConfiguration.setWebRTC(c)
    s.lockForConfiguration()
    do { try s.setConfiguration(c) } catch { NSLog("[shajara] ovoz rejimi: \(error)") }
    try? AVAudioSession.sharedInstance().setPreferredInput(nil)
    s.unlockForConfiguration()
  }

  static func yoqildi(_ a: AVAudioSession) {
    let s = RTCAudioSession.sharedInstance()
    s.audioSessionDidActivate(a)
    s.isAudioEnabled = !ushla
    berilgan = true
  }

  static func ochdi(_ a: AVAudioSession) {
    let s = RTCAudioSession.sharedInstance()
    berilgan = false
    s.audioSessionDidDeactivate(a)
    s.isAudioEnabled = false
  }

  static func ozim(_ yoq: Bool) {
    let s = RTCAudioSession.sharedInstance()
    berilgan = yoq
    if !yoq { s.isAudioEnabled = false }
    s.lockForConfiguration()
    do { try s.setActive(yoq) } catch { NSLog("[shajara] ovoz yoqilmadi: \(error)") }
    s.unlockForConfiguration()
    if yoq { s.isAudioEnabled = !ushla }
  }

  static func karnay(_ yoq: Bool) {
    let s = RTCAudioSession.sharedInstance()
    s.lockForConfiguration()
    do { try s.overrideOutputAudioPort(yoq ? .speaker : .none) } catch { NSLog("[shajara] karnay: \(error)") }
    s.unlockForConfiguration()
  }

  private(set) static var berilgan = false

  static var simsiz: AVAudioSessionPortDescription? {
    AVAudioSession.sharedInstance().availableInputs?.first { $0.portType == .bluetoothHFP || $0.portType == .bluetoothLE || $0.portType == .carAudio }
  }

  static var simsizda: Bool {
    guard let c = chiqish else { return false }
    return c == .bluetoothHFP || c == .bluetoothLE || c == .bluetoothA2DP || c == .carAudio
  }

  static var mikTashqida: Bool {
    guard let p = AVAudioSession.sharedInstance().currentRoute.inputs.first?.portType else { return false }
    return p != .builtInMic
  }

  static func telefonga(baland: Bool) {
    kirish(AVAudioSession.sharedInstance().availableInputs?.first { $0.portType == .builtInMic }, baland)
  }

  static func simsizga() { kirish(simsiz, false) }

  private static func kirish(_ p: AVAudioSessionPortDescription?, _ baland: Bool) {
    let s = RTCAudioSession.sharedInstance()
    s.lockForConfiguration()
    do {
      if let p = p { try s.setPreferredInput(p) }
      try s.overrideOutputAudioPort(baland ? .speaker : .none)
    } catch { NSLog("[shajara] ovoz yo'li: \(error)") }
    s.unlockForConfiguration()
  }

  static func yangidan() {
    guard berilgan else { return }
    let s = RTCAudioSession.sharedInstance()
    s.isAudioEnabled = false
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { if berilgan { s.isAudioEnabled = !ushla } }
  }

  #if DEBUG

  static func sinovToxta() { RTCAudioSession.sharedInstance().isAudioEnabled = false }
  #endif

  private static var chiqish: AVAudioSession.Port? { AVAudioSession.sharedInstance().currentRoute.outputs.first?.portType }
  static var karnayda: Bool { chiqish == .builtInSpeaker }
  static var quloqda: Bool { chiqish == .builtInReceiver }
  static var balandlik: Float { AVAudioSession.sharedInstance().outputVolume }

  static var ruxsat: Bool { AVAudioSession.sharedInstance().recordPermission == .granted }
  static func ruxsatSora(_ keyin: @escaping (Bool) -> Void) {
    AVAudioSession.sharedInstance().requestRecordPermission { bor in DispatchQueue.main.async { keyin(bor) } }
  }
}

final class KetganOvoz: NSObject, RTCAudioCustomProcessingDelegate {
  static let bitta = KetganOvoz()
  let kuch = OvozKuch()

  func audioProcessingInitialize(sampleRate: Int, channels: Int) {}
  func audioProcessingProcess(audioBuffer: RTCAudioBuffer) {
    guard audioBuffer.channels > 0 else { return }
    kuch.ishla(audioBuffer.rawBuffer(forChannel: 0), audioBuffer.frames)
  }
  func audioProcessingRelease() {}
}

final class Ohang {
  enum Tur { case ulash, gudok, tugash }
  private var pleyer: AVAudioPlayer?

  func chal(_ t: Tur) {
    toxta()
    let d: Data
    switch t {
    case .ulash: d = Ohang.wav(1.8, [(0, 0.11, 480, 0.16), (0.2, 0.11, 480, 0.16)])
    case .gudok: d = Ohang.wav(4, [(0, 1, 425, 0.3)])
    case .tugash: d = Ohang.wav(0.75, [(0, 0.15, 425, 0.4), (0.25, 0.15, 425, 0.4), (0.5, 0.15, 425, 0.4)])
    }
    pleyer = try? AVAudioPlayer(data: d)
    pleyer?.numberOfLoops = t == .tugash ? 0 : -1
    pleyer?.play()
  }

  func toxta() {
    pleyer?.stop()
    pleyer = nil
  }

  private static func wav(_ davr: Double, _ qismlar: [(bosh: Double, uzun: Double, chastota: Double, kuch: Double)]) -> Data {
    let hz = 16000
    var n = [Int16](repeating: 0, count: Int(davr * Double(hz)))
    for q in qismlar {
      let a = Int(q.bosh * Double(hz))
      for i in 0..<Int(q.uzun * Double(hz)) where a + i < n.count {
        let t = Double(i) / Double(hz)
        let chet = min(1, min(t, q.uzun - t) / 0.02)
        n[a + i] = Int16(sin(2 * Double.pi * q.chastota * t) * q.kuch * chet * 32767)
      }
    }
    var d = Data()
    let son = { (x: Int, bayt: Int) in for i in 0..<bayt { d.append(UInt8((x >> (8 * i)) & 0xff)) } }
    d.append(contentsOf: Array("RIFF".utf8)); son(36 + n.count * 2, 4)
    d.append(contentsOf: Array("WAVEfmt ".utf8)); son(16, 4); son(1, 2); son(1, 2); son(hz, 4); son(hz * 2, 4); son(2, 2); son(16, 2)
    d.append(contentsOf: Array("data".utf8)); son(n.count * 2, 4)
    for x in n { son(Int(UInt16(bitPattern: x)), 2) }
    return d
  }
}

final class Suhbat: NSObject {
  enum Bosqich { case chaqirilmoqda, jiringlamoqda, ulanmoqda, gaplashilmoqda, tugadi }

  let kimga: Int64
  let malumot: SuhbatMalumot
  private(set) var chiquvchi: Bool
  private(set) var id: Int64?
  private(set) var bosqich: Bosqich
  private(set) var holatMatni = ""
  private(set) var izoh: String?
  private(set) var boshlandi: Date?
  private(set) var sabab: String?

  private(set) var ozim = false
  private(set) var xatMumkin = true

  var ozYopiladi: Bool {
    guard bosqich == .tugadi else { return false }
    return ozim || sabab == "boshqa" || (boshlandi != nil && !["javobsiz", "rad", "band", "uzildi", "tugagan", "ulanmadi", "xato"].contains(sabab ?? ""))
  }
  private(set) var ovozsiz = false

  private(set) var video = false
  private(set) var kameraIstak = false
  private(set) var kameraYoniq = false
  private(set) var kameraBand = false
  private(set) var uzoqKamera = false
  private(set) var videogaSoraldi = false
  private(set) var kamera: Kamera?
  private(set) var uzoqVideo: RTCVideoTrack?
  var videoMumkin: Bool { malumot.vm }

  var ozgardi: (() -> Void)?
  var videoBoldi: (() -> Void)?
  var ulandiXabar: (() -> Void)?
  var tugadiXabar: ((String, Double) -> Void)?

  private let xabarchi: Xabarchi
  private let ohang = Ohang()
  private var kerakliOhang: Ohang.Tur?
  private var ovozBor = false
  private var pc: RTCPeerConnection?
  private var mikrofon: RTCAudioTrack?
  private var videoTasdiq = false
  private var videogaOtdi = false
  private var videoOvozi = false
  private var videoJonatgich: RTCRtpSender?
  private var fonda = false
  private var kutilganIce: [RTCIceCandidate] = []
  private var bekorKerak = false
  private var qabulVaqt: Date?
  private var tiklanmoqda = false
  private var tiklashSoni = 0
  private var oxirgiTiklash = Date.distantPast
  private var ulanishSoati: Timer?
  private var tiklashSoati: Timer?
  private var tiklashKech: Timer?
  private var xabarchiSoati: Timer?
  private var olchovSoati: Timer?
  private var nomzod = ["host": 0, "srflx": 0, "relay": 0]
  private var uzoqNomzod = ["host": 0, "srflx": 0, "relay": 0]
  private var iceXato: [Int] = []
  private var kutish = false
  private var oldin = false
  private var oldinTaklif = false
  private var tarmoq = Tarmoq()

  private static let v = 5
  private static let ulanishKutish: TimeInterval = 20
  private static let tiklashKutish: TimeInterval = 60
  private static let zavod: RTCPeerConnectionFactory = {
    RTCInitializeSSL()
    let o = RTCDefaultAudioProcessingModule(config: nil, capturePostProcessingDelegate: nil, renderPreProcessingDelegate: nil)
    o.capturePostProcessingDelegate = KetganOvoz.bitta
    return RTCPeerConnectionFactory(audioDeviceModuleType: .platformDefault, bypassVoiceProcessing: false, encoderFactory: RTCDefaultVideoEncoderFactory(),
                                    decoderFactory: RTCDefaultVideoDecoderFactory(), audioProcessingModule: o)
  }()

  init(kimga: Int64, id: Int64?, malumot: SuhbatMalumot, xabarchi: Xabarchi?, video: Bool, kamera: Bool, kutish: Bool = false) {
    self.kimga = kimga
    self.id = id
    self.malumot = malumot
    chiquvchi = id == nil
    bosqich = id == nil ? .chaqirilmoqda : .ulanmoqda
    self.xabarchi = xabarchi ?? Xabarchi(xizmat: false) { _ in }
    self.video = video && malumot.vm
    kameraIstak = self.video && kamera
    super.init()
    self.kutish = kutish
    holatMatni = m(id == nil ? "chaqirilmoqda" : "ulanmoqda")
    if !kutish { tinglashBoshla() }
  }

  private func tinglashBoshla() {
    fonda = UIApplication.shared.applicationState == .background
    xabarchi.keldi = { [weak self] x in self?.xabar(x) }
    xabarchi.uzildi = { [weak self] in self?.xabarchiUzildi() }
    xabarchi.qaytaUlandi = { [weak self] in
      guard let s = self, s.bosqich != .tugadi else { return }
      if let i = s.id, s.qabulVaqt != nil { s.xabarchi.yubor(["tur": "qayta", "id": i, "v": Suhbat.v, "vm": s.malumot.vm]) }

      if s.chiquvchi, s.qabulVaqt == nil { s.xabarchi.yubor(s.chaqirXabari(["qayta": true])) }
    }
    NotificationCenter.default.addObserver(self, selector: #selector(fongaKetdi), name: UIApplication.didEnterBackgroundNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(ekranga), name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  func m(_ kalit: String) -> String { malumot.matn[kalit] ?? "" }

  static func isit(_ keyin: @escaping () -> Void) {
    OvozYoli.qolda()
    DispatchQueue.global(qos: .userInitiated).async {
      _ = zavod
      DispatchQueue.main.async(execute: keyin)
    }
  }

  func tayyorla() {
    pcYarat()
    guard let i = id else { return }
    oldin = true
    mikrofonQoy()
    xabarchi.uzildi = { [weak self] in self?.oldinBekor() }
    xabarchi.yubor(["tur": "oldindan", "id": i])
    NSLog("[shajara] suhbat: jiringlayotganda tayyorlandi")
  }

  func oldinXabar(_ x: [String: Any]) {
    guard kutish, oldin, bosqich != .tugadi else { return }
    if x["tur"] as? String == "sdp", let s = x["sdp"] as? [String: Any], let t = s["type"] as? String, let matn = s["sdp"] as? String {
      oldinTaklif = true
      sdpKeldi(t, matn)
    } else { iceKeldi(x["ice"] as? [String: Any] ?? [:]) }
  }

  func kameraIstakQoy(_ x: Bool) { kameraIstak = video && x }

  func tashla() {
    guard kutish, bosqich != .tugadi else { return }
    bosqich = .tugadi
    pc?.close()
    pc = nil
    mikrofon = nil
    NSLog("[shajara] suhbat: javob berilmadi, tayyorlangan ulanish yopildi")
  }

  private func oldinBekor() {
    guard oldin else { return }
    oldin = false
    guard oldinTaklif else { return }
    oldinTaklif = false
    kutilganIce = []
    nomzod = ["host": 0, "srflx": 0, "relay": 0]
    uzoqNomzod = nomzod
    pc?.close()
    pc = nil
    pcYarat()
    NSLog("[shajara] suhbat: oldindan ulanish tashlandi, yangidan")
  }

  private func oldinDavom() {
    let h = pc?.connectionState
    NSLog("[shajara] suhbat: javob berildi, oldindan ulanish \(h?.rawValue ?? -1)")
    if h == .connected { ulandi() } else if h == .failed { tiklashBoshla(darhol: true) }
    guard chiquvchi else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
      if let s = self, !s.ulanganmi, !s.tiklanmoqda { s.aloqaTikla() }
    }
  }

  func boshla() {
    if kutish { kutish = false; tinglashBoshla() }
    pcYarat()
    if id != nil { qabulQil() } else {
      ohangQoy(.ulash)
      xabarchi.yubor(chaqirXabari([:]))
    }
    kameraTekshir()
  }

  private func chaqirXabari(_ qosh: [String: Any]) -> [String: Any] {
    let x: [String: Any] = ["tur": "chaqir", "kimga": kimga, "v": Suhbat.v, "video": video, "vm": malumot.vm, "birga": true, "old": true]
    return x.merging(qosh) { _, y in y }
  }

  private func qabulQil() {
    yubor("olmoqda")
    yubor("qabul", ["v": Suhbat.v, "video": video, "vm": malumot.vm, "old": oldin])
  }

  func tugat() {
    guard bosqich != .tugadi else { return }
    ozim = true
    olchovYubor(oxir: true)
    if id != nil { yubor("tugat", ["yol": "tugma"]) } else { bekorKerak = true }
    yakunla("tugatildi", masofadan: false)
  }

  func ovozsizQoy(_ x: Bool) {
    ovozsiz = x
    mikrofonQoy()
    ozgardi?()
  }

  private func mikrofonQoy() { mikrofon?.isEnabled = !ovozsiz && qabulVaqt != nil }

  func ovozTayyor() {
    ovozBor = true
    if let t = kerakliOhang { ohang.chal(t) }
    videoOvoziga()
  }

  func kameraBos() {
    guard bosqich != .tugadi, !kameraBand else { return }
    if !video { videogaSora(); return }
    if kameraIstak { kameraOchir() } else {
      kameraIstak = true
      kameraTekshir()
    }
    ozgardi?()
  }

  func kameraAlmash() {
    guard kameraYoniq, !kameraBand, let k = kamera else { return }
    kameraBand = true
    k.almash { [weak self] ok in
      guard let s = self else { return }
      s.kameraBand = false
      if s.bosqich == .tugadi || !s.kameraIstak { k.ochir() } else if !ok { s.kameraOchir(); s.izohQoy(s.m("kameraXato")) }
      s.ozgardi?()
    }
  }

  var zoom: CGFloat { kamera?.zoom ?? 1 }
  var zoomEng: CGFloat { kameraYoniq ? kamera?.zoomEng ?? 1 : 1 }
  func zoomQoy(_ n: CGFloat) {
    guard kameraYoniq, !kameraBand, bosqich != .tugadi else { return }
    kamera?.zoomQoy(n)
  }

  private func kameraTekshir() {
    guard video, kameraIstak, !kameraYoniq, !kameraBand, !fonda, bosqich != .tugadi else { return }
    kameraBand = true
    Kamera.ruxsatSora { [weak self] bor in
      guard let s = self else { return }
      guard bor, s.bosqich != .tugadi, s.kameraIstak else { s.kameraYonmadi(bor); return }
      let k = s.kamera ?? Kamera(Suhbat.zavod)
      s.kamera = k
      k.yoq { [weak self] ok in
        guard let s = self, s.bosqich != .tugadi, s.kameraIstak, ok else { k.ochir(); self?.kameraYonmadi(ok); return }
        s.kameraBand = false
        s.kameraYoniq = true
        if s.izoh == s.m("kameraXato") || s.izoh == s.m("uzoqVideo") { s.izohQoy(nil) }
        s.jonatgichgaQoy()
        s.kameraAyt()
        s.videoOvoziga()
        s.ozgardi?()
      }
    }
  }

  private func kameraYonmadi(_ ok: Bool) {
    kameraBand = false
    guard bosqich != .tugadi else { return }
    if !ok {
      kameraIstak = false
      izohQoy(m("kameraXato"))
    }
    ozgardi?()
  }

  private func kameraOchir() {
    kameraIstak = false
    kameraYoniq = false
    kamera?.ochir()
    jonatgichgaQoy()
    kameraAyt()
  }

  private func kameraAyt() {
    guard video, qabulVaqt != nil, bosqich != .tugadi else { return }
    yubor("kamera", ["yoniq": kameraYoniq && !fonda])
  }

  @objc private func fongaKetdi() {
    fonda = true
    kameraAyt()
  }

  @objc private func ekranga() {
    fonda = false
    kameraTekshir()
    kameraAyt()
  }

  private func videogaSora() {
    guard malumot.vm, !videogaSoraldi, bosqich == .gaplashilmoqda else { return }
    videogaSoraldi = true
    yubor("videoga")
    ozgardi?()
    DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
      if let s = self, s.videogaSoraldi { s.videogaSoraldi = false; s.qisqaIzoh("videoHozirmas") }
    }
  }

  private func videogaOt() {
    let meniki = videogaSoraldi
    videogaSoraldi = false
    if !video {
      video = true
      videoTasdiq = true
      videogaOtdi = true
      if chiquvchi { taklif(qayta: false) }
      videoBoldi?()
    }
    if meniki { kameraIstak = true; kameraTekshir() }
    kameraAyt()
    ozgardi?()
  }

  private func videoBekor(_ kalit: String) {
    video = false
    kameraIstak = false
    kameraYoniq = false
    kamera?.ochir()
    if videoOvozi { videoOvozi = false; OvozYoli.karnay(false) }
    izohQoy(m(kalit))
  }

  private func videoOvoziga() {
    guard video, !videogaOtdi || kameraYoniq, !videoOvozi, ovozBor, OvozYoli.quloqda else { return }
    videoOvozi = true
    OvozYoli.karnay(true)
    ozgardi?()
  }

  private func jonatgichgaQoy() {
    guard let j = videoJonatgich else { return }
    j.track = kameraYoniq ? kamera?.yol : nil
    let p = j.parameters
    let h = tarmoq.video
    for e in p.encodings {
      e.maxBitrateBps = NSNumber(value: h.bit)
      e.maxFramerate = NSNumber(value: h.kadr)
      e.scaleResolutionDownBy = NSNumber(value: h.kichraytir)
    }
    j.parameters = p
  }

  private func videoTaklifga(_ p: RTCPeerConnection) {
    guard video, videoTasdiq, videoJonatgich == nil else { return }
    let i = RTCRtpTransceiverInit()
    i.direction = .sendRecv
    i.streamIds = ["suhbat"]
    videoJonatgich = p.addTransceiver(of: .video, init: i)?.sender
    jonatgichgaQoy()
  }

  private func videoJavobga(_ p: RTCPeerConnection) {
    guard video, videoJonatgich == nil, let t = p.transceivers.first(where: { $0.mediaType == .video }) else { return }
    t.setDirection(.sendRecv, error: nil)
    videoJonatgich = t.sender
    jonatgichgaQoy()
  }

  private func uzoqVideoOl(_ p: RTCPeerConnection) {
    guard uzoqVideo == nil, let y = p.transceivers.first(where: { $0.mediaType == .video })?.receiver.track as? RTCVideoTrack else { return }
    uzoqVideo = y
    ozgardi?()
  }

  private func qisqaIzoh(_ kalit: String) {
    izohQoy(m(kalit))
    DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
      if let s = self, s.izoh == s.m(kalit) { s.izohQoy(nil) }
    }
  }

  private func ohangQoy(_ t: Ohang.Tur?) {
    kerakliOhang = t
    if let x = t { if ovozBor { ohang.chal(x) } } else { ohang.toxta() }
  }

  private func yubor(_ tur: String, _ qosh: [String: Any] = [:]) {
    guard let i = id else { return }
    var x = qosh
    if oldin, tur == "sdp" || tur == "ice" { x["old"] = true }
    x["tur"] = tur
    x["id"] = i
    xabarchi.yubor(x)
  }

  func xabar(_ x: [String: Any]) {
    guard let tur = x["tur"] as? String else { return }
    let xid = (x["id"] as? NSNumber)?.int64Value
    if tur == "chaqirildi" {
      if bekorKerak {
        bekorKerak = false
        id = xid
        yubor("tugat")
        yopKeyin()
        return
      }
      guard chiquvchi, qabulVaqt == nil, bosqich != .tugadi else { return }
      id = xid
      xabarchiSoati?.invalidate()
      xabarchiSoati = nil
      if (x["onlayn"] as? Bool) == true { jiringlayapti() } else if (x["telefon"] as? Bool) == true { izohQoy(m("telefon")) }
      return
    }
    guard bosqich != .tugadi else { return }
    if tur == "kelgan", chiquvchi, id == nil, let i = xid {
      chiquvchi = false
      id = i
      ohangQoy(nil)
      if (x["video"] as? Bool) != true, video { video = false; kameraIstak = false; kameraYoniq = false; kamera?.ochir() }
      if (x["video"] as? Bool) == true, malumot.vm { video = true }
      bosqichQoy(.ulanmoqda, "ulanmoqda")
      qabulQil()
      return
    }
    if tur == "xato" {
      guard qabulVaqt == nil else { return }
      let s = x["sabab"] as? String ?? ""
      xatMumkin = s != "ruxsat" && s != "topilmadi"
      if s != "band" { izohQoy(m(["ruxsat": "ruxsat", "topilmadi": "topilmadi", "videoRuxsat": "videoRuxsat"][s] ?? "xato")) }
      yakunla(s == "band" ? "band" : "xato", masofadan: true)
      return
    }
    if id == nil, chiquvchi, tur == "tugadi" { id = xid }
    guard let i = id, xid == i else { return }
    switch tur {
    case "oldindan":
      guard chiquvchi, qabulVaqt == nil, !oldin, pc != nil else { return }
      oldin = true
      oldinTaklif = true
      mikrofonQoy()
      OvozYoli.ushla = true
      #if DEBUG
      if Asosiy.sinovBormi("-sinov-ochiq-ovoz") { OvozYoli.ushla = false }
      #endif
      taklif(qayta: false)
    case "jiringlayapti":
      if chiquvchi, qabulVaqt == nil { jiringlayapti() }
    case "xabarberildi":
      guard chiquvchi, qabulVaqt == nil else { return }
      let asos = m(["ilovaEski": "yetmadiEski", "ilovaYoq": "yetmadiYoq"][x["sabab"] as? String ?? ""] ?? "yetmadiTelefon")
      izohQoy([asos, (x["push"] as? Bool) == true ? m("yetmadiPush") : "", (x["telegram"] as? Bool) == true ? m("yetmadiTg") : ""]
        .filter { !$0.isEmpty }.joined(separator: " "))
    case "qabul":
      guard qabulVaqt == nil else { return }
      ohangQoy(nil)
      qabulVaqt = Date()
      bosqichQoy(.ulanmoqda, "ulanmoqda")
      izohQoy(nil)
      videoTasdiq = (x["video"] as? Bool) == true
      if video, !videoTasdiq { videoBekor("videoEski") }
      ulanishSoati = Timer.scheduledTimer(withTimeInterval: Suhbat.ulanishKutish, repeats: false) { [weak self] _ in
        guard let self = self, self.bosqich == .ulanmoqda else { return }
        self.tashxis("vaqt")
        self.yubor("tugat", ["yol": "vaqt"])
        self.yakunla("ulanmadi", masofadan: true)
      }
      let davom = oldin && (x["oldindan"] as? Bool) == true
      if !davom { oldinBekor() }
      mikrofonQoy()
      OvozYoli.ushla = false
      if davom { oldinDavom() }
      if chiquvchi, !davom || video { taklif(qayta: false) }
      kameraAyt()
    case "internet":
      tarmoq.keldi(x)
      jonatgichgaQoy()
      if video {
        if tarmoq.videosiz { izohQoy(m("videoSust")) } else if izoh == m("videoSust") { izohQoy(nil) }
      }
      if tarmoq.taklifKerak { tarmoqTaklif() }
    case "sdp":
      if let s = x["sdp"] as? [String: Any], let t = s["type"] as? String, let matn = s["sdp"] as? String { sdpKeldi(t, matn) }
    case "ice":
      iceKeldi(x["ice"] as? [String: Any] ?? [:])
    case "tikla":
      if chiquvchi, !ulanganmi { aloqaTikla() }
    case "qayta":
      xabarchiSoati?.invalidate()
      xabarchiSoati = nil
      kameraAyt()
      if !ulanganmi { tiklashBoshla(darhol: true) }
    case "qaytdi":
      kameraAyt()
      if chiquvchi, let p = pc, p.signalingState != .stable { taklif(qayta: true) } else if !ulanganmi { tiklashBoshla(darhol: true) }
    case "mikjim":
      uzoqSignal = (x["jim"] as? Bool) == true
      if uzoqSignal { jimIzohi() } else if izoh == m("uzoqJim"), !nazorat.uzoqXabar { izohQoy(nil) }
    case "kamera":
      uzoqKamera = (x["yoniq"] as? Bool) == true
      if uzoqKamera, video, !kameraIstak { qisqaIzoh("uzoqVideo") } else { ozgardi?() }
    case "videoga":
      if (x["video"] as? Bool) == true { videogaOt(); return }
      videogaSoraldi = false
      qisqaIzoh(["ruxsat": "videoRuxsat", "eski": "videoEski"][x["sabab"] as? String ?? ""] ?? "videoHozirmas")
    case "tirikmi":
      if ulanganmi { yubor("tirik") }
    case "tugadi":
      let s = x["sabab"] as? String ?? "tugadi"
      if ["uzildi", "tugagan"].contains(s), ulanganmi { serversiz(); return }
      yakunla(s, masofadan: true)
      if (x["narigi"] as? Bool) == true { izohQoy(m("narigi")) }
    default:
      break
    }
  }

  private func jiringlayapti() {
    guard bosqich != .jiringlamoqda else { return }
    ohangQoy(.gudok)
    izohQoy(nil)
    bosqichQoy(.jiringlamoqda, "jiringlamoqda")
  }

  private func xabarchiUzildi() {
    guard bosqich != .tugadi else { return }
    if qabulVaqt == nil, !chiquvchi { return }
    if xabarchiSoati == nil {
      xabarchiSoati = Timer.scheduledTimer(withTimeInterval: qabulVaqt == nil ? 10 : Suhbat.tiklashKutish + 5, repeats: false) { [weak self] _ in self?.serversiz() }
    }
  }

  private func serversiz() {
    xabarchiSoati?.invalidate()
    xabarchiSoati = nil
    guard bosqich != .tugadi else { return }
    guard ulanganmi else { yakunla("uzildi", masofadan: true); return }
    xabarchiSoati = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in self?.serversiz() }
  }

  private func pcYarat() {
    guard pc == nil else { return }
    KetganOvoz.bitta.kuch.yangidan = true
    let c = RTCConfiguration()
    c.iceServers = malumot.ice
    c.sdpSemantics = .unifiedPlan
    c.bundlePolicy = .maxBundle
    c.continualGatheringPolicy = .gatherContinually
    c.iceCandidatePoolSize = 1
    let bosh = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
    guard let p = Suhbat.zavod.peerConnection(with: c, constraints: bosh, delegate: self) else { return }
    let t = Suhbat.zavod.audioTrack(with: Suhbat.zavod.audioSource(with: bosh), trackId: "ovoz")
    t.isEnabled = !ovozsiz && qabulVaqt != nil
    p.add(t, streamIds: ["suhbat"])
    mikrofon = t
    pc = p
  }

  private var ulanganmi: Bool { pc?.connectionState == .connected }

  private func taklif(qayta: Bool, majbur: Bool = false) {
    guard chiquvchi || majbur, let p = pc, id != nil else { return }
    if p.signalingState != .stable {
      if let l = p.localDescription { sdpYubor(l) }
      return
    }
    videoTaklifga(p)
    if qayta { p.restartIce() }
    p.offer(for: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)) { [weak self] s, _ in
      if let s = s { self?.mahalliy(p, s) }
    }
  }

  private func tarmoqTaklif() {
    guard let p = pc, p.signalingState == .stable else { return }
    tarmoq.taklifKerak = false
    taklif(qayta: false, majbur: true)
  }

  private func mahalliy(_ p: RTCPeerConnection, _ s: RTCSessionDescription) {
    p.setLocalDescription(s) { [weak self] xato in
      DispatchQueue.main.async {
        guard let self = self, self.pc === p else { return }
        if let x = xato { NSLog("[shajara] suhbat: sdp \(x)"); return }
        self.sdpYubor(p.localDescription ?? s)
        if s.type == .answer, self.tarmoq.taklifKerak { self.tarmoqTaklif() }
      }
    }
  }

  private func sdpYubor(_ s: RTCSessionDescription) {
    yubor("sdp", ["sdp": ["type": RTCSessionDescription.string(for: s.type), "sdp": s.sdp]])
  }

  private func sdpKeldi(_ tur: String, _ matn: String) {
    guard let p = pc else { return }
    for q in matn.components(separatedBy: "\n") where q.hasPrefix("a=candidate") { nomzodSana(&uzoqNomzod, q) }
    let s = RTCSessionDescription(type: RTCSessionDescription.type(for: tur), sdp: matn)
    p.setRemoteDescription(s) { [weak self] xato in
      DispatchQueue.main.async {
        guard let self = self, self.pc === p else { return }
        if let x = xato { NSLog("[shajara] suhbat: narigi sdp \(x)"); return }
        let k = self.kutilganIce
        self.kutilganIce = []
        for c in k { p.add(c) { _ in } }
        if tur == "offer" { self.videoJavobga(p) }
        self.uzoqVideoOl(p)
        guard tur == "offer" else {
          self.jonatgichgaQoy()
          if self.video, self.videoTasdiq, self.videoJonatgich == nil { self.taklif(qayta: false) }
          else if self.tarmoq.taklifKerak { self.tarmoqTaklif() }
          return
        }
        p.answer(for: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)) { [weak self] j, _ in
          if let j = j { self?.mahalliy(p, j) }
        }
      }
    }
  }

  private func iceKeldi(_ x: [String: Any]) {
    guard let c = x["candidate"] as? String, !c.isEmpty else { return }
    nomzodSana(&uzoqNomzod, c)
    let n = RTCIceCandidate(sdp: c, sdpMLineIndex: (x["sdpMLineIndex"] as? NSNumber)?.int32Value ?? 0, sdpMid: x["sdpMid"] as? String)
    if let p = pc, p.remoteDescription != nil { p.add(n) { _ in } } else { kutilganIce.append(n) }
  }

  private func nomzodSana(_ q: inout [String: Int], _ satr: String) {
    for t in ["host", "srflx", "relay"] where satr.contains(" typ \(t)") { q[t, default: 0] += 1 }
  }

  fileprivate func holatOzgardi(_ h: RTCPeerConnectionState) {
    guard bosqich != .tugadi else { return }
    NSLog("[shajara] suhbat: ulanish \(h.rawValue)")
    guard qabulVaqt != nil else { return }
    if h == .connected { ulandi() } else if h == .failed { tiklashBoshla(darhol: true) } else if h == .disconnected { tiklashBoshla(darhol: false) }
  }

  private func ulandi() {
    for s in [ulanishSoati, tiklashSoati, tiklashKech] { s?.invalidate() }
    if tiklanmoqda {
      tiklanmoqda = false
      tiklashSoni = 0
      izohQoy(nil)
      if boshlandi != nil { tashxis("tiklandi") }
    }
    guard boshlandi == nil else { return }
    boshlandi = Date()
    bosqichQoy(.gaplashilmoqda, "gaplashilmoqda")
    ulandiXabar?()
    jonatgichgaQoy()
    kameraAyt()
    videoOvoziga()
    pc?.statistics { [weak self] r in
      let yol = Suhbat.yol(r)
      DispatchQueue.main.async { self?.yubor("ulandi", yol.map { ["yol": $0] } ?? [:]) }
    }
    olchovBoshla()
  }

  private static func yol(_ r: RTCStatisticsReport) -> String? {
    let s = r.statistics
    guard let juftId = s.values.first(where: { $0.type == "transport" })?.values["selectedCandidatePairId"] as? String, let j = s[juftId] else { return nil }
    let tur = { (k: String) -> String? in (j.values[k] as? String).flatMap { s[$0]?.values["candidateType"] as? String } }
    return tur("remoteCandidateId") == "relay" ? "relay" : tur("localCandidateId")
  }

  private func aloqaTikla() {
    guard pc != nil, bosqich != .tugadi else { return }
    guard chiquvchi else { yubor("tikla"); return }
    guard tiklashSoni < 6, Date().timeIntervalSince(oxirgiTiklash) >= 2.5 else { return }
    tiklashSoni += 1
    oxirgiTiklash = Date()
    taklif(qayta: true)
  }

  private func tiklashBoshla(darhol: Bool) {
    guard qabulVaqt != nil, bosqich != .tugadi else { return }
    if !tiklanmoqda {
      tiklanmoqda = true
      if boshlandi != nil { izohQoy(m("tiklanmoqda")) }
      tashxis("tiklanmoqda")
      tiklashSoati = Timer.scheduledTimer(withTimeInterval: boshlandi != nil ? Suhbat.tiklashKutish : 8, repeats: false) { [weak self] _ in
        guard let self = self, !self.ulanganmi, self.bosqich != .tugadi else { return }
        let s = self.boshlandi != nil ? "uzildi" : "ulanmadi"
        self.tashxis(s)
        self.yubor("tugat", ["yol": "vaqt"])
        self.yakunla(s, masofadan: true)
      }
    }
    tiklashKech?.invalidate()
    if darhol { aloqaTikla(); return }
    tiklashKech = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
      if let s = self, !s.ulanganmi { s.aloqaTikla() }
    }
  }

  private func tashxis(_ bosqich: String, _ ovoz: [String: Any]? = nil) {
    var x: [String: Any] = ["bosqich": bosqich, "holat": Suhbat.iceHolat(pc?.iceConnectionState), "nomzod": nomzod, "uzoq": uzoqNomzod, "xato": iceXato,
                            "ms": Int(Date().timeIntervalSince(qabulVaqt ?? Date()) * 1000)]
    if let o = ovoz { x["ovoz"] = o }
    yubor("tashxis", x)
  }

  private static func iceHolat(_ h: RTCIceConnectionState?) -> String {
    switch h {
    case .checking: return "checking"
    case .connected: return "connected"
    case .completed: return "completed"
    case .failed: return "failed"
    case .disconnected: return "disconnected"
    case .closed: return "closed"
    default: return "new"
    }
  }

  private struct Olchov { var soniya = 0; var mik = -1.0; var ketdi = -1; var keldi = -1; var kel = -1.0; var vKeldi = 0; var vKetdi = 0; var mikVaqt = -1.0; var kelVaqt = -1.0 }
  private var olchov: Olchov?
  private var nazorat = OvozNazorat()
  private var uzoqSignal = false
  private var mikJimS = 0
  private var kelJimS = 0

  private func olchovBoshla() {
    let reja: Set<Int> = [6, 12, 20, 30, 45, 60]
    olchovSoati = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      guard let self = self, let p = self.pc, let b = self.boshlandi else { return }
      let s = Int(Date().timeIntervalSince(b).rounded())
      p.statistics { [weak self] r in
        var o = Olchov()
        o.soniya = s
        for x in r.statistics.values where (x.values["kind"] as? String) == "video" {
          if x.type == "inbound-rtp" { o.vKeldi = (x.values["framesDecoded"] as? NSNumber)?.intValue ?? 0 }
          if x.type == "outbound-rtp" { o.vKetdi = (x.values["framesEncoded"] as? NSNumber)?.intValue ?? 0 }
        }
        for x in r.statistics.values where (x.values["kind"] as? String) == "audio" {
          let e = (x.values["totalAudioEnergy"] as? NSNumber)?.doubleValue
          let t = (x.values["totalSamplesDuration"] as? NSNumber)?.doubleValue ?? -1
          if x.type == "media-source" { o.mik = e ?? -1; o.mikVaqt = t }
          if x.type == "outbound-rtp" { o.ketdi = (x.values["packetsSent"] as? NSNumber)?.intValue ?? -1 }
          if x.type == "inbound-rtp" { o.keldi = (x.values["packetsReceived"] as? NSNumber)?.intValue ?? -1; o.kel = e ?? -1; o.kelVaqt = t }
        }
        let yol = Tarmoq.Namuna(r)
        DispatchQueue.main.async { self?.tarmoqOlchandi(yol) }
        DispatchQueue.main.async { self?.olchandi(o, yubor: reja.contains(s) || (s > 60 && s % 120 == 0)) }
      }
    }
  }

  private func tarmoqOlchandi(_ n: Tarmoq.Namuna) {
    guard bosqich == .gaplashilmoqda, let x = tarmoq.olch(n) else { return }
    yubor("olchov", x)
  }

  private func olchandi(_ o: Olchov, yubor: Bool) {
    guard bosqich == .gaplashilmoqda else { return }
    if let a = olchov {
      if !(o.mik - a.mik > 1e-8) { mikJimS += 1 }
      if !(o.kel - a.kel > 1e-8) { kelJimS += 1 }
    }
    olchov = o

    let ishlar = nazorat.qadam(.init(mik: o.mik, mikVaqt: o.mikVaqt, keldi: o.keldi, kelVaqt: o.kelVaqt),
                               .init(ulangan: ulanganmi, ovozsiz: ovozsiz, berilgan: OvozYoli.berilgan, tashqida: OvozYoli.mikTashqida))
    for i in ishlar {
      NSLog("[shajara] ovoz nazorati: \(i) s=\(o.soniya)")
      switch i {
      case .telefonga: OvozYoli.telefonga(baland: video)
      case .yangidan: OvozYoli.yangidan()
      case .mikJim(let jim):
        self.yubor("mikjim", ["jim": jim])
        if !jim, izoh == m("mikJim") { izohQoy(nil) }
      case .uzoqJim(let jim): if !jim, !uzoqSignal, izoh == m("uzoqJim") { izohQoy(nil) }
      }
    }
    if nazorat.mikXabar, o.soniya % 5 == 0 { self.yubor("mikjim", ["jim": true]) }
    jimIzohi()
    if !ishlar.isEmpty { olchovYubor(oxir: false); return }
    if yubor { olchovYubor(oxir: false) }
  }

  private func jimIzohi() {
    guard izoh == nil || (izoh == m("uzoqJim") && nazorat.mikXabar) else { return }
    if nazorat.mikXabar { if izoh != m("mikJim") { izohQoy(m("mikJim")) } } else if uzoqSignal || nazorat.uzoqXabar { izohQoy(m("uzoqJim")) }
  }

  private func olchovYubor(oxir: Bool) {
    guard let o = olchov else { return }
    let k = KetganOvoz.bitta.kuch
    let e = { (x: Double) -> Int in x < 0 ? -1 : Int(min(2e9, x * 1e9)) }
    NSLog("[shajara] suhbat: ovoz s=\(o.soniya) mik=\(e(o.mik)) ketdi=\(o.ketdi) keldi=\(o.keldi) kel=\(e(o.kel)) kuch=\(k.kuch) gap=\(k.gap) karnay=\(OvozYoli.karnayda) quloq=\(OvozYoli.quloqda) kadr keldi=\(o.vKeldi) ketdi=\(o.vKetdi)")
    tashxis("ovoz", ["s": o.soniya, "mik": e(o.mik), "ket": o.ketdi, "kel": o.keldi, "kelE": e(o.kel), "el": 1, "yol": OvozYoli.quloqda ? 0 : OvozYoli.karnayda ? 1 : 2,
                     "baland": OvozYoli.karnayda ? 1 : 0, "tuzat": nazorat.tuzat, "video": video ? 1 : 0, "kam": kameraYoniq ? 1 : 0, "oxir": oxir ? 1 : 0, "mj": mikJimS, "kj": kelJimS, "yt": nazorat.yangidanSoni, "vk": o.vKeldi, "vt": o.vKetdi,
                     "il": [3, OvozYoli.quloqda ? 1 : OvozYoli.karnayda ? 2 : 7, ovozsiz ? 1 : 0, Int((OvozYoli.balandlik * 15).rounded()), 15, Int(k.kuch.rounded()), Int(-k.gap.rounded())]])
  }

  private func yakunla(_ s: String, masofadan: Bool) {
    guard bosqich != .tugadi else { return }
    let gaplashildi = boshlandi != nil
    for x in [ulanishSoati, tiklashSoati, tiklashKech, xabarchiSoati, olchovSoati] { x?.invalidate() }
    ohangQoy(nil)
    kameraYoniq = false
    uzoqKamera = false
    kamera?.ochir()
    videoJonatgich = nil
    pc?.close()
    pc = nil
    mikrofon = nil
    OvozYoli.ushla = false
    sabab = s
    if s == "ulanmadi" { izohQoy(m("ulanmadiIzoh")) } else if gaplashildi { izohQoy(nil) }
    let kalit = ["javobsiz", "rad", "band", "uzildi", "tugagan", "ulanmadi"].contains(s) ? s : "tugadi"
    bosqichQoy(.tugadi, kalit)
    NSLog("[shajara] suhbat tugadi: \(s)")

    let ohangli = masofadan && ovozBor && s != "boshqa"
    if ohangli { ohang.chal(.tugash); UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    if !bekorKerak { yopKeyin() } else {
      DispatchQueue.main.asyncAfter(deadline: .now() + 10) { self.xabarchi.yop() }
    }
    tugadiXabar?(s, ohangli ? 0.8 : 0)
  }

  private func yopKeyin() {
    var ish = UIBackgroundTaskIdentifier.invalid
    ish = UIApplication.shared.beginBackgroundTask { UIApplication.shared.endBackgroundTask(ish) }
    let x = xabarchi
    x.uzildi = nil
    x.yubor(["tur": "ping"]) {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
        x.yop()
        UIApplication.shared.endBackgroundTask(ish)
      }
    }
  }

  private func bosqichQoy(_ b: Bosqich, _ kalit: String) {
    bosqich = b
    holatMatni = m(kalit)
    ozgardi?()
  }

  private func izohQoy(_ x: String?) {
    izoh = x
    ozgardi?()
  }
}

extension Suhbat: RTCPeerConnectionDelegate {
  func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCPeerConnectionState) {
    DispatchQueue.main.async { [weak self] in if self?.pc === peerConnection { self?.holatOzgardi(newState) } }
  }

  func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, self.pc === peerConnection else { return }
      self.nomzodSana(&self.nomzod, candidate.sdp)
      self.yubor("ice", ["ice": ["candidate": candidate.sdp, "sdpMid": candidate.sdpMid ?? "0", "sdpMLineIndex": Int(candidate.sdpMLineIndex)]])
    }
  }

  func peerConnection(_ peerConnection: RTCPeerConnection, didFailToGatherIceCandidate event: RTCIceCandidateErrorEvent) {
    let k = Int(event.errorCode)
    DispatchQueue.main.async { [weak self] in
      if let s = self, s.iceXato.count < 5, !s.iceXato.contains(k) { s.iceXato.append(k) }
    }
  }

  func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
  func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
  func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
}
