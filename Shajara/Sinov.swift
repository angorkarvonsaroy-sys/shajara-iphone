#if DEBUG
import UIKit
import WebKit

private final class SinovJurnal: NSObject, WKScriptMessageHandler {
  func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) { NSLog("[shajara] hodisa: \(m.body)") }
}

extension Asosiy {
  static func sinovArgument(_ nom: String) -> String? {
    let a = ProcessInfo.processInfo.arguments
    guard let i = a.firstIndex(of: nom), i + 1 < a.count else { return nil }
    return a[i + 1]
  }

  static func sinovBormi(_ nom: String) -> Bool { ProcessInfo.processInfo.arguments.contains(nom) }

  static var sinovSkripti: String? {
    guard sinovBormi("-hodisalar") else { return nil }
    return """
      (function () {
        var t0 = Date.now();
        ['pointerdown', 'pointerup', 'pointercancel', 'lostpointercapture', 'gotpointercapture', 'touchstart', 'touchend', 'touchcancel', 'contextmenu', 'click', 'focusin', 'focusout', 'resize'].forEach(function (n) {
          (n === 'resize' ? window : document).addEventListener(n, function (e) {
            var el = e.target && e.target.closest && e.target.closest('button,textarea');
            window.webkit.messageHandlers.hodisa.postMessage((Date.now() - t0) + ' ' + n + ' id=' + (e.pointerId || (e.changedTouches && e.changedTouches.length) || '-') + ' ' + (el ? el.className || el.name : (e.target && e.target.nodeName)) + ' y=' + Math.round(e.clientY || 0) + ' h=' + innerHeight);
          }, true);
        });
      })();
      """
  }

  static func sinovSozlamasi(_ s: WKWebViewConfiguration) {
    if Sayt.host == "localhost" && !sinovBormi("-chegara") { s.limitsNavigationsToAppBoundDomains = false }
    if sinovBormi("-hodisalar") { s.userContentController.add(SinovJurnal(), name: "hodisa") }
    guard sinovBormi("-soxta-kamera") else { return }

    let kalitlar: [(String, String, Bool)] = [
      ("_setMockCaptureDevicesEnabled:", "mockCaptureDevicesEnabled", true),
      ("_setMediaCaptureRequiresSecureConnection:", "mediaCaptureRequiresSecureConnection", false),
      ("_setICECandidateFilteringEnabled:", "ICECandidateFilteringEnabled", false),
    ]
    for (usul, kalit, qiymat) in kalitlar where s.preferences.responds(to: NSSelectorFromString(usul)) {
      s.preferences.setValue(qiymat, forKey: kalit)
    }
  }

  func tashxis() {
    let js = """
    const r = { manzil: location.pathname, xavfsiz: window.isSecureContext, ua: navigator.userAgent.split(' ').slice(-2).join(' '),
      qobiq: /qobiq=ios/.test(document.cookie), kopriklar: ['ShajaraKontakt', 'ShajaraSuhbat', 'ShajaraBildirishnoma'].filter((k) => window[k]).length,
      chop: String(window.print).indexOf('chop') > 0, media: !!(navigator.mediaDevices && navigator.mediaDevices.getUserMedia),
      yozuv: window.MediaRecorder ? ['audio/mp4;codecs=mp4a.40.2', 'audio/mp4', 'video/mp4'].filter((x) => MediaRecorder.isTypeSupported(x)) : null,
      rtc: !!window.RTCPeerConnection, sw: 'serviceWorker' in navigator, google: document.body.innerHTML.indexOf('/kirish/google') >= 0,
      ornat: document.body.innerText.indexOf('Play') >= 0, eni: [document.documentElement.scrollWidth, innerWidth], ovozYoli: !!(window.ShajaraSuhbat && window.ShajaraSuhbat.ovozYoli) };
    if (r.sw) { const g = await navigator.serviceWorker.getRegistrations(); r.swSoni = g.length; r.swFaol = !!(g[0] && g[0].active); r.swBoshqaradi = !!navigator.serviceWorker.controller; r.oldindan = !!(g[0] && g[0].navigationPreload); }
    return JSON.stringify(r);
    """
    web.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { n in
      switch n {
      case .success(let x): NSLog("[shajara] tashxis: \(x)")
      case .failure(let e): NSLog("[shajara] tashxis XATO: \(e)")
      }
    }
  }

  func sinovVaqti(_ nima: String) {
    var k = kinfo_proc(), n = MemoryLayout<kinfo_proc>.stride
    var m: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    guard sysctl(&m, 4, &k, &n, nil, 0) == 0 else { return }
    let t = k.kp_proc.p_starttime
    let bosh = Double(t.tv_sec) + Double(t.tv_usec) / 1_000_000
    NSLog("[shajara] tezlik: \(nima) %.0f ms", (Date().timeIntervalSince1970 - bosh) * 1000)
  }

  func sinovYiqit() {
    guard Asosiy.sinovBormi("-sinov-yiqil") else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
      let s = NSSelectorFromString("_killWebContentProcess")
      guard let w = self?.web, w.responds(to: s) else { NSLog("[shajara] tezlik: yiqitib bo'lmadi"); return }
      w.perform(s)
      NSLog("[shajara] tezlik: sahifa jarayoni orqada to'xtatildi")
    }
  }

  private func sinovFon() {
    let js = """
    XMLHttpRequest.prototype.send = function () {};
    const b = new Uint8Array(60000); b.set([0, 0, 0, 0x1c, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d]);
    window.shNavbat.qosh({ kim: Number(location.pathname.split('/')[2]), tur: 'ovoz', soniya: 7, tolqin: '', javob: '', blob: new Blob([b], { type: 'audio/mp4' }) });
    return 'ok';
    """
    web.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { n in NSLog("[shajara] sinov: navbatga qo'yildi \(n)") }
  }

  func sinovBoshla(_ boshlash: URL) {
    let boshla = { [weak self] in
      self?.och(boshlash)
      if Asosiy.sinovBormi("-sinov-fon") { DispatchQueue.main.asyncAfter(deadline: .now() + 9) { self?.sinovFon() } }
      if Asosiy.sinovBormi("-tashxis") { DispatchQueue.main.asyncAfter(deadline: .now() + 9) { self?.tashxis() } }
      if let q = Asosiy.sinovArgument("-sinov-qongiroq") {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { Qongiroq.nusxa.sinov(id: q) }
      }
    }
    guard let token = Asosiy.sinovArgument("-kirish") else { boshla(); return }
    let ombor = web.configuration.websiteDataStore.httpCookieStore
    let xossa: (String, String) -> HTTPCookie? = { nom, qiymat in
      HTTPCookie(properties: [.name: nom, .value: qiymat, .domain: Sayt.host, .path: "/", .expires: Date().addingTimeInterval(86400)])
    }
    let cookielar = [xossa(Seans.nom, token), xossa("yozuv", Asosiy.sinovArgument("-yozuv") ?? "lotin")].compactMap { $0 }
    let guruh = DispatchGroup()
    for c in cookielar { guruh.enter(); ombor.setCookie(c) { guruh.leave() } }
    guruh.notify(queue: .main, execute: boshla)
  }
}
#endif
