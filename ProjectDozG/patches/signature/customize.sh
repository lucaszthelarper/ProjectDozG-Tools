#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_APK_SHARED_USER_ID_VERIFICATION() {
    echo " "

	if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRMWARE_DIRECTORY> <EXTRACTED_SERVICES_DIRECTORY>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
	local services="$2"

    echo -e "Patching apk shared user id verification."

	local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	echo "Android version: $ANDROID_VERSION"

	local REPLACE_BODY_1='
    .locals 1
 
    const/4 v0, 0x1
 
    return v0
	'

	case "$ANDROID_VERSION" in
        15|17)
            FILE_1="${services}/smali_classes2/com/android/server/pm/PackageManagerServiceUtils.smali"
            METHOD_NAME_1=".method public static canJoinSharedUserId(Ljava/lang/String;Landroid/content/pm/SigningDetails;Lcom/android/server/pm/SharedUserSetting;I)Z"

			REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_1" "$REPLACE_BODY_1"
            ;;
        16)
            local SIG_PATCH="${QT_DIR}/ProjectDozG/patches/signature/services.jar/A16.2-Allow-custom-platform-signature.patch"
            echo "- Applying: $(basename "$SIG_PATCH")"
            if APPLY_SMALI_PATCH "$services" "$SIG_PATCH"; then
                echo "- Signature patch applied."
            else
                echo "- Warning: signature patch was NOT applied."
            fi
            ;;
        *)
            echo "- Unsupported Android version: $ANDROID_VERSION"
            return 0
            ;;
    esac
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_APK_SHARED_USER_ID_VERIFICATION"
        exit 1
    fi
    "$@"
fi
