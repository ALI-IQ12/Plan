#!/usr/bin/env bash
set -euo pipefail
umask 077
input="${1:?Provide the unsigned APK}"
key="${2:?Provide a private keystore path outside the checkout}"
pass="${3:?Provide the password file outside the checkout}"
output="${4:?Provide the destination APK path}"
tools="${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/35.0.1"
expected=bc02463f9e19566762aa439835a8f8076cada7f56efdf74b097c4f5a76af79ae
[[ ! -e "$output" ]]
badging="$("$tools/aapt" dump badging "$input")"
grep -F "package: name='iq.school.khattati.plan.art251' versionCode='9' versionName='2.6.0'" <<< "$badging"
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
