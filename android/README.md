# QuickPay Checkout para Android (`com.pagaconquickpay:checkout`)

Abre la página de pago de QuickPay en una **Custom Tab** (navegador del sistema, nunca WebView) y
devuelve cómo terminó.

> **El resultado es solo para la interfaz.** La confirmación del cobro es el webhook de QuickPay o
> `GET /switch/v1/links/:id` desde tu servidor.

**Beta (0.1.0).** Probado en apps nuevas, instalado desde GitHub, con una página de pago simulada en un emulador (Android 14 y 16).
Todavía sin cobros reales en una app en producción.

## Instalación

En `settings.gradle.kts`:

```kotlin
dependencyResolutionManagement {
    repositories {
        google()
        mavenCentral()
        maven {
            url = uri("https://raw.githubusercontent.com/pagaconquickpay/quickpay-sdk-movil/maven")
            content { includeGroup("com.pagaconquickpay") }
        }
    }
}
```

En el `build.gradle.kts` de tu app:

```kotlin
dependencies { implementation("com.pagaconquickpay:checkout:0.1.0") }
```

Android 7.0 (minSdk 24) y Kotlin 2.0 o más nuevo. Depende solo de `androidx.browser` y `androidx.activity`.

## Registrar el esquema

En el `build.gradle.kts` de tu app, dentro de `defaultConfig` (el mismo esquema de `app_return_url`):

```kotlin
manifestPlaceholders["quickpayEsquema"] = "miapp"
```

La biblioteca trae la actividad con el `intent-filter` `miapp://quickpay` (solo ese host). Sin esta línea
la app no compila. Si otra actividad tuya recibe **todo** `miapp://` (sin host), Android puede preguntar con
cuál abrir: usa otro esquema para QuickPay.

## Uso

```kotlin
val pagar = registerForActivityResult(PagarConQuickPay()) { r ->
    if (r.estado == EstadoPago.PAGADO) mostrarConfirmando(r.linkId) // confirma en TU servidor
}
pagar.launch(SolicitudPago(url = urlDelEnlace, esquema = "miapp"))
```

- `QuickPayCheckout.cerrar()` cierra la hoja (p. ej. si tu servidor ya vio el cobro mientras la
  persona estaba en la app del banco); el resultado será `CANCELADO`.
- La persona puede ir a la app del banco y volver: la Custom Tab vive en la tarea de tu app.
- Si el sistema cerró tu app mientras pagaban, la vuelta queda guardada:
  `QuickPayCheckout.resultadoPendiente("miapp")` al arrancar.
- Con un navegador sin Custom Tabs (raro; Chrome, Samsung Internet, Edge y Firefox las tienen), la página se abre en la tarea del navegador: si la persona vuelve a la app sin terminar, el SDK informa «cancelado». Consulta tu servidor igual.
- `r.error == "sin_navegador"`: el teléfono no tiene navegador.

## Pruebas

```bash
./gradlew :checkout:testDebugUnitTest   # corre los casos de ../pruebas/vectores.json
```

## Problemas

Cuéntanos qué pasó en los [issues del repositorio](https://github.com/pagaconquickpay/quickpay-sdk-movil/issues)
(versión del SDK, teléfono y sistema) o por el [WhatsApp de soporte de QuickPay](https://wa.me/584128220232).
Nunca pegues tu llave ni datos de quien paga.

Licencia MIT.
