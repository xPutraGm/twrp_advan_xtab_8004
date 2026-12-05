# Changelog

All notable changes to this port. Builds are tagged `t3*` internally; releases
use the TWRP version string. Published builds:
<https://github.com/xPutraGm/twrp_advan_xtab_8004/releases>.

## v3.7.1_12-poett (T3u) - 2026-12-05

First public release:
[v3.7.1_12-poett](https://github.com/xPutraGm/twrp_advan_xtab_8004/releases/tag/v3.7.1_12-poett).

### Recovery

- `/data` decryption works with metadata encryption plus FBE device keys. The
  dm device is resolved from sysfs and mounted directly, bypassing the
  `fs_mgr`/fsck step that hangs on this kernel.
- `/sdcard` is bind-mounted to `/data/media/0` after decrypt, so Internal
  Storage opens the right path.
- Default time zone is `WIB-7`.
- Battery indicator reads `/sys/class/power_supply/battery` directly, because
  recovery has no health HAL service.
- CPU temperature field hidden: no readable thermal sensor on this kernel.
- Version string `3.7.1_12-poett`.

### Platform

- Dual boot: TWRP in `vendor_boot_a`, selected through the BCB in `misc`;
  TWRP clears the BCB so the next boot returns to Android.
- VINTF manifests fixed so keymint, gatekeeper and keystore2 start in recovery.
- Security patch level pinned to the stock `2025-03-05` so keymaster accepts
  the key blob.
- fastbootd available.

### Known at this release

CE user storage stays locked, MTP is disabled, CPU temperature is unavailable,
and large writes to exFAT SD cards through FUSE are suspect. See
`docs/KNOWN-ISSUES.md`.

## Earlier development builds (not released)

| Build | What it added |
|---|---|
| T3t | version string, legacy battery, CPU temp hidden |
| T3s | end-to-end decrypt working, repeatable cold boots |
| T3r | `system/vold` metadata patch and per-step logging |
| T3q | crypto HALs injected, first bootable vendor_boot ramdisk |
| T3v | forked `Decrypt_User(0, "!")` CE unlock - built, not flashed |
