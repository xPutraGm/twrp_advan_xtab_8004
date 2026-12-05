#!/system/bin/sh
echo '=== storage paths ==='
ls -ld /sdcard /data/media /data/media/0 2>&1
readlink -f /sdcard
echo "df /sdcard:"; df -h /sdcard 2>&1
echo "mount /sdcard:"; grep -E ' /sdcard | /data/media' /proc/mounts
echo 'test write to /sdcard:'
echo probe > /sdcard/_probe 2>&1 && echo 'write ok' || echo 'write FAIL'
ls -l /sdcard/_probe 2>&1
df -h /sdcard 2>&1
rm -f /sdcard/_probe
echo '=== TWRP folders under /data/media ==='
ls -la /data/media 2>&1
find /data/media/TWRP -maxdepth 2 2>/dev/null | head -20
echo '=== timezone / clock ==='
date
echo "persist.sys.timezone=[$(getprop persist.sys.timezone)]"
echo "ro.twrp.timezone=[$(getprop ro.twrp.timezone)]"
ls -l /etc/localtime /system/usr/share/zoneinfo 2>&1 | head
echo '=== fsck availability ==='
ls -l /system/bin/fsck* /sbin/fsck* /system/bin/*fsck* 2>&1
echo '=== lock screen / CE user keys present? ==='
ls -l /data/system/gatekeeper* /data/system/users/0/gatekeeper* 2>&1 | head
ls /data/unencrypted 2>&1 | head
echo '=== mounts summary ==='
grep -E ' /(data|cache|metadata|system_root|vendor|sdcard|storage) ' /proc/mounts
