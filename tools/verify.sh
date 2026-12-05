#!/bin/bash
# Post-flash checks. Run with the device in TWRP over ADB.
#
#   ./verify.sh
#
# Prints the identity, clock, decrypt log, mount table and storage paths.
set -uo pipefail

say() { printf '\n== %s ==\n' "$1"; }
sh_() { adb exec-out "$1" 2>/dev/null; }

say identity
sh_ 'getprop ro.twrp.version; getprop ro.product.device; getprop ro.crypto.state; getprop ro.crypto.type'

say clock
sh_ 'date; getprop persist.sys.timezone'

say decrypt log
sh_ 'cat /tmp/t3r_dbg.log 2>/dev/null | tail -20'

say mounts
sh_ 'mount | grep -E "dm-[0-9]+ on /data|/data/media|/sdcard"'

say storage paths
sh_ 'getprop tw_storage_path; getprop tw_internal_path; getprop tw_settings_path'

say sdcard
sh_ 'ls /sdcard 2>&1 | head -10'

say data usage
sh_ 'df -h /data 2>&1'

say battery
sh_ 'cat /sys/class/power_supply/battery/capacity 2>/dev/null; cat /sys/class/power_supply/battery/status 2>/dev/null'
