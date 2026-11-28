#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

ADD_SAMSUNG_OCR_APP() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

	echo -e "Adding samsung ocr app."

	if [ ! -d "${EXTRACTED_FIRM_DIR}/system" ]; then
        echo "No extracted firmware found."
        return 1
    fi

	local PRODUCT_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.system.brand")
    local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	if [ "$PRODUCT_BRAND" != "samsung" ]; then
        return 0
    fi

	if [[ ! "$ANDROID_VERSION" =~ ^(14|15|16)$ ]]; then
        echo "- Unsupported Android version: $ANDROID_VERSION"
        return 0
    fi

	if [ -f "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
    elif [ -f "${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml"
    else
        echo "- Error: floating_feature.xml not found!"
		return 1
    fi

    if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/app/OCRDataProvider" ] && \
        [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip" ]; then

		if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
            wget -q --no-check-certificate\
                "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip" \
                -O "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip"
        else
            echo "- No internet connection available. Unable to download: Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip"
            return 0
        fi
    fi

    if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/app/OCRDataProvider" ] && \
        [ -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip" ]; then

        if [ -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip" ]; then
            rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}"
            unzip -oq "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}.zip" \
                -d "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}"

            #============= OCR ==========#
            sed -i '/SEC_FLOATING_FEATURE_CAMERA_CONFIG_OCR_ENGINE_UNSUPPORT /d' "$TARGET_ROM_FLOATING_FEATURE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_CAMERA_CONFIG_STRIDE_OCR_VERSION" "V2"
            cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_OCRDataProvider_Android_${ANDROID_VERSION}/." "${EXTRACTED_FIRM_DIR}/"

            if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/app/OCRDataProvider" ]; then
                cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/OCR/." "${EXTRACTED_FIRM_DIR}/"
            fi
		fi
    fi

	chmod -R u+rwX "$EXTRACTED_FIRM_DIR"
}


ADD_SAMSUNG_IMPORTANT_APPS() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

	echo -e "Adding samsung important apps."

	if [ ! -d "${EXTRACTED_FIRM_DIR}/system" ]; then
        echo "No extracted firmware found."
        return 1
    fi

	local PRODUCT_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.system.brand")
    local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	if [ "$PRODUCT_BRAND" != "samsung" ]; then
        return 1
    fi

	if [[ ! "$ANDROID_VERSION" =~ ^(14|15|16)$ ]]; then
        echo "- Unsupported Android version: $ANDROID_VERSION"
        return 0
    fi

	if [ -f "${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/system/system/etc/floating_feature.xml"
    elif [ -f "${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml" ]; then
        local TARGET_ROM_FLOATING_FEATURE="${EXTRACTED_FIRM_DIR}/vendor/etc/floating_feature.xml"
    else
        echo "- Error: floating_feature.xml not found!"
		return 1
    fi

    if [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip" ]; then
        if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
            wget -q --no-check-certificate\
                "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip" \
               -O "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip"
        else
            echo "No internet connection available. Unable to download: Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip"
            return 0
        fi
    fi

    if [ -s "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip" ]; then
        rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}"
        unzip -o "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}.zip" \
            -d "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}" >/dev/null 2>&1

        cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_Important_Apps_Android_${ANDROID_VERSION}/." "${EXTRACTED_FIRM_DIR}/"
    fi

	chmod -R u+rwX "$EXTRACTED_FIRM_DIR"
}


ADD_SAMSUNG_FULL_PHOTOEDITOR_APP() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

	echo -e "Adding samsung full ai photo editor app."

	if [ ! -d "${EXTRACTED_FIRM_DIR}/system" ]; then
        echo "No extracted firmware found."
        return 1
    fi

	local PRODUCT_BRAND=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.product.system.brand")
    local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	if [ "$PRODUCT_BRAND" != "samsung" ]; then
        return 1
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
		return 1
    fi
	
	if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/priv-app/PhotoEditor_AIFull" ] && \
        [ ! -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip" ]; then

        if curl -fsSL --connect-timeout 5 https://www.google.com >/dev/null; then
            wget -q --no-check-certificate\
                "https://github.com/SN-Abdullah-Al-Noman/Samsung_Special/releases/download/Android_${ANDROID_VERSION}/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip" \
                -O "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip"
        else
            echo "- No internet connection available. Unable to download: Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip"
            return 0
        fi
    fi

    if [ ! -d "${EXTRACTED_FIRM_DIR}/system/system/priv-app/PhotoEditor_AIFull" ] && \
        [ -f "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip" ]; then

        rm -rf "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}"

        unzip -o "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}.zip" \
            -d "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}" >/dev/null 2>&1

        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/ailasso"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/ailassomatting"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/inpainting"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/objectremoval"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/reflectionremoval"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/shadowremoval"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/etc/style_transfer"
        rm -rf "${EXTRACTED_FIRM_DIR}/system/system/priv-app"/PhotoEditor_*

	    #========== GENAI ==========#
		if [ -f "$TARGET_ROM_FLOATING_FEATURE" ]; then
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_IMAGE_CLIPPER" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_OBJECT_ERASER" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_REFLECTION_ERASER" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_SHADOW_ERASER" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_SMART_LASSO" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_SPOT_FIXER" "TRUE"
            UPDATE_FLOATING_FEATURE "$TARGET_ROM_FLOATING_FEATURE" "SEC_FLOATING_FEATURE_GENAI_SUPPORT_STYLE_TRANSFER" "TRUE"
		fi

        cp -rfa "${QT_DIR}/ProjectDozG/Mods/Apps/Samsung_PhotoEditor_AIFull_Android_${ANDROID_VERSION}/." "${EXTRACTED_FIRM_DIR}/"
    fi

    # Fix Samsung AI Photo Editor app Crash.
    if [ -f "${EXTRACTED_FIRM_DIR}/system/system/cameradata/portrait_data/single_bokeh_feature.json" ]; then
        sed -i '0,/"ModelType": "MODEL_TYPE_INSTANCE_CAPTURE"/s//"ModelType": "MODEL_TYPE_OBJ_INSTANCE_CAPTURE"/' \
        "${EXTRACTED_FIRM_DIR}/system/system/cameradata/portrait_data/single_bokeh_feature.json"
    fi

    chmod -R u+rwX "$EXTRACTED_FIRM_DIR"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: ADD_SAMSUNG_OCR_APP ADD_SAMSUNG_IMPORTANT_APPS ADD_SAMSUNG_FULL_PHOTOEDITOR_APP"
        exit 1
    fi
    "$@"
fi
