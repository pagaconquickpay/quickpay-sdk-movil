## 0.2.1

* Android: con algunas versiones de Chrome (visto con la 113), la app recibía la vuelta pero la página de pago seguía en pantalla hasta que la persona cerraba la pestaña, y `cerrar()` no la quitaba. Ahora la pestaña se quita sola. El resultado y el cobro no cambian.

## 0.2.0

* `QuickPayCheckout.pagar` acepta `sesionPrivada` (por omisión `false`). En iOS, con `true`, no sale el aviso «… quiere utilizar … para iniciar sesión»; a cambio, la página no recuerda los datos de quien paga.

## 0.1.0

* Primera versión: `QuickPayCheckout.pagar`, `cerrar`, `resultadoPendiente`, `resultadosTardios` y `ResultadoPago.desdeUrl`.
