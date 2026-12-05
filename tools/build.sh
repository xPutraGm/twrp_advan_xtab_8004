#!/bin/bash
# Build the recovery binary in a TWRP 12.1 tree.
#
#   TREE=/build/twrp ./build.sh
#
# The output is out/target/product/ums312_2h10/recovery/root/system/bin/recovery;
# pack it into a vendor_boot image with mk_vendor_boot.py.
set -euo pipefail

TREE=${TREE:-/build/twrp}
DEVICE=${DEVICE:-ums312_2h10}
export JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/java-11-openjdk-amd64}
export PATH="$JAVA_HOME/bin:$PATH"
export GOGC=${GOGC:-60}
export GOMAXPROCS=${GOMAXPROCS:-12}

cd "$TREE"
source build/envsetup.sh
lunch "twrp_${DEVICE}-eng"
mka recovery

BIN="out/target/product/${DEVICE}/recovery/root/system/bin/recovery"
ls -l "$BIN"
md5sum "$BIN"
