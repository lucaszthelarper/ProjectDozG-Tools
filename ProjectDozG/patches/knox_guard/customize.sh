#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_KNOX_GUARD() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_SERVICES_DIRECTORY>"
        return 1
    fi

    local SERVICES_DIR="$1"
    local METHOD_NAME_1=".method public constructor <init>(Landroid/content/Context;)V"

    local REPLACE_BODY_SE='
    .registers 2

    invoke-direct {p0}, Lcom/samsung/android/knoxguard/IKnoxGuardManager$Stub;-><init>()V

    new-instance p0, Ljava/lang/UnsupportedOperationException;

    const-string p1, "KnoxGuard is unsupported"

    invoke-direct {p0, p1}, Ljava/lang/UnsupportedOperationException;-><init>(Ljava/lang/String;)V

    throw p0
    '

    local REPLACE_BODY_30='
    .locals 17

    invoke-direct/range {p0 .. p0}, Lcom/samsung/android/knoxguard/IKnoxGuardManager$Stub;-><init>()V

    return-void

    sput-object p1, Lcom/samsung/android/knoxguard30/service/KnoxGuard30Service;->mContext:Landroid/content/Context;
    '

    echo -e "Patching knox guard."

    if [ ! -d "$SERVICES_DIR" ]; then
        echo "- Directory not found: $SERVICES_DIR"
        return 1
    fi

    local KG_SE_FILE
    KG_SE_FILE="$(find "$SERVICES_DIR" -type f -name 'KnoxGuardSeService.smali' | sed -n '1p')"
    if [ -n "${KG_SE_FILE:-}" ] && [ -f "$KG_SE_FILE" ]; then
        REPLACE_SMALI_METHOD "$KG_SE_FILE" "$METHOD_NAME_1" "$REPLACE_BODY_SE"
    else
        echo "- Notice: KnoxGuardSeService.smali not found in $SERVICES_DIR"
    fi

    local KG_30_FILE
    KG_30_FILE="$(find "$SERVICES_DIR" -type f -name 'KnoxGuard30Service.smali' | sed -n '1p')"
    if [ -n "${KG_30_FILE:-}" ] && [ -f "$KG_30_FILE" ]; then
        REPLACE_SMALI_METHOD "$KG_30_FILE" "$METHOD_NAME_1" "$REPLACE_BODY_30"
    else
        echo "- Notice: KnoxGuard30Service.smali not found in $SERVICES_DIR"
    fi

    if [ -n "${FIRM_DIR:-}" ] && [ -n "${TARGET_DEVICE:-}" ] && [ -d "$FIRM_DIR/$TARGET_DEVICE/system/system/priv-app/KnoxGuard" ]; then
        rm -rf "$FIRM_DIR/$TARGET_DEVICE/system/system/priv-app/KnoxGuard"
    elif [ -n "${FIRM_DIR:-}" ] && [ -d "${FIRM_DIR}/system/system/priv-app/KnoxGuard" ]; then
        rm -rf "${FIRM_DIR}/system/system/priv-app/KnoxGuard"
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_KNOX_GUARD"
        exit 1
    fi
    "$@"
fi
