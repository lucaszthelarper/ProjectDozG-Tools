#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

BUILD_IMG() {
    echo " "

    if [ "$#" -ne 4 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR> all|img_name <FILE_SYSTEM> <OUT_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local MODE="$2"
    local FILE_SYSTEM="$3"
    local OUT_DIR="$4"

    mkdir -p "$OUT_DIR"

    build_img() {
        local PARTITION="$1"

        mkdir -p "${EXTRACTED_FIRM_DIR}/${PARTITION}/lost+found"

        GEN_FS_CONFIG "$EXTRACTED_FIRM_DIR" "$PARTITION"
        GEN_FILE_CONTEXTS "$EXTRACTED_FIRM_DIR" "$PARTITION"

        local SOURCE_DIR="${EXTRACTED_FIRM_DIR}/$PARTITION"
        local OUT_IMG="$OUT_DIR/${PARTITION}.img"
        local FS_CONFIG="${EXTRACTED_FIRM_DIR}/config/${PARTITION}_fs_config"
        local FILE_CONTEXTS="${EXTRACTED_FIRM_DIR}/config/${PARTITION}_file_contexts"

        [[ -d "$SOURCE_DIR" ]] || return

        local EXTRACTED_SIZE=$(du -sb --apparent-size "$SOURCE_DIR" | cut -f1)
        local MOUNT_POINT="/$PARTITION"

        rm -rf "$OUT_IMG"

        [[ -f "$FS_CONFIG" ]] || {
            echo -e "Warning: $FS_CONFIG missing, skipping $PARTITION"
            return
        }

        [[ -f "$FILE_CONTEXTS" ]] || {
            echo -e "Warning: $FILE_CONTEXTS missing, skipping $PARTITION"
            return
        }

        sort -u "$FILE_CONTEXTS" -o "$FILE_CONTEXTS"
        sort -u "$FS_CONFIG" -o "$FS_CONFIG"

        if [[ "$FILE_SYSTEM" == "erofs" ]]; then
            echo " "
            echo -e "Building erofs image: $OUT_IMG"

            $mkfs_erofs \
                --mount-point="$MOUNT_POINT" \
                --fs-config-file="$FS_CONFIG" \
                --file-contexts="$FILE_CONTEXTS" \
                -z lz4hc \
                -b 4096 \
                -T 1199145600 \
                "$OUT_IMG" "$SOURCE_DIR" >/dev/null 2>&1

        elif [[ "$FILE_SYSTEM" == "ext4" ]]; then
            echo " "
            echo -e "Building ext4 image: $OUT_IMG"

            SIZE=$(((EXTRACTED_SIZE + 4095) / 4096 * 4096))
            EXTENDED_SIZE=$((SIZE + SIZE / 5))

            if [ "$EXTENDED_SIZE" -lt "4349952" ]; then
                EXTENDED_SIZE="4349952"
            fi

            $make_ext4fs \
                -l "$EXTENDED_SIZE" \
                -J \
                -b 4096 \
                -S "$FILE_CONTEXTS" \
                -C "$FS_CONFIG" \
                -a "$MOUNT_POINT" \
                -L "$PARTITION" \
                "$OUT_IMG" "$SOURCE_DIR"

            resize2fs -M "$OUT_IMG"

        elif [[ "$FILE_SYSTEM" == "f2fs" ]]; then
            echo " "
            echo -e "Building f2fs image: $OUT_IMG"

            SIZE=$(((EXTRACTED_SIZE + 511) / 512 * 512))
            EXTENDED_SIZE=$((SIZE + SIZE / 8))

            if [ "$EXTENDED_SIZE" -lt "60000000" ]; then
                EXTENDED_SIZE="60000000"
            fi

            truncate -s "$EXTENDED_SIZE" "$OUT_IMG"

            $make_f2fs \
                -f -q \
                -g android \
                -O extra_attr,inode_checksum,sb_checksum,compression \
                -l "$MOUNT_POINT" \
                "$OUT_IMG"

            $sload_f2fs \
                -f "$SOURCE_DIR" \
                -C "$FS_CONFIG" \
                -s "$FILE_CONTEXTS" \
                -t "$MOUNT_POINT" \
                -P \
                -c \
                -L 2 \
                -a lz4 \
                "$OUT_IMG"

            img2simg "$OUT_IMG" "${OUT_IMG}.sparse"
            rm -rf "$OUT_IMG"
            mv "${OUT_IMG}.sparse" "$OUT_IMG"

        else
            echo -e "- Unsupported filesystem: $FILE_SYSTEM"
            return
        fi
    }

    if [ "$MODE" = "all" ]; then

        for PART in "$EXTRACTED_FIRM_DIR"/*; do
            [[ -d "$PART" ]] || continue

            local PARTITION="$(basename "$PART")"

            [[ "$PARTITION" == "config" ]] && continue

            build_img "$PARTITION"
        done

    else
        build_img "$MODE"
    fi

    chmod -R u+rwX "$OUT_DIR"
}

BUILD_SUPER_IMG() {
    echo " "

    # Usage: BUILD_SUPER_IMG <IMG_DIR> <OUTPUT_DIR> [SUPER_PARTITION_SIZE_BYTES] [METADATA_SLOTS]
    # SUPER_PARTITION_SIZE_BYTES must match the real super partition of the device.
    # If omitted, the image is sized to its content (fine for testing, NOT guaranteed to boot).
    local IMG_DIR="$1"
    local OUTPUT_DIR="$2"
    local SUPER_SIZE="${3:-}"
    local METADATA_SLOTS="${4:-2}"
    local OUTPUT_IMG="$OUTPUT_DIR/super.img"

    echo "Building: super.img"

    [ ! -d "$IMG_DIR" ] && {
        echo "- Input folder not found: $IMG_DIR"
        return 1
    }

    mkdir -p "$OUTPUT_DIR"

    local PARTITIONS=""
    local IMAGES=""
    local TOTAL_SIZE=0
    local VALID_IMAGES=0

    # Global: images that went into super.img, so the caller can drop them afterwards.
    SUPER_PACKED_IMAGES=()

    rm -f "$OUTPUT_IMG"

    for img in "$IMG_DIR"/*.img; do
        [ -e "$img" ] || continue

        local name="$(basename "$img")"

        local part_name="${name%.img}"

        # Only real logical partitions go into super. Anything else in the folder
        # (kernel/boot images from device extras, vbmeta, dtbo...) stays out and is shipped as-is.
        case "$part_name" in
            system|system_ext|system_other|system_dlkm|product|vendor|vendor_dlkm|odm|odm_dlkm|prism|optics)
                ;;
            *)
                echo "- Not a logical partition, leaving out of super: $name"
                continue
                ;;
        esac

        local size=$(stat -c%s "$img")

        [ "$size" -le 0 ] && {
            echo "- Skipping empty image: $name"
            continue
        }

        # lpmake needs raw images
        if [ "$(DETECT_FILESYSTEM "$img")" = "sparse" ]; then
            echo "- $name is sparse, converting to raw"
            simg2img "$img" "$img.raw" && mv -f "$img.raw" "$img" || { echo "- Failed to convert $name"; return 1; }
            size=$(stat -c%s "$img")
        fi

        echo "Adding: $part_name ($size bytes)"

        PARTITIONS+=" --partition ${part_name}:readonly:${size}:main"
        IMAGES+=" --image ${part_name}=$img"
        SUPER_PACKED_IMAGES+=("$img")
        TOTAL_SIZE=$((TOTAL_SIZE + size))
        VALID_IMAGES=1
    done

    [ "$VALID_IMAGES" -eq 0 ] && {
        echo "- No valid logical partition images found"
        return 1
    }

    local GROUP_SIZE=$((TOTAL_SIZE + 4194304))
    local DEVICE_SIZE="$GROUP_SIZE"

    if [ -n "$SUPER_SIZE" ]; then
        DEVICE_SIZE="$SUPER_SIZE"
        # leave room for the lp metadata
        GROUP_SIZE=$((SUPER_SIZE - 4194304))

        if [ "$TOTAL_SIZE" -gt "$GROUP_SIZE" ]; then
            echo "- ERROR: images ($TOTAL_SIZE bytes) do not fit in super partition ($SUPER_SIZE bytes)."
            return 1
        fi
    else
        echo "- WARNING: no super partition size given, sizing to content. Set it to the device's real super size."
    fi

    $lpmake \
        --device super:$DEVICE_SIZE \
        --metadata-size 65536 \
        --metadata-slots "$METADATA_SLOTS" \
        --group main:$GROUP_SIZE \
        --block-size 4096 \
        $PARTITIONS \
        $IMAGES \
        --output "$OUTPUT_IMG"
}

# Builds super.img from every logical partition image in OUT_DIR, then deletes those images.
PACK_SUPER_IMG() {
    if [ "$#" -lt 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <OUT_DIR> [SUPER_SIZE_BYTES] [METADATA_SLOTS]"
        return 1
    fi

    local OUT="$1"

    BUILD_SUPER_IMG "$OUT" "$OUT" "${2:-}" "${3:-2}" || return 1

    if [ ! -s "$OUT/super.img" ]; then
        echo "- super.img was not created"
        return 1
    fi

    for img in "${SUPER_PACKED_IMAGES[@]}"; do
        rm -f "$img"
    done

    echo "- super.img created: $(du -m "$OUT/super.img" | awk '{print $1}') MB"
}

# Flashable zip = everything in INSTALLER_DIR (META-INF etc.) + the built images from OUT_DIR.
MAKE_FLASHABLE_ZIP() {
    echo " "

    if [ "$#" -ne 3 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <OUT_DIR> <INSTALLER_DIR> <ZIP_PATH>"
        return 1
    fi

    local OUT="$1"
    local INSTALLER_DIR="$2"
    local ZIP="$3"
    local ZIP_NAME="$(basename "$ZIP")"

    if [ ! -d "$INSTALLER_DIR/META-INF" ]; then
        echo "- ERROR: no installer found at $INSTALLER_DIR (expected $INSTALLER_DIR/META-INF/...)"
        return 1
    fi

    local STAGE="${WORK_DIR:-${QT_DIR}/WORK}/zip_stage"
    rm -rf "$STAGE"
    mkdir -p "$STAGE"

    echo "- Adding installer from $INSTALLER_DIR"
    cp -a "$INSTALLER_DIR/." "$STAGE/"

    # move (not copy) the images, they can be several GB
    find "$OUT" -mindepth 1 -maxdepth 1 ! -name "$ZIP_NAME" -exec mv -f {} "$STAGE/" \;

    rm -f "$ZIP"
    echo "Creating flashable zip: $ZIP_NAME"
    (cd "$STAGE" && 7z a -tzip -mx=5 "$ZIP" ./*) || { echo "- Failed to create zip"; return 1; }

    rm -rf "$STAGE"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: BUILD_IMG BUILD_SUPER_IMG PACK_SUPER_IMG MAKE_FLASHABLE_ZIP"
        exit 1
    fi
    "$@"
fi
