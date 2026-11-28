#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

WGET_DOWNLOAD() {
    local URL="$1"
    local OUT_DIR="$2"

    if [ -z "$URL" ] || [ -z "$OUT_DIR" ]; then
        echo "Usage: WGET_DOWNLOAD <URL> <OUTPUT_DIRECTORY>"
        return 1
    fi

    mkdir -p "$OUT_DIR" || {
        echo "- Failed to create output directory:"
        echo "    $OUT_DIR"
        return 1
    }

    local FILE
    FILE="$(basename "${URL%%\?*}")"
    local OUT="$OUT_DIR/$FILE"

    echo "- Downloading: $FILE"

    # One request only: a preliminary wget --spider doubled every download and
    # failed on servers that do not support HEAD.
    wget --no-check-certificate -q -O "$OUT" "$URL" &
    local PID=$!

    local SPINNER='|/-\'
    local i=0

    while kill -0 "$PID" 2>/dev/null; do
        printf '\r- Downloading... %s' "${SPINNER:i++%4:1}"
        sleep 0.2
    done

    wait "$PID"
    local STATUS=$?

    if [ "$STATUS" -ne 0 ]; then
        echo
        echo "- Download failed"
        rm -f "$OUT"
        return 1
    fi

    printf '\r- Download completed: %s\n' "$OUT"
}

DOWNLOAD_FIRMWARE() {
    echo " "

    if [ "$#" -lt 3 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <MODEL> <CSC> <DOWNLOAD_DIRECTORY> [VERSION]"
        return 1
    fi

    local MODEL="$1"
    local CSC="$2"
    local DOWN_DIR="$3"
	local VERSION="${4:-}"

    rm -rf "$DOWN_DIR"
    mkdir -p "$DOWN_DIR"

    if [ "${#CSC}" -ne 3 ]; then
        echo "- CSC is not 3 characters"
        echo "- Treating CSC as download URL"
		if [[ "$CSC" =~ gofile\.io/d/([^/?]+) ]]; then
            echo "GoFile link detected"
            echo "Directory: ${BASH_REMATCH[1]}"
            python3 "${QT_DIR}/GoFileDownloader/downloader.py" "$CSC"
            mv "${QT_DIR}/Downloads/${BASH_REMATCH[1]}"/* "$DOWN_DIR"/
			return 0
        else
            WGET_DOWNLOAD "$CSC" "$DOWN_DIR"
		    return 0
	    fi
	fi

    echo -e "======================================"
    echo -e "  Samsung FW Downloader   "
    echo -e "======================================"
    echo -e "MODEL: $MODEL | CSC: $CSC"
	echo -e "DOWNLOAD DIR: $DOWN_DIR"

    # Check version
	if [ -z "$VERSION" ]; then
        if ! VERSION=$($samloader check-update --model "$MODEL" --region "$CSC") || [ -z "$VERSION" ]; then
            echo "⛔️ MODEL/CSC not valid or no update found."
            return 1
        fi
    fi

    if [ -n "$GITHUB_ENV" ]; then
        echo "VERSION=$VERSION" >> "$GITHUB_ENV"
    fi

    # Download Firmware
	local VERSION_FILE="${VERSION//\//_}"
    if ! $samloader download --model "$MODEL" --region "$CSC" --version "$VERSION" --out-file "$DOWN_DIR/${VERSION_FILE}.zip"; then
        echo -e "⛔️ Download failed. Check MODEL/CSC."
        return 1
    fi

	find "$DOWN_DIR" -type f -name "*.zip.enc*" -delete

    # Show Firmware Info
    local file_size
    file_size=$(du -m "${DOWN_DIR}/${VERSION_FILE}.zip" 2>/dev/null | awk '{print $1}')
    echo -e "Firmware Size: ${file_size} MB"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: WGET_DOWNLOAD DOWNLOAD_FIRMWARE"
        exit 1
    fi
    "$@"
fi
