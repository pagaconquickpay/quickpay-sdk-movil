# quickpay_checkout (Flutter)

Cobra dentro de tu app Flutter con la página de pago de QuickPay en la hoja segura del sistema:
Custom Tabs en Android y ASWebAuthenticationSession en iOS. **Nunca WebView**: tu app no puede
leer lo que la persona escribe, incluida la clave del banco.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor. Nunca entregues por lo que diga la app.

## Instalación

```yaml
dependencies:
  quickpay_checkout:
    git:
      url: https://github.com/pagaconquickpay/quickpay-sdk-movil.git
      path: flutter/quickpay_checkout
      ref: flutter-v0.2.0
```

Todavía no está en pub.dev: se instala desde GitHub con `flutter pub get`.

Requiere Android 7.0 (minSdk 24) e iOS 13.

## Registrar el esquema de tu app

Usa el mismo esquema que tu servidor pone en `app_return_url` (`"miapp://quickpay"`).

**Android** — en `android/app/build.gradle.kts`, dentro de `defaultConfig`:

```kotlin
manifestPlaceholders["quickpayEsquema"] = "miapp"
```

El SDK ya trae la actividad con el `intent-filter` `miapp://quickpay` (solo el host `quickpay`, así
que no choca con tus otros enlaces `miapp://…`). Sin esta línea la app no compila.

**iOS** — en `ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array><string>miapp</string></array>
  </dict>
</array>
```

## Uso

```dart
final r = await QuickPayCheckout.pagar(url: urlDelEnlace, esquema: 'miapp');
switch (r.estado) {
  case EstadoPago.pagado: mostrarConfirmando(); consultarMiServidor(r.linkId); // el servidor decide
  case EstadoPago.cancelado: break;                       // cerró la hoja
  default: mostrarNoSePudo(r.estado);                     // rechazado, vencido, desconocido
}
```

`urlDelEnlace` es la `url` que tu servidor recibió de `POST /switch/v1/links`. Si la hoja no se pudo
abrir, `pagar` lanza `QuickPayCheckoutException` (`codigo`: `argumento_invalido`, `en_curso`,
`sin_navegador`, `sin_actividad`, `no_inicio`, `error_sesion`).

## App del banco y resultado tardío

- La persona puede salir a la app del banco y volver (por recientes o por el ícono): la hoja sigue
  donde la dejó y el `Future` de `pagar` sigue esperando.
- Si tu servidor ve el cobro confirmado antes de que la persona vuelva a la página (p. ej. lo
  consultas al volver al frente), cierra la hoja con `QuickPayCheckout.cerrar()`. El `Future`
  termina con `cancelado`: tu app ya sabe por qué la cerró.
- **Android:** si el sistema cerró tu app mientras la persona estaba en el banco, la vuelta llega
  igual y queda guardada. Llama `QuickPayCheckout.resultadoPendiente(esquema: 'miapp')` al arrancar
  y escucha `QuickPayCheckout.resultadosTardios`. Igual consulta tu servidor: es la fuente de verdad.
- **iOS:** la vuelta solo llega mientras la sesión vive. Si iOS cerró la app, consulta tu servidor
  al volver. Si tu propio enrutador recibe `miapp://quickpay?…`, interprétalo con
  `ResultadoPago.desdeUrl(url, esquema: 'miapp')`.

## Notas

- **Aviso de iOS:** antes de abrir la hoja, iOS muestra «“TuApp” quiere utilizar “…” para iniciar
  sesión». Lo pone el sistema; nadie tiene que iniciar sesión. Para quitarlo: `pagar(url: …, esquema: …, sesionPrivada: true)`.
  A cambio, la página no recuerda el teléfono, el documento ni el nombre de quien paga, y hay que
  escribirlos en cada pago. El cobro y el resultado no cambian. En Android no hace nada.
- No uses este plugin junto con la biblioteca Android nativa `com.pagaconquickpay:checkout` o el
  módulo de React Native en la misma app: comparten clases y Gradle lo rechaza.
- Con un navegador sin Custom Tabs (raro; Chrome, Samsung Internet, Edge y Firefox las tienen), la página se abre en la tarea del navegador: si la persona vuelve a la app sin terminar, el SDK informa «cancelado». Consulta tu servidor igual.
- El ejemplo (`example/`) usa el esquema `quickpayejemplo`.

Licencia MIT.
