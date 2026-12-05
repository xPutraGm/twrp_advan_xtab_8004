#!/usr/bin/env python3
"""Instrument system/vold/MetadataCrypt.cpp:
  - per-step logging to /tmp/t3r_dbg.log (open/write/close, reliable)
  - skip mount_via_fs_mgr(): it is the only code between create_crypto_blk_dev
    and SetProperty, and TWRP mounts /data itself right after this returns.
Idempotent (detects 'mc: enter').
"""
import sys

p = '/build/twrp/system/vold/MetadataCrypt.cpp'
s = open(p).read()

if 'mc: enter' in s:
    print('ALREADY PATCHED')
    sys.exit(0)

# 1) include unistd.h for write/close
if '#include <unistd.h>' not in s:
    s = s.replace('#include <sys/types.h>\n', '#include <sys/types.h>\n#include <unistd.h>\n', 1)

# 2) helper + entry log at function start
anchor = ('bool fscrypt_mount_metadata_encrypted(const std::string& blk_device, const std::string& mount_point,\n'
          '                                      bool needs_encrypt, bool should_format,\n'
          '                                      const std::string& fs_type, std::string fstab_path) {\n')
assert s.count(anchor) == 1, 'anchor not unique'
s = s.replace(anchor, anchor +
    '    auto t3r_log = [](const std::string& m) {\n'
    '        int lfd = open("/tmp/t3r_dbg.log", O_WRONLY | O_CREAT | O_APPEND, 0666);\n'
    '        if (lfd >= 0) { write(lfd, m.c_str(), m.size()); close(lfd); }\n'
    '    };\n'
    '    t3r_log("mc: enter\\n");\n', 1)

# 3) log after fstab read
a = ('            return false;\n'
     '        }\n'
     '    } else {\n'
     '        if (fstab_default.empty()) {\n')
assert s.count(a) == 1, 'fstab tail anchor'
s = s.replace(a, ('            return false;\n'
     '        }\n'
     '        t3r_log("mc: fstab loaded\\n");\n'
     '    } else {\n'
     '        if (fstab_default.empty()) {\n'), 1)

# 4) log after data_rec found
a = ('    if (!data_rec) {\n'
     '        LOG(ERROR) << "Failed to get data_rec for " << mount_point;\n'
     '        return false;\n'
     '    }\n')
assert s.count(a) == 1, 'data_rec anchor'
s = s.replace(a, a + '    t3r_log("mc: data_rec found\\n");\n', 1)

# 5) log after key read
a = '    if (!read_key(data_rec->metadata_key_dir, gen, &key)) return false;\n'
assert s.count(a) == 1
s = s.replace(a, a + '    t3r_log("mc: key read\\n");\n', 1)

# 6) log after dm create, and skip mount_via_fs_mgr
a = ('    if (!create_crypto_blk_dev(kDmNameUserdata, blk_device, key, options, &crypto_blkdev, &nr_sec))\n'
     '        return false;\n')
assert s.count(a) == 1
s = s.replace(a, a + '    t3r_log("mc: dm created " + crypto_blkdev + " sectors=" + std::to_string(nr_sec) + "\\n");\n', 1)

a = '    mount_via_fs_mgr(mount_point.c_str(), crypto_blkdev.c_str());\n'
assert s.count(a) == 1
s = s.replace(a, '    t3r_log("mc: skipping mount_via_fs_mgr (TWRP mounts directly)\\n");\n', 1)

# 7) log SetProperty results
a = '    android::base::SetProperty("ro.crypto.fs_crypto_blkdev", crypto_blkdev);\n'
assert s.count(a) == 1
s = s.replace(a, '    bool t3r_sp1 = android::base::SetProperty("ro.crypto.fs_crypto_blkdev", crypto_blkdev);\n'
                 '    t3r_log(std::string("mc: setprop fs_crypto=") + (t3r_sp1 ? "1" : "0") + "\\n");\n', 1)

a = ('    if (!android::base::SetProperty("ro.crypto.metadata.enabled", "true")) {\n'
     '        LOG(WARNING) << "failed to set ro.crypto.metadata.enabled";  // This isn\'t fatal\n'
     '    }\n'
     '    return true;\n')
assert s.count(a) == 1
s = s.replace(a, ('    bool t3r_sp2 = android::base::SetProperty("ro.crypto.metadata.enabled", "true");\n'
     '    t3r_log(std::string("mc: setprop metadata.enabled=") + (t3r_sp2 ? "1" : "0") + "\\n");\n'
     '    t3r_log("mc: done\\n");\n'
     '    return true;\n'), 1)

open(p, 'w').write(s)
print('MetadataCrypt.cpp patched OK')
