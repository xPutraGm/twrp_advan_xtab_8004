# Decryption internals

How `/data` gets mounted in this port, why the stock TWRP path fails here, and
what is still missing. Everything below was established by testing on the
device (`ums312_2h10`, Unisoc T310, kernel 5.4.276, Android 13).

## The storage setup

```
userdata      /dev/block/by-name/userdata   (mmcblk0p69)
metadata      /dev/block/by-name/metadata   (mmcblk0p51, f2fs)
/data         f2fs, metadata-encrypted (dm-crypt) + FBE on top
```

The metadata key lives in `/metadata/vold/metadata_encryption/key/`
(`encrypted_key`, `keymaster_key_blob`, `secdiscardable`, `stretching`,
`version`). The keymaster HAL unwraps it, `dm-crypt` is set up, and the
resulting device is `dm-6` (`userdata`) after the five dynamic partitions
(`system_a` .. `vendor_dlkm_a` = `dm-0` .. `dm-5`).

## Why the stock flow fails

TWRP's normal metadata decrypt is:

```
fscrypt_mount_metadata_encrypted()      (system/vold/MetadataCrypt.cpp)
  -> create dm device
  -> mount_via_fs_mgr()                 (fs_mgr, runs fsck first)
```

On this device `mount_via_fs_mgr()` never returns. It blocks indefinitely
inside fs_mgr after the dm device already exists, so recovery hangs with no
UI feedback. The dm device itself is fine — the hang is in the fs_mgr/fsck
step, not in the crypto.

There is a second, independent failure: TWRP's FBE fallback then calls
`Decrypt_User(0, "!")` (synthetic password / keystore2 path), which ends with
`Decrypt process ended with signal: 6` (SIGABRT — an uncaught exception in
vold's keystore2 client code). Even when the mount succeeds, this abort is
what the recovery log shows.

## What the patch does

`patches/0001-recovery-metadata-fbe-decrypt.patch`
(`bootable/recovery/partitionmanager.cpp`, `TWPartitionManager::Decrypt_Data`):

1. Call `fscrypt_mount_metadata_encrypted(...)` with a timeout-free but
   non-blocking expectation: after the call, poll
   `/sys/block/dm-*/dm/name` for `userdata` for up to ~6 s.
2. Resolve the dm path directly from sysfs instead of trusting
   `ro.crypto.fs_crypto_blkdev` (the property is set late, or not at all,
   when fs_mgr is skipped).
3. `mount()` the f2fs filesystem directly — no fs_mgr, no fsck, no
   `vold` involvement.
4. On success, replicate what TWRP's `Post_Decrypt()` normally does, because
   the direct mount bypasses it:
   - `TW_IS_FBE=1`, `TW_IS_DECRYPTED=1`
   - `Storage_Path=/data/media/0`, `Symlink_Path`, `tw_storage_path`,
     `tw_settings_path`, `TW_INTERNAL_PATH`
   - `Bind_Mount()` so `/sdcard` points at `/data/media/0`
5. `Decrypt_Adopted()` and return, skipping the FDE fallback that cannot work
   once the metadata key already mounted `/data`.

Every step writes to `/tmp/t3r_dbg.log` with a `v4:` prefix
(`v4: fscrypt_ok=...`, `v4: dm wait`, `v4: raw mount rc=0`, `v4: mounted`,
`v4: /sdcard -> /data/media/0`). That log is the primary diagnostic.

`patches/0002-vold-skip-mount-via-fs-mgr.patch`
(`system/vold/MetadataCrypt.cpp`): adds the `mc:` step logging and skips the
`mount_via_fs_mgr()` call after the dm device was created, which is the call
that hangs.

## Keyring detail (matters for CE)

The kernel is 5.4 and reports `ro.crypto.uses_fs_ioc_add_encryption_key=true`,
so fscrypt keys are installed with `FS_IOC_ADD_ENCRYPTION_KEY` and live in the
**filesystem keyring**, not in a per-process session keyring. Two consequences:

- `isFsKeyringSupported()` (`system/vold/KeyUtil.cpp`) probes `/data` with
  `FS_IOC_ADD_ENCRYPTION_KEY`; it must return true, otherwise vold falls back
  to the session keyring and keys added by a child process would not be
  visible to the parent.
- A CE key installed by a forked child (T3v) is shared with the recovery
  process, so the fork is a safe isolation mechanism rather than a dead end.

## DE vs CE

- **DE (device encrypted)** — unlocked by the metadata key alone. Everything
  TWRP needs to mount `/data` is DE. This works.
- **CE (credential encrypted)** — per-user keys, unlocked by the user
  credential. `/data/media/0` is CE, so without the CE key:
  - directory entries are ciphertext (`1nww7CAAAAgqSGafSLWIM2BKb07Y7ff1`)
  - writes fail with `ENOKEY` / "Required key not available"

The unlock path is `Decrypt_User(0, "!")` -> `Decrypt_CE_storage(0, 0, "!")`
-> `fscrypt_unlock_user_key()` -> `read_and_install_user_ce_key()`. With a
device that has a synthetic password (`/data/system_de/0/spblob` exists) the
real path is `Decrypt_User_Synth_Pass()`, which drives gatekeeper + keystore2.
That is where the SIGABRT comes from.

`fscrypt_init_user0()` only prepares DE storage — it does not install a CE
key, which is why mounting metadata alone leaves `/sdcard` locked.

## Verified good state (T3u)

```
/dev/block/dm-6 on /data        type f2fs (rw)
/data/media/0  bind on /sdcard
ro.crypto.state=encrypted
ro.crypto.type=file
```

Test sequence used after every build:

```bash
adb exec-out "cat /tmp/t3r_dbg.log"
adb exec-out "mount | grep -E 'dm-6|/sdcard'"
adb exec-out "getprop ro.crypto.state; getprop ro.crypto.type"
adb exec-out "ls /data/media/0"      # ciphertext names = CE still locked
adb exec-out "echo ok > /sdcard/_w"  # ENOKEY = CE still locked
```

## T3v (untested)

After the successful direct mount, T3v forks and calls
`android::keystore::Decrypt_User(0, "!")` with a 30 s timeout, logging
`v4: ce unlock ...`. Rationale: if vold aborts, only the child dies; if it
succeeds, the CE key lands in the filesystem keyring and the parent can read
`/data/media/0` normally.

Result is unknown — the image was built but not flashed. Check
`/tmp/t3r_dbg.log` for `v4: ce unlock rc=ok` / `rc=fail` first.

## Debugging notes

- Always cold boot between decrypt attempts. Re-running recovery without a
  reboot leaves `dm-6` in the kernel and the next attempt fails with
  `DM_DEV_CREATE failed for [userdata]: Device or resource busy`.
- `recovery.log` still prints `fscrypt_initialize_systemwide_keys returned
  fail` and `Unable to decrypt with default password`; those come from the
  fallback code that is skipped after a successful metadata mount. Cosmetic.
- SELinux is permissive in recovery; `media_rw_data_file` denials are
  non-fatal.
- Do not mount `dm-6` manually with f2fs while TWRP has it mounted — it hung
  the adb shell pty once.
