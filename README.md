# QuickPay Checkout para apps móviles

Cobra dentro de tu app tan fácil como con un enlace en la web o por WhatsApp. El SDK abre la
página de pago de QuickPay en la **hoja segura del sistema** y te avisa cómo terminó.

| Carpeta | Qué es | Estado |
|---|---|---|
| [`flutter/quickpay_checkout`](flutter/quickpay_checkout) | Plugin de Flutter (Android + iOS) | **Disponible** (v0.2.0). La 0.1.0 se probó con cobros reales en una app en producción |
| [`android`](android) | Biblioteca Android `com.pagaconquickpay:checkout` (Kotlin) | En preparación: compilada, con pruebas |
| [`ios`](ios) | Swift Package `QuickPayCheckout` | En preparación |
| [`react-native`](react-native) | `@quickpay/checkout-react-native` | En preparación |

## Cómo funciona

```
 App del comercio            Servidor del comercio           QuickPay
 ────────────────            ─────────────────────           ────────
 1. «Pagar» ───────────────▶ 2. POST /switch/v1/links ─────▶ crea el enlace
                               (llave sk_live, solo aquí)
                               app_return_url:
                                 "miapp://quickpay"
                            ◀──────────────────────────────── { id, url }
 3. recibe la url ◀───────── devuelve la url a la app
 4. QuickPayCheckout.pagar(url, "miapp")
    └─ abre la hoja segura (Custom Tabs / ASWebAuthenticationSession)
       la persona paga; puede ir a la app del banco y volver
 5. la página termina ──▶ miapp://quickpay?estado=pagado&referencia=…&link_id=…
 6. el SDK devuelve { estado, referencia, linkId } (o «cancelado» si cerró la hoja)
 7. la app muestra «confirmando…» y le pregunta a SU servidor
                               8. webhook de QuickPay  ◀──────── confirma el cobro
                                  o GET /switch/v1/links/:id
```

**El resultado del SDK es solo para la interfaz.** Cualquier app del teléfono puede abrir
`miapp://quickpay?estado=pagado`; por eso nunca entregues nada por lo que diga el SDK. La
confirmación del cobro es el **webhook** o `GET /switch/v1/links/:id` desde tu servidor.

## Reglas comunes

- **Nunca WebView.** Custom Tabs y ASWebAuthenticationSession son el navegador del sistema: tu app
  no puede leer lo que la persona escribe, incluida la clave del banco.
- La llave `sk_live` vive **solo en tu servidor**. La app solo recibe la `url` del enlace.
- `estado` es una lista cerrada: `pagado`, `rechazado`, `vencido`, `cancelado`. Cualquier otro valor
  llega como `desconocido`. `referencia` y `link_id` de más de 128 caracteres o con caracteres de
  control se descartan.
- El esquema de la app va en minúsculas (`miapp`, `com.tienda-app`) y no puede ser `http`/`https`.
- **App del banco:** la hoja sigue abierta si la persona sale a la app del banco y vuelve. Si tu
  servidor confirma el cobro mientras tanto, cierra la hoja con `cerrar()`.

## Pruebas

Los cuatro SDK corren los mismos casos de [`pruebas/vectores.json`](pruebas/vectores.json).

```bash
cd flutter/quickpay_checkout && flutter analyze && flutter test
cd android && ./gradlew :checkout:testDebugUnitTest :checkout:assembleRelease
cd ios && swift test          # en una Mac
cd react-native && npm test   # Node 22.18 o más nuevo
tools/sincronizar-android.sh --verificar   # las copias de Android son iguales a la fuente
```

La lógica nativa de Android vive en `android/checkout` y se copia tal cual al plugin de Flutter y al
módulo de React Native con `tools/sincronizar-android.sh`.

Licencia MIT.
