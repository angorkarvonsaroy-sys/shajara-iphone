import AVFoundation
import UIKit
import WebRTC

private enum Rang {
  static func ikki(_ kun: Int, _ tun: Int) -> UIColor {
    UIColor { t in
      let x = t.userInterfaceStyle == .dark ? tun : kun
      return UIColor(red: CGFloat((x >> 16) & 0xff) / 255, green: CGFloat((x >> 8) & 0xff) / 255, blue: CGFloat(x & 0xff) / 255, alpha: 1)
    }
  }
  static let yashil = ikki(0x2F5D50, 0x8FC7B4)
  static let doira = ikki(0xE9ECE6, 0x22302A)
  static let qizil = ikki(0xB23A2F, 0xC4473B)
  static let matn = ikki(0x2B2B26, 0xECE8DC)
  static let xira = ikki(0x6B675C, 0xA9A799)
  static let oltin = ikki(0xE9C86E, 0xE9C86E)
  static let toqYashil = ikki(0x163A2E, 0x163A2E)
}

final class SuhbatEkran: UIViewController {
  let suhbat: Suhbat
  var tugat: (() -> Void)?
  var ovozsiz: ((Bool) -> Void)?
  var qayta: (() -> Void)?

  var xatga: ((Bool) -> Void)?

  private let rasm = UIImageView()
  private let harf = UILabel()
  private let nom = UILabel()
  private let holat = UILabel()
  private let vaqt = UILabel()
  private let izoh = UILabel()
  private lazy var ovozsizTugma = DumaloqTugma("mic.slash.fill") { [weak self] in if let s = self { s.ovozsiz?(!s.suhbat.ovozsiz) } }
  private lazy var kameraTugma = DumaloqTugma("video.fill") { [weak self] in self?.suhbat.kameraBos() }
  private lazy var karnayTugma = DumaloqTugma("speaker.wave.2.fill") { [weak self] in self?.karnayBos() }
  private lazy var tugatTugma = DumaloqTugma("phone.down.fill", rang: Rang.qizil) { [weak self] in self?.tugat?() }
  private lazy var qaytaTugma = DumaloqTugma("phone.fill", rang: Rang.yashil) { [weak self] in self?.tanlov { $0.qayta?() } }
  private lazy var xatTugma = DumaloqTugma("text.bubble.fill") { [weak self] in self?.tanlov { $0.xatga?(false) } }
  private lazy var ovozXabarTugma = DumaloqTugma("mic.fill") { [weak self] in self?.tanlov { $0.xatga?(true) } }
  private lazy var yopTugma = DumaloqTugma("xmark") { [weak self] in self?.tanlov { _ in } }
  private var tugadiVaqt: Date?
  private let kichik = UIButton(type: .system)
  private let almash = UIButton(type: .system)
  private let zoomTugma = UIButton(type: .custom)
  private var chimchiBosh: CGFloat = 1
  private let uzoq = RTCMTLVideoView(frame: .zero)
  private let oz = RTCMTLVideoView(frame: .zero)
  private var uzoqYol: RTCVideoTrack?
  private var ozYol: RTCVideoTrack?
  private let doira = UIView()
  private var tepaOraliq: NSLayoutConstraint?
  private var ozKichik: [NSLayoutConstraint] = []
  private var ozKatta: [NSLayoutConstraint] = []
  private var soat: Timer?
  private var yopilyapti = false

  init(_ s: Suhbat) {
    suhbat = s
    super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .overFullScreen
    modalTransitionStyle = .crossDissolve
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) ishlatilmaydi") }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = UIColor(named: "Fon")

    for v in [uzoq, oz] {
      v.videoContentMode = .scaleAspectFill
      v.clipsToBounds = true
      v.isHidden = true
      v.isUserInteractionEnabled = false
      v.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(v)
    }
    doira.backgroundColor = Rang.doira
    doira.layer.cornerRadius = 66
    doira.layer.borderWidth = 2
    doira.layer.borderColor = Rang.yashil.resolvedColor(with: traitCollection).cgColor
    doira.clipsToBounds = true
    harf.text = suhbat.malumot.harf
    harf.font = .systemFont(ofSize: 56, weight: .semibold)
    harf.textColor = Rang.yashil
    harf.textAlignment = .center
    rasm.contentMode = .scaleAspectFill
    for v in [harf, rasm] as [UIView] {
      v.translatesAutoresizingMaskIntoConstraints = false
      doira.addSubview(v)
      NSLayoutConstraint.activate([v.topAnchor.constraint(equalTo: doira.topAnchor), v.bottomAnchor.constraint(equalTo: doira.bottomAnchor),
                                   v.leadingAnchor.constraint(equalTo: doira.leadingAnchor), v.trailingAnchor.constraint(equalTo: doira.trailingAnchor)])
    }
    NSLayoutConstraint.activate([doira.widthAnchor.constraint(equalToConstant: 132), doira.heightAnchor.constraint(equalToConstant: 132)])
    if let r = suhbat.malumot.rasm { Server.rasm(r) { [weak self] x in self?.rasm.image = x } }

    nom.text = suhbat.malumot.nom
    let shrift = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .title1)
    nom.font = UIFont(descriptor: (shrift.withDesign(.serif) ?? shrift).withSymbolicTraits(.traitBold) ?? shrift, size: 0)
    nom.textColor = Rang.yashil
    holat.font = .preferredFont(forTextStyle: .headline)
    holat.textColor = Rang.yashil
    vaqt.font = .monospacedDigitSystemFont(ofSize: 32, weight: .regular)
    vaqt.textColor = Rang.matn
    izoh.font = .preferredFont(forTextStyle: .subheadline)
    izoh.textColor = Rang.xira
    for l in [nom, holat, vaqt, izoh] {
      l.textAlignment = .center
      l.numberOfLines = 0
    }
    nom.numberOfLines = 3
    nom.adjustsFontSizeToFitWidth = true

    let tepa = UIStackView(arrangedSubviews: [doira, nom, holat, vaqt, izoh])
    tepa.axis = .vertical
    tepa.alignment = .center
    tepa.spacing = 12
    tepa.setCustomSpacing(22, after: doira)
    let tugmalar = UIStackView(arrangedSubviews: [karnayTugma, kameraTugma, ovozsizTugma, tugatTugma, xatTugma, ovozXabarTugma, qaytaTugma, yopTugma])
    tugmalar.axis = .horizontal
    tugmalar.distribution = .fillEqually
    tugmalar.alignment = .top
    kichik.setImage(UIImage(systemName: "chevron.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)), for: .normal)
    kichik.tintColor = Rang.yashil
    kichik.addTarget(self, action: #selector(yigish), for: .touchUpInside)
    almash.setImage(UIImage(systemName: "arrow.triangle.2.circlepath.camera.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)), for: .normal)
    almash.tintColor = .white
    almash.addTarget(self, action: #selector(kameraAlmash), for: .touchUpInside)

    zoomTugma.titleLabel?.font = .monospacedDigitSystemFont(ofSize: 15, weight: .bold)
    zoomTugma.layer.cornerRadius = 22
    zoomTugma.layer.borderWidth = 1
    zoomTugma.layer.borderColor = Rang.oltin.cgColor
    zoomTugma.addTarget(self, action: #selector(zoomBosildi), for: .touchUpInside)
    view.addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(chimchi)))
    let teg = UITapGestureRecognizer(target: self, action: #selector(tegildi))
    teg.cancelsTouchesInView = false
    view.addGestureRecognizer(teg)
    for v in [tepa, tugmalar, kichik, almash, zoomTugma] as [UIView] {
      v.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(v)
    }
    let g = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      kichik.topAnchor.constraint(equalTo: g.topAnchor, constant: 4),
      kichik.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 8),
      kichik.widthAnchor.constraint(equalToConstant: 48), kichik.heightAnchor.constraint(equalToConstant: 48),
      almash.topAnchor.constraint(equalTo: g.topAnchor, constant: 4),
      almash.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -8),
      almash.widthAnchor.constraint(equalToConstant: 48), almash.heightAnchor.constraint(equalToConstant: 48),
      zoomTugma.topAnchor.constraint(equalTo: almash.bottomAnchor, constant: 8),
      zoomTugma.centerXAnchor.constraint(equalTo: almash.centerXAnchor),
      zoomTugma.widthAnchor.constraint(equalToConstant: 44), zoomTugma.heightAnchor.constraint(equalToConstant: 44),
      uzoq.topAnchor.constraint(equalTo: view.topAnchor), uzoq.bottomAnchor.constraint(equalTo: view.bottomAnchor),
      uzoq.leadingAnchor.constraint(equalTo: view.leadingAnchor), uzoq.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      tepa.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 60),
      tepa.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -60),
      tugmalar.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 10),
      tugmalar.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -10),
      tugmalar.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -36),
      tepa.bottomAnchor.constraint(lessThanOrEqualTo: tugmalar.topAnchor, constant: -16),
    ])
    let t = tepa.topAnchor.constraint(equalTo: g.topAnchor, constant: 84)
    t.isActive = true
    tepaOraliq = t
    ozKatta = [oz.topAnchor.constraint(equalTo: view.topAnchor), oz.bottomAnchor.constraint(equalTo: view.bottomAnchor),
               oz.leadingAnchor.constraint(equalTo: view.leadingAnchor), oz.trailingAnchor.constraint(equalTo: view.trailingAnchor)]
    ozKichik = [oz.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -14), oz.bottomAnchor.constraint(equalTo: tugmalar.topAnchor, constant: -18),
                oz.widthAnchor.constraint(equalToConstant: 105), oz.heightAnchor.constraint(equalToConstant: 140)]
    NSLayoutConstraint.activate(ozKatta)
    almash.accessibilityLabel = suhbat.m("kameraAlmash")
    zoomTugma.accessibilityLabel = suhbat.m("zoom")
    ovozsizTugma.yozuv = suhbat.m("ovozsiz")
    karnayTugma.yozuv = suhbat.m("karnay")
    tugatTugma.yozuv = suhbat.m("tugatish")
    qaytaTugma.yozuv = suhbat.m("qayta")
    yopTugma.yozuv = suhbat.m("yopish")
    xatTugma.yozuv = suhbat.m("xatYoz")
    ovozXabarTugma.yozuv = suhbat.m("ovozXabar")
    kichik.accessibilityLabel = suhbat.m("yopish")
    NotificationCenter.default.addObserver(self, selector: #selector(yolOzgardi), name: AVAudioSession.routeChangeNotification, object: nil)
    soat = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.vaqtYoz() }
    yangila()
  }

  deinit { soat?.invalidate() }

  override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    UIDevice.current.isProximityMonitoringEnabled = false
    UIApplication.shared.isIdleTimerDisabled = false
  }

  @objc private func kameraAlmash() { suhbat.kameraAlmash() }

  private func karnayBos() {
    guard let q = OvozYoli.simsiz else { OvozYoli.karnay(!OvozYoli.karnayda); yangila(); return }
    let a = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
    let qosh = { (nom: String, hozir: Bool, ish: @escaping () -> Void) in
      let x = UIAlertAction(title: hozir ? "✓ " + nom : nom, style: .default) { [weak self] _ in ish(); self?.yangila() }
      a.addAction(x)
    }
    qosh(suhbat.m("telefondan"), OvozYoli.quloqda) { OvozYoli.telefonga(baland: false) }
    qosh(suhbat.m("karnay"), OvozYoli.karnayda) { OvozYoli.telefonga(baland: true) }
    qosh(q.portName, OvozYoli.simsizda) { OvozYoli.simsizga() }
    a.addAction(UIAlertAction(title: suhbat.m("yopish"), style: .cancel))
    a.popoverPresentationController?.sourceView = karnayTugma
    present(a, animated: true)
  }

  private func tanlov(_ ish: @escaping (SuhbatEkran) -> Void) {
    guard Date().timeIntervalSince(tugadiVaqt ?? .distantPast) > 0.7 else { return }
    yop { ish(self) }
  }

  @objc private func tegildi() {
    if yopilyapti, Date().timeIntervalSince(tugadiVaqt ?? Date()) > 0.3 { yop() }
  }

  @objc private func zoomBosildi() {
    let n = (suhbat.zoom + 0.05).rounded(.down) + 1
    suhbat.zoomQoy(n > min(3, suhbat.zoomEng) + 0.05 ? 1 : n)
    zoomYoz()
  }

  @objc private func chimchi(_ g: UIPinchGestureRecognizer) {
    guard !zoomTugma.isHidden else { return }
    if g.state == .began { chimchiBosh = suhbat.zoom }
    if g.state == .began || g.state == .changed { suhbat.zoomQoy(chimchiBosh * g.scale); zoomYoz() }
  }

  private func zoomYoz() {
    let z = (suhbat.zoom * 10).rounded() / 10
    let yozuv = (z == z.rounded() ? String(Int(z)) : String(format: "%.1f", Double(z)).replacingOccurrences(of: ".", with: ",")) + "×"
    zoomTugma.setTitle(yozuv, for: .normal)
    zoomTugma.accessibilityValue = yozuv
    zoomTugma.setTitleColor(z > 1 ? Rang.toqYashil : .white, for: .normal)
    zoomTugma.backgroundColor = z > 1 ? Rang.oltin : UIColor.black.withAlphaComponent(0.55)
  }

  private func videoKorinish(_ tugadi: Bool) {
    let s = suhbat
    if let y = s.uzoqVideo, uzoqYol !== y { uzoqYol = y; y.add(uzoq) }
    if let y = s.kamera?.yol, ozYol !== y { ozYol = y; y.add(oz) }
    let ozBor = s.video && s.kameraYoniq && !tugadi
    let uzoqBor = s.video && s.uzoqKamera && uzoqYol != nil && s.boshlandi != nil && !tugadi
    let tasvir = ozBor || uzoqBor
    uzoq.isHidden = !uzoqBor
    oz.isHidden = !ozBor
    oz.transform = s.kamera?.old == false ? .identity : CGAffineTransform(scaleX: -1, y: 1)
    oz.layer.cornerRadius = uzoqBor ? 14 : 0
    if uzoqBor { NSLayoutConstraint.deactivate(ozKatta); NSLayoutConstraint.activate(ozKichik) } else {
      NSLayoutConstraint.deactivate(ozKichik); NSLayoutConstraint.activate(ozKatta)
    }
    almash.isHidden = !ozBor
    almash.isEnabled = !s.kameraBand
    zoomTugma.isHidden = !ozBor || s.zoomEng < 1.5
    zoomTugma.isEnabled = !s.kameraBand
    zoomYoz()
    doira.isHidden = tasvir
    tepaOraliq?.constant = tasvir ? 10 : 84
    view.backgroundColor = tasvir ? .black : UIColor(named: "Fon")
    kichik.tintColor = tasvir ? .white : Rang.yashil
    nom.textColor = tasvir ? .white : Rang.yashil
    holat.textColor = tasvir ? .white : Rang.yashil
    vaqt.textColor = tasvir ? .white : Rang.matn
    izoh.textColor = tasvir ? .white : Rang.xira
    for v in [nom, holat, vaqt, izoh, kichik, almash] as [UIView] { soya(v, tasvir) }
    for t in [karnayTugma, kameraTugma, ovozsizTugma, tugatTugma] { t.tasvirda = tasvir }
    UIApplication.shared.isIdleTimerDisabled = tasvir && view.window != nil
  }

  override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated)
    yangila()
  }

  @objc private func yolOzgardi() { DispatchQueue.main.async { [weak self] in self?.yangila() } }

  static func davomiyligi(_ s: Suhbat) -> String? {
    s.boshlandi.map { b in
      let n = max(0, Int(Date().timeIntervalSince(b)))
      return String(format: "%02d:%02d", n / 60, n % 60)
    }
  }

  private func vaqtYoz() {
    guard suhbat.bosqich != .tugadi else { return }
    vaqt.text = SuhbatEkran.davomiyligi(suhbat)
  }

  func yangila() {
    guard isViewLoaded else { return }
    let tugadi = suhbat.bosqich == .tugadi
    holat.text = suhbat.holatMatni
    izoh.text = suhbat.izoh
    izoh.isHidden = (suhbat.izoh ?? "").isEmpty
    vaqt.isHidden = suhbat.boshlandi == nil
    if vaqt.text == nil { vaqtYoz() }
    ovozsizTugma.isHidden = tugadi
    karnayTugma.isHidden = tugadi
    kameraTugma.isHidden = tugadi || !(suhbat.video || (suhbat.videoMumkin && suhbat.boshlandi != nil))
    kameraTugma.isEnabled = !suhbat.kameraBand && !suhbat.videogaSoraldi
    kameraTugma.yozuv = suhbat.m(!suhbat.video ? "videoYoq" : suhbat.kameraIstak ? "kameraOchir" : "kameraYoq")
    kameraTugma.bosiq = suhbat.video && suhbat.kameraIstak
    videoKorinish(tugadi)
    tugatTugma.isHidden = tugadi
    kichik.isHidden = tugadi
    if tugadi, tugadiVaqt == nil {
      tugadiVaqt = Date()
      if let a = presentedViewController as? UIAlertController { a.dismiss(animated: false) }
    }
    let tanla = tugadi && !suhbat.ozYopiladi
    let xatBor = tanla && suhbat.xatMumkin && !suhbat.m("xatYoz").isEmpty
    qaytaTugma.isHidden = !tanla
    yopTugma.isHidden = !tanla
    xatTugma.isHidden = !xatBor
    ovozXabarTugma.isHidden = !xatBor
    ovozsizTugma.bosiq = suhbat.ovozsiz
    karnayTugma.bosiq = OvozYoli.karnayda
    let q = OvozYoli.simsizda ? OvozYoli.simsiz : nil
    karnayTugma.belgiQoy(q == nil ? "speaker.wave.2.fill" : "headphones")
    karnayTugma.yozuv = q?.portName ?? suhbat.m("karnay")

    UIDevice.current.isProximityMonitoringEnabled = !tugadi && OvozYoli.quloqda && view.window != nil

    if tugadi, suhbat.ozYopiladi, !yopilyapti {
      yopilyapti = true
      DispatchQueue.main.asyncAfter(deadline: .now() + (suhbat.ozim ? 0.7 : 2)) { [weak self] in self?.yop() }
    }
  }

  func yop(_ keyin: (() -> Void)? = nil) {
    if isBeingDismissed { return }
    if presentingViewController == nil { keyin?(); return }
    dismiss(animated: true, completion: keyin)
  }

  @objc private func yigish() {
    let e = self
    dismiss(animated: true) { Asosiy.nusxa?.tasmaQoy(e) }
  }
}

private func soya(_ v: UIView, _ bor: Bool) {
  v.layer.shadowColor = UIColor.black.cgColor
  v.layer.shadowRadius = 3
  v.layer.shadowOffset = .zero
  v.layer.shadowOpacity = bor ? 0.7 : 0
}

private final class DumaloqTugma: UIControl {
  private let doira = UIView()
  private let belgi = UIImageView()
  private var belgiNomi = ""
  private let matn = UILabel()
  private let rang: UIColor?
  private let ish: () -> Void
  var yozuv: String? { didSet { matn.text = yozuv; accessibilityLabel = yozuv } }
  var bosiq = false { didSet { boya() } }
  var tasvirda = false { didSet { matn.textColor = tasvirda ? .white : Rang.matn; soya(matn, tasvirda) } }
  override var isEnabled: Bool { didSet { alpha = isEnabled ? 1 : 0.6 } }

  init(_ nom: String, rang: UIColor? = nil, _ ish: @escaping () -> Void) {
    self.rang = rang
    self.ish = ish
    super.init(frame: .zero)
    isAccessibilityElement = true
    accessibilityTraits = .button
    belgiQoy(nom)
    belgi.contentMode = .center
    belgi.translatesAutoresizingMaskIntoConstraints = false
    doira.addSubview(belgi)
    doira.layer.cornerRadius = 36
    doira.clipsToBounds = true
    matn.font = .preferredFont(forTextStyle: .footnote)
    matn.textColor = Rang.matn
    matn.textAlignment = .center
    matn.numberOfLines = 0
    let u = UIStackView(arrangedSubviews: [doira, matn])
    u.axis = .vertical
    u.alignment = .center
    u.spacing = 8
    u.isUserInteractionEnabled = false
    u.translatesAutoresizingMaskIntoConstraints = false
    addSubview(u)
    NSLayoutConstraint.activate([
      doira.widthAnchor.constraint(equalToConstant: 72), doira.heightAnchor.constraint(equalToConstant: 72),
      belgi.centerXAnchor.constraint(equalTo: doira.centerXAnchor), belgi.centerYAnchor.constraint(equalTo: doira.centerYAnchor),
      matn.widthAnchor.constraint(equalTo: u.widthAnchor),
      u.topAnchor.constraint(equalTo: topAnchor), u.bottomAnchor.constraint(equalTo: bottomAnchor),
      u.leadingAnchor.constraint(equalTo: leadingAnchor), u.trailingAnchor.constraint(equalTo: trailingAnchor),
    ])
    addTarget(self, action: #selector(bosildi), for: .touchUpInside)
    boya()
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) ishlatilmaydi") }

  func belgiQoy(_ nom: String) {
    guard nom != belgiNomi else { return }
    belgiNomi = nom
    belgi.image = UIImage(systemName: nom, withConfiguration: UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold))
  }

  private func boya() {
    doira.backgroundColor = rang ?? (bosiq ? Rang.yashil : Rang.doira)
    belgi.tintColor = rang != nil ? .white : (bosiq ? UIColor(named: "Fon") : Rang.yashil)
    accessibilityTraits = bosiq ? [.button, .selected] : .button
  }

  override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }

  @objc private func bosildi() { ish() }
}

extension Asosiy {
  private static let tasmaBelgi = 486

  func ekranKorsat(_ e: SuhbatEkran) {
    guard isViewLoaded, view.window != nil else { return }
    tasmaOl()
    guard presentedViewController !== e else { return }
    e.overrideUserInterfaceStyle = view.backgroundColor?.yorugmi == false ? .dark : .light
    if let p = presentedViewController { p.dismiss(animated: false) { [weak self] in self?.present(e, animated: true) } } else { present(e, animated: true) }
  }

  func tasmaOl() { view.viewWithTag(Asosiy.tasmaBelgi)?.removeFromSuperview() }

  func tasmaQoy(_ e: SuhbatEkran) {
    guard e.suhbat.bosqich != .tugadi else { return }
    tasmaOl()
    let t = UIButton(type: .system, primaryAction: UIAction { [weak self] _ in self?.ekranKorsat(e) })
    t.tag = Asosiy.tasmaBelgi
    t.backgroundColor = UIColor(red: 0x2F / 255, green: 0x5D / 255, blue: 0x50 / 255, alpha: 1)
    t.setTitleColor(.white, for: .normal)
    t.titleLabel?.font = .preferredFont(forTextStyle: .subheadline)
    t.setTitle(e.suhbat.m("suhbatga"), for: .normal)
    t.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(t)
    NSLayoutConstraint.activate([
      t.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), t.heightAnchor.constraint(equalToConstant: 40),
      t.leadingAnchor.constraint(equalTo: view.leadingAnchor), t.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    ])
  }
}
