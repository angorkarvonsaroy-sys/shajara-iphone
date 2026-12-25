import UIKit
import WebKit
@main class D: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    let w = UIWindow(frame: UIScreen.main.bounds); w.rootViewController = K(); w.makeKeyAndVisible(); window = w; return true
  }
}
class K: UIViewController, WKUIDelegate {
  var v: WKWebView!
  override func viewDidLoad() {
    let c = WKWebViewConfiguration(); c.allowsInlineMediaPlayback = true; c.mediaTypesRequiringUserActionForPlayback = []
    v = WKWebView(frame: view.bounds, configuration: c); v.autoresizingMask = [.flexibleWidth, .flexibleHeight]; v.uiDelegate = self; view.addSubview(v)
    v.load(URLRequest(url: URL(string: "http://localhost:4177/boshi")!))
  }
  func webView(_ w: WKWebView, requestMediaCapturePermissionFor o: WKSecurityOrigin, initiatedByFrame f: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) { decisionHandler(.grant) }
}
