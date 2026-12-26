// Página de pago SIMULADA para probar el SDK. Sin llaves ni dinero: solo vuelve a la app con el
// estado que diga la ruta (/pagado, /rechazado), con la misma forma de URL que la página real.
import { createServer } from 'node:https';
import { createServer as tcp } from 'node:net';
import { readFileSync } from 'node:fs';

const [carpeta, esquema] = process.argv.slice(2);
const ESTADOS = new Set(['pagado', 'rechazado']);
createServer(
  { key: readFileSync(`${carpeta}/llave.pem`), cert: readFileSync(`${carpeta}/cert.pem`) },
  (req, res) => {
    const estado = req.url.slice(1);
    if (!ESTADOS.has(estado)) { res.writeHead(404); res.end(); return; }
    const vuelta = `${esquema}://quickpay?estado=${estado}&referencia=PRUEBA01&link_id=lnk_prueba`;
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end(`<!doctype html><html lang="es"><meta name="viewport" content="width=device-width"><title>Pago de prueba</title>
<body style="font:24px sans-serif;padding:40px 20px"><p>Pago de prueba</p>
<p><a style="display:block;padding:30px;background:#1975f1;color:#fff" href="${vuelta.replace(/&/g, '&amp;')}">Volver a la app</a></p></body></html>`);
  },
).listen(8443, () => console.log('página de prueba en https://localhost:8443'));

// Acepta y cuelga a los 40 s: para la app es una petición que termina mientras la hoja está abierta.
tcp((s) => { s.on('error', () => {}); setTimeout(() => s.destroy(), 40000); }).listen(8444);
