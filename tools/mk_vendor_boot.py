#!/usr/bin/env python3
"""Repack the TWRP ramdisk into a vendor_boot v4 image for ums312_2h10.

The recovery ramdisk is a gzip-compressed newc cpio archive. This script
replaces `system/bin/recovery` inside it and rebuilds the vendor_boot image
with the header parameters this device needs:

    header v4, page size 4096
    kernel offset 0x8000, ramdisk 0x05400000, tags 0x00000100, dtb 0x1f00000
    vendor cmdline: console=ttyS1,115200n8

Example:

    python3 mk_vendor_boot.py \\
        --ramdisk images/twrp_ramdisk_t3q.gz \\
        --recovery out/target/product/ums312_2h10/recovery/root/system/bin/recovery \\
        --dtb images/dtb.bin \\
        --out vendor_boot.img
"""
import argparse
import gzip
import hashlib
import io
import os
import subprocess
import sys

DEFAULT_MKBOOTIMG = '/build/twrp/system/tools/mkbootimg/mkbootimg.py'
DEFAULT_CMDLINE = 'console=ttyS1,115200n8'


def read_cpio(path):
    """Return {name: (mode, data)} for a newc cpio archive, gz or plain."""
    blob = open(path, 'rb').read()
    if blob[:2] == b'\x1f\x8b':
        blob = gzip.decompress(blob)
    entries = {}
    offset = 0
    while offset + 110 <= len(blob):
        if blob[offset:offset + 6] not in (b'070701', b'070702'):
            break
        fields = [int(blob[offset + 6 + i * 8:offset + 14 + i * 8], 16) for i in range(13)]
        size, name_size = fields[6], fields[11]
        start = offset + 110
        name = blob[start:start + name_size - 1].decode('utf-8', 'replace').lstrip('./')
        header_end = (start + name_size + 3) & ~3
        data = blob[header_end:header_end + size]
        offset = (header_end + size + 3) & ~3
        if name == 'TRAILER!!!':
            break
        entries[name] = (fields[1], data)
    return entries


def write_cpio(entries):
    """Serialise {name: (mode, data)} back into a newc cpio archive."""
    buf = io.BytesIO()
    inode = 1

    def header(name, mode, size, nlink):
        nonlocal inode
        raw = name.encode() + b'\0'
        fields = [inode, mode, 0, 0, nlink, 0, size, 0, 0, 0, 0, len(raw), 0]
        inode += 1
        buf.write(b'070701' + b''.join(b'%08X' % value for value in fields))
        buf.write(raw)
        buf.write(b'\0' * ((4 - (110 + len(raw)) % 4) % 4))

    for name in sorted(entries, key=lambda n: (n.count('/'), n)):
        mode, data = entries[name]
        if mode & 0o170000 == 0o040000:
            header(name, mode, 0, 2)
        else:
            header(name, mode, len(data), 1)
            buf.write(data)
            buf.write(b'\0' * ((4 - len(data) % 4) % 4))
    header('TRAILER!!!', 0, 0, 1)
    return buf.getvalue()


def md5(path):
    digest = hashlib.md5()
    with open(path, 'rb') as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b''):
            digest.update(chunk)
    return digest.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--ramdisk', required=True, help='base ramdisk (.gz or plain cpio)')
    parser.add_argument('--recovery', required=True, help='new recovery binary')
    parser.add_argument('--dtb', required=True, help='device tree blob')
    parser.add_argument('--out', required=True, help='output vendor_boot image')
    parser.add_argument('--mkbootimg', default=DEFAULT_MKBOOTIMG, help='path to mkbootimg.py')
    parser.add_argument('--cmdline', default=DEFAULT_CMDLINE)
    parser.add_argument('--workdir', default=None,
                        help='where to keep the intermediate ramdisk (default: next to --out)')
    args = parser.parse_args()

    entries = read_cpio(args.ramdisk)
    if 'system/bin/recovery' not in entries:
        sys.exit('error: system/bin/recovery not found in %s' % args.ramdisk)

    mode = entries['system/bin/recovery'][0]
    old = entries['system/bin/recovery'][1]
    new = open(args.recovery, 'rb').read()
    print('old recovery: %d bytes md5=%s' % (len(old), hashlib.md5(old).hexdigest()))
    print('new recovery: %d bytes md5=%s' % (len(new), hashlib.md5(new).hexdigest()))
    if hashlib.md5(old).hexdigest() == hashlib.md5(new).hexdigest():
        print('warning: the recovery binary did not change', file=sys.stderr)

    entries['system/bin/recovery'] = (mode, new)
    workdir = args.workdir or os.path.dirname(os.path.abspath(args.out))
    ramdisk = os.path.join(workdir, 'twrp_ramdisk_repacked.gz')
    open(ramdisk, 'wb').write(gzip.compress(write_cpio(entries), 9))

    cmd = [sys.executable, args.mkbootimg,
           '--header_version', '4',
           '--pagesize', '4096',
           '--vendor_boot', args.out,
           '--vendor_ramdisk', ramdisk,
           '--dtb', args.dtb,
           '--vendor_cmdline', args.cmdline,
           '--base', '0',
           '--kernel_offset', '0x8000',
           '--ramdisk_offset', '0x05400000',
           '--tags_offset', '0x00000100',
           '--dtb_offset', '0x1f00000']
    subprocess.check_call(cmd)

    size = os.path.getsize(args.out)
    print('%s: %d bytes (%.2f MiB) md5=%s' % (args.out, size, size / 1048576, md5(args.out)))


if __name__ == '__main__':
    main()
