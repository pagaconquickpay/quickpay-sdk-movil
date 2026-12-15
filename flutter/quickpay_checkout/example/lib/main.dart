// Ejemplo de QuickPay Checkout. Pega la `url` de un enlace que tu servidor creó con
// app_return_url: "quickpayejemplo://quickpay" y toca «Pagar».
import 'package:flutter/material.dart';
import 'package:quickpay_checkout/quickpay_checkout.dart';

const esquema = 'quickpayejemplo';

void main() => runApp(const MaterialApp(home: Ejemplo()));

class Ejemplo extends StatefulWidget {
  const Ejemplo({super.key});

  @override
  State<Ejemplo> createState() => _EjemploState();
}

class _EjemploState extends State<Ejemplo> {
  final _url = TextEditingController();
  String _texto = 'Sin pagos todavía.';

  @override
  void initState() {
    super.initState();
    // Si el sistema cerró la app mientras la persona estaba en el banco (solo Android).
    QuickPayCheckout.resultadoPendiente(esquema: esquema).then((r) {
      if (r != null) _mostrar(r, tardio: true);
    });
    QuickPayCheckout.resultadosTardios.listen((r) => _mostrar(r, tardio: true));
  }

  void _mostrar(ResultadoPago r, {bool tardio = false}) {
    if (!mounted) return;
    setState(() => _texto =
        '${tardio ? '(tardío) ' : ''}${r.estado.name} · referencia: ${r.referencia ?? '-'} · enlace: ${r.linkId ?? '-'}\n'
        'Solo para la interfaz: confirma el cobro en tu servidor.');
  }

  Future<void> _pagar() async {
    try {
      final r = await QuickPayCheckout.pagar(url: _url.text.trim(), esquema: esquema);
      _mostrar(r);
    } on QuickPayCheckoutException catch (e) {
      setState(() => _texto = 'No se pudo abrir: ${e.codigo}');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('QuickPay Checkout')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _url,
                decoration: const InputDecoration(labelText: 'URL del enlace de pago (https)'),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _pagar, child: const Text('Pagar')),
              const SizedBox(height: 24),
              Text(_texto),
            ],
          ),
        ),
      );
}
