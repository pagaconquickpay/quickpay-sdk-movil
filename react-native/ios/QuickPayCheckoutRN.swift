import AuthenticationServices
import Foundation
import React
import UIKit

/// Puente React Native ↔ ASWebAuthenticationSession. Devuelve a JS la URL de vuelta cruda (o nil
/// si la persona cerró la hoja); la interpreta `desdeUrl` en TS. Nunca WebView.
@objc(QuickPayCheckout)
class QuickPayCheckoutRN: NSObject, ASWebAuthenticationPresentationContextProviding {
  private var sesion: ASWebAuthenticationSession?
  private var resolver: RCTPromiseResolveBlock?
  private var rechazar: RCTPromiseRejectBlock?

  @objc static func requiresMainQueueSetup() -> Bool { true }
  @objc var methodQueue: DispatchQueue { .main }

  @objc(pagar:esquema:sesionPrivada:resolver:rechazar:)
  func pagar(_ texto: String, esquema: String, sesionPrivada: Bool,
             resolver: @escaping RCTPromiseResolveBlock, rechazar: @escaping RCTPromiseRejectBlock) {
    guard let url = URL(string: texto), url.scheme == "https", let h = url.host, !h.isEmpty else {
      rechazar("argumento_invalido", "La url de pago debe ser https.", nil); return
    }
    guard QuickPayCheckoutRN.esquemaValido(esquema) else {
      rechazar("argumento_invalido", "Esquema inválido.", nil); return
    }
    guard self.resolver == nil else { rechazar("en_curso", "Ya hay un pago abierto.", nil); return }

    let alTerminar: (URL?, Error?) -> Void = { [weak self] vuelta, error in
      DispatchQueue.main.async { self?.terminar(vuelta, error) }
    }
    let s: ASWebAuthenticationSession
    if #available(iOS 17.4, *) {
      s = ASWebAuthenticationSession(url: url, callback: .customScheme(esquema), completionHandler: alTerminar)
    } else {
      s = ASWebAuthenticationSession(url: url, callbackURLScheme: esquema, completionHandler: alTerminar)
    }
    s.presentationContextProvider = self
    // false: comparte el navegador con Safari y la página recuerda los datos de quien paga; iOS muestra
    // antes el aviso «… quiere utilizar … para iniciar sesión». true: sin aviso y sin recordar (KAN-359).
    s.prefersEphemeralWebBrowserSession = sesionPrivada
    sesion = s
    self.resolver = resolver
    self.rechazar = rechazar
    if !s.start() {
      limpiar()
      rechazar("no_inicio", "No se pudo abrir la hoja de pago.", nil)
    }
  }

  @objc(cerrar:rechazar:)
  func cerrar(_ resolver: RCTPromiseResolveBlock, rechazar: RCTPromiseRejectBlock) {
    // Apple no documenta que cancel() llame al completionHandler: terminamos nosotros como
    // «cancelado». Si el handler llega después, `terminar` lo ignora.
    sesion?.cancel()
    if let ok = self.resolver {
      limpiar()
      ok(nil)
    }
    resolver(nil)
  }

  /// En iOS la vuelta solo llega mientras la sesión vive: no hay resultados tardíos.
  @objc(tomarPendiente:rechazar:)
  func tomarPendiente(_ resolver: RCTPromiseResolveBlock, rechazar: RCTPromiseRejectBlock) {
    resolver(nil)
  }

  @objc func addListener(_ evento: String) {}
  @objc func removeListeners(_ cuantos: Double) {}

  private func terminar(_ vuelta: URL?, _ error: Error?) {
    guard let ok = resolver, let mal = rechazar else { return }
    limpiar()
    if let vuelta = vuelta {
      ok(vuelta.absoluteString)
    } else if let e = error as? ASWebAuthenticationSessionError, e.code == .canceledLogin {
      ok(nil)
    } else {
      mal("error_sesion", error?.localizedDescription ?? "Error de la sesión.", error)
    }
  }

  private func limpiar() {
    sesion = nil
    resolver = nil
    rechazar = nil
  }

  static func esquemaValido(_ e: String) -> Bool {
    guard e != "http", e != "https", let primero = e.unicodeScalars.first,
          ("a"..."z").contains(primero) else { return false }
    let permitidos = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789+.-")
    return e.unicodeScalars.allSatisfy { permitidos.contains($0) }
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let ventanas = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return ventanas.first { $0.isKeyWindow } ?? ventanas.first ?? ASPresentationAnchor()
  }
}
