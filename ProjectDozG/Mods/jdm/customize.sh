#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

APPLY_JDM_SPECIAL() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

	echo -e "Applying JDM device feature."

	local EXTRACTED_FIRM_DIR="$1"
	local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SamsungCamera"

	if [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}.zip" ]; then
		if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
            wget -q --no-check-certificate\
                "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/JDM_Camera_Files_Android_${ANDROID_VERSION}.zip" \
                -O "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}.zip"
        else
            echo "- No internet connection available. Unable to download: Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip"
            return 0
        fi
    fi

    if [ -f "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}.zip" ]; then
        rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}"
        unzip -o "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}.zip" \
            -d "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}" >/dev/null 2>&1

        cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/JDM_Camera_Files_Android_${ANDROID_VERSION}/." "${EXTRACTED_FIRM_DIR}/"
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: APPLY_JDM_SPECIAL"
        exit 1
    fi
    "$@"
fi
