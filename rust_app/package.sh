#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tools="$ANDROID_HOME/build-tools/35.0.1"
platform="$ANDROID_HOME/platforms/android-35/android.jar"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/classes" "$stage/dex"
"$tools/aapt2" compile --dir res -o "$stage/resources.zip"
"$tools/aapt2" link -I "$platform" --manifest AndroidManifest.xml -A assets -o "$stage/app.apk" "$stage/resources.zip"
if command -v javac >/dev/null;then
 javac --release 8 -encoding UTF-8 -classpath "$platform" -d "$stage/classes" android/*.java
else
 java -jar "$KHATTATI_ECJ_JAR" -8 -nowarn -encoding UTF-8 -classpath "$platform" -d "$stage/classes" android/*.java
fi
find "$stage/classes" -name '*.class' -print0 | xargs -0 "$tools/d8" --min-api 26 --lib "$platform" --output "$stage/dex"
zip -jq "$stage/app.apk" "$stage/dex/classes.dex"
(cd out && zip -q "$stage/app.apk" lib/*/libkhattati.so)
"$tools/zipalign" -P 16 -f 4 "$stage/app.apk" out/Khattati-unsigned.apk
"$tools/aapt" dump badging out/Khattati-unsigned.apk | grep -E '^(package:|application-label:|native-code:|launchable-activity:)'
unzip -Z1 out/Khattati-unsigned.apk > "$stage/files"
test "$(grep -c '/libkhattati.so$' "$stage/files")" = 3
if grep -E '\.(html|js|css|wasm)$|libflutter.so' "$stage/files";then exit 1;fi
