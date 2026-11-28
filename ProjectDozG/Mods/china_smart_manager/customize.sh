#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

ADD_CHINA_SMART_MANAGER() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

	echo "Adding China Smart manager, App lock, Firewall."

	if [ ! -d "${EXTRACTED_FIRM_DIR}/system" ]; then
        echo "No extracted firmware found."
        return 1
    fi

    local PRODUCT_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.system.brand")
    local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")
	
    if [ "$PRODUCT_BRAND" != "samsung" ]; then
	     echo "- Unsupported Android product: $PRODUCT_BRAND"
        return 0
    fi

    if [[ ! "$ANDROID_VERSION" =~ ^(14|15|16|17)$ ]]; then
        echo "- Unsupported Android version: $ANDROID_VERSION"
        return 0
    fi

	if [ -f "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
    elif [ -f "${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml"
    else
        echo "- Error: floating_feature.xml not found!"
        return 0
    fi

    # ================= SMART MANAGER =================
	if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SmartManagerCN" ] && \
        [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip" ]; then

        if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
            wget -q --no-check-certificate\
                "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip" \
                -O "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip"
        else
            echo "- No internet connection available. Unable to download: Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip"
            return 0
        fi
    fi

    if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SmartManagerCN" ] && \
        [ -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip" ]; then

        rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}"
        unzip -o "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}.zip" \
            -d "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}" >/dev/null 2>&1

        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/app/AppLock"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/AppLock"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/Firewall"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SmartManager_v5"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app/SmartManagerCN"

        cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_SmartManagerCN_Android_${ANDROID_VERSION}/." "${EXTRACTED_FIRM_DIR}/"

        UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" \
            "SEC_FLOATING_FEATURE_SMARTMANAGER_CONFIG_PACKAGE_NAME" \
            "com.samsung.android.sm_cn"
    fi

    chmod -R u+rwX "$EXTRACTED_FIRM_DIR"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: ADD_CHINA_SMART_MANAGER"
        exit 1
    fi
    "$@"
fi
