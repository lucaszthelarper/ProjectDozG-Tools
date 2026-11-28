#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

INSTALL_FRAMEWORK() {
    echo " "

    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <APKTOOL_JAR_DIR> <framework-res.apk>"
        return 1
    fi

	local APKTOOL="$1"
    local framework_apk="$2"

	echo -e "Installing: $framework_apk"

	if [ ! -f "$framework_apk" ]; then
        echo -e "- File not found: $framework_apk"
        return 0
    fi

    java -jar "$APKTOOL" install-framework "$framework_apk"
}

APPLY_STOCK_CONFIG() {
    echo " "
    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <STOCK_DEVICE> <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local STOCK_DEVICE="$1"
    local EXTRACTED_FIRM_DIR="$2"

	echo -e "Applying $STOCK_DEVICE device config."

	local SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk_full")"

	if [[ -z "$SDK" ]]; then
        local SDK="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" ro.build.version.sdk)"
    fi

	if [ -f "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
    elif [ -f "${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml"
    else
        echo "- Error: floating_feature.xml not found!"
        return 1
    fi

    if GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.product.cpu.abilist" >/dev/null 2>&1; then
        local TARGET_ROM_CPU_ABILIST="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.product.cpu.abilist")"
    elif GET_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.product.cpu.abilist" >/dev/null 2>&1; then
        local TARGET_ROM_CPU_ABILIST="$(GET_PROP "$EXTRACTED_FIRM_DIR" "product" "ro.product.cpu.abilist")"
    else
        echo "- CPU abilist property not found!"
        return 1
    fi

	if [ -z "$STOCK_DEVICE" ] || [ "$STOCK_DEVICE" = "None" ]; then
        echo -e "- No target device is set. Just modifying ROM without any device config."
        return 0
    fi

    if [ ! -f "${DEVICES_DIR}/$STOCK_DEVICE/config" ]; then
        echo -e "- Config file for $STOCK_DEVICE not found in $DEVICES_DIR"
        return 1
	fi

    if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system" ]; then
        echo -e "- No usable extracted firmware found"
        return 1
	fi

    if [ -f "${DEVICES_DIR}/$STOCK_DEVICE/config" ]; then
        echo -e "$STOCK_DEVICE config found."
        local STOCK_VNDK_VERSION="$(grep -m1 '^STOCK_VNDK_VERSION=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local STOCK_DUAL_VNDKS="$(grep -m1 '^STOCK_DUAL_VNDKS=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
        local STOCK_HAS_SEPARATE_SYSTEM_EXT="$(grep -m1 '^STOCK_HAS_SEPARATE_SYSTEM_EXT=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local STOCK_DEVICE_CPU_ABILIST="$(grep -m1 '^STOCK_DEVICE_CPU_ABILIST=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local STOCK_DEVICE_CHIPSET="$(grep -m1 '^STOCK_DEVICE_CHIPSET=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local USE_ALT_SDHMS_APP="$(grep -m1 '^USE_ALT_SDHMS_APP=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local STOCK_DEVICE_TYPE="$(grep -m1 '^STOCK_DEVICE_TYPE=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		local STOCK_HAS_ESIM_SUPPORT="$(grep -m1 '^STOCK_HAS_ESIM_SUPPORT=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
	    local SDHMS_MAX_SUPPORTED_OS_SDK="$(grep -m1 '^SDHMS_MAX_SUPPORTED_OS_SDK=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		export STOCK_DVFS_FILENAME="$(grep -m1 '^STOCK_DVFS_FILENAME=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
		export STOCK_SIOP_POLICY_FILENAME="$(grep -m1 '^STOCK_SIOP_POLICY_FILENAME=' "${DEVICES_DIR}/$STOCK_DEVICE/config" | cut -d= -f2 | tr -d '\r')"
    fi

	echo "Stock device VNDK version: $STOCK_VNDK_VERSION"
    export STOCK_ROM_FLOATING_FEATURE="${DEVICES_DIR}/$STOCK_DEVICE/floating_feature.xml"

	if [ ! -f "$STOCK_ROM_FLOATING_FEATURE" ]; then
        echo "- File not found: STOCK_ROM_FLOATING_FEATURE"
        return 1
    fi

	if [ "$STOCK_DEVICE_CPU_ABILIST" != "$TARGET_ROM_CPU_ABILIST" ]; then
        echo "CPU ABI MISMATCH!"
        echo "STOCK DEVICE CPU ABI: $STOCK_DEVICE_CPU_ABILIST"
        echo "TARGET ROM CPU ABI: $TARGET_ROM_CPU_ABILIST"
        # exit 1
    fi

    # Remove ESIM files if stock device does not support.
    if [ "$STOCK_HAS_ESIM_SUPPORT" = "FALSE" ]; then
        if declare -F REMOVE_ESIM_FILES >/dev/null 2>&1; then
            REMOVE_ESIM_FILES "$EXTRACTED_FIRM_DIR"
        else
            echo "- Warning: REMOVE_ESIM_FILES is not defined, skipping eSIM cleanup."
        fi
    fi

	# ADJUST SYSTEM_EXT PARTITION.
    ADJUST_SYSTEM_EXT "$EXTRACTED_FIRM_DIR"

	# FIX VNDK.
	FIX_VNDK "$EXTRACTED_FIRM_DIR"

	# FIX CAMERA IF NEED
	FIX_CAMERA "$EXTRACTED_FIRM_DIR"

	# Fix samsung device health manager service
    if [ "$USE_ALT_SDHMS_APP" = "TRUE" ]; then
        if [ -n "$SDHMS_MAX_SUPPORTED_OS_SDK" ] && [ "$(echo "$SDK > $SDHMS_MAX_SUPPORTED_OS_SDK" | bc -l)" -eq 1 ]; then
            UPDATE_SDHMS "$EXTRACTED_FIRM_DIR"
        fi
    fi

	# Add Mediatek bluetooth apex
	FIX_BLUETOOTH "$EXTRACTED_FIRM_DIR"

    # Apply stock floating feature.
	APPLY_STOCK_ROM_FLOATING_FEATURE "$STOCK_ROM_FLOATING_FEATURE" "$TARGET_ROM_FLOATING_FEATURE"

    # Fix unsupported BPF error for kernels with BPF lower than 5.10.
    if [ "$USE_UI_8_TETHERING_APEX" = "True" ]; then
        APPLY_TETHERING_APEX "$EXTRACTED_FIRM_DIR"
    fi

    if [ "$STOCK_DEVICE_TYPE" = "jdm" ]; then
	    APPLY_JDM_SPECIAL "$EXTRACTED_FIRM_DIR"
    else
	    rm -rf "${EXTRACTED_FIRM_DIR}/system/system/cameradata/portrait_data"
	fi

	rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/init"/rscmgr*.rc
	find "${EXTRACTED_FIRM_DIR}/system/system/media" -maxdepth 1 -type f \( -iname "*.spi" -o -iname "*.qmg" -o -iname "*.txt" \) -delete
	rm -rf "$EXTRACTED_FIRM_DIR"/product/overlay/framework-res*auto_generated_rro_product.apk
	rm -rf ${EXTRACTED_FIRM_DIR}/product/overlay/SystemUI*auto_generated_rro_product.apk
	rm -rf ${EXTRACTED_FIRM_DIR}/product/overlay/TeleService*auto_generated_rro_product.apk

	cp -a "${DEVICES_DIR}/$STOCK_DEVICE/Stock/." "${EXTRACTED_FIRM_DIR}/"

    if [ -d "${DEVICES_DIR}/${STOCK_DEVICE}/extra" ]; then
        cp -af "${DEVICES_DIR}/${STOCK_DEVICE}/extra/." "${QT_DIR}/OUT"
    fi

	BUILD_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.system.model" "$STOCK_DEVICE"
}

DECODE_CSC() {
    echo " "

    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR> <OUT_DIR>"
        return 1
    fi

    echo -e "-Decoding CSC - odm, optics."

    if ! command -v java >/dev/null 2>&1; then
        echo -e "- Java is not installed."
        return 1
    fi

    local FW_DIR="$1"
	local OUT_DIR="$2"

    if [ -d "${FW_DIR}/odm/etc/omc" ]; then
        rm -rf "${OUT_DIR}/odm_decoded"

        echo "- Decoding odm/etc/omc in ${OUT_DIR}"

        java -jar "$omc_decoder" \
            -i "${FW_DIR}/odm/etc/omc" \
            -o "${OUT_DIR}/odm_decoded" \
            >/dev/null 2>&1 || {
                echo -e "- Failed decoding odm/etc/omc."
            }
	else
	     echo "- No odm found."
    fi

    if [ -d "${FW_DIR}/optics" ]; then
        rm -rf "${OUT_DIR}/optics_decoded"

        echo "- Decoding optics in ${OUT_DIR}"

        java -jar "$omc_decoder" \
            -i "${FW_DIR}/optics" \
            -o "${OUT_DIR}/optics_decoded" \
            >/dev/null 2>&1 || {
                echo -e "- Failed decoding optics."
            }
	else
	     echo "- No optics found."
    fi
}

GET_DEVICE_CONFIG() {
    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <STOCK_DEVICE> <KEY>"
        return 1
    fi

    local CONFIG="${DEVICES_DIR}/$1/config"

    [ -f "$CONFIG" ] || return 0
    grep -m1 "^${2}=" "$CONFIG" | cut -d= -f2- | tr -d '\r"'"'"
}

# SM-A127F only: download the prebuilt 5.10 or 4.19 vendor.img and odm.img into OUT_DIR.
FETCH_A127F_VENDOR_ODM() {
    echo " "

    if [ "$#" -ne 3 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <STOCK_DEVICE> <5.10|4.19> <OUT_DIR>"
        return 1
    fi

    local DEVICE="$1"
    local KERNEL="$2"
    local OUT="$3"

    if [ "$DEVICE" != "SM-A127F" ]; then
        echo "- Kernel vendor/odm option is only for SM-A127F (stock device: $DEVICE). Skipping."
        return 0
    fi

    case "$KERNEL" in
        5.10|4.19) ;;
        none|"")
            echo "- No kernel vendor/odm selected. Skipping."
            return 0
            ;;
        *)
            echo "- Unsupported kernel option: $KERNEL"
            return 1
            ;;
    esac

    local BASE="https://github.com/Dai-doz/ProjectDozG-Tools/releases/download/${KERNEL}-vendor"

    echo "Adding SM-A127F $KERNEL vendor and odm."
    mkdir -p "$OUT"

    for part in vendor odm; do
        WGET_DOWNLOAD "${BASE}/${part}.img" "$OUT" || return 1

        if [ ! -s "$OUT/${part}.img" ]; then
            echo "- ${part}.img download is empty"
            return 1
        fi

        # BUILD_SUPER_IMG / lpmake needs raw images
        if [ "$(DETECT_FILESYSTEM "$OUT/${part}.img")" = "sparse" ]; then
            echo "- ${part}.img is sparse, converting to raw"
            simg2img "$OUT/${part}.img" "$OUT/${part}.img.raw" && mv -f "$OUT/${part}.img.raw" "$OUT/${part}.img" || return 1
        fi
    done
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: INSTALL_FRAMEWORK APPLY_STOCK_CONFIG DECODE_CSC GET_DEVICE_CONFIG FETCH_A127F_VENDOR_ODM"
        exit 1
    fi
    "$@"
fi
