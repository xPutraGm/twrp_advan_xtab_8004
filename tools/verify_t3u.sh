#!/system/bin/sh
echo '=== identity ==='
getprop ro.twrp.version
echo "uptime: $(cat /proc/uptime)"
echo '=== clock ==='
date
echo "TZ env=[$TZ]"
echo "persist.sys.timezone=[$(getprop persist.sys.timezone)]"
echo '=== sdcard ==='
readlink -f /sdcard
grep -E ' /sdcard ' /proc/mounts
echo 'write test:'
echo probe > /sdcard/_probe && echo 'write ok' || echo 'write FAIL'
cat /sdcard/_probe
rm -f /sdcard/_probe
echo "tw_storage_path/tw_internal_path in recovery.log:"
grep -a 'tw_internal_path\|tw_storage_path\|Internal_Storage\|/sdcard' /tmp/recovery.log | tail -5
echo '=== settings ==='
ls -la /data/recovery 2>&1
echo '=== backup folder ==='
ls -ld /sdcard/TWRP /sdcard/TWRP/BACKUPS 2>&1
echo '=== data mount ==='
df -h /data /sdcard 2>&1
echo '=== dmesg tail (usb/crash) ==='
dmesg | tail -15
