DEVICE_PATH := device/advan/ums312_2h10

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a55

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a55

# Assertion
TARGET_OTA_ASSERT_DEVICE := ums312_2h10

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := ums312_2h10
TARGET_NO_BOOTLOADER := true
TARGET_USES_UEFI := true

# Build rules
ALLOW_MISSING_DEPENDENCIES := true

# Kernel (kernel lives in boot.img; we build only vendor_boot)
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
TARGET_NO_KERNEL := true
BOARD_KERNEL_SEPARATED_DTBO := true

# Boot image header / vendor_boot (header v4, page 4096)
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_CMDLINE := console=ttyS1,115200n8
BOARD_KERNEL_PAGESIZE := 4096
BOARD_RAMDISK_OFFSET := 0x05400000
BOARD_KERNEL_TAGS_OFFSET := 0x00000100
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)

# Prebuilt DTB (stock vendor_boot v4 dtb field: DTBO blob, one FDT entry)
TARGET_PREBUILT_DTB := $(DEVICE_PATH)/prebuilt/dtb
BOARD_MKBOOTIMG_ARGS += --dtb $(TARGET_PREBUILT_DTB)

# Partitions (sizes from stock part.xml: boot 64M, vendor_boot 100M, super 4100M)
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 104857600
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_SYSTEMIMAGE_PARTITION_TYPE := erofs
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
TARGET_COPY_OUT_VENDOR := vendor
BOARD_SUPER_PARTITION_SIZE := 4299161600
BOARD_SUPER_PARTITION_GROUPS := unisoc
BOARD_UNISOC_PARTITION_LIST := system system_ext vendor product odm vendor_dlkm
BOARD_UNISOC_SIZE := 4294967296

# Platform
TARGET_BOARD_PLATFORM := ums312

# Recovery
BOARD_HAS_LARGE_FILESYSTEM := true
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TW_INCLUDE_LOGICAL := true

# Treble
BOARD_VNDK_VERSION := current

# Recovery resources live in the vendor_boot ramdisk (Unisoc has no recovery partition)
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true

# Verified boot: image flashed unsigned on unlocked bootloader; keep AVB machinery off for the ramdisk image
BOARD_AVB_ENABLE := false

# TWRP
TW_THEME := portrait_hdpi
TW_INCLUDE_FASTBOOTD := true
TW_INCLUDE_LOGCAT := true
TW_EXCLUDE_TWRPAPP := true
TW_SCREEN_BLANK_ON_BOOT := false
TARGET_USES_LOGD := true

# MTP must stay off: TWPartitionManager::Enable_MTP() switches sys.usb.config to
# "mtp,adb", and this tree only has configfs triggers for adb/sideload/fastboot.
# With MTP enabled, init unbinds the UDC ("none") and never binds it again, so
# the device enumerates for a moment during boot and then disappears from USB.
TW_EXCLUDE_MTP := true

# The swipe-to-unlock curtain is the screen-timeout lock. Keep the screen awake
# so recovery stays usable without touch input.
TW_NO_SCREEN_TIMEOUT := true

# Backlight (sprd_backlight, 0..255)
TW_BRIGHTNESS_PATH := /sys/class/backlight/sprd_backlight/brightness
TW_MAX_BRIGHTNESS := 255
TW_DEFAULT_BRIGHTNESS := 160

# Modules are loaded by init from /lib/modules/modules.load.recovery (copied from stock vendor ramdisk)

# exFAT: this kernel has a native exFAT driver (mount -t exfat works), but TWRP
# defaults to exfat-fuse, which fails on this device and leaves the SD card
# unmountable. TW_NO_EXFAT_FUSE makes TWRP use the kernel driver instead.
TW_NO_EXFAT_FUSE := true

# Extra image tools (img2simg, simg2img) for working with sparse images.
TW_INCLUDE_REPACKTOOLS := true

# --- /data decryption: FBE + metadata encryption ---------------------------
# The device uses Android 13 keymint 2.0 (Trusty-backed) and gatekeeper 1.0,
# with keystore2 as the client-facing daemon. TWRP 12.1 links libvold, and
# system/vold/Keymaster.cpp talks to keystore2 through AServiceManager, so the
# only missing pieces in recovery are the vendor HAL services themselves.
# They are injected into the ramdisk as /system/bin/hw/* + /system/lib64/*
# because the recovery linkerconfig exposes only the "default" namespace
# (search path /system/${LIB}), and started from init.recovery.ums312_2h10.rc.
TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true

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
