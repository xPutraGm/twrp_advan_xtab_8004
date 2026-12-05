#!/system/bin/sh
echo '=== df /data ==='
df -h /data 2>&1
echo '=== /data/media ==='
ls -la /data/media 2>&1 | head
echo '=== /data/media/0 ==='
ls -la /data/media/0 2>&1 | head -20
echo '=== /sdcard readlink ==='
ls -ld /sdcard; readlink -f /sdcard
echo '=== write test on /data ==='
echo "twrp-ok-$(date)" > /data/.t3s_write_test 2>&1 && echo 'write OK' || echo 'write FAIL'
cat /data/.t3s_write_test 2>&1
rm -f /data/.t3s_write_test
sync
echo '=== recovery.log decrypt lines ==='
grep -aiE 'decrypt|/data' /tmp/recovery.log | tail -20
echo '=== props ==='
getprop ro.crypto.state; getprop ro.crypto.type; getprop ro.crypto.fs_crypto_blkdev; getprop ro.crypto.metadata.enabled
echo '=== backup folder ==='
ls -ld /data/media/TWRP/BACKUPS/* 2>&1 | head -5
