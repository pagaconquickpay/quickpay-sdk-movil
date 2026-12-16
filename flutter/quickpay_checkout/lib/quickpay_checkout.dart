/// QuickPay Checkout: cobra dentro de tu app abriendo la página de pago de QuickPay en la hoja
/// segura del sistema (Custom Tabs en Android, ASWebAuthenticationSession en iOS). Nunca un
/// WebView: tu app no puede leer lo que la persona escribe ahí, incluida la clave del banco.
///
/// El resultado que devuelve este paquete es solo para la interfaz. La confirmación del cobro es
/// el webhook de QuickPay o `GET /switch/v1/links/:id` desde tu servidor.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Cómo terminó la página de pago, según lo que ella misma informó al volver a la app.
enum EstadoPago {
  /// La página dice que se cobró. Confírmalo en tu servidor antes de entregar.
  pagado,

  /// El banco rechazó el cobro.
  rechazado,

  /// El enlace venció antes de pagar.
  vencido,

  /// La persona cerró la hoja (o tu app la cerró con [QuickPayCheckout.cerrar]).
  cancelado,

  /// La vuelta trajo un estado fuera de la lista cerrada. Consulta tu servidor.
  desconocido,
}

/// Resultado de [QuickPayCheckout.pagar]. Solo para la interfaz: no es prueba de cobro.
@immutable
class ResultadoPago {
  const ResultadoPago({required this.estado, this.referencia, this.linkId});

  final EstadoPago estado;

  /// Referencia bancaria que informó la página, si la hay.
  final String? referencia;

  /// Id del enlace de pago (`link_id`), útil para que tu servidor consulte `GET /links/:id`.
  final String? linkId;

  /// La persona cerró la hoja sin volver por el esquema.
  static const cancelado = ResultadoPago(estado: EstadoPago.cancelado);

  static const _estados = <String, EstadoPago>{
    'pagado': EstadoPago.pagado,
    'rechazado': EstadoPago.rechazado,
    'vencido': EstadoPago.vencido,
    'cancelado': EstadoPago.cancelado,
  };

  /// Largo máximo aceptado para `referencia` y `link_id`; lo que pase de ahí se descarta.
  static const largoMaximo = 128;

  /// Interpreta la URL de vuelta `<esquema>://quickpay?estado=…&referencia=…&link_id=…`.
  ///
  /// `null` = la hoja se cerró sin volver (cancelado). Un esquema o un host distinto de
  /// `quickpay`, o un `estado` fuera de la lista cerrada, da [EstadoPago.desconocido].
  /// Úsalo también si tu propio enrutador de enlaces recibe `<esquema>://quickpay` (ver README).
  static ResultadoPago desdeUrl(String? url, {required String esquema}) {
    if (url == null) return cancelado;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme.toLowerCase() != esquema.toLowerCase() ||
        uri.host.toLowerCase() != 'quickpay') {
      return const ResultadoPago(estado: EstadoPago.desconocido);
    }
    final Map<String, List<String>> params;
    try {
      params = uri.queryParametersAll;
    } on FormatException {
      return const ResultadoPago(estado: EstadoPago.desconocido);
    } on ArgumentError {
      return const ResultadoPago(estado: EstadoPago.desconocido);
    }
    String? primero(String k) {
      final v = params[k];
      return (v == null || v.isEmpty) ? null : v.first;
    }

    return ResultadoPago(
      estado: _estados[primero('estado')] ?? EstadoPago.desconocido,
      referencia: _limpio(primero('referencia')),
      linkId: _limpio(primero('link_id')),
    );
  }

  static String? _limpio(String? v) {
    if (v == null) return null;
    final t = v.trim();
    if (t.isEmpty || t.length > largoMaximo) return null;
    // Caracteres de control: nadie legítimo los manda y se verían raros en pantalla.
    if (t.codeUnits.any((c) => c < 0x20 || c == 0x7f)) return null;
    return t;
  }

  @override
  bool operator ==(Object other) =>
      other is ResultadoPago &&
      other.estado == estado &&
      other.referencia == referencia &&
      other.linkId == linkId;

  @override
  int get hashCode => Object.hash(estado, referencia, linkId);

  @override
  String toString() =>
      'ResultadoPago(${estado.name}, referencia: $referencia, linkId: $linkId)';
}

/// Error al abrir la hoja de pago. [codigo]: `argumento_invalido`, `en_curso`, `sin_navegador`,
/// `sin_actividad`, `no_inicio` o `error_sesion`.
class QuickPayCheckoutException implements Exception {
  const QuickPayCheckoutException(this.codigo, [this.mensaje]);

  final String codigo;
  final String? mensaje;

  @override
  String toString() =>
      'QuickPayCheckoutException($codigo${mensaje == null ? '' : ': $mensaje'})';
}

/// Punto de entrada del SDK.
abstract final class QuickPayCheckout {
  /// Canal con el lado nativo. Público solo para pruebas.
  @visibleForTesting
  static const MethodChannel canal = MethodChannel('com.pagaconquickpay/checkout');

  static final _esquemaValido = RegExp(r'^[a-z][a-z0-9+.\-]*$');
  static final _tardios = StreamController<ResultadoPago>.broadcast();
  static String? _esquemaActual;
  static bool _escuchando = false;

  /// Abre la página de pago [url] (la `url` del enlace que creó TU servidor con
  /// `app_return_url: "<esquema>://quickpay"`) y espera a que vuelva o se cierre.
  ///
  /// [esquema] es el de tu app, en minúsculas (p. ej. `miapp`), el mismo que registraste
  /// (ver README). Lanza [QuickPayCheckoutException] si no se pudo abrir.
  ///
  /// [sesionPrivada] solo cambia iOS. Con `true`, iOS no muestra el aviso «… quiere utilizar … para
  /// iniciar sesión», pero la página no recuerda los datos de quien paga entre un pago y otro.
  static Future<ResultadoPago> pagar({
    required String url,
    required String esquema,
    bool sesionPrivada = false,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const QuickPayCheckoutException(
        'argumento_invalido',
        'La url de pago debe ser https.',
      );
    }
    if (!esquemaValido(esquema)) {
      throw const QuickPayCheckoutException(
        'argumento_invalido',
        'El esquema va en minúsculas, empieza por letra y no puede ser http ni https.',
      );
    }
    _escuchar();
    _esquemaActual = esquema;
    final String? vuelta;
    try {
      vuelta = await canal.invokeMethod<String>('pagar', {
        'url': url,
        'esquema': esquema,
        'sesionPrivada': sesionPrivada,
      });
    } on PlatformException catch (e) {
      throw QuickPayCheckoutException(e.code, e.message);
    }
    return ResultadoPago.desdeUrl(vuelta, esquema: esquema);
  }

  /// `true` si [esquema] sirve como esquema de vuelta.
  static bool esquemaValido(String esquema) =>
      _esquemaValido.hasMatch(esquema) && esquema != 'http' && esquema != 'https';

  /// Cierra la hoja de pago si está abierta. Úsalo cuando tu servidor ya confirmó el cobro (la
  /// persona pudo pagar desde la app del banco y no volver a la página). El `Future` de [pagar]
  /// termina con [EstadoPago.cancelado]: tu app ya sabe por qué la cerró.
  static Future<void> cerrar() async {
    try {
      await canal.invokeMethod<void>('cerrar');
    } on MissingPluginException {
      // Plataforma sin implementación: no hay hoja que cerrar.
    }
  }

  /// Resultados que llegaron cuando ya nadie esperaba el `Future` de [pagar]: por ejemplo, el
  /// sistema cerró tu app mientras la persona estaba en la app del banco y la página volvió
  /// después. Solo Android (ver README). Igual que [pagar], es solo para la interfaz.
  static Stream<ResultadoPago> get resultadosTardios {
    _escuchar();
    return _tardios.stream;
  }

  /// Toma (y borra) el resultado tardío guardado, si hay uno. Llámalo al arrancar la app: si el
  /// sistema la reinició, el resultado llegó antes de que te suscribieras a [resultadosTardios].
  static Future<ResultadoPago?> resultadoPendiente({required String esquema}) async {
    _escuchar();
    try {
      final vuelta = await canal.invokeMethod<String>('tomarPendiente');
      return vuelta == null ? null : ResultadoPago.desdeUrl(vuelta, esquema: esquema);
    } on MissingPluginException {
      return null;
    }
  }

  static void _escuchar() {
    if (_escuchando) return;
    _escuchando = true;
    canal.setMethodCallHandler((llamada) async {
      if (llamada.method != 'resultadoTardio') return false;
      final url = llamada.arguments as String?;
      // Sin nadie escuchando, que lo guarde el lado nativo para resultadoPendiente().
      if (url == null || !_tardios.hasListener) return false;
      final esquema = _esquemaActual ?? Uri.tryParse(url)?.scheme ?? '';
      _tardios.add(ResultadoPago.desdeUrl(url, esquema: esquema));
      return true;
    });
  }

  /// Para pruebas: olvida el estado estático.
  @visibleForTesting
  static void reiniciarParaPruebas() {
    _escuchando = false;
    _esquemaActual = null;
  }
}
