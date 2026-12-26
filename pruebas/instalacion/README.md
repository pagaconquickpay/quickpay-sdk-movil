# Pruebas de instalación

Crean una app nueva fuera del repositorio, le instalan el SDK **desde GitHub** como dice la guía y,
en un emulador de Android o un simulador de iPhone, revisan la vuelta a la app: pagado, rechazado,
hoja cerrada por la persona y hoja cerrada por la app (`cerrar()`).

La página que abren es **simulada** (`pagina/servidor.mjs`, https en `localhost`): no usa llaves, no
habla con QuickPay y no mueve dinero. Prueban el SDK, no el cobro. Las corre `.github/workflows/instalacion.yml`.
