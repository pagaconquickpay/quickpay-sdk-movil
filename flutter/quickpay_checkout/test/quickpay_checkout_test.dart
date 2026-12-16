import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quickpay_checkout/quickpay_checkout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mensajero = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  group('ResultadoPago.desdeUrl con los vectores comunes', () {
    // Mismos casos que corren Android, iOS y React Native: ../../pruebas/vectores.json
    final archivo = File('../../pruebas/vectores.json');
    final casos = (jsonDecode(archivo.readAsStringSync())['casos'] as List)
        .cast<Map<String, dynamic>>();

    test('hay casos', () => expect(casos, isNotEmpty));

    for (final c in casos) {
      test(c['nombre'], () {
        final r = ResultadoPago.desdeUrl(c['url'] as String?, esquema: c['esquema'] as String);
        expect(r.estado.name, c['estado']);
        expect(r.referencia, c['referencia']);
        expect(r.linkId, c['linkId']);
      });
    }
  });

  group('QuickPayCheckout.pagar', () {
    final llamadas = <MethodCall>[];
    Object? respuesta;

    setUp(() {
      llamadas.clear();
      respuesta = null;
      QuickPayCheckout.reiniciarParaPruebas();
      mensajero.setMockMethodCallHandler(QuickPayCheckout.canal, (m) async {
        llamadas.add(m);
        final r = respuesta;
        if (r is PlatformException) throw r;
        return r;
      });
    });

    tearDown(() => mensajero.setMockMethodCallHandler(QuickPayCheckout.canal, null));

    test('pasa url y esquema al lado nativo e interpreta la vuelta', () async {
      respuesta = 'miapp://quickpay?estado=pagado&referencia=000123&link_id=lnk_1';
      final r = await QuickPayCheckout.pagar(
        url: 'https://pay.pagaconquickpay.com/l/lnk_1',
        esquema: 'miapp',
      );
      expect(r, const ResultadoPago(estado: EstadoPago.pagado, referencia: '000123', linkId: 'lnk_1'));
      expect(llamadas.single.method, 'pagar');
      expect(llamadas.single.arguments, {
        'url': 'https://pay.pagaconquickpay.com/l/lnk_1',
        'esquema': 'miapp',
        'sesionPrivada': false,
      });
    });

    test('sesionPrivada llega al lado nativo', () async {
      await QuickPayCheckout.pagar(
        url: 'https://pay.pagaconquickpay.com/l/x',
        esquema: 'miapp',
        sesionPrivada: true,
      );
      expect((llamadas.single.arguments as Map)['sesionPrivada'], isTrue);
    });

    test('null del lado nativo = cancelado', () async {
      final r = await QuickPayCheckout.pagar(url: 'https://pay.pagaconquickpay.com/l/x', esquema: 'miapp');
      expect(r.estado, EstadoPago.cancelado);
    });

    test('rechaza url que no es https sin llamar al lado nativo', () async {
      for (final u in ['http://pay.pagaconquickpay.com/l/x', 'javascript:alert(1)', '', 'https://']) {
        await expectLater(
          QuickPayCheckout.pagar(url: u, esquema: 'miapp'),
          throwsA(isA<QuickPayCheckoutException>().having((e) => e.codigo, 'codigo', 'argumento_invalido')),
        );
      }
      expect(llamadas, isEmpty);
    });

    test('rechaza esquemas inválidos', () async {
      for (final e in ['MiApp', 'https', 'http', '1app', 'mi app', '', 'mi_app']) {
        await expectLater(
          QuickPayCheckout.pagar(url: 'https://pay.pagaconquickpay.com/l/x', esquema: e),
          throwsA(isA<QuickPayCheckoutException>()),
          reason: e,
        );
      }
      expect(llamadas, isEmpty);
    });

    test('convierte el error nativo en QuickPayCheckoutException', () async {
      respuesta = PlatformException(code: 'en_curso', message: 'Ya hay un pago abierto.');
      await expectLater(
        QuickPayCheckout.pagar(url: 'https://pay.pagaconquickpay.com/l/x', esquema: 'miapp'),
        throwsA(isA<QuickPayCheckoutException>().having((e) => e.codigo, 'codigo', 'en_curso')),
      );
    });

    test('cerrar llama al lado nativo', () async {
      await QuickPayCheckout.cerrar();
      expect(llamadas.single.method, 'cerrar');
    });

    test('resultadoPendiente interpreta lo guardado y null si no hay', () async {
      respuesta = 'miapp://quickpay?estado=vencido';
      expect((await QuickPayCheckout.resultadoPendiente(esquema: 'miapp'))?.estado, EstadoPago.vencido);
      respuesta = null;
      expect(await QuickPayCheckout.resultadoPendiente(esquema: 'miapp'), isNull);
    });

    Future<Object?> enviarTardio(String url) async {
      final datos = await mensajero.handlePlatformMessage(
        QuickPayCheckout.canal.name,
        const StandardMethodCodec().encodeMethodCall(MethodCall('resultadoTardio', url)),
        (_) {},
      );
      return const StandardMethodCodec().decodeEnvelope(datos!);
    }

    test('resultado tardío: llega al stream si hay quien escuche', () async {
      final recibidos = <ResultadoPago>[];
      final sub = QuickPayCheckout.resultadosTardios.listen(recibidos.add);
      final aceptado = await enviarTardio('miapp://quickpay?estado=pagado&referencia=77');
      await Future<void>.delayed(Duration.zero);
      expect(aceptado, true);
      expect(recibidos.single.referencia, '77');
      await sub.cancel();
    });

    test('resultado tardío sin nadie escuchando: se rechaza para que lo guarde el nativo', () async {
      QuickPayCheckout.resultadosTardios; // engancha el manejador sin escuchar
      expect(await enviarTardio('miapp://quickpay?estado=pagado'), false);
    });
  });
}
