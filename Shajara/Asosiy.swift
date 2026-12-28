import AVFoundation
import UIKit
import WebKit
import ContactsUI
import Network

final class Asosiy: UIViewController {
  private(set) var web: WKWebView!
  private let xato = XatoKorinish()
  private let google = GoogleKirish()
  private let apple = AppleKirish()
  private var oxirgiManzil: URL?

  private var oxirgiYaxshi: URL?
  private var oxirgiUsulPost = false
  private var urinish = 0
  private var qaytaIsh: DispatchWorkItem?
  private let tarmoq = NWPathMonitor()
  private var tarmoqBor = true
  private var kontaktMaydon: String?
  private var yiqilganVaqt = Date.distantPast
  private var yuklashlar: [ObjectIdentifier: URL] = [:]
  private var sahifaFoni: UIColor? = Eslab.fon
  private var ochilish: Ochilish?
  private var galereyaga: Set<ObjectIdentifier> = []
  private var cookieIsh: DispatchWorkItem?
  private var orqada = false
  private var yiqildi = false
  private lazy var titratgich = (yengil: UIImpactFeedbackGenerator(style: .light), orta: UIImpactFeedbackGenerator(style: .medium))

  private(set) static weak var nusxa: Asosiy?

  static var kutilgan: URL?

  static func och(_ url: URL) {
    guard Sayt.ichki(url) else { return }
    if let a = nusxa, a.isViewLoaded { a.och(url) } else { kutilgan = url }
  }

  override func loadView() {
    let quti = UIView()
    let fon = sahifaFoni ?? UIColor(named: "Fon")
    quti.backgroundColor = fon

    let sozlama = WKWebViewConfiguration()
    sozlama.websiteDataStore = .default()
    sozlama.allowsInlineMediaPlayback = true
    sozlama.mediaTypesRequiringUserActionForPlayback = []

    sozlama.applicationNameForUserAgent = "Mobile/15E148 ShajaraIOS/\(Sayt.versiya) ShajaraGoogle/1\(AppleKirish.bor ? " ShajaraApple/1" : "")"

    let uc = WKUserContentController()
    let koprik = ZaifKoprik(self)
    uc.add(koprik, name: "kontakt")
    uc.add(koprik, name: "suhbat")
    uc.add(koprik, name: "bildirishnoma")
    uc.add(koprik, name: "chop")
    uc.add(koprik, name: "google")
    uc.add(koprik, name: "apple")
    for n in ["ohang", "titra", "galereya", "rang", "chizildi"] { uc.add(koprik, name: n) }
    sozlama.userContentController = uc
    Asosiy.koprikQoy(uc)

    sozlama.limitsNavigationsToAppBoundDomains = true
    #if DEBUG
    Asosiy.sinovSozlamasi(sozlama)
    #endif

    let w = WKWebView(frame: .zero, configuration: sozlama)
    w.navigationDelegate = self
    w.uiDelegate = self
    w.allowsBackForwardNavigationGestures = true
    w.isOpaque = false
    w.backgroundColor = fon
    w.scrollView.backgroundColor = fon
    w.translatesAutoresizingMaskIntoConstraints = false
    quti.addSubview(w)

    xato.translatesAutoresizingMaskIntoConstraints = false
    xato.isHidden = true
    xato.qaytaUrinish = { [weak self] in self?.urinish = 0; self?.qaytaUrin() }
    quti.addSubview(xato)

    let g = quti.safeAreaLayoutGuide

    #if DEBUG
    let past = Asosiy.sinovBormi("-klaviatura-eski") ? g.bottomAnchor : quti.keyboardLayoutGuide.topAnchor
    #else
    let past = quti.keyboardLayoutGuide.topAnchor
    #endif
    NSLayoutConstraint.activate([
      w.topAnchor.constraint(equalTo: g.topAnchor),
      w.bottomAnchor.constraint(equalTo: past),
      w.leadingAnchor.constraint(equalTo: quti.leadingAnchor),
      w.trailingAnchor.constraint(equalTo: quti.trailingAnchor),
      xato.topAnchor.constraint(equalTo: quti.topAnchor),
      xato.bottomAnchor.constraint(equalTo: quti.bottomAnchor),
      xato.leadingAnchor.constraint(equalTo: quti.leadingAnchor),
      xato.trailingAnchor.constraint(equalTo: quti.trailingAnchor),
    ])
    web = w
    view = quti
    ochilishQoy()
  }

  private func ochilishQoy() {
    guard ochilish == nil else { return }
    let o = Ochilish(fon: view.backgroundColor)
    o.frame = view.bounds
    o.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(o)
    ochilish = o
    DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self, weak o] in if let o = o, self?.ochilish === o { self?.chizildi() } }
  }

  private var tayyorlandi = false
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !tayyorlandi else { return }
    tayyorlandi = true
    klaviaturaIsit()

    DispatchQueue.global(qos: .utility).async { try? AVAudioSession.sharedInstance().setAllowHapticsAndSystemSoundsDuringRecording(true) }
  }

  private func klaviaturaIsit() {
    guard ochilish != nil, Seans.token != nil else { return }
    #if DEBUG
    let t0 = CFAbsoluteTimeGetCurrent()
    #endif
    let k = UITextField(frame: .zero)
    k.isAccessibilityElement = false
    view.insertSubview(k, at: 0)
    k.becomeFirstResponder()
    k.resignFirstResponder()
    k.removeFromSuperview()
    #if DEBUG
    NSLog("[shajara] tezlik: klaviatura tayyorlandi %.0f ms", (CFAbsoluteTimeGetCurrent() - t0) * 1000)
    #endif
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    Asosiy.nusxa = self
    var boshlash = Asosiy.kutilgan ?? Sayt.bosh
    Asosiy.kutilgan = nil
    #if DEBUG
    if let m = Asosiy.sinovArgument("-ochish"), let u = URL(string: m) { boshlash = u }
    #endif

    tarmoq.pathUpdateHandler = { [weak self] yol in
      DispatchQueue.main.async {
        guard let self = self else { return }
        self.tarmoqBor = yol.status == .satisfied
        if self.tarmoqBor && !self.xato.isHidden { self.rejala(0.4) }
      }
    }
    tarmoq.start(queue: DispatchQueue.global(qos: .utility))
    web.configuration.websiteDataStore.httpCookieStore.add(self)
    NotificationCenter.default.addObserver(self, selector: #selector(harfOzgardi), name: UIContentSizeCategory.didChangeNotification, object: nil)
    #if DEBUG
    sinovBoshla(boshlash)
    #else
    och(boshlash)
    #endif
  }

  deinit {
    tarmoq.cancel()
  }

  func orqagaKetdi() {
    orqada = true
    #if DEBUG
    sinovYiqit()
    #endif
  }

  func qaytyapti() {
    orqada = false
    guard yiqildi else { return }
    yiqildi = false
    ochilishQoy()
    urinish = 0
    qaytaUrin()
  }

  func faollashdi() {
    guard !xato.isHidden else { return }
    urinish = 0
    rejala(0.4)
  }

  private func rejala(_ soniya: Double) {
    qaytaIsh?.cancel()
    let ish = DispatchWorkItem { [weak self] in self?.qaytaUrin() }
    qaytaIsh = ish
    DispatchQueue.main.asyncAfter(deadline: .now() + soniya, execute: ish)
  }

  override var preferredStatusBarStyle: UIStatusBarStyle {
    guard let fon = sahifaFoni else { return .default }
    return fon.yorugmi ? .darkContent : .lightContent
  }

  func och(_ url: URL) {
    xato.isHidden = true
    oxirgiManzil = url
    web.load(URLRequest(url: url))
  }

  private func qaytaUrin() {
    qaytaIsh?.cancel()

    let manzil = oxirgiUsulPost ? (oxirgiYaxshi ?? Sayt.bosh) : (oxirgiManzil ?? oxirgiYaxshi ?? Sayt.bosh)
    let ochiq = !xato.isHidden
    och(manzil)
    if ochiq { xato.isHidden = false }
  }

  private func chizildi() {
    guard let o = ochilish else { return }
    ochilish = nil
    o.ket()
    #if DEBUG
    sinovVaqti("birinchi ekran ketdi")
    #endif
  }

  private func sahifaRanginiOl() {
    let js = "(function(){try{var c=getComputedStyle(document.body).backgroundColor;"
      + "if(!c||c==='rgba(0, 0, 0, 0)'||c==='transparent')c=getComputedStyle(document.documentElement).backgroundColor;return c}catch(e){return ''}})()"
    web.evaluateJavaScript(js) { [weak self] natija, _ in
      guard let self = self, let s = natija as? String, let rang = UIColor(cssRgb: s), rang != self.sahifaFoni || self.web.backgroundColor != rang else { return }
      self.sahifaFoni = rang
      Eslab.fon = rang
      self.view.backgroundColor = rang
      self.web.backgroundColor = rang
      self.web.scrollView.backgroundColor = rang
      self.setNeedsStatusBarAppearanceUpdate()
    }
  }

  fileprivate func yozuvniOl() {
    web.configuration.websiteDataStore.httpCookieStore.getAllCookies { cookies in
      let bizniki = cookies.filter { $0.domain == Sayt.host || $0.domain.hasSuffix("." + Sayt.host) }
      let y = bizniki.first { $0.name == "yozuv" }?.value
      Matn.yozuv = (y == "kirill" || y == "arab") ? y! : "lotin"
      Eslab.yozuv = Matn.yozuv

      if Seans.qoy(bizniki.first { $0.name == Seans.nom }?.value) {
        if Seans.token == nil { UIApplication.shared.unregisterForRemoteNotifications(); Belgi.ketdi("apns") }
        else { UIApplication.shared.registerForRemoteNotifications() }
        Qongiroq.nusxa.yoq()
      }
      Belgi.tekshir()
      #if DEBUG
      NSLog("[shajara] tezlik: cookie tekshirildi")
      #endif
    }
  }

  private func tashqi(_ url: URL) {
    let sxema = url.scheme?.lowercased() ?? ""
    guard ["https", "http", "tel", "mailto", "sms", "tg", "facetime", "maps"].contains(sxema) else { return }
    UIApplication.shared.open(url, options: [:], completionHandler: nil)
  }

  static var koprikJS: String {
    """
    (function(){
      var h = String(location.hostname || '');
      if (h !== '\(Sayt.host)' && h.slice(-\(Sayt.host.count + 1)) !== '.\(Sayt.host)') return;
      if (!window.webkit || !window.webkit.messageHandlers) return;
      var m = window.webkit.messageHandlers;
      window.ShajaraKontakt = { tanlash: function (id) { m.kontakt.postMessage(String(id || '')); } };
      window.ShajaraSuhbat = { holat: function (f) { m.suhbat.postMessage(f ? 1 : 0); } };
      window.__shajaraRuxsat = '\(Bildirishnoma.ruxsat || !Bildirishnoma.aniqlandi ? "bor" : "yoq")';
      window.ShajaraBildirishnoma = {
        holat: function () { return window.__shajaraRuxsat; },
        sora: function () { m.bildirishnoma.postMessage(1); }
      };
      window.ShajaraGoogleOyna = { och: function (u) { m.google.postMessage(String(u || '')); } };
      if (\(AppleKirish.bor)) window.ShajaraApple = { kir: function (n) { m.apple.postMessage(String(n || '')); } };
      window.ShajaraOhang = {
        xat: function () { if (window.__shajaraRuxsat !== 'bor') return false; m.ohang.postMessage(0); return true; },
        jiringla: function (id) { m.ohang.postMessage(Number(id) || 0); }
      };
      // iPhone'da sahifa titrata olmaydi: tegish belgilari (yozish boshlandi, menyu ochildi) — ilovadan. Uzun va ketma-ket titrash (jiringlash) o'tmaydi
      if (!navigator.vibrate) navigator.vibrate = function (ms) { if (ms > 0 && ms <= 60) m.titra.postMessage(ms); return true; };
      window.ShajaraGalereya = { saqla: function (u) { m.galereya.postMessage(String(new URL(u, location.href))); } };
      window.addEventListener('rejim-almashdi', function () { m.rang.postMessage(1); });
      // Birinchi ekran sahifaning birinchi mazmunli chizilishida ketadi — hujjat oxirigacha kelishi va skriptlari kutilmaydi
      var chizdi = 0, chiz = function () { if (!chizdi) { chizdi = 1; m.chizildi.postMessage(1); } };
      try { new PerformanceObserver(function (r) { if (r.getEntriesByName('first-contentful-paint').length) chiz(); }).observe({ type: 'paint', buffered: true }); } catch (e) {}
      document.addEventListener('DOMContentLoaded', function () {
        requestAnimationFrame(function () { requestAnimationFrame(function () { m.rang.postMessage(1); chiz(); }); });
      });
      if (\(harfFoiz) !== 100 && document.documentElement) document.documentElement.style.setProperty('-webkit-text-size-adjust', '\(harfFoiz)%');
      window.print = function () { m.chop.postMessage(1); };
      // Ilova ochilganda bir marta yangilanadi, keyin yo'qolgan bo'lsagina yoziladi: har yozish ilovada cookie tekshiruvini boshlaydi (har sahifada uch marta edi)
      try {
        var q = '; path=/; max-age=31536000; samesite=lax' + (location.protocol === 'https:' ? '; secure' : ''), bor = sessionStorage.getItem('qobiqBor') ? '; ' + document.cookie + ';' : '';
        sessionStorage.setItem('qobiqBor', '1');
        var yoz = function (x) { if (bor.indexOf('; ' + x + ';') < 0) document.cookie = x + q; };
        yoz('qobiq=ios'); yoz('qobiqg=1'); if (window.ShajaraApple) yoz('qobiqa=1');
      } catch (e) {}
    })();
    """
  }

  private static func koprikQoy(_ uc: WKUserContentController) {
    uc.removeAllUserScripts()
    uc.addUserScript(WKUserScript(source: koprikJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    #if DEBUG
    if let js = sinovSkripti { uc.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true)) }
    #endif
  }

  private static var harfFoiz: Int {
    #if DEBUG
    if let n = sinovArgument("-harf").flatMap(Int.init) { return n }
    #endif
    return Int(min(150, max(100, UIFontMetrics(forTextStyle: .body).scaledValue(for: 100))).rounded())
  }

  @objc private func harfOzgardi() {
    Asosiy.koprikQoy(web.configuration.userContentController)
    web.evaluateJavaScript("document.documentElement.style.setProperty('-webkit-text-size-adjust','\(Asosiy.harfFoiz)%');window.dispatchEvent(new Event('resize'))", completionHandler: nil)
  }

  func ruxsatOzgardi() {
    guard isViewLoaded else { return }
    Asosiy.koprikQoy(web.configuration.userContentController)
    web.evaluateJavaScript("window.__shajaraRuxsat='\(Bildirishnoma.ruxsat ? "bor" : "yoq")';window.dispatchEvent(new Event('focus'))", completionHandler: nil)
  }

  fileprivate func xabarKeldi(_ m: WKScriptMessage) {

    guard m.frameInfo.isMainFrame, m.frameInfo.securityOrigin.host == Sayt.host || m.frameInfo.securityOrigin.host.hasSuffix("." + Sayt.host) else { return }
    switch m.name {
    case "kontakt":
      kontaktTanla(String(describing: m.body))
    case "suhbat":

      UIApplication.shared.isIdleTimerDisabled = ((m.body as? NSNumber)?.intValue ?? 0) == 1
    case "bildirishnoma":
      Bildirishnoma.sora()
    case "chop":
      chopEt()
    case "ohang":
      ohang((m.body as? NSNumber)?.int64Value ?? 0)
    case "titra":
      (((m.body as? NSNumber)?.intValue ?? 0) >= 20 ? titratgich.orta : titratgich.yengil).impactOccurred()
    case "galereya":
      galereyagaSaqla(String(describing: m.body))
    case "rang":
      sahifaRanginiOl()
    case "chizildi":
      chizildi()
    case "google":
      google.och(String(describing: m.body), oyna: view.window) { [weak self] token, xato in
        self?.kirishNatija("shajaraGoogleNatija", token, xato)
      }
    case "apple":
      apple.och(String(describing: m.body), oyna: view.window) { [weak self] token, xato in
        self?.kirishNatija("shajaraAppleNatija", token, xato)
      }
    default:
      break
    }
  }

  private func kirishNatija(_ nom: String, _ token: String, _ xato: String) {
    guard let data = try? JSONSerialization.data(withJSONObject: [token, xato]), let json = String(data: data, encoding: .utf8) else { return }
    web.evaluateJavaScript("window.\(nom)&&window.\(nom).apply(null,\(json))", completionHandler: nil)
  }

  private func ohang(_ id: Int64) {
    if id == 0 { Bildirishnoma.ohang(); return }
    Qongiroq.nusxa.sahifadanJiringla(id) { [weak self] x in
      self?.web.evaluateJavaScript("window.shajaraJiringNatija&&window.shajaraJiringNatija(\(id),'\(x)')", completionHandler: nil)
    }
  }

  private func galereyagaSaqla(_ manzil: String) {
    guard let u = URL(string: manzil), Sayt.ichki(u) else { galereyaNatija(false, "xato"); return }
    web.startDownload(using: URLRequest(url: u)) { [weak self] d in
      self?.galereyaga.insert(ObjectIdentifier(d))
      self?.yuklashQabul(d)
    }
  }

  private func galereyaNatija(_ ok: Bool, _ sabab: String) {
    web.evaluateJavaScript("window.shajaraGalereyaNatija&&window.shajaraGalereyaNatija(\(ok),'\(sabab)')", completionHandler: nil)
  }

  func xatgaOch(_ kimga: Int64, ovozli: Bool) {
    guard let u = URL(string: "\(Sayt.asos)/xatlar/\(kimga)") else { return }
    guard Sayt.ichki(web.url), xato.isHidden else { och(u); return }
    let belgi = ovozli ? "try{sessionStorage.setItem('qnOvozXabar',JSON.stringify({k:\(kimga),t:Date.now()}))}catch(e){}" : ""
    web.evaluateJavaScript(belgi + ";location.href='/xatlar/\(kimga)';0") { [weak self] _, x in if x != nil { self?.och(u) } }
  }

  private func chopEt() {
    guard presentedViewController == nil else { return }
    let c = UIPrintInteractionController.shared
    let i = UIPrintInfo(dictionary: nil)
    i.jobName = web.title ?? "Shajara"
    i.outputType = .general
    c.printInfo = i
    c.printFormatter = web.viewPrintFormatter()
    c.present(animated: true, completionHandler: nil)
  }

  private func kontaktTanla(_ maydon: String) {
    guard presentedViewController == nil else { return }
    kontaktMaydon = maydon
    let p = CNContactPickerViewController()
    p.delegate = self
    p.displayedPropertyKeys = [CNContactPhoneNumbersKey]
    p.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
    present(p, animated: true)
  }

  private func kontaktNatija(_ raqam: String) {
    guard let maydon = kontaktMaydon else { return }
    kontaktMaydon = nil
    guard let data = try? JSONSerialization.data(withJSONObject: [maydon, raqam]),
          let json = String(data: data, encoding: .utf8) else { return }
    web.evaluateJavaScript("window.shajaraKontaktNatija&&window.shajaraKontaktNatija.apply(null,\(json))", completionHandler: nil)
  }

  private func yuklashQabul(_ d: WKDownload) {
    d.delegate = self
  }

  private func ulash(_ fayl: URL) {
    let oyna = UIActivityViewController(activityItems: [fayl], applicationActivities: nil)
    oyna.popoverPresentationController?.sourceView = view
    oyna.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 40, width: 1, height: 1)
    (presentedViewController ?? self).present(oyna, animated: true)
  }

  func mikrofonYoq(_ m: [String: String]) {
    let a = UIAlertController(title: nil, message: m["mikrofon"], preferredStyle: .alert)
    a.addAction(UIAlertAction(title: m["yopish"], style: .cancel))
    a.addAction(UIAlertAction(title: m["sozlama"], style: .default) { _ in
      if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
    })
    _ = korsat(a)
  }

  private func xabar(_ matn: String) {
    let a = UIAlertController(title: nil, message: matn, preferredStyle: .alert)
    a.addAction(UIAlertAction(title: "OK", style: .default))
    (presentedViewController ?? self).present(a, animated: true)
  }
}

extension Asosiy: WKNavigationDelegate {
  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
               decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    guard let url = action.request.url else { decisionHandler(.cancel); return }
    let sxema = url.scheme?.lowercased() ?? ""
    if ["about", "blob", "data"].contains(sxema) { decisionHandler(.allow); return }
    if Sayt.ichki(url) {
      if action.targetFrame?.isMainFrame ?? true { oxirgiUsulPost = action.request.httpMethod?.uppercased() == "POST" }

      if action.targetFrame?.isMainFrame ?? true, Qongiroq.nusxa.sahifadan(url) {
        decisionHandler(.cancel)
        oxirgiManzil = oxirgiYaxshi
        if oxirgiYaxshi == nil { DispatchQueue.main.async { [weak self] in self?.och(Sayt.bosh) } }
        return
      }
      decisionHandler(action.shouldPerformDownload ? .download : .allow)
      return
    }

    if let f = action.targetFrame, !f.isMainFrame, sxema == "https" { decisionHandler(.allow); return }
    decisionHandler(.cancel)
    tashqi(url)
  }

  func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
               decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
    if let r = response.response as? HTTPURLResponse,
       let cd = r.value(forHTTPHeaderField: "Content-Disposition"), cd.lowercased().hasPrefix("attachment") {
      decisionHandler(.download)
      return
    }
    decisionHandler(response.canShowMIMEType ? .allow : .download)
  }

  func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
    yuklashQabul(download)
  }

  func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
    yuklashQabul(download)
  }

  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    if let u = webView.url, Sayt.ichki(u) { oxirgiManzil = u }
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    xato.isHidden = true
    chizildi()
    urinish = 0
    qaytaIsh?.cancel()
    oxirgiUsulPost = false
    if let u = webView.url, Sayt.ichki(u) { oxirgiManzil = u; oxirgiYaxshi = u }

    if !(webView.url?.path.contains("/qongiroq/") ?? false) { UIApplication.shared.isIdleTimerDisabled = false }
    sahifaRanginiOl()
    yozuvniOl()
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
    xatoBolsa(error)
  }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    xatoBolsa(error)
  }

  private func xatoBolsa(_ error: Error) {
    let e = error as NSError

    if e.domain == NSURLErrorDomain && e.code == NSURLErrorCancelled { return }
    if e.domain == "WebKitErrorDomain" && (e.code == 102 || e.code == 204) { return }
    guard e.domain == NSURLErrorDomain else { return }

    let kechikishlar: [Double] = [0.7, 1.5, 3, 6]
    let soniya: Double = !tarmoqBor ? 15 : (urinish < kechikishlar.count ? kechikishlar[urinish] : 15)
    urinish += 1
    xato.holat = !tarmoqBor ? .internetYoq : (urinish <= 2 ? .ulanmoqda : .saytOchilmadi)
    xato.isHidden = false
    chizildi()
    rejala(soniya)
  }

  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {

    UIApplication.shared.isIdleTimerDisabled = false
    ochilishQoy()

    if orqada { yiqildi = true; return }
    let ketma = Date().timeIntervalSince(yiqilganVaqt) < 60
    yiqilganVaqt = Date()
    if ketma, let u = URL(string: Sayt.asos + "/yangiliklar") { och(u) } else { qaytaUrin() }
  }
}

extension Asosiy: WKUIDelegate {

  func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
               for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
    if let url = action.request.url {
      if Sayt.ichki(url) { webView.load(action.request) } else { tashqi(url) }
    }
    return nil
  }

  func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
               initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
               decisionHandler: @escaping (WKPermissionDecision) -> Void) {
    let h = origin.host.lowercased()
    decisionHandler(h == Sayt.host || h.hasSuffix("." + Sayt.host) ? .grant : .deny)
  }

  func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
               initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
    let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
    a.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
    if !korsat(a) { completionHandler() }
  }

  func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
               initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
    let a = UIAlertController(title: nil, message: message, preferredStyle: .alert)
    a.addAction(UIAlertAction(title: Matn.bekor, style: .cancel) { _ in completionHandler(false) })
    a.addAction(UIAlertAction(title: Matn.ha, style: .default) { _ in completionHandler(true) })
    if !korsat(a) { completionHandler(false) }
  }

  func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?,
               initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (String?) -> Void) {
    let a = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
    a.addTextField { $0.text = defaultText }
    a.addAction(UIAlertAction(title: Matn.bekor, style: .cancel) { _ in completionHandler(nil) })
    a.addAction(UIAlertAction(title: "OK", style: .default) { [weak a] _ in completionHandler(a?.textFields?.first?.text) })
    if !korsat(a) { completionHandler(nil) }
  }

  fileprivate func korsat(_ a: UIAlertController) -> Bool {
    guard presentedViewController == nil, viewIfLoaded?.window != nil else { return false }
    present(a, animated: true)
    return true
  }
}

extension Asosiy: WKDownloadDelegate {
  func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String,
                completionHandler: @escaping (URL?) -> Void) {
    let papka = FileManager.default.temporaryDirectory
      .appendingPathComponent("yuklash", isDirectory: true)
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: papka, withIntermediateDirectories: true)
    } catch {
      completionHandler(nil)
      return
    }
    var nom = (suggestedFilename as NSString).lastPathComponent
    if nom.isEmpty || nom == "." || nom == ".." { nom = "fayl" }
    let manzil = papka.appendingPathComponent(nom)
    yuklashlar[ObjectIdentifier(download)] = manzil
    completionHandler(manzil)
  }

  func downloadDidFinish(_ download: WKDownload) {
    let galereya = galereyaga.remove(ObjectIdentifier(download)) != nil
    guard let fayl = yuklashlar.removeValue(forKey: ObjectIdentifier(download)) else { return }
    guard galereya, let tur = Galereya.turi(fayl) else { if galereya { galereyaNatija(false, "ulash") }; ulash(fayl); return }
    Galereya.qoy(fayl, tur) { [weak self] n in
      if n == .saqlandi {
        try? FileManager.default.removeItem(at: fayl.deletingLastPathComponent())
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        self?.galereyaNatija(true, "")
      } else {
        self?.galereyaNatija(false, "ulash")
        self?.ulash(fayl)
      }
    }
  }

  func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
    yuklashlar.removeValue(forKey: ObjectIdentifier(download))
    if galereyaga.remove(ObjectIdentifier(download)) != nil { galereyaNatija(false, "xato"); return }
    xabar(Matn.yuklanmadi)
  }
}

extension Asosiy: CNContactPickerDelegate {
  func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
    kontaktNatija((contactProperty.value as? CNPhoneNumber)?.stringValue ?? "")
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    kontaktNatija("")
  }
}

extension Asosiy: WKHTTPCookieStoreObserver {
  func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {

    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.cookieIsh?.cancel()
      let ish = DispatchWorkItem { [weak self] in self?.yozuvniOl() }
      self.cookieIsh = ish
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: ish)
      #if DEBUG
      NSLog("[shajara] tezlik: cookie o'zgardi")
      #endif
    }
  }
}

private final class ZaifKoprik: NSObject, WKScriptMessageHandler {
  weak var egasi: Asosiy?
  init(_ egasi: Asosiy) { self.egasi = egasi }
  func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
    egasi?.xabarKeldi(m)
  }
}

extension UIColor {

  convenience init?(cssRgb s: String) {
    let raqamlar = s.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
      .filter { !$0.isEmpty }.compactMap { Double($0) }
    guard s.hasPrefix("rgb"), raqamlar.count >= 3 else { return nil }
    if raqamlar.count >= 4 && raqamlar[3] < 0.5 { return nil }
    self.init(red: raqamlar[0] / 255, green: raqamlar[1] / 255, blue: raqamlar[2] / 255, alpha: 1)
  }

  var yorugmi: Bool {
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    getRed(&r, green: &g, blue: &b, alpha: &a)
    return 0.299 * r + 0.587 * g + 0.114 * b > 0.5
  }
}
