# Known issues

Status as of the T3v build (2026-12-05). T3u is the verified image; T3v is
built but untested.

## 1. CE (credential encrypted) user storage is not unlocked — open

`/data` uses metadata encryption + FBE. The metadata key (`/metadata/vold/...`)
is read by the recovery, `dm-6` is created and mounted read/write, and the
device-encrypted (DE) part of `/data` is fully visible.

What is missing is the **CE key for user 0**. Consequences:

- `/sdcard` (bound to `/data/media/0`) lists fscrypt ciphertext names, e.g.
  `1nww7CAAAAgqSGafSLWIM2BKb07Y7ff1`.
- Creating a file fails with `ENOKEY` ("Required key not available"):
  ```
  /system/bin/sh: can't create /sdcard/_probe: Required key not available
  ```
- Installing a zip stored on Internal Storage and reading photos/downloads
  from TWRP do not work until the key is installed.

Why it happens: TWRP's normal FBE flow calls `Decrypt_User(0, "!")`. On this
device that path previously ended with `Decrypt process ended with signal: 6`
(SIGABRT, most likely an uncaught C++ exception inside vold's synthetic
password / keystore2 code). The direct-mount workaround skips it, which is why
`/data` works but CE does not.

T3v mitigation: after the mount, `android::keystore::Decrypt_User(0, "!")` is
called **in a forked child** (30 s timeout). A crash only kills the child and
is logged in `/tmp/t3r_dbg.log` as `v4: ce unlock ...`. On kernel 5.4
(`ro.crypto.uses_fs_ioc_add_encryption_key=true`) the key is added to the
filesystem keyring, which the parent shares, so a successful child unlock also
fixes the parent.

Result: **unknown / untested**. Check:

```
adb exec-out "tail -5 /tmp/t3r_dbg.log"
adb exec-out "ls /sdcard"
adb exec-out "echo ok > /sdcard/_w && echo write_ok; rm -f /sdcard/_w"
```

If the log says `v4: ce unlock rc=fail`, the next step is tracing where vold
aborts (run the same call in-process with logging, or add a tombstone handler
in the child).

## 2. MTP is disabled — open (by design)

`device/advan/ums312_2h10/BoardConfig.mk` has:

```make
TW_EXCLUDE_MTP := true
```

Reason: `TWPartitionManager::Enable_MTP()` sets `sys.usb.config=mtp,adb`, but
the init configfs scripts in this tree only have triggers for `adb`,
`sideload` and `fastboot`. With MTP enabled, init unbinds the UDC and never
binds it again, so the device enumerates for a moment and then disappears
from USB.

Enabling it needs a new gadget function (`ffs.mtp` + functionfs mount at
`/dev/usb-ffs/mtp`) and a matching `on property:sys.usb.config=mtp,adb`
trigger in `bootable/recovery/etc/init.rc` / `init.recovery.usb.rc`.

## 3. CPU temperature is not readable — permanent on this kernel

Every `/sys/class/thermal/thermal_zone*/temp` returns `EINVAL`, even after
`mode=enabled` and writing `emul_temp`. `charger-manager` also fails to read
the board temperature (`failed to get board temperature`), and Android's
`dumpsys thermalservice` reports a HAL with no temperature sensors.

`TW_NO_CPU_TEMP := true` hides the field. The header slot now shows the
version string (`3.7.1_12-poett`).

## 4. No health HAL in recovery — worked around

Recovery has no `android.hardware.health@2.0::IHealth/default` service
(init keeps failing to start it). `TW_USE_LEGACY_BATTERY_SERVICES := true`
makes TWRP read `/sys/class/power_supply/battery/{capacity,status}` directly.

## 5. exFAT SD card via FUSE — large writes suspect

The external SD mounts at `/storage/sdcard0` with `fuseblk`. Pushing a 28 MB
image with `adb push` to `/external_sd` truncated at ~19.8 MB and the device
dropped off USB (later boots were fine). Not reproduced/confirmed from TWRP
itself yet. Until then, stage flash images in `/tmp` (tmpfs) rather than on
the SD card.

## 6. Old failures still printed in recovery.log — cosmetic

`recovery.log` can still show `fscrypt_initialize_systemwide_keys returned
fail`, `Unable to decrypt with default password`, etc. The custom path mounts
`/data` anyway; those lines are from the FBE/FDE fallback code that is now
skipped after a successful metadata mount.

## 7. Re-running decrypt without a cold reboot — self-inflicted

Restarting recovery (without a reboot) after a successful mount leaves `dm-6`
in the kernel, so the next attempt fails with
`DM_DEV_CREATE failed for [userdata]: Device or resource busy`. Always cold
boot for a fresh decrypt test.
