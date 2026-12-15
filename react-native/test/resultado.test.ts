// node --test test/  (Node 22.18+ quita los tipos solo)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { desdeUrl, esquemaValido, urlValida } from '../src/resultado.ts';

// Mismos casos que Flutter, Android e iOS: ../pruebas/vectores.json
const { casos } = JSON.parse(readFileSync(new URL('../../pruebas/vectores.json', import.meta.url), 'utf8'));

test('hay casos', () => assert.ok(casos.length > 0));

for (const c of casos) {
  test(c.nombre, () => {
    const r = desdeUrl(c.url, c.esquema);
    assert.equal(r.estado, c.estado);
    assert.equal(r.referencia, c.referencia);
    assert.equal(r.linkId, c.linkId);
  });
}

test('valida esquema', () => {
  assert.ok(esquemaValido('miapp'));
  assert.ok(esquemaValido('com.tienda-app'));
  for (const e of ['MiApp', 'http', 'https', '1app', 'mi app', '', 'mi_app']) assert.ok(!esquemaValido(e), e);
});

test('valida url', () => {
  assert.ok(urlValida('https://pay.pagaconquickpay.com/l/lnk_1'));
  for (const u of ['http://pay.pagaconquickpay.com/l/x', 'javascript:alert(1)', 'https://', '']) assert.ok(!urlValida(u), u);
});
