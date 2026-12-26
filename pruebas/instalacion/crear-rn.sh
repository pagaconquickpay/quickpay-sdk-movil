#!/usr/bin/env bash
# App de React Native o Expo nueva con el SDK instalado desde GitHub.
# Uso: crear-rn.sh <carpeta padre> <versión de RN | expo> <url del .tgz> <android|ios>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$1"; cd "$1"
if [[ "$2" == expo ]]; then
  npx --yes create-expo-app@latest Prueba --template blank-typescript --yes
  cd Prueba
  echo "allow-remote=root" >> .npmrc # npm 12 no instala desde una dirección sin esto
  npm install "$3"
  node -e '
    const f = "./app.json", j = JSON.parse(require("fs").readFileSync(f));
    j.expo.android = { ...j.expo.android, package: "com.ejemplo.tienda" };
    j.expo.ios = { ...j.expo.ios, bundleIdentifier: "com.ejemplo.tienda" };
    j.expo.plugins = [...(j.expo.plugins ?? []), ["@quickpay/checkout-react-native", { esquema: "quickpayprueba" }]];
    require("fs").writeFileSync(f, JSON.stringify(j, null, 2));'
  cp "$aqui/react-native/App.tsx" App.tsx
  npx tsc --noEmit
  CI=1 npx expo prebuild --platform "$4" --no-install
  echo "expo $(node -p 'require("expo/package.json").version'), react-native $(node -p 'require("react-native/package.json").version')"
else
  npx --yes @react-native-community/cli@latest init Prueba --version "$2" --pm npm --install-pods false --skip-git-init
  cd Prueba
  echo "allow-remote=root" >> .npmrc # npm 12 no instala desde una dirección sin esto
  npm install "$3"
  cp "$aqui/react-native/App.tsx" App.tsx
  npx tsc --noEmit
  npx jest
  perl -0pi -e 's/defaultConfig \{/defaultConfig {\n        manifestPlaceholders["quickpayEsquema"] = "quickpayprueba"/' android/app/build.gradle
  if [[ "$4" == ios ]]; then
    /usr/libexec/PlistBuddy -c 'Add :CFBundleURLTypes array' -c 'Add :CFBundleURLTypes:0 dict' \
      -c 'Add :CFBundleURLTypes:0:CFBundleURLSchemes array' -c 'Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string quickpayprueba' ios/Prueba/Info.plist
  fi
fi
