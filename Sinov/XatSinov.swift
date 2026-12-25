import XCTest

final class XatSinov: XCTestCase {
  private let ish = ProcessInfo.processInfo.environment["ISH"] ?? "/tmp/sinov"
  override func setUp() { continueAfterFailure = true }
  private func rasm(_ nom: String) {
    try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: ish + "/" + nom + ".png"))
  }
  private func qayd(_ m: String) {
    var r = URLRequest(url: URL(string: "http://localhost:4100/log")!); r.httpMethod = "POST"; r.httpBody = ("== " + m).data(using: .utf8)
    let k = expectation(description: m); URLSession.shared.dataTask(with: r) { _, _, _ in k.fulfill() }.resume(); wait(for: [k], timeout: 10)
  }
  private func och() -> XCUIApplication {
    let a = XCUIApplication(bundleIdentifier: "uz.abrorxatib.shajara")
    a.launchArguments = ["-server", "http://localhost:4100", "-kirish", "sinov", "-ochish", "http://localhost:4100/xat"]
    a.launch()
    XCTAssertTrue(a.webViews.buttons["mikrofon"].firstMatch.waitForExistence(timeout: 90), a.debugDescription)
    sleep(2)
    return a
  }
  private func nuqta(_ a: XCUIApplication, _ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
    a.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
  }
  func testXat() {
    var a = och()
    func joy(_ s: String) -> CGRect { a.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", s)).firstMatch.frame }
    rasm("x1")
    let u = joy("29-xat"), m = joy("30-xat"), r = a.webViews.images["rasm27"].firstMatch.frame
    qayd("ushlash: kelgan xat \(u)"); nuqta(a, u.midX, u.midY).press(forDuration: 1.2); sleep(1); rasm("x2")
    let j = a.webViews.buttons["Javob berish"].firstMatch
    qayd("menyu turibdimi \(j.exists)"); if j.exists { j.tap(); sleep(1) }
    qayd("ushlash: rasm \(r)"); nuqta(a, r.midX, r.midY).press(forDuration: 1.4); sleep(1); rasm("x3")
    qayd("menyu turibdimi \(j.exists)"); if j.exists { j.tap(); sleep(1) }
    qayd("chapga surish"); nuqta(a, u.midX, u.midY).press(forDuration: 0.05, thenDragTo: nuqta(a, u.midX - 95, u.midY)); sleep(1)
    qayd("o'ngga surish"); nuqta(a, u.midX, u.midY).press(forDuration: 0.05, thenDragTo: nuqta(a, u.midX + 95, u.midY)); sleep(1)
    qayd("o'z xatim chapga"); nuqta(a, m.midX, m.midY).press(forDuration: 0.05, thenDragTo: nuqta(a, m.midX - 95, m.midY)); sleep(1)
    qayd("chap chetdan o'ngga (30 px)"); nuqta(a, 30, u.midY).press(forDuration: 0.05, thenDragTo: nuqta(a, 130, u.midY)); sleep(1)
    qayd("yuqoriga varaqlash"); nuqta(a, u.midX, u.midY - 200).press(forDuration: 0.05, thenDragTo: nuqta(a, u.midX + 10, u.midY)); sleep(2); rasm("x4")
    let t = a.webViews.buttons["mikrofon"].firstMatch.frame
    qayd("mikrofonni bosib turish"); nuqta(a, t.midX, t.midY).press(forDuration: 4); sleep(8); rasm("x5")
    qayd("tepaga surib qulflash"); nuqta(a, t.midX, t.midY).press(forDuration: 1.5, thenDragTo: nuqta(a, t.midX, t.midY - 100)); sleep(3); rasm("x6")
    qayd("qulfda yuborish"); nuqta(a, t.midX, t.midY).tap(); sleep(8)
    a.terminate(); qayd("qayta ochish"); a = och()
  }
}
