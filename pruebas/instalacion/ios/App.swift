import QuickPayCheckout
import SwiftUI

@main
struct TiendaApp: App {
    var body: some Scene { WindowGroup { Pantalla() } }
}

struct Pantalla: View {
    @State private var texto = "sin resultado"

    var body: some View {
        VStack(spacing: 30) {
            Text(texto)
            Button("Pagar pagado") { pagar("pagado") }
            Button("Pagar rechazado") { pagar("rechazado", privada: true) }
            Button("Pagar y cerrar sola") {
                pagar("pagado", privada: true)
                Task { try? await Task.sleep(nanoseconds: 40_000_000_000); QuickPayCheckout.cerrar() }
            }
        }
    }

    private func pagar(_ ruta: String, privada: Bool = false) {
        texto = "esperando"
        Task {
            do {
                let r = try await QuickPayCheckout.pagar(url: "https://localhost:8443/\(ruta)", esquema: "quickpayprueba", sesionPrivada: privada)
                texto = "resultado=\(r.estado.rawValue) ref=\(r.referencia ?? "null") link=\(r.linkId ?? "null")"
            } catch { texto = "error=\(error)" }
        }
    }
}
