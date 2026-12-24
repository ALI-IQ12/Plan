#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
toolchain="$ANDROID_NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin"
mkdir -p out/lib
for spec in aarch64-linux-android:arm64-v8a armv7-linux-androideabi:armeabi-v7a x86_64-linux-android:x86_64; do
    target=$(echo "$spec" | cut -d: -f1)
    abi=$(echo "$spec" | cut -d: -f2)
    prefix=$(echo "$target" | sed s/armv7-/armv7a-/)
    var=$(echo "$target" | tr 'a-z-' 'A-Z_')
    export "CARGO_TARGET_""$var""_LINKER=$toolchain/""$prefix""26-clang"
    export "CARGO_TARGET_""$var""_RUSTFLAGS=-C link-arg=-Wl,-z,max-page-size=16384"
    cargo build --locked --release --lib --target "$target"
    mkdir -p "out/lib/$abi"
    cp "target/$target/release/libkhattati.so" "out/lib/$abi/"
done
