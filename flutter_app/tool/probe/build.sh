#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
dir="$RUNNER_TEMP/probe"
tools="$ANDROID_HOME/build-tools/35.0.1"
sdk="$ANDROID_HOME/platforms/android-36/android.jar"
mkdir -p "$dir/classes"
javac --release 8 -encoding UTF-8 -classpath "$sdk" -d "$dir/classes" HybridProbe.java
"$tools/d8" --lib "$sdk" --min-api 26 --output "$dir" "$dir/classes/iq/school/khattati/probe/HybridProbe.class"
"$tools/aapt" package -f -M AndroidManifest.xml -I "$sdk" -F "$dir/probe.apk"
cd "$dir"
zip -q probe.apk classes.dex
"$tools/zipalign" -f 4 probe.apk aligned.apk
"$tools/apksigner" sign --ks "$1" --ks-key-alias khattati --ks-pass "file:$2" --out "$RUNNER_TEMP/probe.apk" aligned.apk
