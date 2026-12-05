LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),ums312_2h10)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
