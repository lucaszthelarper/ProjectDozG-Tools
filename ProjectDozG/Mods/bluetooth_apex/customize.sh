#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

FIX_BLUETOOTH() {
    if [ "$#" -ne 1 ]; then
        echo "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local BUILD_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "Build.BRAND")
	local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")
	local SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk_full")"

    if [[ -z "$SDK" ]]; then
        local SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" ro.build.version.sdk)"
    fi

    local CHIPSET="${STOCK_DEVICE_CHIPSET,,}"
    if { [ "$CHIPSET" = "mediatek" ] || [ "$CHIPSET" = "mssi" ]; } && [ "$BUILD_BRAND" != "MTK" ]; then
        echo "- Adding mediatek bluetooth apex."
		if [ -d "${QT_DIR}/ProjectDozG/patches/bluetooth/mssi-blobs/${SDK}/BT_APEX/system/apex" ]; then
            rm -rf "${EXTRACTED_FIRM_DIR}"/system/system/apex/com.android.bt*.apex
            cp -rfa "${QT_DIR}/ProjectDozG/patches/bluetooth/mssi-blobs/${SDK}/BT_APEX/system/." \
                "${EXTRACTED_FIRM_DIR}/system/system"
		else
			echo "- No MTK bluetooth apex for SDK '${SDK:-unset}', skipping."
		fi
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: FIX_BLUETOOTH"
        exit 1
    fi
    "$@"
fi
