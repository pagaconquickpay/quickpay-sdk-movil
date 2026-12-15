#!/usr/bin/env bash
# La lógica nativa de Android vive en android/checkout (fuente única). El plugin de Flutter y el
# módulo de React Native llevan una COPIA idéntica (mismo paquete com.pagaconquickpay.checkout, así
# que una app no puede meter dos a la vez: Gradle avisa por clases duplicadas).
#   tools/sincronizar-android.sh            copia la fuente a los otros dos
#   tools/sincronizar-android.sh --verificar  falla si alguna copia difiere
set -euo pipefail
raiz="$(cd "$(dirname "$0")/.." && pwd)"
fuente="$raiz/android/checkout/src/main/java/com/pagaconquickpay/checkout"
archivos=(QuickPayCheckoutActivity.kt QuickPayRedirectActivity.kt QuickPayVuelta.kt)
destinos=(
  "$raiz/flutter/quickpay_checkout/android/src/main/kotlin/com/pagaconquickpay/checkout"
  "$raiz/react-native/android/src/main/java/com/pagaconquickpay/checkout"
)
manifiestos=(
  "$raiz/flutter/quickpay_checkout/android/src/main/AndroidManifest.xml"
  "$raiz/react-native/android/src/main/AndroidManifest.xml"
)
estado=0
for d in "${destinos[@]}"; do
  mkdir -p "$d"
  for a in "${archivos[@]}"; do
    if [[ "${1:-}" == "--verificar" ]]; then
      cmp -s "$fuente/$a" "$d/$a" || { echo "DIFIERE: $d/$a"; estado=1; }
    else
      cp "$fuente/$a" "$d/$a"
    fi
  done
done
for m in "${manifiestos[@]}"; do
  if [[ "${1:-}" == "--verificar" ]]; then
    cmp -s "$raiz/android/checkout/src/main/AndroidManifest.xml" "$m" || { echo "DIFIERE: $m"; estado=1; }
  else
    mkdir -p "$(dirname "$m")"; cp "$raiz/android/checkout/src/main/AndroidManifest.xml" "$m"
  fi
done
[[ "${1:-}" == "--verificar" && $estado -eq 0 ]] && echo "Copias de Android al día."
exit $estado
