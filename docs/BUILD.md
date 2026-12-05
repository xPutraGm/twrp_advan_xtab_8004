# Building

Reference environment: WSL2 (Ubuntu) with a TWRP 12.1 tree at `/build/twrp`,
Java 11. Native Windows is used only for flashing (never WSL for the SPRD USB
port).

## 1. Tree and device

```
/build/twrp/                     TWRP 12.1 tree (twrp-12.1 branch)
/build/twrp/device/advan/ums312_2h10/
```

Copy `device/advan/ums312_2h10` from this repository into the tree.

Important BoardConfig values used by this port:

```make
TW_THEME := portrait_hdpi
TW_INCLUDE_FASTBOOTD := true
TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true
TW_NO_EXFAT_FUSE := true
TW_INCLUDE_REPACKTOOLS := true
TW_EXCLUDE_MTP := true
TW_NO_SCREEN_TIMEOUT := true
TW_DEVICE_VERSION := poett
TW_USE_LEGACY_BATTERY_SERVICES := true
TW_NO_CPU_TEMP := true
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_AVB_ENABLE := false
TARGET_NO_KERNEL := true
```

The stock Unisoc crypto HALs (`vendor.keymint`, `vendor.gatekeeper`,
`keystore2`, `vendor.trusty`) are kept as prebuilt binaries in the device tree
ramdisk. Do not rebuild them.

## 2. Apply the source patches

The patches were generated against the tree as it was before the decrypt work,
with paths `a/bootable/...` and `b/bootable/...`:

```
cd /build/twrp
patch -p1 < .../patches/0001-recovery-metadata-fbe-decrypt.patch
patch -p1 < .../patches/0002-vold-skip-mount-via-fs-mgr.patch
patch -p1 < .../patches/0003-recovery-default-timezone-wib.patch
```

If a fresh TWRP 12.1 tree has drifted, apply with `git apply -3` (the tree
is usually a git checkout) or merge by hand. All three touch only:

- `bootable/recovery/partitionmanager.cpp` — direct metadata decrypt path,
  `/sdcard` binding, CE unlock attempt (T3v)
- `system/vold/MetadataCrypt.cpp` — per-step `mc:` logging and skip of
  `mount_via_fs_mgr()` after the dm device was created
- `bootable/recovery/data.cpp` — default time zone `WIB-7` instead of
  `CST6CDT`

## 3. Ramdisk inputs

The repack scripts expect:

```
/build/vb/twrp_ramdisk_t3q.gz   custom recovery ramdisk (crypto HALs injected)
/build/vb/dtb.bin               stock dtb
```

Both are in `images/`. Copy them to `/build/vb/` before repacking.

## 4. Build

```
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
export GOGC=60 GOMAXPROCS=12
cd /build/twrp
source build/envsetup.sh
lunch twrp_ums312_2h10-eng
mka recovery
```

Output: `out/target/product/ums312_2h10/recovery/root/system/bin/recovery`.

Incremental builds after touching `partitionmanager.cpp` take ~5 minutes.
A full Soong glob regeneration can take 13+ minutes and is memory hungry.

## 5. Repack into vendor_boot

`tools/mk_vendor_boot.py` takes the ramdisk, swaps `system/bin/recovery` with the
fresh binary, and calls `mkbootimg` with the parameters this device needs:

- header v4, page size 4096
- `--vendor_cmdline 'console=ttyS1,115200n8'`
- `--kernel_offset 0x8000 --ramdisk_offset 0x05400000`
- `--tags_offset 0x00000100 --dtb_offset 0x1f00000`

```
python3 tools/mk_vendor_boot.py \
    --ramdisk images/twrp_ramdisk_t3q.gz \
    --recovery out/target/product/ums312_2h10/recovery/root/system/bin/recovery \
    --dtb images/dtb.bin \
    --out vendor_boot.img
```

`--mkbootimg` defaults to `/build/twrp/system/tools/mkbootimg/mkbootimg.py`;
point it at your own tree if it lives elsewhere. The script prints the md5 of
the old and new `recovery` binary, warns if they are identical (the build did
not run), then writes `vendor_boot.img` and prints its size and md5.
