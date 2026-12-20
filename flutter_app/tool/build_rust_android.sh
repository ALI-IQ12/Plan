#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
ndk="${ANDROID_NDK_HOME:-${ANDROID_HOME:?}/ndk/28.2.13676358}"
bin="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin"
build_target() {
  local triple="$1" clang="$2" abi="$3" key symbols lib
  key="${triple^^}"
  key="${key//-/_}"
  env "CARGO_TARGET_${key}_LINKER=$bin/${clang}26-clang" \
    RUSTFLAGS="-C link-arg=-Wl,-z,max-page-size=16384" \
    cargo build --locked --manifest-path rust/Cargo.toml --release --target "$triple"
  lib="${CARGO_TARGET_DIR:-rust/target}/$triple/release/libkhattati.so"
  symbols=$("$bin/llvm-nm" -D --defined-only "$lib")
  for symbol in kh_schedule kh_pdf kh_free Java_iq_school_khattati_plan_NativeCore_{schedule,pdf}; do
    grep -F " $symbol" <<<"$symbols"
  done
  install -Dm755 "$lib" "android/app/src/main/jniLibs/$abi/libkhattati.so"
}
build_target aarch64-linux-android aarch64-linux-android arm64-v8a
build_target armv7-linux-androideabi armv7a-linux-androideabi armeabi-v7a
build_target x86_64-linux-android x86_64-linux-android x86_64
