# @quickpay/checkout-react-native

Abre la página de pago de QuickPay en la hoja segura del sistema (Custom Tabs en Android,
ASWebAuthenticationSession en iOS; **nunca WebView**) y devuelve cómo terminó.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor.

**Beta (0.1.0).** Probado en apps nuevas, instalado desde GitHub, con una página de pago simulada en un emulador (Android 14 y 16) y en un simulador de iPhone.
Todavía sin cobros reales en una app en producción.

## Instalación

```bash
echo "allow-remote=root" >> .npmrc
npm install https://github.com/pagaconquickpay/quickpay-sdk-movil/releases/download/react-native-v0.1.0/quickpay-checkout-react-native-0.1.0.tgz
cd ios && pod install
```

No está en el registro de npm: se instala con esa dirección. npm 12 no instala desde direcciones si el
proyecto no lo permite («Refusing to fetch»); la primera línea lo permite sólo para lo que pones tú en
`package.json`. Sube el `.npmrc` a tu repositorio para que también funcione en tu CI. Con npm 10 u 11 no
hace falta y no estorba. React Native enlaza el SDK solo.

React Native 0.76 o más nuevo; Android 7.0 (minSdk 24) e iOS 13 o lo que pida tu versión de React Native.
Probado con React Native 0.76.9 (Android), 0.89.1 y Expo SDK 58 (Android e iOS). La nueva arquitectura
funciona: es la que traen esas versiones.

## Registrar el esquema

- **Android** — `android/app/build.gradle`, en `defaultConfig`: `manifestPlaceholders["quickpayEsquema"] = "miapp"`.
  Sin esta línea la app no compila.
- **iOS** — `Info.plist`, `CFBundleURLTypes` con `CFBundleURLSchemes` = `miapp`.
- **Expo** — no toques las carpetas nativas; en `app.json`:

  ```json
  "plugins": [["@quickpay/checkout-react-native", { "esquema": "miapp" }]]
  ```

  Funciona con `npx expo prebuild`. **No funciona en Expo Go**, porque el SDK
  trae código nativo.

Si tu app ya recibe **todo** `miapp://` (el `scheme` de Expo o los enlaces de React Navigation), Android
puede preguntar con cuál abrir: usa un esquema aparte para QuickPay, por ejemplo `miapp-pago`.

## Uso

```ts
import QuickPayCheckout from '@quickpay/checkout-react-native';

const r = await QuickPayCheckout.pagar(urlDelEnlace, 'miapp');
if (r.estado === 'pagado') mostrarConfirmando(r.linkId); // confirma en TU servidor
```

- `QuickPayCheckout.cerrar()` cierra la hoja; `pagar` termina `cancelado`. En Android, React Native detiene
  los temporizadores mientras la hoja está abierta, y `fetch` depende de ellos: si le preguntas a tu
  servidor con la hoja abierta, usa `XMLHttpRequest` y llama a `cerrar()` en su `onloadend`.
- iOS muestra antes un aviso del sistema: «“TuApp” quiere utilizar “…” para iniciar sesión». Para
  quitarlo: `pagar(url, 'miapp', { sesionPrivada: true })`. A cambio, la página no recuerda el
  teléfono, el documento ni el nombre de quien paga. El cobro y el resultado no cambian.
- Android: `resultadoPendiente('miapp')` al arrancar y `alResultadoTardio('miapp', fn)` para la
  vuelta que llegó cuando el sistema había cerrado la app.

## Pruebas

```bash
npm test   # Node 22.18+; casos de ../pruebas/vectores.json
```

## Problemas

Cuéntanos qué pasó en los [issues del repositorio](https://github.com/pagaconquickpay/quickpay-sdk-movil/issues)
(versión del SDK, teléfono y sistema) o por el [WhatsApp de soporte de QuickPay](https://wa.me/584128220232).
Nunca pegues tu llave ni datos de quien paga.

Licencia MIT.
