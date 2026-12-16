# @quickpay/checkout-react-native

Abre la página de pago de QuickPay en la hoja segura del sistema (Custom Tabs en Android,
ASWebAuthenticationSession en iOS; **nunca WebView**) y devuelve cómo terminó.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor.

**Estado:** el intérprete del resultado (TS) está probado; los puentes nativos (Kotlin y Swift)
están escritos pero **todavía no se han compilado dentro de una app React Native**. Úsalo como
punto de partida.

## Instalación

```bash
npm install ../quickpay-sdk-movil/react-native   # todavía no está en npm
cd ios && pod install
```

Android: si tu versión de React Native no enlaza el módulo sola, agrega
`QuickPayCheckoutPackage()` a la lista de paquetes de `MainApplication`.

## Registrar el esquema

- **Android** — `android/app/build.gradle`, en `defaultConfig`:
  `manifestPlaceholders = [quickpayEsquema: "miapp"]` (o `manifestPlaceholders["quickpayEsquema"] = "miapp"` en Kotlin DSL).
- **iOS** — `Info.plist`, `CFBundleURLTypes` con `CFBundleURLSchemes` = `miapp`.

## Uso

```ts
import QuickPayCheckout from '@quickpay/checkout-react-native';

const r = await QuickPayCheckout.pagar(urlDelEnlace, 'miapp');
if (r.estado === 'pagado') mostrarConfirmando(r.linkId); // confirma en TU servidor
```

- `QuickPayCheckout.cerrar()` cierra la hoja; `pagar` termina `cancelado`.
- iOS muestra antes un aviso del sistema: «“TuApp” quiere utilizar “…” para iniciar sesión». Para
  quitarlo: `pagar(url, 'miapp', { sesionPrivada: true })`. A cambio, la página no recuerda el
  teléfono, el documento ni el nombre de quien paga. El cobro y el resultado no cambian.
- Android: `resultadoPendiente('miapp')` al arrancar y `alResultadoTardio('miapp', fn)` para la
  vuelta que llegó cuando el sistema había cerrado la app.

## Pruebas

```bash
npm test   # Node 22.18+; casos de ../pruebas/vectores.json
```

Licencia MIT.
