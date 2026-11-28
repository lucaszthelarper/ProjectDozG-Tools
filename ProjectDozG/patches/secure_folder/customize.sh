#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_SECURE_FOLDER() {
    echo " "

	if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRMWARE_DIRECTORY> <EXTRACTED_SERVICES_DIRECTORY>"
        return 1
    fi

	# https://forum.xda-developers.com/t/mods-samsung-not-android-mods-collection-exynos.3772017/post-86770885
	local REPLACE_BODY_1='
    .locals 1
 
    const/4 v0, 0x0
 
    return v0
    '

    echo -e "Patching secure folder."

	local EXTRACTED_FIRM_DIR="$1"
	local WORK_DIR="$2"
	local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	echo "Android version: $ANDROID_VERSION"

	case "$ANDROID_VERSION" in
        12|13|14)
            FILE_1="${WORK_DIR}/smali_classes2/com/android/server/knox/dar/DarManagerService.smali"

			METHOD_NAME_1=".method public isDeviceRootKeyInstalled()Z"
	        METHOD_NAME_2=".method public isKnoxKeyInstallable()Z"

			REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_1" "$REPLACE_BODY_1"
            REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_2" "$REPLACE_BODY_1"
            ;;
        15|16|17)
            FILE_1="${WORK_DIR}/smali/com/android/server/knox/dar/DarManagerService.smali"

			METHOD_NAME_1=".method public final isDeviceRootKeyInstalled()Z"
	        METHOD_NAME_2=".method public final isKnoxKeyInstallable()Z"

			REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_1" "$REPLACE_BODY_1"
            REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_2" "$REPLACE_BODY_1"
            ;;
        *)
            echo "- Unsupported Android version: $ANDROID_VERSION"
            return 1
            ;;
    esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_SECURE_FOLDER"
        exit 1
    fi
    "$@"
fi
