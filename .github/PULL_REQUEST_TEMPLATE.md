## What changed

<!-- one or two sentences -->

## Why

<!-- the failure being fixed, with the log line that shows it -->

## Tested on

- Build:
- Boot: cold boot / restart
- Verified: /data mount, /sdcard write, Android boot

## Checklist

- [ ] Patch added or updated in `patches/` and applies with `patch -p1`
- [ ] No build output, ramdisk dumps or new blobs committed
- [ ] Device tree changes keep the existing style
- [ ] Tested on hardware (or explicitly marked as untested)
