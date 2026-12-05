#!/usr/bin/env python3
"""T3u patches:

1) TWPartitionManager::Decrypt_Data() (partitionmanager.cpp)
   The direct dm mount bypasses TW's own post-decrypt setup in Decrypt_Device()
   which (a) repoints Storage_Path to /data/media/0, (b) sets tw_storage_path,
   (c) bind mounts /sdcard, (d) marks tw_is_decrypted/tw_is_fbe. Without it
   /sdcard is an empty rootfs dir and Internal Storage resolves to /data/media,
   so zips/backups land outside Android's view. Also return early so the failing
   FDE fallback (Decrypt_Device("!") -> forked "Decrypt process ended with
   signal: 6") no longer runs after a successful metadata decrypt.

2) DataManager defaults (data.cpp): TWRP ships CST6CDT (US Central) as its
   built-in time zone, so the clock is 12-13h off and backup/file names get a
   wrong timestamp. West Indonesia Time is UTC+7 with no DST.
"""
import io, sys

pm = '/build/twrp/bootable/recovery/partitionmanager.cpp'
s = io.open(pm, encoding='utf-8').read()

if 'v4: /sdcard -> ' in s:
    print('ALREADY PATCHED (partitionmanager)')
    sys.exit(0)

anchor = ('\t\t\t\t\tbool fbe_ok = Decrypt_Data->Decrypt_FBE_DE();\n'
          '\t\t\t\t\tt3r_log(std::string("v4: mounted; FBE=") + (fbe_ok ? "1" : "0") + "\\n");\n')
assert s.count(anchor) == 1, ('anchor count', s.count(anchor))

add = ('''
					// Metadata-encrypted /data is file based encryption even when
					// the synthetic-password unlock cannot run inside recovery.
					DataManager::SetValue(TW_IS_FBE, 1);
					DataManager::SetValue(TW_IS_DECRYPTED, 1);
					// TWRP's own decrypt path repoints storage to /data/media/0
					// and bind mounts it on /sdcard. The direct mount below
					// bypasses that, leaving /sdcard as an empty rootfs dir and
					// making "Internal Storage" point at /data/media, so
					// replicate the post-decrypt storage setup here.
					if (Decrypt_Data->Has_Data_Media && TWFunc::Path_Exists("/data/media/0"))
						Decrypt_Data->Storage_Path = "/data/media/0";
					else
						Decrypt_Data->Storage_Path = "/data/media";
					Decrypt_Data->Symlink_Path = Decrypt_Data->Storage_Path;
					DataManager::SetValue("tw_storage_path", Decrypt_Data->Symlink_Path);
					DataManager::SetValue("tw_settings_path", TW_STORAGE_PATH);
					DataManager::SetValue(TW_INTERNAL_PATH, Decrypt_Data->Storage_Path);
					if (Decrypt_Data->Bind_Mount(false))
						t3r_log("v4: /sdcard -> " + Decrypt_Data->Storage_Path + "\\n");
					else
						t3r_log("v4: bind /sdcard FAILED\\n");
					// Everything below handles FBE/FDE password decrypt, which
					// is pointless and noisy once the metadata key already
					// mounted /data; keep the adopted-storage step and stop.
					Decrypt_Adopted();
					return;
''')
s = s.replace(anchor, anchor + add, 1)
io.open(pm, 'w', encoding='utf-8', newline='\n').write(s)
print('partitionmanager.cpp patched')

dp = '/build/twrp/bootable/recovery/data.cpp'
d = io.open(dp, encoding='utf-8').read()
old_tz = 'mPersist.SetValue(TW_TIME_ZONE_VAR, "CST6CDT,M3.2.0,M11.1.0");'
new_tz = 'mPersist.SetValue(TW_TIME_ZONE_VAR, "WIB-7");'
assert d.count(old_tz) == 1, ('tz anchor', d.count(old_tz))
d = d.replace(old_tz, new_tz, 1)
old_sel = 'mPersist.SetValue(TW_TIME_ZONE_GUISEL, "CST6;CDT,M3.2.0,M11.1.0");'
new_sel = 'mPersist.SetValue(TW_TIME_ZONE_GUISEL, "WIB-7;WIB-7");'
assert d.count(old_sel) == 1, ('guisel anchor', d.count(old_sel))
d = d.replace(old_sel, new_sel, 1)
old_dst = 'mPersist.SetValue(TW_TIME_ZONE_GUIDST, "1");'
new_dst = 'mPersist.SetValue(TW_TIME_ZONE_GUIDST, "0");'
assert d.count(old_dst) == 1, ('guidst anchor', d.count(old_dst))
d = d.replace(old_dst, new_dst, 1)
io.open(dp, 'w', encoding='utf-8', newline='\n').write(d)
print('data.cpp patched (WIB-7)')
