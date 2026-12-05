# images

Prebuilt artifacts used to build and recover the device. Everything here is
also attached to a release where it makes sense.

| File | What it is | md5 |
|---|---|---|
| `twrp_ramdisk_t3q.gz` | recovery ramdisk with the stock crypto HALs injected | `c4beba48d0f83b5637a4142533a0a07b` |
| `dtb.bin` | stock device tree blob, embedded in vendor_boot | `23fb2a3296cb1de4c274d50ba70ef230` |
| `vendor_boot_t3u_verified.img` | the last image verified on hardware | `56134477a8d85f8d3023260a51ed32c0` |
| `vendor_boot_t3v_untested.img` | CE unlock experiment, built but never flashed | `bd90dcb6e52409b4af8516ff76680768` |
| `recovery_t3v.bin` | recovery binary built from the current patches | `19651f115b2f9f188ce98e4bea4150ba` |
| `misc_recovery.img` | BCB that asks the bootloader to boot recovery | `fbe5ee289dddfc4f0f8155a6429f2239` |

`MD5SUMS` is regenerated whenever a file changes:

```bash
cd images && md5sum *.bin *.gz *.img > MD5SUMS
```

Do not flash `vendor_boot_t3v_untested.img` unless you are testing the CE
unlock work; it has never booted on hardware.
