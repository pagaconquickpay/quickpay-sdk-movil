#!/usr/bin/env bash
# En una Mac. Uso: probar-ios.sh <id del simulador> <.app> <bundle id>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; d="${RUNNER_TEMP:-/tmp}/pagina"
"$aqui/pagina/arrancar.sh" "$d" quickpayprueba
xcrun simctl bootstatus "$1" -b >/dev/null
xcrun simctl keychain "$1" add-root-cert "$d/ca.pem"
xcrun simctl install "$1" "$2"
r="${RUNNER_TEMP:-/tmp}/recorrido"; cp -R "$aqui/ios-recorrido" "$r"; cd "$r"
command -v xcodegen >/dev/null || brew install xcodegen
xcodegen generate
export TEST_RUNNER_APP="$3"
"$aqui/correr.sh" "Recorrido iOS" xcodebuild test -project Recorrido.xcodeproj -scheme Recorrido -destination "id=$1" -derivedDataPath dd
