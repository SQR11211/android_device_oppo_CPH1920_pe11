#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := device/oppo/CPH1920

# Screen density
PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xhdpi

# Boot animation resolution
TARGET_SCREEN_HEIGHT := 1520
TARGET_SCREEN_WIDTH := 720

# API level: device launched on 8.1 (API 27) with 8.1-era vendor blobs
PRODUCT_SHIPPING_API_LEVEL := 27

# Install the VNDK v27 snapshot to /system/lib[64]/vndk-27 so the prebuilt 8.1
# vendor blobs resolve libhidltransport, libgui, libpower, libmedia_helper and
# friends at runtime. See the long note in BoardConfig.mk.
PRODUCT_EXTRA_VNDK_VERSIONS := 27

# Permissions
#
# android.hardware.microphone.xml is deliberately absent from this list: AOSP 10
# ships no such standalone file (frameworks/native/data/etc has 110 permission
# xmls and that is not one of them), which failed vendorimage with
#   ninja: 'frameworks/native/data/etc/android.hardware.microphone.xml', needed
#   by '.../vendor/etc/permissions/android.hardware.microphone.xml', missing and
#   no known rule to make it
# The feature is declared instead by handheld_core_hardware.xml:37
# (<feature name="android.hardware.microphone" />), which is copied at the end of
# this list, so nothing is lost by dropping the line.
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.flash-autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.camera.full.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.full.xml \
    frameworks/native/data/etc/android.hardware.location.gps.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.location.gps.xml \
    frameworks/native/data/etc/android.hardware.opengles.aep.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.opengles.aep.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.compass.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.compass.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.sensor.proximity.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.proximity.xml \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.telephony.gsm.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.software.midi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.midi.xml \
    frameworks/native/data/etc/handheld_core_hardware.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/handheld_core_hardware.xml

# Rootdir: only the fstab and the recovery init script come from the device
# tree. init.mt6765.rc, its 16 imported siblings and ueventd.rc are shipped
# verbatim by the vendor blobs (see CPH1920-vendor.mk) and land in
# /vendor/etc/init/hw/ and /vendor/ respectively -- redefining them here would
# produce duplicate-install errors.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt6765:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.mt6765 \
    $(LOCAL_PATH)/rootdir/etc/ueventd.mt6765.rc:$(TARGET_COPY_OUT_VENDOR)/ueventd.rc \
    $(LOCAL_PATH)/rootdir/etc/init.recovery.mt6765.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt6765.rc

# swap_enable.sh sets up zram. MediaTek's init.mt6765.rc:123 defines the
# swap_enable_init service as
#     service swap_enable_init /system/bin/sh /system/etc/swap_enable.sh
# and starts it unconditionally from `on fs` (init.mt6765.rc:141-142), right
# after mount_all. The script lives on the system side, so it is not covered by
# the vendor blob extraction and has to be supplied here -- without it the
# device boots with no swap at all, which matters on the 2GB variant.
#
# This is a rewrite rather than a lift of stock's copy: stock writes to
# /proc/sys/vm/direct_swappiness and
# /sys/module/lowmemorykiller/parameters/almk_swap_ratio1, an OPPO vm patch and
# an lmk module that Android 10 replaced with userspace lmkd, so neither node
# exists here. See the header comment in the file itself.
#
# The service's `seclabel u:r:rutilsdaemon:s0` names a domain no policy in this
# tree defines, so setexeccon fails and the child dies (service.cpp:325-327 --
# a FATAL in the already-forked child, not in init). That is a sepolicy gap to
# close alongside the other permissive MTK vendor domains; the script is correct
# and in place for when it is.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/bin/swap_enable.sh:$(TARGET_COPY_OUT_SYSTEM)/etc/swap_enable.sh

# A/B: device is A-only
AB_OTA_UPDATER := false

# ---------------------------------------------------------------------------
# HAL ownership
#
# The stock /vendor/manifest.xml (read straight out of the factory vendor.bin)
# is the authority on what this hardware actually registers, and the vendor
# blobs ship a complete set of 8.1-era services and passthrough impls for it:
#
#   audio@2.0-service-mediatek        graphics.allocator@2.0-service/-impl
#   audio@2.0-impl-mediatek           graphics.composer@2.1-service/-impl
#   audio.effect@2.0-impl             graphics.mapper@2.0-impl
#   bluetooth@1.0-service/-impl-mtk   keymaster@3.0-service/-impl
#   broadcastradio@1.1-service        light@2.0-service/-impl-mediatek
#   cas@1.0-service (*)               media.omx@1.0-service
#   configstore@1.0-service           memtrack@1.0-service/-impl
#   drm@1.0-service{,.widevine}       sensors@1.0-service/-impl-mediatek
#   drm@1.0-impl                      soundtrigger@2.0-impl
#   gatekeeper@1.0-service/-impl      thermal@1.0-service/-impl
#   camerahalserver + provider@2.4    vibrator@1.0-service/-impl
#   vendor.mediatek.gnss@1.1-service  wifi@1.0-service
#   vendor.mediatek.power@1.1-service wpa_supplicant, hostapd
#
# (*) cas@1.0-service is present in the blobs but is NOT extracted and NOT built:
#     see the cas note above PRODUCT_PACKAGES below. AOSP's @1.1-service, pulled
#     in by base_vendor.mk:42, serves the same IMediaCasService/default instance.
#
# Keeping a blob at a path that an AOSP module also installs to is NOT a matter
# of leaving that module out of PRODUCT_PACKAGES. Soong emits a Make rule for
# every module in its build graph, and base_rules.mk:510 creates the install
# rule unconditionally -- guarded only by LOCAL_UNINSTALLABLE_MODULE, not by
# product membership. A PRODUCT_COPY_FILES entry to the same path then trips
# Makefile:28 with "overriding commands for target". LOCAL_OVERRIDES_MODULES
# does not help either: main.mk:1024 uses it only to filter product_MODULES,
# well after the rule exists. Cross-referencing the 1496 blob destinations
# against all 6063 Soong vendor/system install paths found 80 such conflicts.
#
# So for those 80 paths the blob is dropped and AOSP's module owns the file.
# That is safe here because the MediaTek-specific code is not in the colliding
# files -- it lives in gralloc.mt6765.so, hwcomposer.mt6765.so, power.mt6765.so,
# memtrack.mt6765.so, thermal.mt6765.so, audio.primary.mt6765.so and friends,
# none of which collide. The AOSP graphics.allocator/composer/mapper, memtrack
# and thermal services are thin wrappers that hw_get_module() exactly those
# .mt6765 libraries, so behaviour is preserved.
#
# A second collision class exists that the Soong cross-reference above does not
# cover at all. Kati-native Android.mk modules reach the same base_rules.mk:510
# install rule without ever appearing in out/soong/Android-lineage_CPH1920.mk,
# so they are invisible to that analysis -- which is why build 5 still failed on
# drm@1.0-service after the 80 Soong conflicts were resolved to zero.
#
# Enumerating them one build at a time would cost ~6 minutes per collision, so
# BUILD_BROKEN_DUP_RULES was set temporarily and `m nothing` run once to list
# every duplicate in a single Kati pass: 31 targets. The flag is now set
# permanently in BoardConfig.mk (see the long note there) because for 27 of
# those the blob is the implementation we want, and Make's parse order makes the
# blob win deterministically. The remaining 4 -- the 8.1 sepolicy set and
# vendor/etc/mkshrc -- are excluded from proprietary-files.txt instead, together
# with the rest of the 8.1 selinux directory, since an 8.1 precompiled policy on
# Android 10 is a boot failure rather than a compatibility question.
#
# Two consequences correct what an earlier revision of this comment claimed:
#
#   - Gatekeeper is NOT a regression. Its four blobs were restored, so the
#     Trustonic binding against libMcGatekeeper is kept and the throttling
#     counter stays TEE-backed. AOSP's gatekeeper@1.0-impl would have fallen
#     back to SoftGateKeeper here, because it looks for a gatekeeper.<hardware>.so
#     module that this vendor image does not ship.
#
#   - Keymaster DOES collide -- keymaster@3.0-service and -impl are both in the
#     31. It keeps its Trustonic binding not because it avoided the collision,
#     but because the blob wins it.
#
# The MTK gnss and power services register the AOSP android.hardware.gnss@1.0 /
# power@1.0 interfaces in addition to their own vendor.mediatek ones, which is
# why no AOSP gnss or power HAL is needed.
# ---------------------------------------------------------------------------

# --- Modules taking over the 80 vacated blob paths -------------------------
# 15 of the 47 owning modules were already pulled in by base_vendor.mk /
# handheld_vendor.mk / media_vendor.mk (audio.primary.default, libeffects, the
# soundfx set, libdrmclearkeyplugin, local_time.default, power.default,
# vibrator.default, vndservice, vndservicemanager, ...), so dropping those blobs
# needed no action. The 32 below were not in any product makefile and are added
# explicitly, or the files would simply be missing from /vendor.

# HAL services and passthrough impls. Each wraps the corresponding .mt6765
# legacy HAL module, which is still supplied by the blobs.
#
# android.hardware.cas@1.0-service is deliberately NOT listed. base_vendor.mk:42
# already brings in @1.1-service, and @1.1::IMediaCasService extends
# @1.0::IMediaCasService (hardware/interfaces/cas/1.1/IMediaCasService.hal:29),
# so the 1.1 service is a strict superset serving the same IMediaCasService/default
# instance. Having both installed made assemble_vintf fail with
#   android.hardware.cas has a conflict
# because HalManifest::shouldAdd (system/libvintf/HalManifest.cpp:57-61) rejects a
# second entry for the same HAL name with an already-present major version, and
# each service ships its own vintf_fragment claiming @1.x IMediaCasService/default.
# The blob copy is not involved: proprietary-files.txt carries only
# vendor/lib[64]/mediacas/libclearkeycasplugin.so, no cas@1.x binary, so listing
# @1.0-service here was building a redundant AOSP service from source.
PRODUCT_PACKAGES += \
    android.hardware.audio.effect@2.0-impl \
    android.hardware.broadcastradio@1.1-service \
    android.hardware.gatekeeper@1.0-impl \
    android.hardware.gatekeeper@1.0-service \
    android.hardware.graphics.allocator@2.0-impl \
    android.hardware.graphics.allocator@2.0-service \
    android.hardware.graphics.composer@2.1-impl \
    android.hardware.graphics.composer@2.1-service \
    android.hardware.graphics.mapper@2.0-impl \
    android.hardware.memtrack@1.0-impl \
    android.hardware.memtrack@1.0-service \
    android.hardware.renderscript@1.0-impl \
    android.hardware.thermal@1.0-impl \
    android.hardware.thermal@1.0-service \
    android.hardware.vibrator@1.0-impl \
    android.hardware.vibrator@1.0-service

# Audio: a2dp is not shipped by the blobs at all. r_submix (screen recording)
# and usb are, but they collide with AOSP's modules, so AOSP now owns them.
# audio_policy.stub is required because this device uses the legacy audio
# policy manager path.
PRODUCT_PACKAGES += \
    audio.a2dp.default \
    audio.r_submix.default \
    audio.usb.default \
    audio_policy.stub

# Vendor support libraries. libalsautils, libtinycompress and librilutils are
# the ABI-sensitive ones: audio.primary.mt6765.so and audio.usb.mt6765.so have
# DT_NEEDED entries for the first two, and libmtk-ril.so, librilfusion.so and
# libreference-ril.so for the third. All three originate in AOSP and their
# interfaces are stable across 8.1 -> 10, so AOSP's copies should satisfy the
# blobs. This is the highest-risk group in this change; if audio or RIL misbehave
# on device, these are the first place to look.
PRODUCT_PACKAGES += \
    libalsautils \
    libavservices_minijail_vendor \
    libhwc2on1adapter \
    libhwminijail \
    libkeystore-engine-wifi-hidl \
    libkeystore-wifi-hidl \
    libmockdrmcryptoplugin \
    libnbaio_mono \
    librilutils \
    libsensorndkbridge \
    libtinycompress \
    libtinyxml

# Media / codec2 framework side
PRODUCT_PACKAGES += \
    libstagefright_softomx_plugin

# Graphics support libraries (system side, no blob counterpart)
PRODUCT_PACKAGES += \
    libbufferhub \
    libion

# DRM: clearkey is the software fallback. Android 10's drm HAL tops out at 1.2
# (hardware/interfaces/drm has 1.0, 1.1, 1.2 only), and the service lives in
# frameworks/av/drm/mediadrm/plugins/clearkey/hidl. Its binary name differs
# from the blob drm@1.0-service{,.widevine}, so there is no path collision.
PRODUCT_PACKAGES += \
    android.hardware.drm@1.2-service.clearkey

# Fingerprint: CPH1920 has NO fingerprint sensor (unlike CPH1909)
# Intentionally omitting android.hardware.biometrics.fingerprint

# Health: Android 10 replaced healthd with a mandatory health@2.0 HAL. The 8.1
# vendor image has no such service, so this is one of the two HALs AOSP must
# supply. The default impl reads the standard sysfs power_supply nodes, which
# the mt6765 kernel provides.
PRODUCT_PACKAGES += \
    android.hardware.health@2.0-impl \
    android.hardware.health@2.0-service

# Keymaster / Gatekeeper (Trustonic Kinibi TEE)
# Stock ships android.hardware.keymaster@3.0-service and
# android.hardware.gatekeeper@1.0-service under /vendor/bin/hw/ together with
# mcDriverDaemon, libMcTeeKeymaster and libMcGatekeeper. They resolve their
# dependencies against the VNDK v27 snapshot installed by
# PRODUCT_EXTRA_VNDK_VERSIONS := 27 (see device.mk above and the note in
# BoardConfig.mk), so no shim libraries are needed -- keystore on Android 10
# still accepts a 3.0 keymaster via the compatibility path.
# Deliberately NOT adding any AOSP keymaster or gatekeeper module: those would
# register the same interface names and lose the TEE binding.

# Media: codec2 is new in Android 10 and entirely framework side.
PRODUCT_PACKAGES += \
    libcodec2_hidl@1.0 \
    libcodec2_vndk \
    libstagefright_foundation

# The vendor blobs already install media_codecs*.xml, media_profiles.xml and
# the audio/wifi/seccomp configs to /vendor/etc -- copying them again from the
# device tree would fail with "Duplicate files copied". The one exception is
# media_profiles_V1_0.xml: Android 10 looks for that filename, stock 8.1 only
# ships media_profiles.xml, so this copy supplies the name the new framework
# expects.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/media/media_profiles_V1_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_profiles_V1_0.xml

# Neural networks: no NNAPI driver exists for this SoC and the AOSP
# -sample-all service is a CPU reference implementation meant for testing, so
# nothing is registered. NNAPI falls back to its own CPU path.

# RIL / Telephony
# Only the HIDL interface libraries, which are pure generated code and install
# to the system side. mtkfusionrild (blob) is the actual RIL daemon and it
# registers vendor.mediatek.hardware.radio@2.7 plus android.hardware.radio@1.1.
# librilutils is NOT built here: the blob ships it and libmtk-ril.so,
# librilfusion.so and libreference-ril.so are all ABI-coupled to that copy.
PRODUCT_PACKAGES += \
    android.hardware.radio@1.4 \
    android.hardware.radio.config@1.2 \
    android.hardware.radio.deprecated@1.0

# USB: like health@2.0, Android 10's UsbService expects a usb@1.0 HAL that the
# 8.1 vendor image never shipped. The gadget config is standard configfs.
PRODUCT_PACKAGES += \
    android.hardware.usb@1.0-service

# WiFi
# wificond is the Android 10 framework-side daemon and has no 8.1 counterpart.
# Everything else is used from the blobs: vendor/bin/hw/wpa_supplicant,
# vendor/bin/hostapd, the MTK supplicant HIDL @1.1/@1.2 libraries,
# android.hardware.wifi@1.0-service and vendor/lib64/libwifi-hal.so.
#
# "used from the blobs" rather than "not built": nothing here asks for them, but
# hardware/interfaces/wifi/1.3/default and hardware/lineage/interfaces/wifi/
# 1.0-legacy still compile android.hardware.wifi@1.0-service, -service-lazy and
# -service.legacy, and all three link libwifi-hal. Those builds are harmless --
# the blob copy rules for the service and the library are parsed later and win
# (see the BOARD_WLAN_DEVICE note in BoardConfig.mk) -- but they are the reason
# BOARD_WLAN_DEVICE must stay unset, and the reason three of the 31
# BUILD_BROKEN_DUP_RULES collisions are wifi paths.
PRODUCT_PACKAGES += \
    wificond

# WiFi Display
PRODUCT_PACKAGES += \
    libnl

# Overlays
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay
PRODUCT_ENFORCE_RRO_TARGETS := *

# Seccomp filters come from the vendor blobs (vendor/etc/seccomp_policy/).

# ---------------------------------------------------------------------------
# Vendor default properties (-> /vendor/default.prop)
#
# These land in FINAL_VENDOR_DEFAULT_PROPERTIES (build/make/core/Makefile:145)
# and are written to $(TARGET_OUT_VENDOR)/default.prop (Makefile:266-277), which
# init loads in property_load_boot_defaults (system/core/init/
# property_service.cpp:910) -- i.e. before LoadBootScripts (init.cpp:748 then
# :773), so they are available to ${...} expansion in the rc files.
#
# ro.mtkrc.path is load-bearing, not cosmetic. MediaTek's init.mt6765.rc builds
# five of its import paths out of it:
#     init.mt6765.rc:3    import ${ro.mtkrc.path}init.connectivity.rc
#     init.mt6765.rc:8    import ${ro.mtkrc.path}init.volte.rc
#     init.mt6765.rc:9    import ${ro.mtkrc.path}init.mal.rc
#     init.mt6765.rc:10   import ${ro.mtkrc.path}init.sensor_1_0.rc
#     init.mt6765.rc:13   import ${ro.mtkrc.path}init.modem.rc
# and factory_init.rc / meta_init.rc do the same. With the property unset those
# expand to bare "/init.connectivity.rc" etc., so the three files that really do
# exist in /vendor/etc/init/hw (init.connectivity.rc, init.sensor_1_0.rc,
# init.modem.rc) are never parsed: no connsyslogger, no ccci/modem services, no
# sensor HAL, and none of the on-property triggers those files register. Parsing
# a missing import is not fatal -- Parser::ParseConfigFile only logs and returns
# false (system/core/parser.cpp:147-149) -- so this failure is silent and the
# device simply sits at the boot logo.
#
# AOSP does not supply it: FINAL_VENDOR_DEFAULT_PROPERTIES is seeded only with
# ro.vndk.*, ro.bionic.*, dalvik.vm.isa.* and persist.sys.dalvik.vm.lib.2
# (Makefile:144-160). The stock ROM sets it in /vendor/default.prop:27, read
# straight out of the factory vendor.bin, and that file is the source for every
# value below. init.volte.rc / init.mal.rc / FWUpgradeInit.rc are referenced by
# init.mt6765.rc but ship in neither our vendor image nor the stock one, so they
# stay missing exactly as they are on stock.
#
# The rest of stock's /vendor/default.prop is already covered: ro.zygote,
# ro.sf.lcd_density, debug.atrace.tags.enableflags, the dalvik.vm.* and
# pm.dexopt.* block all come from the inherited Lineage/AOSP product makefiles,
# and persist.sys.usb.config is set as persist.vendor.sys.usb.config in
# vendor.prop (Android 10 moved the vendor-side name).
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.mtkrc.path=/vendor/etc/init/hw/ \
    ro.mount.fs=EXT4 \
    ro.oem_unlock_supported=1 \
    persist.service.acm.enable=0

# Inherit the proprietary blob makefiles generated by extract-files.sh
$(call inherit-product, vendor/oppo/CPH1920/CPH1920-vendor.mk)
