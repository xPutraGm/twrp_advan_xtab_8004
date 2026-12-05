import io

p = '/build/twrp/device/advan/ums312_2h10/BoardConfig.mk'
s = io.open(p, encoding='utf-8').read()

if 'TW_DEVICE_VERSION' in s:
    print('ALREADY PATCHED')
    raise SystemExit(0)

block = '''
# --- Device identity / credits ---------------------------------------------
# Rendered in the status bar and ro.twrp.version as "3.7.1_12-poett".
TW_DEVICE_VERSION := poett

# --- Status bar sensors -----------------------------------------------------
# Battery: recovery has no android.hardware.health service (init keeps failing
# to start android.hardware.health@2.0::IHealth/default), so GetBatteryInfo()
# can only return its fake fallback (100%, always "charging"). Read the kernel
# power_supply nodes (/sys/class/power_supply/battery/capacity + /status)
# directly through TWRP's legacy battery path instead.
TW_USE_LEGACY_BATTERY_SERVICES := true

# CPU temperature: every /sys/class/thermal/thermal_zone*/temp node on this
# kernel returns EINVAL (board/soc included, even after enabling the zone), and
# Android's thermal HAL lists no sensors either, so TWRP can only render a
# bogus "0 C". Hide the field instead of showing a wrong value.
TW_NO_CPU_TEMP := true
'''

if not s.endswith('\n'):
    s += '\n'
s += block
io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
print('BoardConfig.mk patched')
