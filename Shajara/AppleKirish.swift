import AuthenticationServices
import UIKit

@MainActor
final class AppleKirish: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
  static let bor = Bundle.main.url(forResource: "apple-kirish", withExtension: "txt") != nil
  private var tugadi: ((_ token: String, _ xato: String) -> Void)?
  private weak var oyna: UIWindow?

  func och(_ nonce: String, oyna: UIWindow?, tugadi: @escaping (_ token: String, _ xato: String) -> Void) {
    guard self.tugadi == nil else { return }
    guard AppleKirish.bor, !nonce.isEmpty, nonce.count <= 100 else { tugadi("", "xato"); return }
    self.oyna = oyna
    self.tugadi = tugadi
    let s = ASAuthorizationAppleIDProvider().createRequest()
    s.requestedScopes = []
    s.nonce = nonce
    let c = ASAuthorizationController(authorizationRequests: [s])
    c.delegate = self
    c.presentationContextProvider = self
    c.performRequests()
  }

  private func natija(_ token: String, _ xato: String) {
    let t = tugadi
    tugadi = nil
    t?(token, xato)
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
    let d = (authorization.credential as? ASAuthorizationAppleIDCredential)?.identityToken
    let token = d.flatMap { String(data: $0, encoding: .utf8) } ?? ""
    natija(token, token.isEmpty ? "xato" : "")
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
    natija("", (error as? ASAuthorizationError)?.code == .canceled ? "bekor" : "xato")
  }

  func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor { oyna ?? ASPresentationAnchor() }
}
