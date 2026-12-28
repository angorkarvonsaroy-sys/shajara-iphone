import XCTest

final class GoogleSinov: XCTestCase {
  private let ish = ProcessInfo.processInfo.environment["ISH"] ?? "/tmp/sinov"
  private let tizim = XCUIApplication(bundleIdentifier: "com.apple.springboard")

  override func setUp() { continueAfterFailure = false }

  private func rasm(_ nom: String) {
    try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: ish + "/" + nom + ".png"))
  }

  private func och(_ qoshimcha: [String]) -> XCUIApplication {
    let a = XCUIApplication(bundleIdentifier: "uz.abrorxatib.shajara")
    a.launchArguments = ["-ochish", "https://abrorxatib.uz/yozuv/lotin?qayt=/kirish"] + qoshimcha
    a.launch()
    let tugma = a.webViews.links["Google bilan kirish"].firstMatch
    XCTAssertTrue(tugma.waitForExistence(timeout: 120), "Google tugmasi yo'q")
    rasm("1-kirish")
    Thread.sleep(forTimeInterval: 2)
    tugma.tap()
    return a
  }

  private func sorov(_ tugma: String) {
    let t = tizim.alerts.buttons[tugma]
    XCTAssertTrue(t.waitForExistence(timeout: 90), "tizim so'rovi chiqmadi")
    rasm("2-tizim-sorovi")
    t.tap()
  }

  func test1GoogleSahifasi() {
    let a = och([])
    sorov("Cancel")
    let qayta = a.webViews.links["Google sahifasini ochish"].firstMatch
    XCTAssertTrue(qayta.waitForExistence(timeout: 40))
    Thread.sleep(forTimeInterval: 1)
    qayta.tap()
    sorov("Continue")
    let google = a.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'accounts.google.com' OR value CONTAINS 'accounts.google.com' OR label CONTAINS[c] 'Sign in'")).firstMatch
    XCTAssertTrue(google.waitForExistence(timeout: 90), a.debugDescription)
    Thread.sleep(forTimeInterval: 3)
    rasm("3-google")
  }

  func test2Qaytish() {
    let a = och(["-google-soxta"])
    sorov("Continue")
    let xato = a.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Google'")).firstMatch
    let login = a.webViews.textFields.firstMatch
    XCTAssertTrue(login.waitForExistence(timeout: 90), a.debugDescription)
    XCTAssertTrue(xato.exists)
    Thread.sleep(forTimeInterval: 2)
    rasm("4-ilovaga-qaytdi")
  }
}
