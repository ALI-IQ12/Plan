#!/usr/bin/env bash
set -euo pipefail
umask 077
input="${1:?Provide the unsigned APK}"
key="${2:?Provide a private keystore path outside the checkout}"
pass="${3:?Provide the password file outside the checkout}"
output="${4:?Provide the destination APK path}"
tools="${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/${KHATTATI_BUILD_TOOLS:-35.0.1}"
expected=859a6339c787626272128011327b1c21fdd06a31c6a81698246f1f26d62121da
root="$(cd "$(dirname "$0")/.." && pwd)"
version="$(awk '$1 == "version:" {print $2}' "$root/pubspec.yaml")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]]
identity="package: name='iq.school.khattati.plan.art251' versionCode='${version#*+}' versionName='${version%+*}'"
[[ ! -e "$output" && ! -e "$output.sha256" ]]
badging="$("$tools/aapt" dump badging "$input")"
grep -F "$identity" <<< "$badging"
actual="$(keytool -exportcert -storetype PKCS12 -keystore "$key" -alias khattati -storepass:file "$pass" | sha256sum | cut -d' ' -f1)"
[[ "$actual" == "$expected" ]] || { echo "Unexpected signing certificate" >&2; exit 1; }
stage="$(mktemp -d)"
trap 'rm -f "$stage/check.apk" "$stage/check.apk.idsig"; rmdir "$stage"' EXIT
"$tools/apksigner" sign --ks "$key" --ks-key-alias khattati --ks-pass "file:$pass" \
    --v4-signing-enabled false --out "$stage/check.apk" "$input"
certs="$("$tools/apksigner" verify --verbose --print-certs "$stage/check.apk")"
grep -Fx "Signer #1 certificate SHA-256 digest: $expected" <<< "$certs"
grep -Fx "Number of signers: 1" <<< "$certs"
"$tools/zipalign" -c 4 "$stage/check.apk"
mv "$stage/check.apk" "$output"
(cd "$(dirname "$output")" && sha256sum "$(basename "$output")" > "$(basename "$output").sha256")
