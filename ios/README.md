# QuickPay Checkout para iOS (Swift Package `QuickPayCheckout`)

Abre la página de pago de QuickPay en **ASWebAuthenticationSession** (Safari del sistema, nunca
WebView) y devuelve cómo terminó.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor.

## Instalación

Xcode › File › Add Package Dependencies… › carpeta local `quickpay-sdk-movil/ios` (todavía no hay
repositorio público). iOS 13 o más nuevo; se compila con Xcode 15.3 o más nuevo.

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
- iOS muestra el aviso «“TuApp” quiere usar “…” para iniciar sesión» antes de abrir.
- Si tu app recibe `miapp://quickpay?…` por su cuenta: `ResultadoPago.desdeUrl(url, esquema: "miapp")`.

## Pruebas

```bash
swift test   # en una Mac; corre los casos de ../pruebas/vectores.json
```

Licencia MIT.
