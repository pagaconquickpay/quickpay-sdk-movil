import Foundation

/// Cómo terminó la página de pago, según lo que ella misma informó al volver a la app.
public enum EstadoPago: String, Sendable {
    /// La página dice que se cobró. Confírmalo en tu servidor antes de entregar.
    case pagado
    case rechazado
    case vencido
    /// La persona cerró la hoja (o la app la cerró con `QuickPayCheckout.cerrar()`).
    case cancelado
    /// Estado fuera de la lista cerrada: consulta tu servidor.
    case desconocido
}

/// Resultado del pago. Solo para la interfaz: la confirmación del cobro es el webhook o
/// `GET /switch/v1/links/:id` desde tu servidor.
public struct ResultadoPago: Equatable, Sendable {
    public let estado: EstadoPago
    public let referencia: String?
    public let linkId: String?

    public init(estado: EstadoPago, referencia: String? = nil, linkId: String? = nil) {
        self.estado = estado
        self.referencia = referencia
        self.linkId = linkId
    }

    public static let cancelado = ResultadoPago(estado: .cancelado)

    /// Largo máximo aceptado para referencia y link_id; lo que pase se descarta.
    public static let largoMaximo = 128

    private static let estados: [String: EstadoPago] = [
        "pagado": .pagado, "rechazado": .rechazado, "vencido": .vencido, "cancelado": .cancelado,
    ]

    /// Interpreta `<esquema>://quickpay?estado=…&referencia=…&link_id=…`. `nil` = la hoja se
    /// cerró sin volver (cancelado). Otro esquema u otro host, o un estado fuera de la lista
    /// cerrada = `.desconocido`. Úsalo también si tu app recibe `<esquema>://quickpay` por su
    /// cuenta (ver README).
    public static func desdeUrl(_ url: String?, esquema: String) -> ResultadoPago {
        guard let url = url else { return .cancelado }
        guard let c = URLComponents(string: url),
              let scheme = c.scheme, scheme.lowercased() == esquema.lowercased(),
              let host = c.host, host.lowercased() == "quickpay" else {
            return ResultadoPago(estado: .desconocido)
        }
        func primero(_ nombre: String) -> String? {
            c.queryItems?.first(where: { $0.name == nombre })?.value
        }
        return ResultadoPago(
            estado: primero("estado").flatMap { estados[$0] } ?? .desconocido,
            referencia: limpio(primero("referencia")),
            linkId: limpio(primero("link_id"))
        )
    }

    private static func limpio(_ v: String?) -> String? {
        guard let t = v?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty,
              t.utf16.count <= largoMaximo else { return nil }
        // Caracteres de control: nadie legítimo los manda y se verían raros en pantalla.
        if t.unicodeScalars.contains(where: { $0.value < 0x20 || $0.value == 0x7f }) { return nil }
        return t
    }
}

/// Error al abrir la hoja de pago.
public enum QuickPayCheckoutError: Error, Equatable {
    /// La url no es https o el esquema no es válido.
    case argumentoInvalido(String)
    /// Ya hay una hoja de pago abierta.
    case enCurso
    /// El sistema no pudo abrir la hoja.
    case noInicio
    /// Otro error de la sesión.
    case sesion(String)
}

enum Validacion {
    static func urlValida(_ texto: String) -> URL? {
        guard let u = URL(string: texto), u.scheme == "https", let h = u.host, !h.isEmpty else { return nil }
        return u
    }

    static func esquemaValido(_ e: String) -> Bool {
        guard e != "http", e != "https", let primero = e.unicodeScalars.first,
              ("a"..."z").contains(primero) else { return false }
        let permitidos = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789+.-")
        return e.unicodeScalars.allSatisfy { permitidos.contains($0) }
    }
}
