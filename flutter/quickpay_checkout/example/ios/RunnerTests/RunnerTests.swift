import XCTest

@testable import quickpay_checkout

class RunnerTests: XCTestCase {
  func testEsquemaValido() {
    XCTAssertTrue(QuickPayCheckoutPlugin.esquemaValido("quickpayejemplo"))
    XCTAssertFalse(QuickPayCheckoutPlugin.esquemaValido("https"))
    XCTAssertFalse(QuickPayCheckoutPlugin.esquemaValido("MiApp"))
  }
}
