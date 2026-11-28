#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

APPLY_CUSTOM_FEATURES() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

	local EXTRACTED_FIRM_DIR="$1"

	echo -e "Applying useful features."

    if [ -d "${QT_DIR}/ProjectDozG/useful_things" ]; then
        cp -a "${QT_DIR}/ProjectDozG/useful_things/." "${QT_DIR}/OUT"
    fi

	if [ ! -d "${EXTRACTED_FIRM_DIR}/system" ]; then
		echo "- No extracted firmware found."
        return 1
    fi

	echo -e "- Adding build prop tweak."
	BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.locale" "en-US"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "fw.max_users" "5"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "fw.show_multiuserui" "1"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "wifi.interface" "wlan0"
    BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "wlan.wfd.hdcp" "disable"
	BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.telephony.sim_slots.count" "2"
	BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.surface_flinger.protected_contents" "true"
	BUILD_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.product.locale" "en-US"

    if [ -d "${QT_DIR}/OTA/system" ]; then
        echo -e "Patch FOTA update switch to LOS init "
        echo -e "Authors: tui2019 / Dai-doz / LineageOS contributors"
        echo -e "Processing..."
        echo -e "- Integrating LineageOS OTA Updater and Keystore..."
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/priv-app/Updater"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/priv-app/com.wssyncmldm"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/etc/permissions"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/etc/sysconfig"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/etc/security"
        mkdir -p "${EXTRACTED_FIRM_DIR}/system/system/etc/init/hw"
        cp -rfa "${QT_DIR}/OTA/system/." "${EXTRACTED_FIRM_DIR}/system/system/"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "lineage.updater.uri" "https://raw.githubusercontent.com/Dai-doz/Suantum-Qex/UG-Suantum-Qex/platform/${STOCK_DEVICE}/${STOCK_DEVICE}.json"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.lineage.device" "${STOCK_DEVICE}"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.lineage.build.version" "3.5.3"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.lineage.releasetype" "Official"

        echo -e "- Check date and sign into LineageOS OTA Updater..."
        # Synchronize build date and UTC timestamp for OTA updater and system info
        local BUILD_UTC="${BUILD_DATETIME_UTC:-$(date +%s)}"
        local BUILD_DATE="$(date)"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.date.utc" "$BUILD_UTC"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.date" "$BUILD_DATE"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.date.utc" "$BUILD_UTC"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.date" "$BUILD_DATE"
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system_ext" "ro.system_ext.build.date.utc" "$BUILD_UTC" 2>/dev/null || true
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "system_ext" "ro.system_ext.build.date" "$BUILD_DATE" 2>/dev/null || true
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.product.build.date.utc" "$BUILD_UTC" 2>/dev/null || true
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.product.build.date" "$BUILD_DATE" 2>/dev/null || true
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.build.date.utc" "$BUILD_UTC" 2>/dev/null || true
        BUILD_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.build.date" "$BUILD_DATE" 2>/dev/null || true
    fi

    # Apply custom floating feature.
	APPLY_CUSTOM_FLOATING_FEATURE "$EXTRACTED_FIRM_DIR"

    chmod -R u+rwX "$EXTRACTED_FIRM_DIR"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: APPLY_CUSTOM_FEATURES"
        exit 1
    fi
    "$@"
fi
