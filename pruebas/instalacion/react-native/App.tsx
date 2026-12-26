import React, { useState } from 'react';
import { Platform, Pressable, Text, View } from 'react-native';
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
        // En iOS basta un temporizador (y iOS reintenta por su cuenta una petición que se cae).
        if (Platform.OS === 'ios') { setTimeout(() => QuickPayCheckout.cerrar(), 40000); return; }
        // En Android, React Native detiene los temporizadores mientras la hoja está abierta, y fetch
        // entrega su respuesta con uno. XMLHttpRequest sí avisa (aquí, a los 40 s y con error a propósito).
        const x = new XMLHttpRequest();
        x.onloadend = () => { QuickPayCheckout.cerrar(); };
        x.open('GET', 'https://localhost:8444/');
        x.send();
      })}
    </View>
  );
}
