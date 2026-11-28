#!/bin/bash

# Shared helpers for scripts/ProjectDozG.sh and the standalone patch/mod scripts.

if [ -n "${PROJECTDOZG_COMMON_SH:-}" ]; then
    return 0
fi
PROJECTDOZG_COMMON_SH=1

QT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export QT_DIR

export APKTOOL="${APKTOOL:-$QT_DIR/external-bin/java/apktool.jar}"
export WORK_DIR="${WORK_DIR:-$QT_DIR/WORK}"

export lpmake="$QT_DIR/external-bin/lp/lpmake"
export lpunpack="$QT_DIR/external-bin/lp/lpunpack"
export make_ext4fs="$QT_DIR/external-bin/ext4/make_ext4fs"
export samloader="$QT_DIR/external-bin/samloader/samloader"
export make_f2fs="$QT_DIR/external-bin/f2fs-tools/mkfs.f2fs"
export sload_f2fs="$QT_DIR/external-bin/f2fs-tools/sload.f2fs"
export omc_decoder="$QT_DIR/external-bin/java/omc-decoder.jar"
export mkfs_erofs="$QT_DIR/external-bin/erofs-utils/mkfs.erofs"
export extract_erofs="$QT_DIR/external-bin/erofs-utils/extract.erofs"
export imgextractor_py="$QT_DIR/external-bin/py_scripts/imgextractor.py"
export sdat2img_py="$QT_DIR/external-bin/py_scripts/sdat2img.py"

chmod +x "$lpmake"
chmod +x "$lpunpack"
chmod +x "$samloader"
chmod +x "$make_f2fs"
chmod +x "$sload_f2fs"
chmod +x "$mkfs_erofs"
chmod +x "$make_ext4fs"
chmod +x "$extract_erofs"


REMOVE_LINE() {
    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <TARGET_LINE> <TARGET_FILE>"
        return 1
    fi

    local LINE="$1"
    local FILE="$2"

    echo -e "- Deleting $LINE from $FILE"
    grep -vxF "$LINE" "$FILE" > "$FILE.tmp" && mv "$FILE.tmp" "$FILE"
}


# Resolve a partition's build.prop. Shared by GET_PROP and BUILD_PROP so the
# partition layout is defined in exactly one place.
BUILD_PROP_FILE() {
    case "$2" in
        system)     printf '%s\n' "$1/system/system/build.prop" ;;
        vendor)     printf '%s\n' "$1/vendor/build.prop" ;;
        product)    printf '%s\n' "$1/product/etc/build.prop" ;;
        system_ext) printf '%s\n' "$1/system_ext/etc/build.prop" ;;
        odm)        printf '%s\n' "$1/odm/etc/build.prop" ;;
        *)          return 1 ;;
    esac
}


GET_PROP() {
    if [ "$#" -ne 3 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR> <PARTITION> <PROP>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local PARTITION="$2"
    local PROP="$3"
    local FILE

    if ! FILE="$(BUILD_PROP_FILE "$EXTRACTED_FIRM_DIR" "$PARTITION")"; then
        echo -e "Unknown partition: $PARTITION"
        return 0
    fi

    if [ ! -f "$FILE" ]; then
        echo -e "- File not found: $FILE"
        return 0
    fi

    local VALUE
    VALUE="$(grep -m1 "^${PROP}=" "$FILE" | cut -d'=' -f2-)" || return 0

    [ -n "$VALUE" ] && printf '%s\n' "$VALUE"
}


GET_FF_VALUE() {
    local KEY="$1"
    local FILE="$2"

    awk -F'[<>]' -v key="$KEY" '
        $2 == key { print $3; exit }
    ' "$FILE"
}


REPLACE_SMALI_METHOD() {
    local FILE="$1"
    local METHOD_NAME="$2"
    local NEW_BODY=$(echo -e "$3" | tail -n +2)

    echo -e "Patching: $FILE"
    echo -e "- Method: $METHOD_NAME"

    if [ ! -f "$FILE" ]; then
        echo -e "- Warning- File not found: $FILE"
        return 0
    fi

    # Full signature (name + args + return type) is the last token of the .method line
    local SIG="${METHOD_NAME##* }"

    if ! grep -Fq "$SIG" "$FILE"; then
        echo -e "- Warning- Method: $METHOD_NAME not found in: $FILE"
        return 0
    fi

    awk -v sig="$SIG" -v body="$NEW_BODY" '
        skip {
            if ($0 ~ /^[[:space:]]*\.end method/) { skip = 0; print }
            next
        }
        /^[[:space:]]*\.method/ && $NF == sig {
            print
            print body
            skip = 1
            next
        }
        { print }
    ' "$FILE" > "$FILE.tmp" && mv "$FILE.tmp" "$FILE"
}


_RUN_APKTOOL_QT() {
    local APKTOOL_JAR="${QT_DIR}/external-bin/java/apktool.jar"
    if [ -f "$APKTOOL_JAR" ]; then
        java -jar "$APKTOOL_JAR" "$@"
    elif [ -n "${CUSTOM_APKTOOL:-}" ]; then
        if [[ "$CUSTOM_APKTOOL" == *.jar ]]; then
            java -jar "$CUSTOM_APKTOOL" "$@"
        else
            "$CUSTOM_APKTOOL" "$@"
        fi
    else
        echo "! Error: apktool.jar not found at $APKTOOL_JAR"
        return 1
    fi
}


_SIGN_APK_QT() {
    local APK_PATH="$1"
    local SIGNAPK_JAR="${QT_DIR}/external-bin/signapk/signapk.jar"
    local SIGNAPK_BIN="${QT_DIR}/external-bin/signapk/signapk"
    local CERT_PEM="${QT_DIR}/security/aosp_platform.x509.pem"
    local KEY_PK8="${QT_DIR}/security/aosp_platform.pk8"
    local SIGNED_TMP="${APK_PATH}.signed.tmp"

    if [ ! -f "$CERT_PEM" ] || [ ! -f "$KEY_PK8" ]; then
        echo "! Warning: Signing keys not found (${CERT_PEM} / ${KEY_PK8}), skipping sign."
        return 0
    fi

    if [ -f "$SIGNAPK_BIN" ]; then
        chmod +x "$SIGNAPK_BIN" 2>/dev/null
        "$SIGNAPK_BIN" "$CERT_PEM" "$KEY_PK8" "$APK_PATH" "$SIGNED_TMP" || { echo "! Error: signapk failed"; rm -f "$SIGNED_TMP"; return 1; }
    elif [ -f "$SIGNAPK_JAR" ]; then
        java -jar "$SIGNAPK_JAR" "$CERT_PEM" "$KEY_PK8" "$APK_PATH" "$SIGNED_TMP" || { echo "! Error: signapk failed (check java version: $(java -version 2>&1 | head -n1))"; rm -f "$SIGNED_TMP"; return 1; }
    else
        echo "! Warning: signapk not found at $SIGNAPK_BIN or $SIGNAPK_JAR, skipping sign."
        return 0
    fi

    mv -f "$SIGNED_TMP" "$APK_PATH"
}


GET_SYSTEM_EXT_DIR() {
    if [ "$#" -ne 1 ]; then
        echo "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"

    if [ ! -L "${EXTRACTED_FIRM_DIR}/system_ext" ] && [ -d "${EXTRACTED_FIRM_DIR}/system_ext/etc" ]; then
        local TARGET_ROM_SYSTEM_EXT_DIR="${EXTRACTED_FIRM_DIR}/system_ext"
    elif [ ! -L "${EXTRACTED_FIRM_DIR}/system/system_ext" ] && [ -d "${EXTRACTED_FIRM_DIR}/system/system_ext/etc" ]; then
        local TARGET_ROM_SYSTEM_EXT_DIR="${EXTRACTED_FIRM_DIR}/system/system_ext"
    elif [ ! -L "${EXTRACTED_FIRM_DIR}/system/system/system_ext" ] && [ -d "${EXTRACTED_FIRM_DIR}/system/system/system_ext/etc" ]; then
        local TARGET_ROM_SYSTEM_EXT_DIR="${EXTRACTED_FIRM_DIR}/system/system/system_ext"
    else
        return 0
    fi

    echo "$TARGET_ROM_SYSTEM_EXT_DIR"
}


UPDATE_FLOATING_FEATURE() {
    if [ "$#" -ne 3 ]; then
        echo "Usage: ${FUNCNAME[0]} <TARGET_ROM_FLOATING_FEATURE> <FLOATING_FEATURE_LINE> <VALUE>"
        return 1
    fi

    local TARGET_ROM_FLOATING_FEATURE="$1"
    local key="$2"
    local value="$3"

    value=$(printf '%s' "$value" | tr -d '\r' | xargs)

    [ -z "$value" ] && {
        echo "- Skipping $key — no value found."
        return
    }

    local escaped_value
    escaped_value=$(printf '%s' "$value" | sed 's/[\/&]/\\&/g')

    if grep -Fq "<${key}>" "$TARGET_ROM_FLOATING_FEATURE"; then

        local current_value
        current_value=$(
            sed -n "s|.*<${key}>\\(.*\\)</${key}>.*|\\1|p" \
            "$TARGET_ROM_FLOATING_FEATURE" | head -n1 | xargs
        )

        if [ "$current_value" = "$value" ]; then
            return
        fi

        sed -i \
            "/<${key}>.*<\/${key}>/c\\    <${key}>${escaped_value}</${key}>" \
            "$TARGET_ROM_FLOATING_FEATURE"

        #echo "- Updated $key with: $value"
    else
        sed -i \
            "3i\\    <${key}>${escaped_value}</${key}>" \
            "$TARGET_ROM_FLOATING_FEATURE"

        #echo "- Added $key with value: $value"
    fi
}


BUILD_PROP() {
    if [ "$#" -lt 3 ]; then
        echo -e "Usage: BUILD_PROP <EXTRACTED_FIRM_DIR> <PARTITION> <KEY> [VALUE]"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local PARTITION="$2"
    local KEY="$3"
    local VALUE="${4-}"

    local FILE
    if ! FILE="$(BUILD_PROP_FILE "$EXTRACTED_FIRM_DIR" "$PARTITION")"; then
        echo -e "Unknown partition: $PARTITION"
        return 0
    fi

    if [ ! -f "$FILE" ]; then
        echo -e "- File not found: $FILE"
        return 0
    fi

    # Escape sed metacharacters in both key and value; build props can contain
    # '&', '\' and '/' (the replacement delimiter).
    local ESCAPED_KEY="${KEY//\\/\\\\}"
    ESCAPED_KEY="${ESCAPED_KEY//&/\\&}"
    ESCAPED_KEY="${ESCAPED_KEY//|/\\|}"
    local ESCAPED_VALUE="${VALUE//\\/\\\\}"
    ESCAPED_VALUE="${ESCAPED_VALUE//&/\\&}"
    ESCAPED_VALUE="${ESCAPED_VALUE//|/\\|}"

    if grep -q "^${KEY}=" "$FILE"; then
        sed -i "s|^${ESCAPED_KEY}=.*|${ESCAPED_KEY}=${ESCAPED_VALUE}|" "$FILE"
    else
        printf '%s=%s\n' "$KEY" "$VALUE" >> "$FILE"
    fi
}


APPLY_SMALI_PATCH() {
    if [ "$#" -ne 2 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <DECOMPILED_DIR> <PATCH_FILE>"
        return 1
    fi

    local TARGET_DIR="$1"
    local PATCH_FILE="$2"

    if [ ! -d "$TARGET_DIR" ]; then
        echo "- Directory not found: $TARGET_DIR"
        return 1
    fi

    if [ ! -f "$PATCH_FILE" ]; then
        echo "- Patch not found: $PATCH_FILE"
        return 1
    fi

    # All-or-nothing: check first so a mismatching firmware never gets half patched.
    if ! patch -p1 -d "$TARGET_DIR" --forward --dry-run -s < "$PATCH_FILE" >/dev/null 2>&1; then
        echo "- Patch does not apply cleanly to this firmware, skipping: $(basename "$PATCH_FILE")"
        patch -p1 -d "$TARGET_DIR" --forward --dry-run < "$PATCH_FILE" 2>&1 | grep -iE 'FAILED|can.t find|Reversed' | head -n 10
        return 1
    fi

    patch -p1 -d "$TARGET_DIR" --forward --no-backup-if-mismatch < "$PATCH_FILE" | sed 's/^/  /'
    return "${PIPESTATUS[0]}"
}


DECOMPILE() {
    echo " "

    if [ "$#" -ne 4 ]; then
        echo -e "Usage: DECOMPILE <APKTOOL_JAR_DIR> <FRAMEWORK_DIR> <FILE> <DECOMPILE_DIR>"
        return 1
    fi

    # apktool version-3
	# d = decompile
	# --force = force delete target decompile directory before decompile
	# --no-src = don't decompile dex file
	# --no-res = don't decode resources
	# --match-original = decompile everything as original
	# --frame-path = framework path
	# -o = decompile directory
	local APKTOOL="$1"
	local FRAMEWORK_DIR="$2"
    local FILE="$3"
    local DECOMPILE_DIR="$4"
    local BASENAME="$(basename "${FILE%.*}")"
    local OUT="$DECOMPILE_DIR/$BASENAME"

    echo -e "Decompiling: $FILE in: $DECOMPILE_DIR"

	if [ ! -f "$FILE" ]; then
        echo -e "- File not found: $FILE"
        return 1
    fi

	rm -rf "$OUT"
    java -jar "$APKTOOL" d --force --frame-path "$FRAMEWORK_DIR" --match-original "$FILE" -o "$OUT"
}


RECOMPILE() {
    echo " "

	if [ "$#" -ne 4 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <APKTOOL_JAR_DIR> <FRAMEWORK_DIR> <DECOMPILED_DIR> <RECOMPILE_DIR>"
        return 1
    fi

    # apktool version-3
	# b = recompile
	# --copy-original = use original manifest
	# --frame-path = framework path
	# -o = output /recompile file directory with filename
	local APKTOOL="$1"
	local FRAMEWORK_DIR="$2"
	local DECOMPILED_DIR="$3"
    local RECOMPILE_DIR="$4"
	
	echo -e "Recompiling: $DECOMPILED_DIR"

	if [ ! -d "$DECOMPILED_DIR" ]; then
        echo "- Directory not found: $DECOMPILED_DIR"
        return 0
    fi

    local org_file_name=$(awk '/^apkFileName:/ {print $2}' "$DECOMPILED_DIR/apktool.yml")
    local name="${org_file_name%.*}"
    local ext="${org_file_name##*.}"
    local built_file="$RECOMPILE_DIR/${name}.$ext"

    java -jar "$APKTOOL" b "$DECOMPILED_DIR" --copy-original --frame-path "$FRAMEWORK_DIR" -o "$built_file"
    rm -rf "$DECOMPILED_DIR"

	# Zipalign
	# echo " "
	# if [[ "$ext" == "apk" ]]; then
	    # echo -e "Zipaligning: $built_file to $final_file"
        # zipalign -v 4 "$built_file" "$final_file" >/dev/null 2>&1
		# rm -rf "$built_file"
    # fi
}
