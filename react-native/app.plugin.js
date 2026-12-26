// Plugin de Expo (npx expo prebuild / EAS Build). En app.json:
//   "plugins": [["@quickpay/checkout-react-native", { "esquema": "miapp" }]]
// Registra el esquema en Android (quickpayEsquema) y en iOS (CFBundleURLTypes). No sirve en Expo Go:
// el SDK trae código nativo.
const { withAppBuildGradle, withInfoPlist } = require('expo/config-plugins');

const ESQUEMA = /^[a-z][a-z0-9+.-]*$/;

module.exports = function conQuickPay(config, { esquema } = {}) {
  if (typeof esquema !== 'string' || !ESQUEMA.test(esquema) || esquema === 'http' || esquema === 'https') {
    throw new Error('@quickpay/checkout-react-native: falta "esquema" en minúsculas (p. ej. "miapp"); no puede ser http ni https.');
  }
  config = withAppBuildGradle(config, (c) => {
    const linea = `manifestPlaceholders["quickpayEsquema"] = "${esquema}"`;
    const previa = /manifestPlaceholders\["quickpayEsquema"\] = "[^"]*"/;
    let g = c.modResults.contents;
    if (previa.test(g)) g = g.replace(previa, linea);
    else if (/defaultConfig\s*\{/.test(g)) g = g.replace(/defaultConfig\s*\{/, (m) => `${m}\n        ${linea}`);
    else throw new Error('@quickpay/checkout-react-native: no encontré defaultConfig en android/app/build.gradle.');
    c.modResults.contents = g;
    return c;
  });
  return withInfoPlist(config, (c) => {
    const tipos = c.modResults.CFBundleURLTypes ?? [];
    if (!tipos.some((t) => (t.CFBundleURLSchemes ?? []).includes(esquema))) {
      tipos.push({ CFBundleURLSchemes: [esquema] });
    }
    c.modResults.CFBundleURLTypes = tipos;
    return c;
  });
};
