# TWRP 3.7.1_12 (poett) — ADVAN XTAB 8004 / Unisoc T310

Custom TWRP for the **ADVAN XTAB 8004** tablet (`ums312_2h10`, Unisoc T310,
Android 13 / SDK 33, A/B, no recovery partition — recovery lives in
`vendor_boot`).

The image is built as a **vendor_boot v4** image. Stock Android stays on
`boot_a`; TWRP is flashed to `vendor_boot_a` and selected through the BCB
(`misc` partition), so both TWRP and the stock vendor ramdisk coexist.

```
TWRP version : 3.7.1_12-poett   (TW_DEVICE_VERSION := poett)
Build target : twrp_ums312_2h10-eng
Recovery     : vendor_boot-t3u-verified.img   md5 56134477a8d85f8d3023260a51ed32c0
               vendor_boot-t3v-untested.img   md5 bd90dcb6e52409b4af8516ff76680768
```

## Status

| Area | State |
|---|---|
| Boot / display / touch / ADB / root | working |
| fastbootd | working |
| Dual boot TWRP <-> stock Android | working (BCB based) |
| `/data` decryption (metadata + FBE device keys) | working |
| `/sdcard` -> `/data/media/0` binding, Internal Storage path | working (T3u) |
| Default time zone | WIB-7 (T3u) |
| Battery indicator | working via legacy `power_supply` sysfs |
| CPU temperature | unavailable on this kernel, field hidden |
| CE (credential encrypted) user storage | **not unlocked yet** — see docs/KNOWN-ISSUES.md |
| MTP | disabled in device config (see docs/KNOWN-ISSUES.md) |
| exFAT SD card | mounts; large writes through the FUSE driver are suspect |

T3u is the last **verified** image (flashed, cold-booted, `/data` mounted,
`/sdcard` bound, Android boots normally afterwards).

T3v adds a forked `Decrypt_User(0, "!")` call to install the CE key so
`/data/media` becomes readable/writable. It **builds** and is included here,
but was **not flashed** (build finished right before shutdown). Treat it as
experimental.

## Layout

```
device/advan/ums312_2h10/   device tree (BoardConfig, recovery root, prebuilt HALs)
patches/                    source patches against the TWRP 12.1 tree
images/                     ramdisk, dtb, recovery binaries, flashable images
tools/                      build / repack / flash / verify scripts
docs/                       build, flash, decrypt internals, known issues
```

## Quick start

1. Read `docs/FLASH.md` (BROM entry, verified flash procedure, fallbacks).
2. Read `docs/BUILD.md` to rebuild from source.
3. `docs/DECRYPT-NOTES.md` explains why `/data` needed a custom path and what
   still does not work (CE storage).

## Working with the repo on Windows

Four files under `recovery/root/first_stage_ramdisk/system/bin/` are symlinks
(`defrag.f2fs`, `dump.f2fs`, `resize.f2fs` -> `fsck.f2fs`, `linker_asan64` ->
`linker64`). Windows `git` without symlink support reports them as modified
and would commit them as regular files. Do repository operations from WSL
(`git -C /mnt/d/unisoc/twrp_repo ...`) or with `git config core.symlinks true`
on a Windows account that may create symlinks. Do not commit that diff.

## License

The device tree and the scripts in `tools/` are released under
**Apache-2.0**. The files in `patches/` are modifications of TWRP/AOSP sources
and remain under their original licenses (Apache-2.0 / GPL-2.0); the patches
are provided so the same modifications can be reapplied to a clean tree.
Prebuilt vendor blobs in `device/advan/ums312_2h10/prebuilt/` are taken from
the stock firmware and keep their original ownership.

## Credits

- Team Win Recovery Project
- Device tree, decrypt work and packaging: **poett**
