# tools

| Script | What it does |
|---|---|
| `build.sh` | builds the `recovery` binary inside a TWRP 12.1 tree (`mka recovery`) |
| `mk_vendor_boot.py` | swaps `system/bin/recovery` into the ramdisk and repacks a vendor_boot v4 image |
| `flash.ps1` | verified flash of an image to `vendor_boot_a` from recovery ADB (size + md5 before and after) |
| `brom_recovery.ps1` | escape hatch: flash a known-good `vendor_boot_a` from BROM download mode |
| `verify.sh` | post-flash checks: identity, clock, `/data`, `/sdcard`, mount table |

All flashing scripts are Windows-side on purpose. The SPRD USB port drops when
it is driven through WSL, so the build happens in WSL and the flashing happens
in native Windows.
