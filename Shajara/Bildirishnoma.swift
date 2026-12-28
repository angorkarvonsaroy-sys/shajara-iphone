import UIKit
import UserNotifications

enum Bildirishnoma {

  private(set) static var ruxsat = false
  private(set) static var aniqlandi = false

  static func yangila(_ keyin: (() -> Void)? = nil) {
    UNUserNotificationCenter.current().getNotificationSettings { s in
      let bor = [.authorized, .provisional, .ephemeral].contains(s.authorizationStatus)
      DispatchQueue.main.async {
        let ozgardi = !aniqlandi || bor != ruxsat
        ruxsat = bor
        aniqlandi = true
        if ozgardi {
          Asosiy.nusxa?.ruxsatOzgardi()
          Belgi.tekshir()
        }
        keyin?()
      }
    }
  }

  static func sora() {
    UNUserNotificationCenter.current().getNotificationSettings { s in
      DispatchQueue.main.async {
        if s.authorizationStatus == .notDetermined {
          UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { bor, _ in

            if bor { OvozYoli.ruxsatSora { _ in } }
            yangila()
          }
        } else if s.authorizationStatus == .denied {
          var manzil = UIApplication.openSettingsURLString
          if #available(iOS 16.0, *) { manzil = UIApplication.openNotificationSettingsURLString }
          if let u = URL(string: manzil) { UIApplication.shared.open(u) }
        }
      }
    }
  }

  static func tozala() {
    UNUserNotificationCenter.current().removeAllDeliveredNotifications()
    UIApplication.shared.applicationIconBadgeNumber = 0
  }

  fileprivate static let ohangId = "ohang"
  static func ohang() {
    let c = UNMutableNotificationContent()
    c.sound = .default
    UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: ohangId, content: c, trigger: nil)) { x in
      if let x = x { NSLog("[shajara] ohang: \(x)") }
    }
  }

  static func xatOl(_ kimdan: String, _ keyin: @escaping () -> Void) {
    let m = UNUserNotificationCenter.current()
    m.getDeliveredNotifications { r in
      m.removeDeliveredNotifications(withIdentifiers: r.filter { $0.request.content.threadIdentifier == "xat-\(kimdan)" }.map { $0.request.identifier })
      DispatchQueue.main.async(execute: keyin)
    }
  }

  static func sahifa(_ info: [AnyHashable: Any]) -> URL? {
    guard let yol = info["yol"] as? String,
          yol.range(of: "^/(?:[A-Za-z0-9][A-Za-z0-9/_-]{0,150})?(?:#[A-Za-z0-9_-]{1,60})?$", options: .regularExpression) != nil else { return nil }
    return URL(string: Sayt.asos + yol)
  }
}

extension Ilova: UNUserNotificationCenterDelegate {
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                              withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    completionHandler(notification.request.identifier == Bildirishnoma.ohangId ? [.sound] : [])
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                              withCompletionHandler completionHandler: @escaping () -> Void) {
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
       let u = Bildirishnoma.sahifa(response.notification.request.content.userInfo) { Asosiy.och(u) }
    completionHandler()
  }

  func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                   fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
    guard userInfo["tur"] as? String == "xatyoq", let k = userInfo["kimdan"] as? String else { completionHandler(.noData); return }
    Bildirishnoma.xatOl(k) { completionHandler(.newData) }
  }

  func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    Belgi.keldi("apns", deviceToken)
  }

  func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {

    NSLog("[shajara] bildirishnoma manzili olinmadi: \(error.localizedDescription)")
  }
}
