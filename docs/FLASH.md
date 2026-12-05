# Flashing and recovery

**Do not use WSL for the SPRD USB port.** All flashing is done from native
Windows with `adb` / `fastboot` / `spd_dump.exe`.

## Partitions and dual boot

```
super      mmcblk0p46   (dynamic partitions: system_a, system_ext_a,
                         vendor_a, product_a, odm_a, vendor_dlkm_a)
metadata   mmcblk0p51   f2fs, holds the metadata encryption key
userdata   mmcblk0p69   -> dm-6 after decrypt
misc                    BCB (bootloader_message)
vendor_boot_a           TWRP lives here
```

This device has no recovery partition, so the recovery resources live in
`vendor_boot`. TWRP is flashed to `vendor_boot_a`, and stock Android still
boots normally afterwards (verified repeatedly). The bootloader chooses
recovery when `misc` contains the `boot-recovery` BCB; TWRP clears the BCB on
startup, so the next reboot returns to Android.

## Entering recovery / download

- From Android: `adb reboot recovery` (sets BCB).
- From TWRP: `adb reboot` returns to Android.
- BROM (unbrick / raw flash): hold **Vol Up + Vol Down**, plug USB.
  BROM USB ID `1782:4D00`, fastboot `1782:4EE0`, TWRP ADB `1782:D001`.

## Verified flash procedure

`tools/flash.ps1`:

```
powershell -ExecutionPolicy Bypass -File tools\flash.ps1 -Img .\twrp-3.7.1_12-poett-ums312_2h10.img
```

It will:

1. push the image to the first usable staging path,
2. verify size + md5 on device,
3. `dd` to `/dev/block/by-name/vendor_boot_a` with `conv=fsync`,
4. read back the first `ceil(size/4096)` sectors and compare md5,
5. write `misc_recovery.img` (BCB) to `misc`,
6. reboot and wait for TWRP ADB.

Use `/tmp` (tmpfs) or `/cache` for staging, not `/sdcard` while CE storage is
locked, and not `/external_sd` until the FUSE write issue is understood.

## Manual equivalent

```
adb push twrp-3.7.1_12-poett-ums312_2h10.img /tmp/vb.img
adb exec-out "md5sum /tmp/vb.img"
adb exec-out "dd if=/tmp/vb.img of=/dev/block/by-name/vendor_boot_a bs=1048576 conv=fsync; sync"
adb exec-out "dd if=/dev/block/by-name/vendor_boot_a bs=4096 count=6835 2>/dev/null | md5sum"
adb push misc_recovery.img /tmp/mr.img
adb exec-out "dd if=/tmp/mr.img of=/dev/block/by-name/misc bs=4096 conv=fsync; sync"
adb reboot
```

6835 = 27,996,160 / 4096. The readback md5 must equal the image md5.

## BROM recovery

`tools/brom_recovery.ps1` handles the `1782:4D00` download mode. It is the
escape hatch if a bad `vendor_boot` makes the device unbootable: enter BROM
with the button combo, then flash the stock `vendor_boot_a` image you backed
up before flashing TWRP.

Known-good images:

| Image | Where | md5 |
|---|---|---|
| `vendor_boot_t3u_verified.img` | `images/`, release | `56134477a8d85f8d3023260a51ed32c0` |
| `vendor_boot_t3v_untested.img` | `images/` only | `bd90dcb6e52409b4af8516ff76680768` |
| stock `vendor_boot_a.img` | your own backup | `31EF39482302A87E9D9802619F5717BE` |

`vendor_boot_t3v_untested.img` is the CE unlock experiment. It was built and
never flashed, so treat it as a test image, not a fallback.

The stock image is 104,857,600 B. It is not in this repository: dump it before
the first flash and keep a copy off the tablet.
