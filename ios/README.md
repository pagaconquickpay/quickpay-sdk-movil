# QuickPay Checkout para iOS (Swift Package `QuickPayCheckout`)

Abre la página de pago de QuickPay en **ASWebAuthenticationSession** (Safari del sistema, nunca
WebView) y devuelve cómo terminó.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor.

**Beta (0.1.0).** Probado en apps nuevas, instalado desde GitHub, con una página de pago simulada en un simulador de iPhone.
Todavía sin cobros reales en una app en producción.

## Instalación

Xcode › File › Add Package Dependencies… › `https://github.com/pagaconquickpay/quickpay-sdk-movil` ›
versión `0.1.0` › producto `QuickPayCheckout`. O en tu `Package.swift`:

```swift
.package(url: "https://github.com/pagaconquickpay/quickpay-sdk-movil.git", from: "0.1.0")
// en el target: .product(name: "QuickPayCheckout", package: "quickpay-sdk-movil")
```

iOS 13 o más nuevo; Xcode 15.3 o más nuevo. No está en CocoaPods.

## Registrar el esquema

En `Info.plist` (el mismo esquema de `app_return_url`):

```xml
<key>CFBundleURLTypes</key>
<array><dict>
  <key>CFBundleURLSchemes</key><array><string>miapp</string></array>
</dict></array>
```

## Uso

```swift
import QuickPayCheckout

let r = try await QuickPayCheckout.pagar(url: urlDelEnlace, esquema: "miapp")
if r.estado == .pagado { mostrarConfirmando(r.linkId) } // confirma en TU servidor
```

- `QuickPayCheckout.cerrar()` cierra la hoja; `pagar` termina con `.cancelado`.
- La sesión sigue abierta si la persona va a la app del banco y vuelve. Si iOS cerró la app, la
  vuelta se pierde: consulta tu servidor al volver.
- **Aviso de iOS:** antes de abrir la hoja, iOS muestra «“TuApp” quiere utilizar “…” para iniciar
  sesión». Lo pone el sistema; nadie tiene que iniciar sesión. Para quitarlo: `pagar(url: …, esquema: …, sesionPrivada: true)`.
  A cambio, la página no recuerda el teléfono, el documento ni el nombre de quien paga, y hay que
  escribirlos en cada pago. El cobro y el resultado no cambian.
- Si tu app recibe `miapp://quickpay?…` por su cuenta: `ResultadoPago.desdeUrl(url, esquema: "miapp")`.

## Pruebas

```bash
swift test   # en una Mac, desde la raíz del repositorio; corre los casos de pruebas/vectores.json
```

## Problemas

Cuéntanos qué pasó en los [issues del repositorio](https://github.com/pagaconquickpay/quickpay-sdk-movil/issues)
(versión del SDK, teléfono y sistema) o por el [WhatsApp de soporte de QuickPay](https://wa.me/584128220232).
Nunca pegues tu llave ni datos de quien paga.

Licencia MIT.
