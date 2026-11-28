#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_SSRM() {
    echo " "

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_SSRM_DIRECTORY>"
        return 1
    fi

    local SSRM_DIR="$1"
    local FILE="$SSRM_DIR/smali/com/android/server/ssrm/Feature.smali"
    local FOUND

    echo -e "Patching SSRM."
    echo -e "- Patching: $FILE"

    if [ ! -f "$FILE" ]; then
        echo "- File name not found: $FILE"
        return 1
    fi

    if [ -n "$STOCK_DVFS_FILENAME" ]; then
        if FOUND=$(grep -E 'const-string [vp][0-9]+, "dvfs_policy_[^"]*"' "$FILE" | sed -n '2p'); then
            if [ -n "$FOUND" ]; then
                echo "- Found DVFS policy: $FOUND"

                sed -i -E \
                    '0,/dvfs_policy_[^"]*/!{
                        s|(const-string [vp][0-9]+, ")dvfs_policy_[^"]*(")|\1'"$STOCK_DVFS_FILENAME"'\2|
                    }' \
                    "$FILE"

                echo "- DVFS policy file name replaced to: ${STOCK_DVFS_FILENAME}"
            else
                echo "- DVFS policy file name not found."
            fi
        fi
    else
        echo "- Stock DVFS policy file name not found."
    fi

    if [ -n "$STOCK_SIOP_POLICY_FILENAME" ]; then
        local SIOP_FULL='siop_[^"_]+_[^"]+'
        local SSRM_DEF='ssrm_default'
        local SIOP_DEF='siop_default'

        if FOUND=$(grep -E "const-string [vp][0-9]+, \"${SIOP_FULL}\"" "$FILE"); then
            echo "- Found SIOP policy: $FOUND"

            sed -i -E \
                "s#(const-string [vp][0-9]+, \")${SIOP_FULL}(\")#\1${STOCK_SIOP_POLICY_FILENAME}\2#" \
                "$FILE"

            echo "- SIOP policy file name replaced to: ${STOCK_SIOP_POLICY_FILENAME}"

        elif FOUND=$(grep -E "const-string [vp][0-9]+, \"${SSRM_DEF}\"" "$FILE"); then
            echo "- Found SSRM default policy: $FOUND"

            sed -i -E \
                "s#(const-string [vp][0-9]+, \")${SSRM_DEF}(\")#\1${STOCK_SIOP_POLICY_FILENAME}\2#" \
                "$FILE"

            echo "- SSRM default policy file name replaced to: ${STOCK_SIOP_POLICY_FILENAME}"

        elif FOUND=$(grep -E "const-string [vp][0-9]+, \"${SIOP_DEF}\"" "$FILE"); then
            echo "- Found SIOP default policy: $FOUND"

            sed -i -E \
                "s#(const-string [vp][0-9]+, \")${SIOP_DEF}(\")#\1${STOCK_SIOP_POLICY_FILENAME}\2#" \
                "$FILE"

            echo "- SIOP default policy file name replaced to: ${STOCK_SIOP_POLICY_FILENAME}"

        else
            echo "- SIOP policy file name not found."
        fi
    else
        echo "- Stock SIOP policy file name not found."
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_SSRM"
        exit 1
    fi
    "$@"
fi
