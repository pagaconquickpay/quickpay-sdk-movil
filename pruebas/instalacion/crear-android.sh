#!/usr/bin/env bash
# App de Android nueva. Uso: crear-android.sh <destino> <repo maven> <versión SDK> <AGP> <Kotlin o -> <Gradle>
set -euo pipefail
aqui="$(cd "$(dirname "$0")" && pwd)"; raiz="$aqui/../.."; d="$1"
mkdir -p "$d"; cp -R "$aqui/android/." "$d/"
cp "$raiz/android/gradlew" "$d/"; mkdir -p "$d/gradle"; cp -R "$raiz/android/gradle/wrapper" "$d/gradle/"
sed -i -E "s#gradle-[0-9.]+-all#gradle-$6-bin#; /distributionSha256Sum/d" "$d/gradle/wrapper/gradle-wrapper.properties"
sed -i "s#@MAVEN@#$2#" "$d/settings.gradle.kts"
sed -i "s#@VERSION@#$3#; s#@AGP@#$4#" "$d/app/build.gradle.kts"
[[ "$5" == "-" ]] || sed -i "s#//KOTLIN ##; s#@KOTLIN@#$5#" "$d/app/build.gradle.kts"
