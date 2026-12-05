# TWRP 3.7.1_12 (poett) - ADVAN XTAB 8004 / Unisoc T310

[![Release](https://img.shields.io/github/v/release/xPutraGm/twrp_advan_xtab_8004?label=release)](https://github.com/xPutraGm/twrp_advan_xtab_8004/releases/latest)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

Custom TWRP for the **ADVAN XTAB 8004** tablet (`ums312_2h10`, Unisoc T310,
Android 13 / SDK 33, A/B, no recovery partition - the recovery lives in
`vendor_boot`).

The recovery is a **vendor_boot v4** image. Stock Android keeps `boot_a`; TWRP
is written to `vendor_boot_a` and selected through the BCB (`misc` partition).
TWRP clears the BCB at startup, so the next reboot returns to Android.

![TWRP 3.7.1_12-poett on the ADVAN XTAB 8004](docs/img/twrp-header.png)

```
TWRP version : 3.7.1_12-poett        (TW_DEVICE_VERSION := poett)
Build target : twrp_ums312_2h10-eng
Device tree  : device/advan/ums312_2h10
```

## Download

Grab the latest image from
**[Releases](https://github.com/xPutraGm/twrp_advan_xtab_8004/releases/latest)**.

| Asset | Size | md5 |
|---|---|---|
| `twrp-3.7.1_12-poett-ums312_2h10.img` | 27,996,160 B | `56134477a8d85f8d3023260a51ed32c0` |
| `twrp-3.7.1_12-poett-ums312_2h10.img.md5` | 71 B | md5 sidecar for the image |
| `misc_recovery.img` (BCB helper) | 4,096 B | `fbe5ee289dddfc4f0f8155a6429f2239` |

### Install

1. **Back up the stock `vendor_boot_a` first.** A 104,857,600 B image is
   enough; without it the only way back is a full firmware flash.
2. Write the image to `vendor_boot_a`.
3. Write `misc_recovery.img` to `misc` so the bootloader enters recovery.
4. Reboot. TWRP clears the BCB, so the following reboot boots Android again.

The procedure verified during development, including checksums and the BROM
escape hatch, is in **[docs/FLASH.md](docs/FLASH.md)**.

## Status

| Area | State |
|---|---|
| Boot, display, touch, ADB, root | working |
| fastbootd | working |
| Dual boot TWRP <-> stock Android | working (BCB) |
| `/data` decrypt (metadata + FBE device keys) | working |
| `/sdcard` -> `/data/media/0`, Internal Storage | working |
| Default time zone | WIB-7 |
| Battery indicator | working (legacy `power_supply` sysfs) |
| CPU temperature | not readable on this kernel, field hidden |
| CE (credential encrypted) storage | **locked**, see known issues |
| MTP | disabled in device config |
| exFAT SD card | mounts; large writes through FUSE are suspect |

## Known issues

- **CE storage is not unlocked.** `/sdcard` lists ciphertext names and writes
  fail with `ENOKEY`. Backups must go to the SD card or through ADB; zips
  cannot be installed from Internal Storage.
- **MTP is disabled** - enabling it needs a `ffs.mtp` gadget and an init
  trigger that this tree does not have yet.
- **CPU temperature is unavailable** - every thermal zone returns `EINVAL`.
- **exFAT writes through FUSE are suspect** - a 28 MB push truncated once and
  the device dropped off USB.

Details, evidence and workarounds: **[docs/KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md)**.
Change history: **[CHANGELOG.md](CHANGELOG.md)**.

## Build from source

```bash
export JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
cd /build/twrp
source build/envsetup.sh
lunch twrp_ums312_2h10-eng
mka recovery
```

Then repack with `tools/mk_vendor_boot.py`. Full instructions, including the
three source patches and the repack parameters: **[docs/BUILD.md](docs/BUILD.md)**.

## Repository layout

```
device/advan/ums312_2h10/   device tree: BoardConfig, recovery root, prebuilt HALs
patches/                    three patches against a TWRP 12.1 tree
images/                     ramdisk, dtb, recovery binary, flashable images
tools/                      build, repack, flash and verify scripts
docs/                       build, flash, decrypt internals, known issues
memory/                     project fact ledger used to keep sessions consistent
```

## Contributing

Contributions are welcome - bug reports, fixes, and pull requests alike.

- **Found a bug?** Open an issue with the device variant, the exact steps,
  `recovery.log` and `/tmp/t3r_dbg.log`. Those two files answer most questions.
- **Have a fix?** Fork, branch, and open a pull request. Keep the device tree
  style, do not commit build output, and describe what you tested on hardware.
- **CE unlock, MTP and exFAT** are the three open problems where help is most
  useful. Anything that gets `/data/media` readable and writable is a real
  improvement for every user of this port.

See **[CONTRIBUTING.md](CONTRIBUTING.md)** for the details.

## Notes for Windows checkouts

Four files under `recovery/root/first_stage_ramdisk/system/bin/` are symlinks
(`defrag.f2fs`, `dump.f2fs`, `resize.f2fs` -> `fsck.f2fs`, `linker_asan64` ->
`linker64`). Windows `git` without symlink support reports them as modified and
would commit them as regular files. Use WSL `git`, or enable `core.symlinks`.

## Credits

- [Team Win Recovery Project](https://twrp.me)
- Device tree, decrypt work and packaging: **poett**

## License

Device tree and scripts: **Apache-2.0**, see [LICENSE](LICENSE). Files under
`patches/` modify TWRP/AOSP sources and stay under their original licenses
(Apache-2.0 / GPL-2.0). Prebuilt vendor blobs in
`device/advan/ums312_2h10/prebuilt/` come from the stock firmware and keep
their original ownership.

Flashing custom firmware can brick the device. This is a community port tested
on a single unit; use it at your own risk.
