#!/system/bin/sh
echo '=== identity ==='
echo "ro.twrp.version=$(getprop ro.twrp.version)"
echo "twrp=$(getprop ro.twrp.version)"
echo "bootmode=$(getprop ro.bootmode) recovery=$(getprop ro.boot.recovery)"
echo '=== battery sysfs (legacy path) ==='
echo "capacity=$(cat /sys/class/power_supply/battery/capacity 2>&1)"
echo "status=$(cat /sys/class/power_supply/battery/status 2>&1)"
echo "voltage_now=$(cat /sys/class/power_supply/battery/voltage_now 2>&1)"
echo '=== /data ==='
grep ' /data ' /proc/mounts || echo 'NOT MOUNTED'
echo '=== decrypt log ==='
cat /tmp/t3r_dbg.log 2>&1
echo '=== recovery.log version line ==='
grep -a 'Starting TWRP' /tmp/recovery.log | tail -2
