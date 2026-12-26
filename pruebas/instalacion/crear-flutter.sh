#!/usr/bin/env bash
# App de Flutter nueva con el plugin instalado desde GitHub. Uso: crear-flutter.sh <carpeta padre> <etiqueta>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$1"; cd "$1"
flutter --version
flutter create --platforms=android,ios --org com.ejemplo prueba
cd prueba
perl -0pi -e 's#\ndependencies:\n#\ndependencies:\n  quickpay_checkout:\n    git:\n      url: https://github.com/pagaconquickpay/quickpay-sdk-movil.git\n      path: flutter/quickpay_checkout\n      ref: '"$2"'\n#' pubspec.yaml
perl -0pi -e 's/defaultConfig \{/defaultConfig {\n        manifestPlaceholders["quickpayEsquema"] = "quickpayprueba"/' android/app/build.gradle.kts
perl -0pi -e 's#<dict>#<dict>\n\t<key>CFBundleURLTypes</key>\n\t<array><dict><key>CFBundleURLSchemes</key><array><string>quickpayprueba</string></array></dict></array>#' ios/Runner/Info.plist
cp "$aqui/flutter/main.dart" lib/main.dart; rm -rf test
flutter pub get
flutter analyze --no-fatal-infos
