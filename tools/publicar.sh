#!/usr/bin/env bash
# Lo corre GitHub Actions (instalacion.yml), nunca una persona: usa el token de la corrida.
# Una versión publicada no se reescribe: si ya existe, falla.
set -euo pipefail
raiz="$(cd "$(dirname "$0")/.." && pwd)"; cd "$raiz"
repo=pagaconquickpay/quickpay-sdk-movil
raw="https://raw.githubusercontent.com/$repo"
remoto="https://x-access-token:${GH_TOKEN}@github.com/$repo.git"
sal() { echo "$1=$2" | tee -a "$GITHUB_OUTPUT"; }
compilar_maven() { # <versión> <carpeta>
  (cd android && ./gradlew :checkout:publishReleasePublicationToCarpetaRepository -PquickpayVersion="$1" -PquickpayMaven="$2")
}
empacar_rn() { (cd react-native && npm pack --pack-destination "$1" >/dev/null); }
subir() { # <carpeta> <rama> <mensaje> [forzar]
  (cd "$1" && git add -A && git -c user.name=quickpay-sdk -c user.email=41898282+github-actions[bot]@users.noreply.github.com commit -qm "$3" \
    && git push -q ${4:+--force} "$remoto" HEAD:"$2" && git rev-parse HEAD)
}
notas() {
  printf '%s\n\n%s\n%s\n' "$1" \
    "Beta. Probado en apps nuevas, instalado desde GitHub, con una página de pago simulada. Todavía sin cobros reales en una app en producción." \
    "Guía: https://docs.pagaconquickpay.com/developers/sdk · Problemas: https://github.com/$repo/issues"
}
tmp="$(mktemp -d)"

case "$GITHUB_REF" in
  refs/heads/*)
    v="0.0.0-candidato.$GITHUB_RUN_NUMBER"
    git init -q "$tmp/c"
    compilar_maven "$v" "$tmp/c/maven"; empacar_rn "$tmp/c"
    sha="$(subir "$tmp/c" refs/heads/candidatos "Candidato de $GITHUB_SHA (solo pruebas)" forzar)"
    sal android si; sal ios si; sal rn si
    sal version "$v"; sal maven "$raw/$sha/maven"
    sal tgz "$raw/$sha/$(basename "$tmp"/c/*.tgz)"
    sal regla "revision: $GITHUB_SHA" ;;
  refs/tags/android-v*)
    v="${GITHUB_REF_NAME#android-v}"
    if git ls-remote --exit-code "$remoto" refs/heads/maven >/dev/null; then git clone -q --depth 1 -b maven "$remoto" "$tmp/m"
    else git init -q "$tmp/m"; fi
    [[ ! -e "$tmp/m/com/pagaconquickpay/checkout/$v" ]] || { echo "::error::la versión $v ya está publicada"; exit 1; }
    compilar_maven "$v" "$tmp/m"
    subir "$tmp/m" refs/heads/maven "com.pagaconquickpay:checkout:$v" >/dev/null
    gh release create "$GITHUB_REF_NAME" --title "Android $v (beta)" --prerelease \
      --notes "$(notas "\`implementation(\"com.pagaconquickpay:checkout:$v\")\` con el repositorio Maven \`$raw/maven\`.")"
    sal android si; sal version "$v"; sal maven "$raw/maven" ;;
  refs/tags/react-native-v*)
    v="${GITHUB_REF_NAME#react-native-v}"
    [[ "$v" == "$(node -p 'require("./react-native/package.json").version')" ]] || { echo "::error::la etiqueta no coincide con package.json"; exit 1; }
    empacar_rn "$tmp"; tgz="quickpay-checkout-react-native-$v.tgz"
    url="https://github.com/$repo/releases/download/$GITHUB_REF_NAME/$tgz"
    gh release create "$GITHUB_REF_NAME" "$tmp/$tgz" --title "React Native $v (beta)" --prerelease --notes "$(notas "\`npm install $url\` (con npm 12, antes: \`echo \"allow-remote=root\" >> .npmrc\`)")"
    sal rn si; sal tgz "$url" ;;
  *)
    gh release create "$GITHUB_REF_NAME" --title "iOS $GITHUB_REF_NAME (beta)" --prerelease \
      --notes "$(notas "Swift Package \`https://github.com/$repo\`, versión $GITHUB_REF_NAME.")"
    sal ios si; sal regla "exactVersion: $GITHUB_REF_NAME" ;;
esac
