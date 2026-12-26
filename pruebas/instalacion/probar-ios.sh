#!/usr/bin/env bash
# En una Mac. Uso: probar-ios.sh <id del simulador> <.app> <bundle id>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; d="${RUNNER_TEMP:-/tmp}/pagina"
"$aqui/pagina/arrancar.sh" "$d" quickpayprueba
xcrun simctl bootstatus "$1" -b >/dev/null
xcrun simctl keychain "$1" add-root-cert "$d/ca.pem"
xcrun simctl install "$1" "$2"
"$aqui/correr.sh" "Maestro iOS" maestro --device "$1" test -e APP="$3" "$aqui/flujos/vuelta.yaml" && exit 0
echo "::error title=Pantalla::$(maestro --device "$1" hierarchy 2>/dev/null | grep -oE '"(text|accessibilityText|title)" *: *"[^"]+"' | sort -u | tr '\n' ' ' | cut -c1-3000)"
exit 1
