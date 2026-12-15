// Intérprete de la URL de vuelta. Sin dependencias: se prueba con `node --test`.

/** Cómo terminó la página de pago, según lo que ella misma informó al volver a la app. */
export type EstadoPago = 'pagado' | 'rechazado' | 'vencido' | 'cancelado' | 'desconocido';

/** Solo para la interfaz: la confirmación del cobro es el webhook o GET /links/:id del servidor. */
export interface ResultadoPago {
  estado: EstadoPago;
  /** Referencia bancaria que informó la página, si la hay. */
  referencia: string | null;
  /** Id del enlace (`link_id`), para que tu servidor consulte GET /links/:id. */
  linkId: string | null;
}

/** Largo máximo aceptado para referencia y link_id; lo que pase se descarta. */
export const LARGO_MAXIMO = 128;

const ESTADOS: ReadonlySet<string> = new Set(['pagado', 'rechazado', 'vencido', 'cancelado']);
const ESQUEMA = /^[a-z][a-z0-9+.\-]*$/;
const DESCONOCIDO: ResultadoPago = { estado: 'desconocido', referencia: null, linkId: null };

export function esquemaValido(esquema: string): boolean {
  return ESQUEMA.test(esquema) && esquema !== 'http' && esquema !== 'https';
}

export function urlValida(url: string): boolean {
  return /^https:\/\/[^/?#\s]+/.test(url);
}

/**
 * Interpreta `<esquema>://quickpay?estado=…&referencia=…&link_id=…`. `null` = la hoja se cerró
 * sin volver (cancelado). Otro esquema u otro host, o un estado fuera de la lista = desconocido.
 * (Sin `URL` de JS a propósito: en React Native no siempre está completa.)
 */
export function desdeUrl(url: string | null | undefined, esquema: string): ResultadoPago {
  if (url == null) return { estado: 'cancelado', referencia: null, linkId: null };
  const m = /^([A-Za-z][A-Za-z0-9+.\-]*):\/\/([^/?#]*)[^?#]*(?:\?([^#]*))?/.exec(url);
  if (!m || /\s/.test(url)) return DESCONOCIDO;
  const [, scheme, host, query] = m;
  if (scheme.toLowerCase() !== esquema.toLowerCase() || host.toLowerCase() !== 'quickpay') {
    return DESCONOCIDO;
  }
  const params = new Map<string, string>();
  try {
    for (const par of (query ?? '').split('&')) {
      if (!par) continue;
      const i = par.indexOf('=');
      const k = decodeURIComponent((i < 0 ? par : par.slice(0, i)).replace(/\+/g, ' '));
      const v = i < 0 ? '' : decodeURIComponent(par.slice(i + 1).replace(/\+/g, ' '));
      if (!params.has(k)) params.set(k, v);
    }
  } catch {
    return DESCONOCIDO;
  }
  const estado = params.get('estado');
  return {
    estado: estado !== undefined && ESTADOS.has(estado) ? (estado as EstadoPago) : 'desconocido',
    referencia: limpio(params.get('referencia')),
    linkId: limpio(params.get('link_id')),
  };
}

function limpio(v: string | undefined): string | null {
  if (v === undefined) return null;
  const t = v.trim();
  if (!t || t.length > LARGO_MAXIMO) return null;
  // Caracteres de control: nadie legítimo los manda y se verían raros en pantalla.
  for (let i = 0; i < t.length; i++) {
    const c = t.charCodeAt(i);
    if (c < 0x20 || c === 0x7f) return null;
  }
  return t;
}
