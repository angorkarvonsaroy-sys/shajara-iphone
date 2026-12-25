import XCTest

/// Tugmadan tepaga tez surish: tizim barmoqni o'ziga olib qo'ymaydimi.
final class BarmoqSinov: XCTestCase {
  func testSurish() {
    let a = XCUIApplication(bundleIdentifier: "uz.abrorxatib.shajara")
    a.launchArguments = ["-server", "http://localhost:4100", "-kirish", "sinov"]
    a.launch()
    let b = a.webViews.buttons["mikrofon"].firstMatch
    XCTAssertTrue(b.waitForExistence(timeout: 90))
    sleep(2)
    let f = b.frame
    func n(_ dx: CGFloat, _ dy: CGFloat) -> XCUICoordinate { a.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX + dx, dy: f.midY + dy)) }
    for (ms, dy, tez) in [(0.0, -90.0, XCUIGestureVelocity.fast), (0.0, -90, .default), (0.0, -45, .fast), (0.05, -160, .fast), (0.0, -300, .fast), (0.4, -90, .default)] {
      n(0, 0).press(forDuration: ms, thenDragTo: n(0, CGFloat(dy)), withVelocity: tez, thenHoldForDuration: 0)
      sleep(1)
      XCTAssertEqual(a.state, .runningForeground)
    }
    XCTAssertTrue(b.exists)
  }
}
