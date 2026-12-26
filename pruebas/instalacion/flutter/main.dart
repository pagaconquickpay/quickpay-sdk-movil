import 'package:flutter/material.dart';
import 'package:quickpay_checkout/quickpay_checkout.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized().ensureSemantics(); // para que la prueba lea los textos
  runApp(const MaterialApp(home: Pantalla()));
}

class Pantalla extends StatefulWidget {
  const Pantalla({super.key});
  @override
  State<Pantalla> createState() => _PantallaState();
}

class _PantallaState extends State<Pantalla> {
  String texto = 'sin resultado';

  Future<void> pagar(String ruta, {bool sesionPrivada = false}) async {
    setState(() => texto = 'esperando');
    String t;
    try {
      final r = await QuickPayCheckout.pagar(
          url: 'https://localhost:8443/$ruta', esquema: 'quickpayprueba', sesionPrivada: sesionPrivada);
      t = 'resultado=${r.estado.name} ref=${r.referencia} link=${r.linkId}';
    } on QuickPayCheckoutException catch (e) {
      t = 'error=${e.codigo}';
    }
    if (mounted) setState(() => texto = t);
  }

  Widget boton(String titulo, VoidCallback alTocar) => TextButton(onPressed: alTocar, child: Text(titulo));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(texto),
            boton('Pagar pagado', () => pagar('pagado')),
            boton('Pagar rechazado', () => pagar('rechazado', sesionPrivada: true)),
            boton('Pagar y cerrar sola', () {
              pagar('pagado', sesionPrivada: true);
              Future.delayed(const Duration(seconds: 40), QuickPayCheckout.cerrar);
            }),
          ]),
        ),
      );
}
