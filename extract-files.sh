#!/bin/bash
#
# Copyright (C) 2016 The CyanogenMod Project
# Copyright (C) 2017-2020 The LineageOS Project
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

set -e

DEVICE=CPH1920
VENDOR=oppo

# Load extract_utils and do some sanity checks
MY_DIR="${BASH_SOURCE%/*}"
if [[ ! -d "${MY_DIR}" ]]; then MY_DIR="${PWD}"; fi

ANDROID_ROOT="${MY_DIR}/../../.."

HELPER="${ANDROID_ROOT}/vendor/lineage/build/tools/extract_utils.sh"
if [ ! -f "${HELPER}" ]; then
    echo "Unable to find helper script at ${HELPER}"
    exit 1
fi
source "${HELPER}"

# Default to sanitizing the vendor folder before extraction
CLEAN_VENDOR=true

ONLY_COMMON=
ONLY_TARGET=
KANG=
SECTION=

while [ "${#}" -gt 0 ]; do
    case "${1}" in
        --only-common )
                ONLY_COMMON=true
                ;;
        --only-target )
                ONLY_TARGET=true
                ;;
        -n | --no-cleanup )
                CLEAN_VENDOR=false
                ;;
        -k | --kang )
                KANG="--kang"
                ;;
        -s | --section )
                SECTION="${2}"; shift
                CLEAN_VENDOR=false
                ;;
        * )
                SRC="${1}"
                ;;
    esac
    shift
done

if [ -z "${SRC}" ]; then
    SRC="adb"
fi

function blob_fixup() {
    # NOTE: BOARD_VNDK_VERSION is NOT set on this device -- board_config.mk:499
    # rejects any value but "current". What makes the 8.1 blobs link is
    # PRODUCT_EXTRA_VNDK_VERSIONS := 27 in device.mk, which installs the VNDK v27
    # snapshot (libhidltransport, libgui, libpower, libmedia_helper, ...) to
    # /system/lib[64]/vndk-27 for them to resolve at runtime. So 8.1-vs-10
    # linkage is handled by the build system rather than by patchelf here.
    #
    # Only add ELF entries below once a *specific* runtime failure is observed
    # and traced to a missing/renamed soname. Speculative fixups tend to break
    # more than they fix.
    case "${1}" in
        vendor/etc/init/hw/init.mt6765.rc)
            # host_init_verifier (run by the "Copy init script" ninja rule) rejects
            # this file as shipped, and vendorimage fails with 4 errors:
            #
            #   375, 509, 516: Invalid keyword 'mknod'
            #   1158: Invalid keyword '//Yanchao.Hu@ODM_WT.BSP.Storage.otg,'
            #
            # mknod has never been an AOSP init keyword -- not in 10, not in 8.1
            # either (grep '"mknod"' system/core/init/ finds nothing). MediaTek
            # patched their own init to add it, so on AOSP init these lines would
            # only log an error and be skipped even if the verifier let them past.
            #
            # Deleting them costs nothing because the kernel creates all three
            # nodes itself via class_create + device_create, so devtmpfs provides
            # them before the rc file ever runs:
            #
            #   /dev/Vcodec  drivers/misc/mediatek/videocodec/mt6765/
            #                videocodec_kernel_driver.c:3104,3112
            #   /dev/devmap  drivers/misc/mediatek/devinfo/devinfo.c:267,288
            #   /dev/fm      vendor/lib/modules/fmradio_drv.ko, insmod'ed by
            #                vendor/etc/init/init.fmradio_drv.rc on
            #                service.wcn.driver.ready=yes. No source in the tree
            #                (CONFIG_MTK_FMRADIO=y has no Makefile consumer), but
            #                nm -u on the .ko shows __class_create + device_create,
            #                and its vermagic 4.9.77+ matches our kernel.
            #
            # The chmod/chown lines following each mknod are valid keywords and are
            # deliberately kept -- they set the modes the stock image had. Line
            # 1158 is an ODM authoring mistake: .rc comments are '#', not '//'.
            sed -i \
                -e '/^[[:space:]]*mknod \/dev\/Vcodec /s|mknod .*|# mknod dropped by blob_fixup: node comes from devtmpfs|' \
                -e '/^[[:space:]]*mknod \/dev\/fm /s|mknod .*|# mknod dropped by blob_fixup: node comes from devtmpfs|' \
                -e '/^[[:space:]]*mknod \/dev\/devmap /s|mknod .*|# mknod dropped by blob_fixup: node comes from devtmpfs|' \
                -e 's|^//Yanchao\.Hu@ODM_WT|# Yanchao.Hu@ODM_WT|' \
                "${2}"
            ;;
        *)
            ;;
    esac
}

# Initialize the helper
setup_vendor "${DEVICE}" "${VENDOR}" "${ANDROID_ROOT}" false "${CLEAN_VENDOR}"

extract "${MY_DIR}/proprietary-files.txt" "${SRC}" "${KANG}" --section "${SECTION}"

"${MY_DIR}/setup-makefiles.sh"
