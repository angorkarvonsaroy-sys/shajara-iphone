import XCTest

final class ZoomSinov: XCTestCase {
  func testZoom() throws {
    let e = ProcessInfo.processInfo.environment
    guard let raqam = e["ZOOM"] else { throw XCTSkip("faqat suhbat paytida") }
    let ish = e["ISH"] ?? "/tmp/sinov"
    continueAfterFailure = false
    let a = XCUIApplication(bundleIdentifier: "uz.abrorxatib.shajara")
    a.launchArguments = ["-server", "http://localhost:4100", "-kirish", "sinov", "-sinov-qongiroq", raqam]
    a.launch()
    let z = a.buttons["Yaqinlashtirish"]
    let rasm = { (n: String) in try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(ish)/\(n).png")) }
    let son = { () -> Double in Double((z.value as? String ?? "").replacingOccurrences(of: "×", with: "").replacingOccurrences(of: ",", with: ".")) ?? 0 }
    XCTAssertTrue(z.waitForExistence(timeout: 90), a.debugDescription)
    Thread.sleep(forTimeInterval: 6)
    XCTAssertEqual(son(), 1)
    _ = rasm("zoom-1")
    for kerak in [2.0, 3, 1, 2] {
      z.tap()
      Thread.sleep(forTimeInterval: 2)
      XCTAssertEqual(son(), kerak)
      _ = rasm("zoom-tugma-\(Int(kerak))")
    }
    a.pinch(withScale: 2, velocity: 2)
    Thread.sleep(forTimeInterval: 2)
    let katta = son()
    XCTAssertGreaterThan(katta, 2.3)
    _ = rasm("zoom-barmoq")
    a.pinch(withScale: 0.3, velocity: -2)
    Thread.sleep(forTimeInterval: 2)
    XCTAssertLessThan(son(), katta - 0.5)
    z.tap()
    Thread.sleep(forTimeInterval: 1)
    if son() == 1 { z.tap(); Thread.sleep(forTimeInterval: 1) }
    XCTAssertGreaterThan(son(), 1)
    a.buttons["Kamerani almashtirish"].tap()
    Thread.sleep(forTimeInterval: 2)
    XCTAssertEqual(son(), 1, "kamera almashsa yana 1")
    z.tap()
    a.buttons["Kamerani o‘chirish"].tap()
    Thread.sleep(forTimeInterval: 1)
    XCTAssertFalse(z.exists, "kamera o'chiq — tugma yo'q")
    a.buttons["Kamerani yoqish"].tap()
    XCTAssertTrue(z.waitForExistence(timeout: 10))
    Thread.sleep(forTimeInterval: 1)
    XCTAssertEqual(son(), 1)
    a.buttons["Ovozsiz"].tap()
    a.buttons["Tugatish"].tap()
  }
}
