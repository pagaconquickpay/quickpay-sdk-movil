#!/usr/bin/env bash
# Corre un comando y, si falla, deja el final de su salida como anotación pública de la corrida.
# Uso: correr.sh <nombre> <comando…>
set -uo pipefail
nombre="$1"; shift
log="$(mktemp)"
for intento in 1 2 3; do
  "$@" 2>&1 | tee "$log"
  codigo=${PIPESTATUS[0]}
  # Solo se repite si falló una descarga (los repositorios públicos limitan a los runners).
  [[ $codigo -ne 0 && $intento -lt 3 ]] && grep -qE 'status code (429|5[0-9][0-9])|Too Many Requests|Could not GET|ECONNRESET|was not found in any of the following sources' "$log" || break
  sleep $((intento * 60))
done
if [[ $codigo -ne 0 ]]; then
  resumen="$(grep -aiE 'error|fail|warning: unre|e: |what went wrong|not found' "$log" | grep -avE '^\s*(at |> Task)' | tail -25; echo '--- final'; tail -40 "$log")"
  resumen="$(printf '%s' "$resumen" | cut -c1-400 | tail -c 12000)"
  resumen="${resumen//'%'/%25}"; resumen="${resumen//$'\r'/}"; resumen="${resumen//$'\n'/%0A}"
  echo "::error title=$nombre::$resumen"
fi
exit "$codigo"
