import React, { useState } from 'react';
import { Pressable, Text, View } from 'react-native';
import QuickPayCheckout, { QuickPayCheckoutError } from '@quickpay/checkout-react-native';

export default function App(): React.JSX.Element {
  const [texto, setTexto] = useState('sin resultado');

  const pagar = async (ruta: string, sesionPrivada = false) => {
    setTexto('esperando');
    try {
      const r = await QuickPayCheckout.pagar(`https://localhost:8443/${ruta}`, 'quickpayprueba', { sesionPrivada });
      setTexto(`resultado=${r.estado} ref=${r.referencia} link=${r.linkId}`);
    } catch (e) {
      setTexto(`error=${e instanceof QuickPayCheckoutError ? e.codigo : String(e)}`);
    }
  };
  const boton = (titulo: string, alTocar: () => void) => (
    <Pressable onPress={alTocar} style={{ padding: 20 }}><Text>{titulo}</Text></Pressable>
  );
  return (
    <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: '#fff' }}>
      <Text>{texto}</Text>
      {boton('Pagar pagado', () => pagar('pagado'))}
      {boton('Pagar rechazado', () => pagar('rechazado', true))}
      {boton('Pagar y cerrar sola', () => {
        pagar('pagado', true);
        setTimeout(() => QuickPayCheckout.cerrar(), 15000);
      })}
    </View>
  );
}
