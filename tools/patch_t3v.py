#!/usr/bin/env python3
"""T3v: unlock user 0 CE keys after the metadata mount.

T3u mounted userdata (metadata/DE) and bind mounted /data/media/0 on /sdcard,
but the file names stayed encrypted and creating files failed with ENOKEY,
because the CE key for user 0 was never installed. vold's Decrypt_User(0, "!")
does that with the default password, and on kernel 5.4 the key goes into the
filesystem keyring (FS_IOC_ADD_ENCRYPTION_KEY), so it is shared with the parent.

On this device vold can abort while talking to keystore2, so the unlock runs in
a child process: a crash only kills the child and is reported in the debug log.
"""
import io, sys

pm = '/build/twrp/bootable/recovery/partitionmanager.cpp'
s = io.open(pm, encoding='utf-8').read()

if 'v4: ce unlock' in s:
    print('ALREADY PATCHED (t3v)')
    sys.exit(0)

anchor = ('\t\t\t\t\telse\n'
          '\t\t\t\t\t\tt3r_log("v4: bind /sdcard FAILED\\n");\n'
          '\t\t\t\t\t// Everything below handles FBE/FDE password decrypt, which\n'
          '\t\t\t\t\t// is pointless and noisy once the metadata key already\n'
          '\t\t\t\t\t// mounted /data; keep the adopted-storage step and stop.\n'
          '\t\t\t\t\tDecrypt_Adopted();\n')
assert s.count(anchor) == 1, ('anchor count', s.count(anchor))

add = ('''\t\t\t\t\t// Install the user 0 CE key so /data/media shows real file
\t\t\t\t\t// names and can be written (the DE mount alone leaves it
\t\t\t\t\t// locked, so writes fail with ENOKEY). A failure inside
\t\t\t\t\t// vold's keystore handling aborts the process, hence the
\t\t\t\t\t// child; on this kernel the key goes to the filesystem
\t\t\t\t\t// keyring and is therefore visible to the parent too.
\t\t\t\t\tpid_t ce_pid = fork();
\t\t\t\t\tif (ce_pid == 0) {
\t\t\t\t\t\tbool ce_ok = android::keystore::Decrypt_User(0, "!");
\t\t\t\t\t\tfflush(stdout);
\t\t\t\t\t\tt3r_log(std::string("v4: ce unlock rc=") + (ce_ok ? "ok\\n" : "fail\\n"));
\t\t\t\t\t\t_exit(ce_ok ? 0 : 1);
\t\t\t\t\t} else if (ce_pid > 0) {
\t\t\t\t\t\tint ce_status = 0;
\t\t\t\t\t\tif (TWFunc::Wait_For_Child_Timeout(ce_pid, &ce_status, "FBE-decrypt", 30))
\t\t\t\t\t\t\tt3r_log("v4: ce unlock failed/timed out\\n");
\t\t\t\t\t\telse
\t\t\t\t\t\t\tt3r_log("v4: ce unlock succeeded\\n");
\t\t\t\t\t} else {
\t\t\t\t\t\tt3r_log("v4: ce unlock fork failed\\n");
\t\t\t\t\t}
\t\t\t\t\t// The FDE fallback below cannot work once the metadata key
\t\t\t\t\t// already mounted /data; keep the adopted-storage step and
\t\t\t\t\t// stop here.
\t\t\t\t\tDecrypt_Adopted();
''')
s = s.replace(anchor, anchor.rsplit('\t\t\t\t\t// Everything below', 1)[0] + add, 1)
io.open(pm, 'w', encoding='utf-8', newline='\n').write(s)
print('partitionmanager.cpp patched (CE unlock)')
