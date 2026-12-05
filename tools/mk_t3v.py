#!/usr/bin/env python3
"""T3v = T3q ramdisk + freshly built recovery (T3v patches).

T3v over T3t:
  - Decrypt_Data() now performs the post-decrypt storage setup that the direct
    dm mount bypassed: /sdcard bind-mounted onto /data/media/0, tw_storage_path
    / tw_internal_path / tw_settings_path corrected, tw_is_fbe + tw_is_decrypted
    set, and an early return so the failing FDE fallback never runs.
  - Built-in time zone defaults to WIB-7 instead of TWRP's CST6CDT.
"""
import gzip, io, os, subprocess

SRC = '/build/vb/twrp_ramdisk_t3q.gz'
NEW_RECOVERY = '/build/twrp/out/target/product/ums312_2h10/recovery/root/system/bin/recovery'

def parse(blob):
    if blob[:2] == b'\x1f\x8b': blob = gzip.decompress(blob)
    out = {}; o = 0
    while o + 110 <= len(blob):
        if blob[o:o+6] not in (b'070701', b'070702'): break
        f = [int(blob[o+6+i*8:o+14+i*8], 16) for i in range(13)]
        fs, ns = f[6], f[11]; s = o + 110
        name = blob[s:s+ns-1].decode('utf-8', 'replace').lstrip('./')
        he = (s + ns + 3) & ~3; data = blob[he:he+fs]; o = (he + fs + 3) & ~3
        if name == 'TRAILER!!!': break
        out[name] = (f[1], data)
    return out

def write_newc(D):
    items = sorted(D.items(), key=lambda kv: (kv[0].count('/'), kv[0]))
    buf = io.BytesIO(); ino = 1
    def hdr(name, mode, size, nlink):
        nonlocal ino
        nb = name.encode() + b'\0'
        f = [ino, mode, 0, 0, nlink, 0, size, 0, 0, 0, 0, len(nb), 0]; ino += 1
        buf.write(b'070701' + b''.join(b'%08X' % x for x in f)); buf.write(nb)
        buf.write(b'\0' * ((4 - (110 + len(nb)) % 4) % 4))
    for name, (mode, data) in items:
        t = mode & 0o170000
        if t == 0o040000: hdr(name, mode, 0, 2)
        else:
            hdr(name, mode, len(data), 1); buf.write(data); buf.write(b'\0' * ((4 - len(data) % 4) % 4))
    hdr('TRAILER!!!', 0, 0, 1)
    return buf.getvalue()

def build(D, outname):
    gz = gzip.compress(write_newc(D), 9)
    gzpath = '/build/vb/twrp_ramdisk_%s.gz' % outname
    open(gzpath, 'wb').write(gz)
    img = '/build/vb/vendor_boot_%s.img' % outname
    subprocess.check_call(['python3', '/build/twrp/system/tools/mkbootimg/mkbootimg.py',
        '--header_version', '4', '--pagesize', '4096', '--vendor_boot', img,
        '--vendor_ramdisk', gzpath, '--dtb', '/build/vb/dtb.bin',
        '--vendor_cmdline', 'console=ttyS1,115200n8',
        '--base', '0', '--kernel_offset', '0x8000', '--ramdisk_offset', '0x05400000',
        '--tags_offset', '0x00000100', '--dtb_offset', '0x1f00000'], cwd='/build/vb')
    sz = os.path.getsize(img)
    md5 = subprocess.run(['md5sum', img], capture_output=True, text=True).stdout.split()[0]
    subprocess.check_call(['cp', img, '/mnt/d/unisoc/vendor_boot_%s.img' % outname])
    print('%-4s image=%d bytes (%.2f MiB) md5=%s' % (outname, sz, sz/1048576, md5))
    return img

D = parse(open(SRC, 'rb').read())
assert 'system/bin/recovery' in D, 'recovery not found in ramdisk'
mode = D['system/bin/recovery'][0]
old_md5 = __import__('hashlib').md5(D['system/bin/recovery'][1]).hexdigest()
newbytes = open(NEW_RECOVERY, 'rb').read()
new_md5 = __import__('hashlib').md5(newbytes).hexdigest()
print('old recovery md5=%s (%d bytes)' % (old_md5, len(D['system/bin/recovery'][1])))
print('new recovery md5=%s (%d bytes)' % (new_md5, len(newbytes)))
assert new_md5 != old_md5, 'recovery binary did not change (build may have failed)!'
D['system/bin/recovery'] = (mode, newbytes)
build(D, 't3v')

