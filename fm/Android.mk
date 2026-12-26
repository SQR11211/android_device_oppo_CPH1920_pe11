LOCAL_PATH := $(call my-dir)
include $(CLEAR_VARS)
LOCAL_MODULE := libfmcust
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_MULTILIB := both
LOCAL_SRC_FILES_32 := lib-libfmcust.so
LOCAL_SRC_FILES_64 := lib64-libfmcust.so
LOCAL_SHARED_LIBRARIES := libcutils liblog libc++
LOCAL_STRIP_MODULE := false
include $(BUILD_PREBUILT)
