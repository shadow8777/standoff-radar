#!/bin/bash
# Build the Standoff 2 radar dylib + Terminus Injector app (macOS only).
set -euo pipefail
cd "$(dirname "$0")"
SDK="${SDK:-$(xcrun --sdk iphoneos --show-sdk-path)}"
CLANG="$(xcrun --find clang)"
ARCH="${ARCH:-arm64e}"
MIN_IOS="${MIN_IOS:-26.2}"
ROOT="$(cd ../.. && pwd)"
CY="$ROOT/Cyanide-terminus/Cyanide"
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
  -fobjc-arc -fobjc-runtime=ios -O2 -Wno-nullability-completeness \
  -I"$CY" -I"$CY/kexploit" -I"$CY/TaskRop" \
  -I"$CY/terminus/sources/krw" -I"$CY/terminus/sources/kaslr" \
  -I"$CY/research" \
  -I"$CY/terminus/third_party/libgrabkernel2/include" \
  -I"$CY/terminus/third_party/partial/include" \
  -framework Foundation -framework UIKit \
  -o build/Injector \
  Inject.m \
  "$CY/kexploit/kexploit_opa334.m" \
  "$CY/kexploit/krw.m" \
  "$CY/kexploit/ksafe.m" \
  "$CY/kexploit/kutils.m" \
  "$CY/kexploit/offsets.m" \
  "$CY/kexploit/persistence.m" \
  "$CY/kexploit/terminus_a13_legacy.m" \
  "$CY/kexploit/terminus_backend.m" \
  "$CY/kexploit/terminus_duo_selftest.m" \
  "$CY/kexploit/terminus_prober.m" \
  "$CY/kexploit/terminus_sbx.m" \
  "$CY/kexploit/vnode.m" \
  "$CY/TaskRop/Exception.m" \
  "$CY/TaskRop/MigFilterBypassThread.m" \
  "$CY/TaskRop/PAC.m" \
  "$CY/TaskRop/RemoteCall.m" \
  "$CY/TaskRop/Thread.m" \
  "$CY/TaskRop/VM.m" \
  "$CY/terminus/sources/kaslr/kaslr_slide.c" \
  "$CY/terminus/sources/kaslr/kernel_layout.c" \
  "$CY/terminus/sources/kaslr/leak.c" \
  "$CY/terminus/sources/krw/duo_milestone.m" \
  "$CY/terminus/sources/krw/duo_worker_io.m" \
  "$CY/terminus/sources/krw/hwx_layout.m" \
  "$CY/terminus/sources/krw/krw.m" \
  "$CY/terminus/sources/krw/krw_ane_read.m" \
  "$CY/terminus/sources/krw/krw_ane_write.m" \
  "$CY/terminus/sources/krw/krw_api.m" \
  "$CY/terminus/sources/krw/krw_bulk.m" \
  "$CY/terminus/sources/krw/krw_private.m" \
  "$CY/terminus/sources/krw/krw_socket.m" \
  "$CY/terminus/sources/krw/krw_util.m" \
  "$CY/terminus/sources/krw/rc_layout.m" \
  "$CY/terminus/sources/krw/target.m" \
  "$CY/terminus/sources/krw/target_profile.m" \
  "$CY/terminus/sources/krw/transport.m" \
  "$CY/terminus/third_party/libgrabkernel2/src/appledb.m" \
  "$CY/terminus/third_party/libgrabkernel2/src/grabkernel.m" \
  "$CY/terminus/third_party/libgrabkernel2/src/utils.m" \
  "$CY/terminus/third_party/partial/src/partial.m"

echo "==> DONE: build/libgamedata.dylib + build/Injector"