import AuthenticationServices
import Flutter
import UIKit

/// Puente Flutter ↔ ASWebAuthenticationSession. Devuelve a Dart la URL de vuelta cruda (o nil si
/// la persona cerró la hoja); la interpreta `ResultadoPago.desdeUrl` en Dart.
///
/// Nunca WebView: ASWebAuthenticationSession es Safari del sistema y la app no puede leer lo que
/// la persona escribe ahí. La sesión sigue viva si la persona sale a la app del banco y vuelve.
public class QuickPayCheckoutPlugin: NSObject, FlutterPlugin, ASWebAuthenticationPresentationContextProviding {
  private var sesion: ASWebAuthenticationSession?
  private var pendiente: FlutterResult?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let canal = FlutterMethodChannel(name: "com.pagaconquickpay/checkout", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(QuickPayCheckoutPlugin(), channel: canal)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "pagar":
      pagar(call.arguments as? [String: Any], result: result)
    case "cerrar":
      // Apple no documenta que cancel() llame al completionHandler: terminamos nosotros como
      // «cancelado». Si el handler llega después, `terminar` lo ignora (ya no hay pendiente).
      sesion?.cancel()
      if let r = pendiente {
        pendiente = nil
        sesion = nil
        r(nil)
      }
      result(nil)
    case "tomarPendiente":
      // En iOS la vuelta solo llega mientras la sesión vive: no hay resultados tardíos.
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func pagar(_ args: [String: Any]?, result: @escaping FlutterResult) {
    guard let texto = args?["url"] as? String, let url = URL(string: texto),
          url.scheme == "https", let host = url.host, !host.isEmpty else {
      result(FlutterError(code: "argumento_invalido", message: "La url de pago debe ser https.", details: nil))
      return
    }
    guard let esquema = args?["esquema"] as? String, QuickPayCheckoutPlugin.esquemaValido(esquema) else {
      result(FlutterError(code: "argumento_invalido", message: "Esquema inválido.", details: nil))
      return
    }
    if pendiente != nil {
      result(FlutterError(code: "en_curso", message: "Ya hay un pago abierto.", details: nil))
      return
    }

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
    s.prefersEphemeralWebBrowserSession = args?["sesionPrivada"] as? Bool ?? false
    sesion = s
    pendiente = result
    if !s.start() {
      sesion = nil
      pendiente = nil
      result(FlutterError(code: "no_inicio", message: "No se pudo abrir la hoja de pago.", details: nil))
    }
  }

  private func terminar(_ vuelta: URL?, _ error: Error?) {
    guard let r = pendiente else { return }
    pendiente = nil
    sesion = nil
    if let vuelta = vuelta {
      r(vuelta.absoluteString)
    } else if let e = error as? ASWebAuthenticationSessionError, e.code == .canceledLogin {
      r(nil)
    } else {
      r(FlutterError(code: "error_sesion", message: error?.localizedDescription, details: nil))
    }
  }

  static func esquemaValido(_ e: String) -> Bool {
    guard e != "http", e != "https", let primero = e.unicodeScalars.first,
          ("a"..."z").contains(primero) else { return false }
    let permitidos = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789+.-")
    return e.unicodeScalars.allSatisfy { permitidos.contains($0) }
  }

  public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let ventanas = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    return ventanas.first { $0.isKeyWindow } ?? ventanas.first ?? ASPresentationAnchor()
  }
}
