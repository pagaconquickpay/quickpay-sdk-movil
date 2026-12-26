import 'package:flutter/material.dart';
import 'package:quickpay_checkout/quickpay_checkout.dart';

void main() => runApp(const MaterialApp(home: Pantalla()));

class Pantalla extends StatefulWidget {
  const Pantalla({super.key});
  @override
  State<Pantalla> createState() => _PantallaState();
}

class _PantallaState extends State<Pantalla> {
  String texto = 'sin resultado';

  Future<void> pagar(String urlDelEnlace) async {
    final r = await QuickPayCheckout.pagar(url: urlDelEnlace, esquema: 'quickpayprueba');
    if (!mounted) return;
    setState(() => texto = r.estado == EstadoPago.pagado ? 'confirmando' : r.estado.name);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(texto),
            TextButton(onPressed: () => pagar('https://localhost:8443/pagado'), child: const Text('Pagar pagado')),
          ]),
        ),
      );
}
