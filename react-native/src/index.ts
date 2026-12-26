// QuickPay Checkout para React Native: abre la página de pago en la hoja segura del sistema
// (Custom Tabs en Android, ASWebAuthenticationSession en iOS). Nunca WebView.
import { NativeEventEmitter, NativeModules, Platform } from 'react-native';
import { desdeUrl, esquemaValido, urlValida } from './resultado';
import type { ResultadoPago } from './resultado';

export { desdeUrl, esquemaValido, LARGO_MAXIMO } from './resultado';
export type { EstadoPago, ResultadoPago } from './resultado';

interface Nativo {
  pagar(url: string, esquema: string, sesionPrivada: boolean): Promise<string | null>;
  cerrar(): Promise<void>;
  tomarPendiente(): Promise<string | null>;
}

const nativo: Nativo | undefined = NativeModules.QuickPayCheckout;

/** Error al abrir la hoja. `codigo`: argumento_invalido, en_curso, sin_navegador, sin_actividad, no_inicio, error_sesion o sin_modulo. */
export class QuickPayCheckoutError extends Error {
  constructor(public readonly codigo: string, mensaje?: string) {
    super(mensaje ?? codigo);
    this.name = 'QuickPayCheckoutError';
  }
}

function modulo(): Nativo {
  if (!nativo) {
    throw new QuickPayCheckoutError(
      'sin_modulo',
      `El módulo nativo no está enlazado (${Platform.OS}). ¿Corriste pod install / reconstruiste la app?`,
    );
  }
  return nativo;
}

/**
 * Abre la página de pago `url` (la creó TU servidor con app_return_url "<esquema>://quickpay")
 * y espera a que vuelva o se cierre. El resultado es solo para la interfaz.
 *
 * `sesionPrivada` solo cambia iOS: con `true` no sale el aviso «… quiere utilizar … para iniciar
 * sesión», pero la página no recuerda los datos de quien paga entre un pago y otro.
 */
export async function pagar(
  url: string,
  esquema: string,
  { sesionPrivada = false }: { sesionPrivada?: boolean } = {},
): Promise<ResultadoPago> {
  if (!urlValida(url)) throw new QuickPayCheckoutError('argumento_invalido', 'La url de pago debe ser https.');
  if (!esquemaValido(esquema)) throw new QuickPayCheckoutError('argumento_invalido', 'Esquema inválido.');
  let vuelta: string | null;
  try {
    vuelta = await modulo().pagar(url, esquema, sesionPrivada);
  } catch (e: unknown) {
    const err = e as { code?: string; message?: string };
    throw new QuickPayCheckoutError(err.code ?? 'error_sesion', err.message);
  }
  return desdeUrl(vuelta, esquema);
}

/** Cierra la hoja si está abierta (p. ej. tu servidor ya vio el cobro). `pagar` termina «cancelado». */
export async function cerrar(): Promise<void> {
  await nativo?.cerrar();
}

/** Toma y borra el resultado que llegó cuando nadie lo esperaba (solo Android). Llámalo al arrancar. */
export async function resultadoPendiente(esquema: string): Promise<ResultadoPago | null> {
  const v = await nativo?.tomarPendiente();
  return v ? desdeUrl(v, esquema) : null;
}

/** Escucha resultados tardíos (solo Android). Devuelve la función para dejar de escuchar. */
export function alResultadoTardio(esquema: string, fn: (r: ResultadoPago) => void): () => void {
  if (!nativo) return () => {};
  const emisor = new NativeEventEmitter(NativeModules.QuickPayCheckout);
  const sub = emisor.addListener('QuickPayResultadoTardio', (...datos) => fn(desdeUrl(String(datos[0]), esquema)));
  return () => sub.remove();
}

const QuickPayCheckout = { pagar, cerrar, resultadoPendiente, alResultadoTardio, desdeUrl };
export default QuickPayCheckout;
