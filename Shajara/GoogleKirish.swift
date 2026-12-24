import AuthenticationServices
import UIKit

@MainActor
final class GoogleKirish: NSObject, ASWebAuthenticationPresentationContextProviding {
  static let sxema = "uz.abrorxatib.shajara"
  private var seans: ASWebAuthenticationSession?
  private weak var oyna: UIWindow?

  func och(_ manzil: String, oyna: UIWindow?, tugadi: @escaping (_ token: String, _ xato: String) -> Void) {
    guard seans == nil else { return }
    guard let url = GoogleKirish.googlemi(manzil) else { tugadi("", "xato"); return }
    self.oyna = oyna
    let s = ASWebAuthenticationSession(url: url, callbackURLScheme: GoogleKirish.sxema) { [weak self] javob, xato in
      DispatchQueue.main.async {
        self?.seans = nil
        let q = javob.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        let ol = { (n: String) in q.first { $0.name == n }?.value ?? "" }
        if !ol("id_token").isEmpty { tugadi(ol("id_token"), ""); return }
        let yopdi = (xato as? ASWebAuthenticationSessionError)?.code == .canceledLogin || ol("error") == "access_denied"
        tugadi("", yopdi ? "bekor" : "xato")
      }
    }
    s.presentationContextProvider = self
    seans = s
    if !s.start() { seans = nil; tugadi("", "xato") }
  }

  private static func googlemi(_ m: String) -> URL? {
    guard m.hasPrefix("https://accounts.google.com/") else { return nil }
    #if DEBUG

    if Asosiy.sinovBormi("-google-soxta") {
      let st = URLComponents(string: m)?.queryItems?.first { $0.name == "state" }?.value ?? ""
      return URL(string: Sayt.asos + "/kirish/google/qayt#state=" + st + "&id_token=soxta.soxta.soxta")
    }

    if Sayt.host == "localhost" { return URL(string: m.replacingOccurrences(of: "https://accounts.google.com/", with: "http://localhost:4101/")) }
    #endif
    return URL(string: m)
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { oyna ?? ASPresentationAnchor() }
}
