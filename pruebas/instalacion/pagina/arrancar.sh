#!/usr/bin/env bash
# Certificados de un solo uso y página de prueba. Uso: arrancar.sh <carpeta> <esquema>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; d="$1"; mkdir -p "$d"
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Prueba SDK" -keyout "$d/ca-llave.pem" -out "$d/ca.pem" \
  -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign" 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=localhost" -keyout "$d/llave.pem" -out "$d/pedido.pem" 2>/dev/null
printf 'subjectAltName=DNS:localhost\nextendedKeyUsage=serverAuth\nbasicConstraints=CA:FALSE\n' > "$d/ext.cnf"
openssl x509 -req -in "$d/pedido.pem" -CA "$d/ca.pem" -CAkey "$d/ca-llave.pem" -CAcreateserial -days 30 -extfile "$d/ext.cnf" -out "$d/cert.pem" 2>/dev/null
nohup node "$aqui/servidor.mjs" "$d" "$2" > "$d/servidor.log" 2>&1 &
for _ in $(seq 1 20); do curl -fsS --cacert "$d/ca.pem" https://localhost:8443/pagado >/dev/null 2>&1 && exit 0; sleep 0.5; done
cat "$d/servidor.log"; exit 1
