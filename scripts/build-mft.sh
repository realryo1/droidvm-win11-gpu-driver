#!/usr/bin/env bash
# Build DroidVM virtio-media hardware encoder MFTs (H.264 & HEVC) for
# arm64 (native), arm64ec (x64 emulation), and x86 (WOW64), plus ARM64X pure
# forwarder DLLs so one CLSID serves both native ARM64 and emulated x64 apps
# (e.g. OBS Studio).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/versions.env"
SRC=${SRC:-$ROOT/src}
OUT=${OUT:-$ROOT/out/mft}
WINSDK=${WINSDK:-$HOME/winsdk}
D11="$SRC/virtio-d3d11"
mkdir -p "$OUT"

# Collect WinSDK DDK/D3DKMT headers (for d3dkmthk.h VideoEncode metering)
SDKINC="$WINSDK/sdk/Include/$SDKVER"
MINGWINC=$(aarch64-w64-mingw32-clang -print-resource-dir | sed "s#/lib/clang/.*##")/generic-w64-mingw32/include
INC="$OUT/wddm-inc"
rm -rf "$INC" && mkdir -p "$INC"
python3 "$ROOT/scripts/collect-ddk-headers.py" "$INC" "$MINGWINC" "$SDKINC/um" "$SDKINC/shared" -- d3dkmthk.h

CFLAGS="-O2 -std=c99 -Wall -Wextra -Wno-unused-parameter -D_WIN32_WINNT=0x0A00 -DWINVER=0x0A00 -fno-strict-aliasing -DVMEDIA_CLIENT_STATIC -DDVM_VENC_METER"
LIBS="-lmfplat -lmfuuid -lole32 -luuid -ladvapi32"
SRCS="$D11/mft/droidvm_mft_log.c $D11/mft/droidvm_mft_encoder.c $D11/mft/droidvm_mft_class.c $D11/mft/droidvm_mft_reg.c $D11/vmedia_client.c"

build_one() {
  local mode="$1" arch="$2" prefix="$3" out_dll="$4"
  echo "=== MFT $mode / $arch -> $(basename "$out_dll") ==="
  # shellcheck disable=SC2086
  "$prefix-clang" -shared -o "$out_dll" \
    $CFLAGS -DMFT_BUILD_MODE="$mode" \
    -I"$D11" -I"$D11/mft" -I"$INC" \
    $SRCS \
    "$D11/mft/mft_h264_decoder.def" \
    $LIBS -Wl,--no-insert-timestamp
}

SYSROOT=$(aarch64-w64-mingw32-clang -print-resource-dir | sed 's#/lib/clang/.*##')

make_arm64x_forwarder() {
  local base="$1" # e.g. mft_h264_encoder
  local native_name="${base}_native"
  local ec_name="${base}_arm64ec"
  local out_dll="$OUT/${base}_arm64.dll"
  local tmp_def="$OUT/.def-${base}"
  mkdir -p "$tmp_def"
  echo '' > "$tmp_def/empty.c"
  aarch64-w64-mingw32-clang -c "$tmp_def/empty.c" -o "$tmp_def/empty_arm64.obj"
  arm64ec-w64-mingw32-clang -c "$tmp_def/empty.c" -o "$tmp_def/empty_arm64ec.obj"
  cat > "$tmp_def/native.def" <<EOF
EXPORTS
    DllGetClassObject = ${native_name}.DllGetClassObject
    DllCanUnloadNow = ${native_name}.DllCanUnloadNow
    DllRegisterServer = ${native_name}.DllRegisterServer
    DllUnregisterServer = ${native_name}.DllUnregisterServer
EOF
  cat > "$tmp_def/ec.def" <<EOF
EXPORTS
    DllGetClassObject = ${ec_name}.DllGetClassObject
    DllCanUnloadNow = ${ec_name}.DllCanUnloadNow
    DllRegisterServer = ${ec_name}.DllRegisterServer
    DllUnregisterServer = ${ec_name}.DllUnregisterServer
EOF
  echo "=== MFT ARM64X forwarder -> $(basename "$out_dll") ==="
  lld-link /machine:arm64x /dll /noentry \
    /def:"$tmp_def/ec.def" \
    /defarm64native:"$tmp_def/native.def" \
    "$tmp_def/empty_arm64.obj" "$tmp_def/empty_arm64ec.obj" \
    "$SYSROOT/aarch64-w64-mingw32/lib/libmingwex.a" \
    /out:"$out_dll"
  rm -rf "$tmp_def" "$OUT/${base}_arm64.lib" "$OUT/${base}_arm64.exp"
}

for mode in encoder hevc_encoder; do
  base="mft_h264_encoder"
  [ "$mode" = hevc_encoder ] && base="mft_hevc_encoder"
  build_one "$mode" arm64   aarch64-w64-mingw32 "$OUT/${base}_native.dll"
  build_one "$mode" arm64ec arm64ec-w64-mingw32 "$OUT/${base}_arm64ec.dll"
  build_one "$mode" x86     i686-w64-mingw32    "$OUT/${base}_x86.dll"
  make_arm64x_forwarder "$base"
done

rm -rf "$INC"
ls -la "$OUT"
