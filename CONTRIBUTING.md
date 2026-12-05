# Contributing

Thanks for looking at this port. The device is uncommon, so even a single test
report from another unit is useful.

## Reporting a bug

Open an issue with the bug template and include:

- `ro.twrp.version` (`adb shell getprop ro.twrp.version`)
- what you did, step by step, and what happened instead
- `/tmp/t3r_dbg.log` (the decrypt log) and the relevant part of `recovery.log`
  (`adb pull /tmp/recovery.log`)

Without the two logs most reports cannot be reproduced, because the failure
mode of the decrypt path is only visible there.

## Sending a fix

1. Fork the repository and create a branch.
2. Keep the change as a patch in `patches/` that applies to a clean TWRP 12.1
   tree with `patch -p1`. Do not commit build output, ramdisks or images that
   only differ by build timestamp.
3. Test on hardware. State in the pull request what you flashed, on which
   build, and what you verified afterwards (cold boot, `/data` mount, Android
   boot, etc.).
4. Describe the failure you are fixing. "It works now" is not reviewable.

## What is most useful

| Area | Why it matters |
|---|---|
| CE storage unlock | `/data/media` is currently unreadable, so backups and zip installs fail |
| MTP | the gadget is missing its `ffs.mtp` function and init trigger |
| exFAT writes | large writes through FUSE truncated once and dropped USB |
| Other units | confirm the port works outside the single test device |

## Style

- Device tree follows the usual AOSP layout; keep `BoardConfig.mk` comments
  explaining non-obvious flags.
- Patches should stay minimal and carry a short comment describing why the
  stock path does not work.
- Scripts are POSIX shell or Python 3, with no external dependencies beyond
  what a TWRP build host already has.

## What not to do

- Do not commit proprietary blobs you do not have the right to redistribute.
- Do not reformat files unrelated to your change.
- Do not open a pull request that only bumps a version string.
