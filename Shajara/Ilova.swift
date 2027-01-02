import UIKit
import UserNotifications

enum Sayt {
  #if DEBUG

  static let asos: String = {
    let a = ProcessInfo.processInfo.arguments
    if let i = a.firstIndex(of: "-server"), i + 1 < a.count { return a[i + 1] }
    return "https://abrorxatib.uz"
  }()
  #else
  static let asos = "https://abrorxatib.uz"
  #endif
  static let host = URL(string: asos)?.host ?? "abrorxatib.uz"
  static let sxema = URL(string: asos)?.scheme ?? "https"
  static let bosh = URL(string: asos + "/")!

  static var versiya: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
  }

  static let qurilma: String = {
    var u = utsname()
    uname(&u)
    let m = withUnsafeBytes(of: &u.machine) { b in String(decoding: b.prefix { $0 != 0 }, as: UTF8.self) }
    return "Apple " + m
  }()

  static func ichki(_ url: URL?) -> Bool {
    guard let url = url, url.scheme == sxema, let h = url.host?.lowercased() else { return false }
    return h == host || h.hasSuffix("." + host)
  }
}

@main
final class Ilova: UIResponder, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    UNUserNotificationCenter.current().delegate = self

    Qongiroq.nusxa.yoq()
    if Seans.token != nil { application.registerForRemoteNotifications() }
    return true
  }

  func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
    guard identifier == FonYubor.seansNomi else { completionHandler(); return }
    FonYubor.nusxa.tizimgaAyt = completionHandler
    FonYubor.nusxa.uygondi()
  }

  func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                   options: UIScene.ConnectionOptions) -> UISceneConfiguration {
    let c = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
    c.delegateClass = Sahna.self
    return c
  }
}

final class Sahna: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?

  func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
    guard let s = scene as? UIWindowScene else { return }

    if let u = options.userActivities.first(where: { $0.activityType == NSUserActivityTypeBrowsingWeb })?.webpageURL, Sayt.ichki(u) {
      Asosiy.kutilgan = u
    } else if let r = options.notificationResponse, let u = Bildirishnoma.sahifa(r.notification.request.content.userInfo) {
      Asosiy.kutilgan = u
    }
    let w = UIWindow(windowScene: s)
    w.rootViewController = Asosiy()
    w.makeKeyAndVisible()
    window = w
  }

  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    guard userActivity.activityType == NSUserActivityTypeBrowsingWeb, let u = userActivity.webpageURL, Sayt.ichki(u) else { return }
    Asosiy.och(u)
  }

  func sceneWillEnterForeground(_ scene: UIScene) { Asosiy.nusxa?.qaytyapti() }
  func sceneDidEnterBackground(_ scene: UIScene) { Asosiy.nusxa?.orqagaKetdi() }

  func sceneDidBecomeActive(_ scene: UIScene) {
    Asosiy.nusxa?.faollashdi()
    Bildirishnoma.yangila()
    Bildirishnoma.tozala()
    Qongiroq.nusxa.ilovaFaol()
  }
}
