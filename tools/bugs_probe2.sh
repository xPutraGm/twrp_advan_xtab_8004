#!/system/bin/sh
echo '=== mtp ==='
getprop | grep -i 'mtp\|tw_mtp' 
ls -l /dev/usb-ffs 2>&1
ls /sys/class/android_usb 2>&1
echo '=== twrp settings in memory (twrp file) ==='
ls -l /data/recovery /sdcard/TWRP 2>&1
echo '=== backup-capable partitions ==='
echo "--- partitions block in recovery.log ---"
grep -a -A40 'Partition Logs' /tmp/recovery.log | sed -n '1,60p'
echo '=== usb otg / storage volumes ==='
ls -l /dev/block/mmcblk1* 2>&1
cat /proc/partitions
echo '=== battery / led / vibrator ==='
ls /sys/class/leds 2>&1
ls /sys/class/timed_output 2>&1
echo '=== selinux ==='
getenforce
echo '=== zip / install tools ==='
ls -l /system/bin/zip /system/bin/unzip /system/bin/toybox 2>&1
echo '=== mount list ==='
cat /proc/mounts
