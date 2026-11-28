#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

FIX_VNDK() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIRECTORY>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local TARGET_ROM_SYSTEM_EXT_DIR="$(GET_SYSTEM_EXT_DIR "$EXTRACTED_FIRM_DIR")"

    echo "Checking $STOCK_DEVICE and $TARGET_DEVICE VNDK version."

    local SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk_full")"
    local ANDROID_VERSION="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")"

    if [[ -z "$SDK" ]]; then
        SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk")"
    fi

    echo "- Target rom Android version: $ANDROID_VERSION - SDK version: $SDK"

    if [[ "$STOCK_DUAL_VNDKS" != "30_31" && -f "${TARGET_ROM_SYSTEM_EXT_DIR}/apex/com.android.vndk.v${STOCK_VNDK_VERSION}.apex" ]]; then
        echo "- VNDK matched: ${TARGET_ROM_SYSTEM_EXT_DIR}/apex/com.android.vndk.v${STOCK_VNDK_VERSION}.apex"
        return 0
    fi

    echo "- VNDK mismatch. Adding SDK $SDK com.android.vndk.v${STOCK_VNDK_VERSION}.apex"

    if [[ "$STOCK_DUAL_VNDKS" == "30_31" || ! -f "${TARGET_ROM_SYSTEM_EXT_DIR}/apex/com.android.vndk.v${STOCK_VNDK_VERSION}.apex" ]]; then
        rm -rf "${TARGET_ROM_SYSTEM_EXT_DIR}/apex/"com.android.vndk.v*.apex

        local VNDK_SRC_DIR="${QT_DIR}/prebuilts/pre-apex/vndks/${SDK}"

        if [ ! -d "${VNDK_SRC_DIR}/${STOCK_VNDK_VERSION}" ]; then
            echo "- ERROR: VNDK directory not found: ${VNDK_SRC_DIR}/${STOCK_VNDK_VERSION}"
            return 1
        fi

        echo "- Copying VNDK $STOCK_VNDK_VERSION from ${VNDK_SRC_DIR}/${STOCK_VNDK_VERSION}"
        cp -a "${VNDK_SRC_DIR}/${STOCK_VNDK_VERSION}/." "$TARGET_ROM_SYSTEM_EXT_DIR/"
        echo "- VNDK $STOCK_VNDK_VERSION copied successfully"

        if [[ "$STOCK_DUAL_VNDKS" == "30_31" ]]; then
            cp -a "${VNDK_SRC_DIR}/30/." "$TARGET_ROM_SYSTEM_EXT_DIR/"
            cp -a "${VNDK_SRC_DIR}/31/." "$TARGET_ROM_SYSTEM_EXT_DIR/"
            cp -a "${VNDK_SRC_DIR}/dual_vndks/30_31/." "$TARGET_ROM_SYSTEM_EXT_DIR/etc/vintf/"
            echo "- Dual VNDK 30 and 31 copied successfully"
        fi
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: FIX_VNDK"
        exit 1
    fi
    "$@"
fi
