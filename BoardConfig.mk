#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/oppo/CPH1920

# Allow building with a partially-populated vendor tree during bring-up
ALLOW_MISSING_DEPENDENCIES := true

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a53

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := mt6765
TARGET_NO_BOOTLOADER := true
TARGET_USES_UEFI := true

# Platform
TARGET_BOARD_PLATFORM := mt6765
TARGET_BOARD_PLATFORM_GPU := PowerVR-GE8320
BOARD_HAS_MTK_HARDWARE := true
BOARD_USES_MTK_HARDWARE := true
MTK_HARDWARE := true

# Kernel
BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_RAMDISK_OFFSET := 0x14f88000
BOARD_KERNEL_TAGS_OFFSET := 0x13f88000
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2 androidboot.hardware=mt6765
BOARD_KERNEL_IMAGE_NAME := Image.gz-dtb
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --kernel_offset 0x00008000
BOARD_MKBOOTIMG_ARGS += --header_version 0

TARGET_KERNEL_SOURCE := kernel/oppo/mt6765
TARGET_KERNEL_CONFIG := oppo6765_18511_defconfig
TARGET_KERNEL_ARCH := arm64

# Kernel toolchain: GCC 4.9, not clang.
#
# This is a 4.9.77 MediaTek kernel with OPPO's VENDOR_EDIT patches, written
# years before clang could build it, so TARGET_KERNEL_CLANG_COMPILE stays false
# and vendor/lineage/config/BoardConfigKernel.mk picks the arm64 GCC prebuilt.
#
# TARGET_KERNEL_CROSS_COMPILE_PREFIX must NOT be set here. BoardConfigKernel.mk
# lines 57-63 treat it as an either/or against KERNEL_TOOLCHAIN: setting the
# prefix takes the branch that leaves KERNEL_TOOLCHAIN empty, so line 66 reduces
# KERNEL_TOOLCHAIN_PATH to the bare prefix "aarch64-linux-android-" with no
# directory in front of it. The GCC bin directory then never enters PATH, make
# resolves aarch64-linux-android-gcc through the out/.path interposer instead,
# and Android 10's PATH restrictions reject it ("not allowed to be used").
# That surfaces as a misleading kernel error -- every cc-option probe silently
# returns nothing, so Makefile:1102 concludes the compiler cannot do
# -fstack-protector-strong and fails prepare-compiler-check, even though the
# real problem is that no compiler was on PATH at all.
#
# Leaving it unset takes the else branch, which sets both KERNEL_TOOLCHAIN and
# KERNEL_TOOLCHAIN_PREFIX from KERNEL_ARCH -- giving the full path plus the
# aarch64-linux-android- prefix, which is exactly the value we want anyway.
TARGET_KERNEL_CLANG_COMPILE := false

# BOARD_KERNEL_SEPARATED_DTBO is deliberately NOT set, and neither is
# TARGET_NEEDS_DTBOIMAGE.
#
# This device has no dtbo partition. The stock scatter has odmdtbo (16 MiB) and
# nothing else DTB-related; fstab.mt6765:60 mounts /odmdtbo, and that image is
# built by MediaTek's own rules in the kernel tree (scripts/multiple_dtbo.py +
# scripts/mkimage with scripts/odmdtbo.cfg), landing at
# KERNEL_OBJ/arch/arm64/boot/dts/odmdtbo.img. Our build produces one whose header
# matches stock's byte for byte in magic (0x88168858) and layout.
#
# Setting BOARD_KERNEL_SEPARATED_DTBO makes BoardConfigKernel.mk:135-137 define
# BOARD_PREBUILT_DTBOIMAGE, which makes build/make/core/Makefile:3033 add
# PRODUCT_OUT/dtbo.img to the build. kernel.mk:377-384 then builds it as
#   mkdtboimg.py create ... $(find $(DTBO_OUT)/arch/arm64/boot/dts -name "*.dtbo")
# and that find returns nothing, because this kernel does not emit .dtbo files:
# CONFIG_MTK_DTBO_FEATURE=y with CONFIG_BUILD_ARM64_APPENDED_DTB_IMAGE_NAMES=
# "mediatek/mt6765" makes the dts Makefile emit plain .dtb files
# (mediatek/Makefile:10,14) -- oppo6765_18511.dtb *is* the overlay (its root has
# fragment@0..N with target/__overlay__), just not named .dtbo. mkdtboimg.py then
# dies with
#   ValueError: List of dtimages to add to DTBO not provided   (mkdtboimg.py:850)
#
# Nothing else needs the variable: BOARD_INCLUDE_RECOVERY_DTBO is unset, so
# neither boot.img nor recovery.img depends on BOARD_PREBUILT_DTBOIMAGE
# (Makefile:1874-1879, 1980-1986), and the device tree gets to the kernel via the
# dtb appended to Image.gz-dtb (CONFIG_BUILD_ARM64_APPENDED_DTB_IMAGE=y; exactly
# one d00dfeed magic is present in it), which BOARD_KERNEL_IMAGE_NAME already
# selects. Flashing dtbo.img to a device with no dtbo partition would be
# meaningless anyway.

# Assert
TARGET_OTA_ASSERT_DEVICE := CPH1920,CPH1909,CPH1911,CPH1912,cph1920,cph1909

# Partitions (from stock scatter / BoardConfig)
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 4513071104
BOARD_VENDORIMAGE_PARTITION_SIZE := 1409286144
BOARD_USERDATAIMAGE_PARTITION_SIZE := 55319707136
BOARD_CACHEIMAGE_PARTITION_SIZE := 268435456

BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := ext4
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_COPY_OUT_VENDOR := vendor

# Metadata partition (FDE key storage on this device)
BOARD_USES_METADATA_PARTITION := true

# Encryption: device ships FDE (forceencrypt), not FBE
TARGET_KEYMASTER_WAIT_FOR_QSEE := false

# Verified boot: the bootloader is locked to OPPO's keys and this build is not
# signed by them, so neither dm-verity nor AVB can be satisfied. Note that
# PRODUCT_SUPPORTS_VERITY is a *product* variable and is already read-only by
# the time BoardConfig.mk is parsed -- it must not be assigned here. It stays
# at its default (false), which is what we want.
BOARD_AVB_ENABLE := false

# Display
TARGET_SCREEN_DENSITY := 320

# HIDL / VINTF
# Only the device manifest is supplied. A DEVICE_MATRIX_FILE (what the vendor
# image *requires* of the framework) is optional for a non-Treble device and we
# have no trustworthy source for one -- the stock vendor image ships an 8.1
# matrix that would reject the Android 10 framework outright.
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml

# VNDK: the device shipped on API 27 (Android 8.1) and all vendor blobs are
# linked against the 8.1 platform libraries (libhidltransport, libgui,
# libpower, ...) which no longer exist -- or are no longer vendor-available --
# in Android 10.
#
# Rather than hand-writing shims, we install the VNDK v27 snapshot from
# prebuilts/vndk/v27 into /system/lib[64]/vndk-27 so the prebuilt blobs find
# the 8.1-era libraries they were linked against at runtime. That is done with
# PRODUCT_EXTRA_VNDK_VERSIONS := 27 in device.mk (the same value
# build/make/target/product/legacy_gsi_common.mk uses to host 8.1 vendor
# images).
#
# BOARD_VNDK_VERSION is deliberately left UNSET. The build system only accepts
# "current" for it, and setting that would impose VNDK linkage rules on every
# vendor module built from source -- wrong for a non-Treble device whose vendor
# partition predates VNDK enforcement.

# Audio
USE_XML_AUDIO_POLICY_CONF := 1
USE_LEGACY_LOCAL_AUDIO_HAL := false
AUDIOSERVER_MULTILIB := 32

# Bluetooth
BOARD_HAVE_BLUETOOTH_MTK := true
BLUETOOTH_HCI_USE_MCT := false
BOARD_BLUETOOTH_BDROID_BUILDCFG_INCLUDE_DIR := $(DEVICE_PATH)/bluetooth

# Camera
USE_CAMERA_STUB := false
BOARD_QTI_CAMERA_32BIT_ONLY := false
TARGET_TS_MAKEUP := true

# Graphics / EGL
USE_OPENGL_RENDERER := true
NUM_FRAMEBUFFER_SURFACE_BUFFERS := 3
TARGET_USES_HWC2 := true
BOARD_USES_GRALLOC1 := true
MTK_GRAPHICS_EXT := true

# GPS
BOARD_USES_MTK_GPS := true

# Media
TARGET_USES_MEDIA_EXTENSIONS := true

# Recovery
TARGET_RECOVERY_PIXEL_FORMAT := "RGBX_8888"
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.mt6765
TARGET_USES_MKE2FS := true
BOARD_SUPPRESS_SECURE_ERASE := true

# RIL / Telephony
BOARD_HAS_MTK_RIL := true
BOARD_RIL_CLASS := ../../../$(DEVICE_PATH)/ril
ENABLE_VENDOR_RIL_SERVICE := true

# SELinux: start permissive during bring-up, tighten once booting
#
# Only BOARD_VENDOR_SEPOLICY_DIRS is set. system/sepolicy/Android.mk:99-100 does
#   ifdef BOARD_SEPOLICY_DIRS
#   BOARD_VENDOR_SEPOLICY_DIRS += $(BOARD_SEPOLICY_DIRS)
# so setting both put our sepolicy/vendor into the list twice, and the m4 command
# line for vendor_file_contexts listed our file_contexts twice as a result.
#
# SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS is not set either: sepolicy/private does not
# exist, and nothing in this device needs to patch platform-private policy.
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# WiFi
# wpa_supplicant and hostapd are NOT built from source: the blobs ship
# vendor/bin/hw/wpa_supplicant, vendor/bin/hostapd and vendor/lib64/libwifi-hal.so
# already built against the MTK driver. BOARD_WPA_SUPPLICANT_PRIVATE_LIB and
# BOARD_HOSTAPD_PRIVATE_LIB are therefore left unset -- the usual MTK value
# lib_driver_cmd_mt66xx has no source in the LineageOS tree and no blob, so
# naming it here would point the supplicant build at a module that cannot be
# built.
#
# BOARD_WLAN_DEVICE is deliberately NOT set to MediaTek, which is what an MTK
# device would normally use. frameworks/opt/net/wifi/libwifi_hal/Android.mk:99
# turns that value into LIB_WIFI_HAL := libwifi-hal-mt66xx, and that static
# library has no source anywhere in the tree -- the only reference to the name is
# that one line -- so vendorimage died with
#   ninja: 'STATIC_LIBRARIES/libwifi-hal-mt66xx_intermediates/export_includes',
#   needed by '.../SHARED_LIBRARIES/libwifi-hal_intermediates/export_includes',
#   missing and no known rule to make it
#
# Leaving it unset selects LIB_WIFI_HAL := libwifi-hal-fallback (Android.mk:88),
# whose init_wifi_vendor_hal_func_table returns WIFI_ERROR_NOT_SUPPORTED. That
# costs nothing here, because the built libwifi-hal.so is never installed: it
# collides with the blob at vendor/lib64/libwifi-hal.so (one of the 31 paths
# BUILD_BROKEN_DUP_RULES covers) and the blob's copy rule is parsed later, so the
# blob wins. The blob exports the real implementation
# (android::wifi_system::HalTool::InitFunctionTable), and the blob's
# android.hardware.wifi@1.0-service resolves libwifi-hal.so by SONAME at runtime,
# so it loads the MTK version regardless of what this switch built.
#
# The MTK combo chip is still driven through the WIFI_DRIVER_* values below and
# /dev/wmtWifi. None of those, nor WPA_SUPPLICANT_VERSION, nor
# WIFI_HIDL_FEATURE_DUAL_INTERFACE, is gated on BOARD_WLAN_DEVICE -- the only
# readers of that variable in this tree are the libwifi_hal switch and the
# qcom/bcm/wpa_supplicant blocks, none of which apply.
WPA_SUPPLICANT_VERSION := VER_0_8_X
WIFI_DRIVER_FW_PATH_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_FW_PATH_STA := STA
WIFI_DRIVER_FW_PATH_AP := AP
WIFI_DRIVER_FW_PATH_P2P := P2P
WIFI_DRIVER_STATE_CTRL_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_STATE_ON := "1"
WIFI_DRIVER_STATE_OFF := "0"
WIFI_HIDL_FEATURE_DUAL_INTERFACE := true

# Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Charger
BOARD_CHARGER_ENABLE_SUSPEND := true

# Let a PRODUCT_COPY_FILES blob override a module that AOSP also installs to the
# same path. Soong and Kati both emit an install rule for every module in their
# graph -- base_rules.mk:510 does so unconditionally, gated only by
# LOCAL_UNINSTALLABLE_MODULE and never by PRODUCT_PACKAGES membership -- so a
# blob at a colliding path trips Makefile:28 "overriding commands for target".
# LOCAL_OVERRIDES_MODULES cannot suppress it either: main.mk:1024 consumes
# .OVERRIDES only to filter product_MODULES, long after the rule exists.
#
# BUILD_BROKEN_DUP_RULES (board_config.mk:90, consumed at
# build/soong/ui/build/kati.go:134) drops --werror_overriding_commands so the
# duplicate becomes a warning. The direction is deterministic, not accidental:
# the blob's copy rule in build/make/core/Makefile is parsed after
# base_rules.mk, so per Make semantics the blob's commands win and the built
# module's are discarded. That is what we want here -- the extraction source is
# the official 8.1 vendor image, and these 27 paths are the ones where the MTK
# or Trustonic implementation is the functional one:
#
#   keymaster@3.0-service/-impl   Trustonic Kinibi binding (libMcTeeKeymaster)
#   gatekeeper@1.0-service/-impl  Trustonic binding (libMcGatekeeper)
#   drm@1.0-service/-impl         MTK OEMCrypto / Widevine path
#   wifi@1.0-service, libwifi-hal MTK combo-chip HAL over /dev/wmtWifi
#   wpa_supplicant, wpa_cli       built against the MTK driver
#   libril, libreference-ril      MTK fusion RIL ABI
#   media.omx@1.0-service         MTK OMX component registry
#   soundtrigger@2.0-impl, libvisualizer, libclearkeycasplugin,
#   gralloc.default, libwpa_client
#
# The AOSP-owned side of this decision is enforced by exclusion instead: the 8.1
# sepolicy set (nonplat_*, precompiled_sepolicy, plat_sepolicy_vers.txt,
# vndservice_contexts) and vendor/etc/mkshrc are removed from
# proprietary-files.txt entirely, because an 8.1 precompiled policy loaded on
# Android 10 is a boot failure, not a compatibility question.
BUILD_BROKEN_DUP_RULES := true

# Inherit from the proprietary vendor tree
-include vendor/oppo/CPH1920/BoardConfigVendor.mk
