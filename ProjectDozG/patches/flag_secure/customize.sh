#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_FLAG_SECURE() {
	echo " "

	if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRMWARE_DIRECTORY> <EXTRACTED_SERVICES_DIRECTORY>"
        return 1
    fi

	# https://github.com/ShaDisNX255/NcX_Stock/commit/c2cc85818df4fe040b4f89ca8f9b78e939b211b4
    # https://forum.xda-developers.com/t/mods-samsung-not-android-mods-collection-exynos.3772017/post-86811691
	# https://xdaforums.com/t/module-smalipatcherex-1-2-2.4627905/

    local FILE_1 FILE_2 FILE_3 FILE_4
    local METHOD_NAME_1 METHOD_NAME_2 METHOD_NAME_3 METHOD_NAME_4
    unset FILE_1 FILE_2 FILE_3 FILE_4

    local REPLACE_BODY_1='
    .locals 1

    const/4 v0, 0x0

    return v0
    '

    local REPLACE_BODY_2='
    .locals 1

    invoke-static {}, Ljava/util/Collections;->emptyList()Ljava/util/List;
    move-result-object v0
    return-object v0
    '

	local REPLACE_BODY_3='
    .locals 4

    const/4 p2, 0x0

    invoke-virtual {p1}, Landroid/util/ArraySet;->clear()V

    iget-object v0, p0, Lcom/android/server/wm/ScreenRecordingCallbackController;->mLastInvokedStateByUid:Landroid/util/ArrayMap;

    invoke-virtual {v0}, Landroid/util/ArrayMap;->clear()V

    return-void
    '

	echo -e "Patching flag secure."

    local EXTRACTED_FIRM_DIR="$1"
	local WORK_DIR="$2"

	if [ ! -d "$WORK_DIR" ]; then
        echo "- Directory not found: $WORK_DIR"
        return 1
    fi

	local ANDROID_VERSION=$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")

	echo "Android version: $ANDROID_VERSION"

	case "$ANDROID_VERSION" in
	    10)
            FILE_3="${WORK_DIR}/smali/com/android/server/devicepolicy/DevicePolicyManagerService.smali"
	        METHOD_NAME_3=".method public getScreenCaptureDisabled(Landroid/content/ComponentName;I)Z"
            ;;
        11)
            FILE_1="${WORK_DIR}/smali_classes2/com/android/server/wm/WindowState.smali"
            METHOD_NAME_1=".method isSecureLocked()Z"
            ;;
        12)
            FILE_1="${WORK_DIR}/smali_classes3/com/android/server/wm/WindowState.smali"
            METHOD_NAME_1=".method isSecureLocked()Z"
            ;;
        13)
            FILE_1="${WORK_DIR}/smali_classes3/com/android/server/wm/WindowState.smali"
            METHOD_NAME_1=".method public isSecureLocked()Z"
            ;;
        14)
            FILE_1="${WORK_DIR}/smali_classes3/com/android/server/wm/WindowState.smali"
            METHOD_NAME_1=".method public isSecureLocked()Z"

			FILE_2="${WORK_DIR}/smali_classes3/com/android/server/wm/WindowManagerService.smali"
            METHOD_NAME_2=".method public notifyScreenshotListeners(I)Ljava/util/List;"
            ;;
        15|16|17)
            FILE_1="${WORK_DIR}/smali_classes2/com/android/server/wm/WindowState.smali"
            METHOD_NAME_1=".method public final isSecureLocked()Z"

			FILE_2="${WORK_DIR}/smali_classes2/com/android/server/wm/WindowManagerService.smali"
            METHOD_NAME_2=".method public final notifyScreenshotListeners(I)Ljava/util/List;"

			FILE_3="${WORK_DIR}/smali/com/android/server/devicepolicy/DevicePolicyManagerService.smali"
			METHOD_NAME_3=".method public final getScreenCaptureDisabled(Landroid/content/ComponentName;IZ)Z"

			FILE_4="${WORK_DIR}/smali_classes2/com/android/server/wm/ScreenRecordingCallbackController.smali"
			METHOD_NAME_4=".method public final dispatchCallbacks(Landroid/util/ArraySet;Z)V"
            ;;
        *)
            echo "- Unsupported Android version: $ANDROID_VERSION"
            return 1
            ;;
    esac

    if [[ -v FILE_1 ]]; then
        REPLACE_SMALI_METHOD "$FILE_1" "$METHOD_NAME_1" "$REPLACE_BODY_1"
    fi

    if [[ -v FILE_2 ]]; then
        REPLACE_SMALI_METHOD "$FILE_2" "$METHOD_NAME_2" "$REPLACE_BODY_2"
    fi

	if [[ -v FILE_3 ]]; then
        REPLACE_SMALI_METHOD "$FILE_3" "$METHOD_NAME_3" "$REPLACE_BODY_1"
    fi

	if [[ -v FILE_4 ]]; then
        REPLACE_SMALI_METHOD "$FILE_4" "$METHOD_NAME_4" "$REPLACE_BODY_3"
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_FLAG_SECURE"
        exit 1
    fi
    "$@"
fi
