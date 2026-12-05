#!/system/bin/sh
DEV=/dev/input/event0
echo "sending power+voldown to $DEV"
sendevent $DEV 1 116 1
sendevent $DEV 0 0 0
sleep 0.15
sendevent $DEV 1 114 1
sendevent $DEV 0 0 0
sleep 0.4
sendevent $DEV 1 114 0
sendevent $DEV 1 116 0
sendevent $DEV 0 0 0
sleep 2
echo '=== screenshots ==='
find /data /tmp /storage -name 'Screenshot_*.png' 2>/dev/null | head
ls -l /data/media/Pictures/Screenshots 2>&1
