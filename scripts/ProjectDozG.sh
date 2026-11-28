#!/bin/bash

# Shared helpers (QT_DIR, binaries, prop/apktool/signapk helpers).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/common.sh"

# Patches
source "${QT_DIR}/ProjectDozG/patches/flag_secure/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/secure_folder/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/private_share/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/signature/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/knox_guard/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/ssrm/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/bluetooth/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/selinux/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/hals_32bit/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/settings/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/setupwizard/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/side_fingerprint/customize.sh"
source "${QT_DIR}/ProjectDozG/patches/security/customize.sh"

# Mods
source "${QT_DIR}/ProjectDozG/patches/vndk/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/sdhms/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/bluetooth_apex/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/camera/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/jdm/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/china_smart_manager/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/samsung_apps/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/custom_features/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/floating_features/customize.sh"
source "${QT_DIR}/ProjectDozG/Mods/tethering_apex/customize.sh"

# Core
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/download_firmware.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/extract_firmware.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/partitions.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/firmware_config.sh"
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/build_img.sh"
