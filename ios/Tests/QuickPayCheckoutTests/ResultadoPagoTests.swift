import Foundation
import XCTest
@testable import QuickPayCheckout

final class ResultadoPagoTests: XCTestCase {
    /// Mismos casos que Flutter, Android y React Native: ../pruebas/vectores.json
    func testVectoresComunes() throws {
        let aqui = URL(fileURLWithPath: #filePath)
        let archivo = aqui.deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("pruebas/vectores.json")
        let json = try JSONSerialization.jsonObject(with: Data(contentsOf: archivo)) as! [String: Any]
        let casos = json["casos"] as! [[String: Any]]
        XCTAssertFalse(casos.isEmpty)
        for c in casos {
            let nombre = c["nombre"] as! String
            let r = ResultadoPago.desdeUrl(c["url"] as? String, esquema: c["esquema"] as! String)
            XCTAssertEqual(r.estado.rawValue, c["estado"] as? String, nombre)
            XCTAssertEqual(r.referencia, c["referencia"] as? String, nombre)
            XCTAssertEqual(r.linkId, c["linkId"] as? String, nombre)
        }
    }

    func testValidaEsquema() {
        XCTAssertTrue(Validacion.esquemaValido("miapp"))
        XCTAssertTrue(Validacion.esquemaValido("com.tienda-app"))
        for e in ["MiApp", "http", "https", "1app", "mi app", "", "mi_app"] {
            XCTAssertFalse(Validacion.esquemaValido(e), e)
        }
    }

    func testValidaUrl() {
        XCTAssertNotNil(Validacion.urlValida("https://pay.pagaconquickpay.com/l/lnk_1"))
        XCTAssertNil(Validacion.urlValida("http://pay.pagaconquickpay.com/l/lnk_1"))
        XCTAssertNil(Validacion.urlValida("javascript:alert(1)"))
    }
}
