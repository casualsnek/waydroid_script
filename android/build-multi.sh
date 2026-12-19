#!/usr/bin/env bash
# Compila APKs separados para Android 13 (API 33) y Android 16 (API 36) sin Gradle.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
BT="${ANDROID_BUILD_TOOLS:-$SDK/build-tools/35.0.0}"
NAME="$(basename "$(dirname "$HERE")")"

if command -v javac >/dev/null 2>&1; then
  JH="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
  export JAVA_HOME="${JAVA_HOME:-$JH}"
  PATH="$JAVA_HOME/bin:$PATH"
fi

KS="${ANDROID_DEBUG_KEYSTORE:-$HOME/.android/debug.keystore}"
if [ ! -f "$KS" ]; then
  mkdir -p "$(dirname "$KS")"
  keytool -genkeypair -v -keystore "$KS" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi

for spec in "33:android13" "36:android16"; do
  api="${spec%%:*}"; label="${spec##*:}"
  JAR="$SDK/platforms/android-$api/android.jar"
  [ -f "$JAR" ] || { echo "Falta $JAR" >&2; exit 1; }
  OUT="$HERE/build-$api"
  rm -rf "$OUT"; mkdir -p "$OUT/classes" "$OUT/dex"

  # Manifiesto adaptado a la API destino
  sed -E "s/android:minSdkVersion=\"[0-9]+\"/android:minSdkVersion=\"24\"/; \
          s/android:targetSdkVersion=\"[0-9]+\"/android:targetSdkVersion=\"$api\"/" \
      "$HERE/AndroidManifest.xml" > "$OUT/AndroidManifest.xml"

  "$BT/aapt2" link -I "$JAR" --manifest "$OUT/AndroidManifest.xml" \
      -A "$HERE/assets" -o "$OUT/base.apk" \
      --min-sdk-version 24 --target-sdk-version "$api" \
      --version-code 1 --version-name "1.0"

  javac --release 8 -encoding UTF-8 -classpath "$JAR" -d "$OUT/classes" \
      $(find "$HERE/src" -name '*.java')

  "$BT/d8" --lib "$JAR" --min-api 24 --output "$OUT/dex" \
      $(find "$OUT/classes" -name '*.class')

  cp "$OUT/base.apk" "$OUT/unsigned.apk"
  ( cd "$OUT/dex" && zip -q "$OUT/unsigned.apk" classes.dex )
  "$BT/zipalign" -f 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
  "$BT/apksigner" sign --ks "$KS" --ks-pass pass:android --key-pass pass:android \
      --ks-key-alias androiddebugkey --out "$HERE/$NAME-$label.apk" "$OUT/aligned.apk"
  echo "APK Android $api: $HERE/$NAME-$label.apk"
done
