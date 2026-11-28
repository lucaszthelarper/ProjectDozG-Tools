#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_BT_LIB() {
    echo " "
    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIRECTORY> <WORK_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local WORK_DIR="$2"
    local BT_LIB_FILE="$WORK_DIR/libbluetooth_jni.so"
    local ANDROID_VERSION="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.system.build.version.release")"
    local hex_dump=""
    local patched=false
    local sig patch sig_regex
    local i
    local -a s_arr p_arr

    echo -e "Patching Bluetooth library."

    if [[ -z "$ANDROID_VERSION" ]]; then
        echo "ERROR: Unable to detect Android version."
        return 0
    fi

    echo "Android Version: $ANDROID_VERSION"

    if ! compgen -G "$EXTRACTED_FIRM_DIR/system/system/apex/com.android.bt*.apex" >/dev/null; then
        echo -e "- No bluetooth apex file found."
        return 0
    fi

    mkdir -p "$WORK_DIR" || return 1

    if ! 7z e "$EXTRACTED_FIRM_DIR"/system/system/apex/com.android.bt*.apex \
        "apex_payload.img" -o"$WORK_DIR" -y >/dev/null; then
        echo "ERROR: Failed to extract Bluetooth APEX."
        return 0
    fi

    if ! debugfs -R "dump /lib64/libbluetooth_jni.so $BT_LIB_FILE" \
        "$WORK_DIR/apex_payload.img" >/dev/null 2>&1; then
        rm -f "$WORK_DIR/apex_payload.img"
        echo "ERROR: Failed to extract libbluetooth_jni.so."
        return 0
    fi

    rm -f "$WORK_DIR/apex_payload.img"

    if [[ ! -s "$BT_LIB_FILE" ]]; then
        echo "ERROR: Bluetooth library not found or empty."
        return 0
    fi

    if ! hex_dump="$(xxd -p "$BT_LIB_FILE" | tr -d '\n')"; then
        echo "ERROR: Could not read Bluetooth library."
        return 0
    fi

    #
	# https://github.com/duhansysl/Bluetooth-Library-Patcher/tree/main
    #

    case "$ANDROID_VERSION" in
        9)
            s_arr=("88000034e8030032")
            p_arr=("1f2003d5e8031f2a")
            ;;
        10)
            s_arr=("....0034f3031f2af4031f2a....0014" "........f4031f2af3031f2ae8030032")
            p_arr=("1f2003d5f3031f2af4031f2a47000014" "1f2003d5f4031f2af3031f2ae8031f2a")
            ;;
        11)
            s_arr=("........f3031f2af4031f2a3e")
            p_arr=("1f2003d5f3031f2af4031f2a3e")
            ;;
        12)
            s_arr=("........f9031f2af3031f2a41")
            p_arr=("1f2003d5f9031f2af3031f2a48")
            ;;
        13)
            s_arr=("6804003528008052")
            p_arr=("2a00001428008052")
            ;;
        14)
            s_arr=("6804003528008052")
            p_arr=("2b00001428008052")
            ;;
        15)
            s_arr=("480500352800805228cb1e39" "4805003528008052284b1e39" "28ab5e394805003528008052" "280b5d394805003528008052")
            p_arr=("2a0000142800805228cb1e39" "2a00001428008052284b1e39" "28ab5e392a00001428008052" "280b5d392a00001428008052")
            ;;
        16)
            s_arr=("97753948050037360080" "97773948050037360080" "3a009048050037330080" "f6713948050037330080" "f6733948050037330080" "76743948050037330080" "d6743948050037330080")
            p_arr=("9775392a000014360080" "9777392a000014360080" "3a00902a000014330080" "f671392a000014330080" "f673392a000014330080" "7674392a000014330080" "d674392a000014330080")
            ;;
        17)
            s_arr=("56523948050037330080" "00122a0140395f01086b00020054")
            p_arr=("5652392a000014330080" "00122a0140395f01086bde030014")
            ;;
        *)
            echo "ERROR: Unsupported Android release: $ANDROID_VERSION"
            return 0
            ;;
    esac

    for i in "${!s_arr[@]}"; do
        sig="${s_arr[$i]}"
        patch="${p_arr[$i]}"

        sig_regex="$(printf '%s' "$sig" | sed -E \
            -e 's/\.\.\.\./[0-9a-f]{4}/g' \
            -e 's/\.\.\./[0-9a-f]{3}/g' \
            -e 's/\.\./[0-9a-f]{2}/g' \
            -e 's/\./[0-9a-f]/g')"

        if [[ "$hex_dump" =~ $patch ]]; then
            echo "Checking HEX '$sig': Already patched."
        elif [[ "$hex_dump" =~ $sig_regex ]]; then
            echo "Checking HEX '$sig': Match found;Applying patch..."
            hex_dump="$(printf '%s' "$hex_dump" | sed -E "s/$sig_regex/$patch/")"
            patched=true
        else
            echo "Checking HEX '$sig': Not found; skipped."
        fi
    done

    if [[ "$patched" == true ]]; then
        local PATCHED_FILE="$WORK_DIR/libbluetooth_jni.so.patched"

        if ! printf '%s' "$hex_dump" | xxd -r -p > "$PATCHED_FILE"; then
            rm -f "$PATCHED_FILE"
            echo "ERROR: Failed to write patched library."
            return 0
        fi

        mv -f "$PATCHED_FILE" "$BT_LIB_FILE" || return 1

        echo
        echo "SUCCESS: Patched library saved: $BT_LIB_FILE"
        mv -f "$BT_LIB_FILE" "${EXTRACTED_FIRM_DIR}/system/system/lib64/"
    else
        echo
        echo "WARNING: No patch changes were made."
    fi
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_BT_LIB"
        exit 1
    fi
    "$@"
fi
