import XCTest

final class KlaviaturaSinov: XCTestCase {
  func testKlaviatura() throws {
    let e = ProcessInfo.processInfo.environment
    guard let usul = e["KLAV"] else { throw XCTSkip("faqat soxta server bilan") }
    let ish = e["ISH"] ?? "/tmp/sinov"
    continueAfterFailure = false
    let a = XCUIApplication(bundleIdentifier: "uz.abrorxatib.shajara")
    a.launchArguments = ["-server", "http://localhost:4100", "-kirish", "sinov", "-ochish", "http://localhost:4100/xat?u=\(usul)"] + (usul.hasPrefix("eski") ? ["-klaviatura-eski"] : [])
    a.launch()
    let rasm = { (n: String) in try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(ish)/klaviatura-\(usul)-\(n).png")) }
    for _ in 0..<12 {
      XCTAssertEqual(a.keyboards.count, 0, "ochilishda klaviatura ko'rinmasligi kerak")
      Thread.sleep(forTimeInterval: 0.25)
    }
    let k = a.textViews.firstMatch
    XCTAssertTrue(k.waitForExistence(timeout: 60), a.debugDescription)
    Thread.sleep(forTimeInterval: 1)
    let past = k.frame.maxY
    for n in 1...3 {
      k.tap()
      XCTAssertTrue(a.keyboards.firstMatch.waitForExistence(timeout: 20), "klaviatura chiqmadi")
      Thread.sleep(forTimeInterval: 2)
      _ = rasm("ochiq-\(n)")
      XCTAssertLessThanOrEqual(k.frame.maxY, a.keyboards.firstMatch.frame.minY + 3, "katak klaviatura ostida qoldi")
      XCTAssertGreaterThan(k.frame.maxY, a.keyboards.firstMatch.frame.minY - 130, "katak bilan klaviatura orasida bo'sh joy")
      a.typeText("salom")
      a.staticTexts["Yop"].firstMatch.tap()
      Thread.sleep(forTimeInterval: 2)
      XCTAssertEqual(a.keyboards.count, 0)
      XCTAssertEqual(k.frame.maxY, past, accuracy: 2, "katak joyiga qaytmadi")
    }
    _ = rasm("yopiq")
  }
}
