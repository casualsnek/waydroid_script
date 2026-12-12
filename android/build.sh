#!/usr/bin/env bash
# Compila el APK de Waydroid Extras Script (WebView + puente a Termux) sin Gradle.
# Requisitos: Android SDK build-tools 35.0.0 + platforms/android-35 y JDK 21.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-$HOME/Android/Sdk}}"
BT="${ANDROID_BUILD_TOOLS:-$SDK/build-tools/35.0.0}"
PLATFORM="${ANDROID_PLATFORM:-$SDK/platforms/android-35/android.jar}"
if [[ -z "${JAVA_HOME:-}" || ! -d "${JAVA_HOME:-}" ]]; then
  if [[ -d /usr/lib/jvm/java-21-openjdk-amd64 ]]; then JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
  elif command -v javac >/dev/null 2>&1; then JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"; fi
fi
export JAVA_HOME="${JAVA_HOME:-}"
[[ -n "${JAVA_HOME:-}" && -d "$JAVA_HOME/bin" ]] && PATH="$JAVA_HOME/bin:$PATH"
NAME="waydroid-script-2026"; PKG="com.bender35.waydroidscript2026"
OUT="$HERE/build"; rm -rf "$OUT"; mkdir -p "$OUT/classes" "$OUT/dex"
"$BT/aapt2" link -I "$PLATFORM" --manifest "$HERE/AndroidManifest.xml" -A "$HERE/assets" -o "$OUT/base.apk" --min-sdk-version 24 --target-sdk-version 35 --version-code 1 --version-name 1.0
javac -source 8 -target 8 -classpath "$PLATFORM" -d "$OUT/classes" $(find "$HERE/src" -name '*.java')
"$BT/d8" --lib "$PLATFORM" --min-api 24 --output "$OUT/dex" $(find "$OUT/classes" -name '*.class')
cp "$OUT/base.apk" "$OUT/unsigned.apk"
( cd "$OUT/dex" && zip -q "$OUT/unsigned.apk" classes.dex )
"$BT/zipalign" -f 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
KS="${ANDROID_DEBUG_KEYSTORE:-$HOME/.android/debug.keystore}"
if [ ! -f "$KS" ]; then mkdir -p "$(dirname "$KS")"; keytool -genkeypair -v -keystore "$KS" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1; fi
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:android --key-pass pass:android --ks-key-alias androiddebugkey --out "$HERE/$NAME.apk" "$OUT/aligned.apk"
echo "APK: $HERE/$NAME.apk"
