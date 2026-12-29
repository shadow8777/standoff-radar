#!/bin/bash
# Build the Standoff 2 radar dylib + Terminus Injector app (macOS only).
set -euo pipefail
cd "$(dirname "$0")"
SDK="${SDK:-$(xcrun --sdk iphoneos --show-sdk-path)}"
CLANG="$(xcrun --find clang)"
ARCH="${ARCH:-arm64}"
MIN_IOS="${MIN_IOS:-12.0}"
ROOT="$(cd ../.. && pwd)"
mkdir -p build

echo "==> radar dylib (libgamedata.dylib)"
$CLANG -x objective-c++ -arch "$ARCH" -isysroot "$SDK" -miphoneos-version-min="$MIN_IOS" \
  -fobjc-arc -fobjc-runtime=ios -O2 -Wall -Wno-unused-parameter \
  -I"$ROOT/StandoffCheat/include" -I"$ROOT/StandoffCheat/src" -I. \
  -dynamiclib -undefined dynamic_lookup -Wl,-x \
  -install_name "@executable_path/Frameworks/libgamedata.dylib" \
  -framework Foundation -framework UIKit -framework CoreGraphics -framework QuartzCore \
  -o build/libgamedata.dylib \
  radar_main.mm \
  "$ROOT/StandoffCheat/src/il2cpp_resolver.mm"

echo "==> Terminus Injector app"
$CLANG -x objective-c -arch "$ARCH" -isysroot "$SDK" -miphoneos-version-min="$MIN_IOS" \
  -fobjc-arc -fobjc-runtime=ios -O2 \
  -I"$ROOT/Cyanide-terminus/Cyanide/kexploit" -I"$ROOT/Cyanide-terminus/Cyanide/TaskRop" \
  -framework Foundation -framework UIKit \
  -o build/Injector \
  Inject.m \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/kexploit_opa334.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/krw.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/ksafe.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/kutils.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/offsets.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/persistence.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/terminus_a13_legacy.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/terminus_backend.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/terminus_duo_selftest.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/terminus_prober.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/terminus_sbx.m" \
  "$ROOT/Cyanide-terminus/Cyanide/kexploit/vnode.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/Exception.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/MigFilterBypassThread.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/PAC.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/RemoteCall.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/Thread.m" \
  "$ROOT/Cyanide-terminus/Cyanide/TaskRop/VM.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/kaslr/kaslr_slide.c" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/kaslr/kernel_layout.c" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/kaslr/leak.c" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/duo_milestone.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/duo_worker_io.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/hwx_layout.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_ane_read.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_ane_write.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_api.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_bulk.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_private.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_socket.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/krw_util.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/rc_layout.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/target.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/target_profile.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/sources/krw/transport.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/third_party/libgrabkernel2/src/appledb.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/third_party/libgrabkernel2/src/grabkernel.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/third_party/libgrabkernel2/src/utils.m" \
  "$ROOT/Cyanide-terminus/Cyanide/terminus/third_party/partial/src/partial.m"

echo "==> DONE: build/libgamedata.dylib + build/Injector"