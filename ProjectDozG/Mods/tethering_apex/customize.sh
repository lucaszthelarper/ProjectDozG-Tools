#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

APPLY_TETHERING_APEX() {
    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

    echo "- Replacing tethering apex with the OneUI 8 build."
    rm -rf "${EXTRACTED_FIRM_DIR}"/system/system/apex/com.google.android.tethering*.apex
    cp -rfa "${QT_DIR}/ProjectDozG/Mods/tethering_apex/OneUI-8/." "${EXTRACTED_FIRM_DIR}/"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: APPLY_TETHERING_APEX"
        exit 1
    fi
    "$@"
fi
