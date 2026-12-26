#!/usr/bin/env bash
# Con un emulador prendido. Uso: probar-android.sh <apk> <paquete>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"
"$aqui/pagina/arrancar.sh" "${RUNNER_TEMP:-/tmp}/pagina" quickpayprueba
# Solo en este emulador: Chrome sin pantallas de bienvenida y aceptando el certificado de prueba.
adb shell "echo '_ --disable-fre --no-default-browser-check --no-first-run --ignore-certificate-errors' > /data/local/tmp/chrome-command-line"
adb shell am set-debug-app --persistent com.android.chrome
adb shell am force-stop com.android.chrome
adb reverse tcp:8443 tcp:8443
adb reverse tcp:8444 tcp:8444
adb install -r "$1"
echo "::notice title=Chrome::$(adb shell dumpsys package com.android.chrome | grep -m1 versionName | tr -d ' \r')"
adb shell settings put global hide_error_dialogs 1
if ! "$aqui/correr.sh" "Maestro Android" maestro test -e APP="$2" "$aqui/flujos/vuelta.yaml"; then
  adb shell uiautomator dump /sdcard/u.xml >/dev/null || true
  echo "::error title=Pantalla::$(adb shell cat /sdcard/u.xml | grep -oE '(text|content-desc)="[^"]+"' | sort -u | tr '\n' ' ' | cut -c1-3000)"
  echo "::error title=Logcat::$(adb logcat -d -t 3000 | grep -E 'AndroidRuntime: [^>CVSU]|ReactNativeJS|QuickPay|START u0' | tail -30 | cut -c1-300 | sed 's/%/%25/g' | awk '{printf "%s%%0A",$0}')"
  exit 1
fi
