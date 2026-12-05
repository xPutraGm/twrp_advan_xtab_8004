# 2026-12-05 - T3u verified, T3v built

## Goal

Ship a TWRP build with version/credit, working battery, hidden CPU temp, and a
`/sdcard` that points at `/data/media/0`, without breaking the decrypt path.

## What was done

- Set `TW_DEVICE_VERSION := poett`, `TW_USE_LEGACY_BATTERY_SERVICES := true`,
  `TW_NO_CPU_TEMP := true`, `TW_EXCLUDE_MTP := true`.
- Patched `Decrypt_Data()` to resolve the dm device from sysfs, mount f2fs
  directly, then replicate TWRP's post-decrypt storage setup and return early.
- Set the default time zone to `WIB-7` in `data.cpp`.
- Built `mka recovery` (13:20), repacked to a 27,996,160 B vendor_boot image,
  flashed to `vendor_boot_a`, wrote the BCB, cold booted.

## Verified

- `ro.twrp.version=3.7.1_12-poett`
- clock `Sat Dec 5 05:26:30 WIB 2026`, `persist.sys.timezone=WIB-7`
- `/dev/block/dm-6 on /data f2fs rw`, `/sdcard` bind-mounted to `/data/media/0`
- `/tmp/t3r_dbg.log` shows `mc: done`, `v4: raw mount rc=0`, `v4: mounted`
- Android 13 boots normally after flashing (`sys.boot_completed=1`)

## Not verified

- `/sdcard` content: directory names are ciphertext and writes fail with
  `ENOKEY`, so CE is still locked. Backup to internal storage does not work.
- T3v (forked `Decrypt_User(0, "!")`) was built but not flashed.

## Next

Flash T3v, read `/tmp/t3r_dbg.log` for `v4: ce unlock`, then test
`ls /sdcard` and `echo ok > /sdcard/_w`.
