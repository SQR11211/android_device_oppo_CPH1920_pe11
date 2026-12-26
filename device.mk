LOCAL_PATH := device/oppo/CPH1920

# Screen
PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xhdpi

# Device shipped on Android 8.1 (API 27) Treble vendor (non-enforcing VNDK-lite)
PRODUCT_SHIPPING_API_LEVEL := 27
PRODUCT_FULL_TREBLE_OVERRIDE := true
PRODUCT_COMPATIBLE_PROPERTY_OVERRIDE := false
PRODUCT_EXTRA_VNDK_VERSIONS += 27

# Support VNDK 27 / VNDK-lite Oreo 8.1 Treble vendor
PRODUCT_PACKAGES += \
    ld.config.vndk_lite.txt

PRODUCT_COPY_FILES += \
    build/make/target/product/gsi/init.legacy-gsi.rc:system/etc/init/init.legacy-gsi.rc \
    build/make/target/product/gsi/init.vndk-27.rc:system/etc/init/gsi/init.vndk-27.rc \
    $(LOCAL_PATH)/rootdir/etc/init.cph1920.rc:system/etc/init/init.cph1920.rc

# Overlays
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Default properties needed early during boot
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.mtkrc.path=/vendor/etc/init/hw/ \
    ro.vndk.version=27 \
    ro.vndk.lite=false \
    ro.mount.fs=EXT4 \
    ro.oem_unlock_supported=1 \
    persist.service.acm.enable=0

# Dalvik heap for 3GB/4GB RAM
$(call inherit-product, frameworks/native/build/phone-xhdpi-4096-dalvik-heap.mk)

PRODUCT_PACKAGES += \
    vndk_apex_snapshot_package \
    com.android.vndk.v27

# Backup IHealth@2.0 service for Android 8.1 Oreo vendor
PRODUCT_PACKAGES += healthd

# Android 11 Secure Lock Screen feature (missing in Oreo 8.1 vendor handheld_core_hardware.xml)
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.software.secure_lock_screen.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.software.secure_lock_screen.xml

# MediaTek Oreo radio@2.0 bridged VoLTE IMS
PRODUCT_PACKAGES += \
    MtkImsService

PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.ims.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.telephony.ims.xml \
    $(LOCAL_PATH)/permissions/privapp-permissions-mediatek-ims.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-mediatek-ims.xml

PRODUCT_SYSTEM_PROPERTIES += \
    persist.vendor.ims_support=1 \
    persist.vendor.volte_support=1 \
    persist.vendor.vilte_support=0 \
    persist.vendor.mtk_wfc_support=0 \
    persist.vendor.mims_support=2 \
    persist.vendor.mtk.volte.enable=1 \
    persist.vendor.mtk_ct_volte_support=1 \
    persist.vendor.mtk_dynamic_ims_switch=0 \
    persist.vendor.radio.simswitch=1 \
    persist.dbg.ims_volte_enable=1 \
    persist.dbg.volte_avail_ovr=1 \
    persist.dbg.vt_avail_ovr=0 \
    persist.dbg.wfc_avail_ovr=0 \
    persist.dbg.allow_ims_off=1

# Stock CPH1920 GSM modem, ten-slot touch panel and MediaTek USB OTG.
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.telephony.gsm.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/android.hardware.usb.host.xml

# MT6631 FM receiver. JNI dynamically loads the matching OEM configuration.
PRODUCT_PACKAGES += FMRadio libfmcust
