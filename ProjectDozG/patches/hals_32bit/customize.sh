#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_32BIT_HALS() {
    echo " "
    echo -e "Patch 32-Bit HALs"
    echo -e "Authors: Dai-doz"
    echo -e "Processing..."

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local SYS_PROP_FILE=""

    # Support both system-as-root (system/system/build.prop) and system/build.prop layouts
    if [ -f "${EXTRACTED_FIRM_DIR}/system/system/build.prop" ]; then
        SYS_PROP_FILE="${EXTRACTED_FIRM_DIR}/system/system/build.prop"
    elif [ -f "${EXTRACTED_FIRM_DIR}/system/build.prop" ]; then
        SYS_PROP_FILE="${EXTRACTED_FIRM_DIR}/system/build.prop"
    else
        echo -e "! Error: Could not find system build.prop in ${EXTRACTED_FIRM_DIR}/system"
        return 1
    fi

    local SDK_FULL
    SDK_FULL="$(grep -E '^ro\.build\.version\.sdk_full=' "$SYS_PROP_FILE" | head -n 1 | cut -d'=' -f2- | tr -d '[:space:]')"

    local PREBUILT_DEVICE=""
    local DEVICE_LABEL=""

    case "$SDK_FULL" in
        "37.0")
            PREBUILT_DEVICE="a57xnsxx"
            DEVICE_LABEL="A57x (a57xnsxx)"
            ;;
        "36.1")
            PREBUILT_DEVICE="r11sxxx"
            DEVICE_LABEL="S23 FE (r11sxxx)"
            ;;
        *)
            echo -e "- Unsupported or missing ro.build.version.sdk_full ('${SDK_FULL:-unset}'), skipping 32-bit HALs patch."
            return 0
            ;;
    esac

    local PREBUILT_DIR="${QT_DIR}/prebuilts/samsung/${PREBUILT_DEVICE}"
    if [ ! -d "$PREBUILT_DIR" ]; then
        echo -e "! Error: Prebuilts directory not found: ${PREBUILT_DIR}"
        return 1
    fi

    echo -e "- Detected ro.build.version.sdk_full=${SDK_FULL} -> using ${DEVICE_LABEL} prebuilts"

    echo -e "- Adding ${DEVICE_LABEL} lib/ blobs"
    if [ -d "${PREBUILT_DIR}/system/lib" ]; then
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/lib"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/lib"
        cp -rfa "${PREBUILT_DIR}/system/lib/." "${EXTRACTED_FIRM_DIR}/system/system/lib/"
    fi

    local BLOBS_LIST="
    system/apex/com.android.i18n.apex
    system/apex/com.android.runtime.apex
    system/apex/com.google.android.tzdata6.apex
    system/bin/bootstrap/linker
    system/bin/bootstrap/linker_asan
    "

    for blob in $BLOBS_LIST; do
        if [ -f "${PREBUILT_DIR}/$blob" ]; then
            mkdir -p "$(dirname "${EXTRACTED_FIRM_DIR}/system/$blob")"
            cp -fa "${PREBUILT_DIR}/$blob" "${EXTRACTED_FIRM_DIR}/system/$blob"
        fi
    done

    echo -e "- Creating symlinks"
    ln -sf "/apex/com.android.runtime/bin/linker" "${EXTRACTED_FIRM_DIR}/system/system/bin/linker"
    ln -sf "/apex/com.android.runtime/bin/linker" "${EXTRACTED_FIRM_DIR}/system/system/bin/linker_asan"

    ln -sf "/apex/com.android.runtime/lib/bionic/libc.so" "${EXTRACTED_FIRM_DIR}/system/system/lib/libc.so"
    ln -sf "/apex/com.android.runtime/lib/bionic/libdl.so" "${EXTRACTED_FIRM_DIR}/system/system/lib/libdl.so"
    ln -sf "/apex/com.android.runtime/lib/bionic/libdl_android.so" "${EXTRACTED_FIRM_DIR}/system/system/lib/libdl_android.so"
    ln -sf "/apex/com.android.runtime/lib/bionic/libm.so" "${EXTRACTED_FIRM_DIR}/system/system/lib/libm.so"

    echo -e "- Setting props"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "vendor" "ro.vendor.product.cpu.abilist" "arm64-v8a"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "vendor" "ro.vendor.product.cpu.abilist32" ""
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "vendor" "ro.vendor.product.cpu.abilist64" "arm64-v8a"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "vendor" "ro.zygote" "zygote64"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "vendor" "dalvik.vm.dex2oat64.enabled" "true"

    echo -e "Patch done"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_32BIT_HALS"
        exit 1
    fi
    "$@"
fi
