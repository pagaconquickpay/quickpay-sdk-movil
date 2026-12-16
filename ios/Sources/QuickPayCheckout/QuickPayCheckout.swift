#if canImport(AuthenticationServices) && (os(iOS) || os(macOS))
import AuthenticationServices
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Abre la página de pago de QuickPay en ASWebAuthenticationSession (Safari del sistema; nunca
/// WebView: la app no puede leer lo que la persona escribe, incluida la clave del banco).
///
/// ```swift
/// let r = try await QuickPayCheckout.pagar(url: urlDelEnlace, esquema: "miapp")
/// if r.estado == .pagado { /* muestra «confirmando…» y pregúntale a TU servidor */ }
/// ```
@MainActor
public final class QuickPayCheckout: NSObject, ASWebAuthenticationPresentationContextProviding {
    private static var actual: QuickPayCheckout?

    private var sesion: ASWebAuthenticationSession?
    /// Se reanuda una sola vez: el primero entre el completionHandler y `cerrar()` la pone en nil.
    private var continuacion: CheckedContinuation<URL?, Error>?

    /// Abre la hoja y espera. La sesión sigue viva si la persona sale a la app del banco y vuelve.
    public static func pagar(url: URL, esquema: String, sesionPrivada: Bool = false) async throws -> ResultadoPago {
        guard let u = Validacion.urlValida(url.absoluteString) else {
            throw QuickPayCheckoutError.argumentoInvalido("La url de pago debe ser https.")
        }
        guard Validacion.esquemaValido(esquema) else {
            throw QuickPayCheckoutError.argumentoInvalido("Esquema inválido.")
        }
        guard actual == nil else { throw QuickPayCheckoutError.enCurso }
        let flujo = QuickPayCheckout()
        actual = flujo
        defer { actual = nil }
        let vuelta = try await flujo.abrir(u, esquema: esquema, sesionPrivada: sesionPrivada)
        return ResultadoPago.desdeUrl(vuelta?.absoluteString, esquema: esquema)
    }

    /// Variante con texto: valida la url antes de abrir.
    public static func pagar(url: String, esquema: String, sesionPrivada: Bool = false) async throws -> ResultadoPago {
        guard let u = Validacion.urlValida(url) else {
            throw QuickPayCheckoutError.argumentoInvalido("La url de pago debe ser https.")
        }
        return try await pagar(url: u, esquema: esquema, sesionPrivada: sesionPrivada)
    }

    /// Cierra la hoja si está abierta (p. ej. tu servidor ya vio el cobro confirmado). `pagar`
    /// termina con `.cancelado`.
    public static func cerrar() {
        guard let flujo = actual else { return }
        flujo.sesion?.cancel()
        // Apple no documenta que cancel() llame al completionHandler: terminamos nosotros.
        flujo.reanudar(.success(nil))
    }

    private func reanudar(_ resultado: Result<URL?, Error>) {
        guard let c = continuacion else { return }
        continuacion = nil
        sesion = nil
        c.resume(with: resultado)
    }

    private func abrir(_ url: URL, esquema: String, sesionPrivada: Bool) async throws -> URL? {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<URL?, Error>) in
            continuacion = cont
            let alTerminar: (URL?, Error?) -> Void = { [weak self] vuelta, error in
                let resultado: Result<URL?, Error>
                if let vuelta = vuelta {
                    resultado = .success(vuelta)
                } else if let e = error as? ASWebAuthenticationSessionError, e.code == .canceledLogin {
                    resultado = .success(nil)
                } else {
                    resultado = .failure(QuickPayCheckoutError.sesion(error?.localizedDescription ?? "desconocido"))
                }
                Task { @MainActor [weak self] in self?.reanudar(resultado) }
            }
            let s: ASWebAuthenticationSession
            if #available(iOS 17.4, macOS 14.4, *) {
                s = ASWebAuthenticationSession(url: url, callback: .customScheme(esquema), completionHandler: alTerminar)
            } else {
                s = ASWebAuthenticationSession(url: url, callbackURLScheme: esquema, completionHandler: alTerminar)
            }
            s.presentationContextProvider = self
            // false: comparte el navegador con Safari y la página recuerda los datos de quien paga; iOS muestra
            // antes el aviso «… quiere utilizar … para iniciar sesión». true: sin aviso y sin recordar (KAN-359).
            s.prefersEphemeralWebBrowserSession = sesionPrivada
            sesion = s
            if !s.start() {
                reanudar(.failure(QuickPayCheckoutError.noInicio))
            }
        }
    }

    nonisolated public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            #if canImport(UIKit)
            let ventanas = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
            return ventanas.first { $0.isKeyWindow } ?? ventanas.first ?? ASPresentationAnchor()
            #else
            return NSApplication.shared.keyWindow ?? ASPresentationAnchor()
            #endif
        }
    }
}
#endif
