#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

REMOVE_CAMERA_FILES() {
    if [ "$#" -ne 1 ]; then
        echo "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local LIB_DIRS=(
        "${EXTRACTED_FIRM_DIR}/system/system/lib"
        "${EXTRACTED_FIRM_DIR}/system/system/lib64"
    )

    local ARCSOFT_LIBS_LIST="${EXTRACTED_FIRM_DIR}/system/system/etc/public.libraries-arcsoft.txt"
    local CAMERA_LIBS_LIST="${EXTRACTED_FIRM_DIR}/system/system/etc/public.libraries-camera.samsung.txt"

    echo "- Removing camera files."

    local arcsoft_files=()
    local camera_files=()

    [ -f "$ARCSOFT_LIBS_LIST" ] && mapfile -t arcsoft_files < "$ARCSOFT_LIBS_LIST"
    [ -f "$CAMERA_LIBS_LIST" ] && mapfile -t camera_files < "$CAMERA_LIBS_LIST"

    local LIB_FILES=("${arcsoft_files[@]}" "${camera_files[@]}")

    for folder in "${LIB_DIRS[@]}"; do
        for file_name in "${LIB_FILES[@]}"; do
            local target="$folder/$file_name"

            if [ -f "$target" ]; then
			     #echo "Deleting: $target"
                rm -f "$target"
            fi
        done
    done

    rm -f "$ARCSOFT_LIBS_LIST"
    rm -f "$CAMERA_LIBS_LIST"

    rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SamsungCamera"
    rm -rf "${EXTRACTED_FIRM_DIR}/system/system/cameradata"
}


FIX_CAMERA() {
    if [ "$#" -ne 1 ]; then
        echo "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local BUILD_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "Build.BRAND")
    local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

    if [ "$STOCK_DEVICE_CHIPSET" = "mssi" ] && [ "$BUILD_BRAND" != "MTK" ]; then
        echo "- Adding MediaTek camera related files."

        if [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}.zip" ]; then
            if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
                if ! wget --no-check-certificate \
                    "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/MTK_Camera_Files_Android_${ANDROID_VERSION}.zip" \
                    -O "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}.zip"; then
                    echo "Unable to download MTK_Camera_Files_Android_${ANDROID_VERSION}.zip. Skipping adding camera files."
                    return 0
				fi
            else
                echo "No internet connection available. Unable to download MTK_Camera_Files_Android_${ANDROID_VERSION}.zip."
                return 0
            fi
        fi

        if [ -s "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}.zip" ]; then
            rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}"
			REMOVE_CAMERA_FILES "$EXTRACTED_FIRM_DIR"

            unzip -o \
                "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}.zip" \
                -d "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}" \
                >/dev/null 2>&1

            local FIRST_CAM_LINE="$(grep -n '^    <SEC_FLOATING_FEATURE_CAMERA' "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml" | head -n 1 | cut -d: -f1)"
            sed -i '/^    <SEC_FLOATING_FEATURE_CAMERA/d' "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
            sed -i "$((FIRST_CAM_LINE-1))r ${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}/system/etc/floating_feature.xml" "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
			rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}/system/etc/floating_feature.xml"

            echo "- Copying A34 MediaTek camera related files."
            cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/MTK_Camera_Files_Android_${ANDROID_VERSION}/system/." "${EXTRACTED_FIRM_DIR}/system/system"
        fi
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: REMOVE_CAMERA_FILES FIX_CAMERA"
        exit 1
    fi
    "$@"
fi
