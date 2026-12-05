#!/bin/bash
set -e
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
export GOGC=60
export GOMAXPROCS=12
cd /build/twrp
source build/envsetup.sh
lunch twrp_ums312_2h10-eng
echo "=== START mka recovery $(date) ==="
mka recovery
echo "=== DONE mka recovery rc=$? $(date) ==="
ls -l out/target/product/ums312_2h10/recovery/root/system/bin/recovery
md5sum out/target/product/ums312_2h10/recovery/root/system/bin/recovery
