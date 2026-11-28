#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_SEC_SETTINGS() {
    echo " "
    echo -e "Patch SecSettings"
    echo -e "Processing..."

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local SDK_FULL
    SDK_FULL="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk_full")"

    if [ "$SDK_FULL" != "36.1" ]; then
        echo -e "- SecSettings patch only targets ro.build.version.sdk_full=36.1 (found: '${SDK_FULL:-unset}'). Skipping."
        return 0
    fi

    local TARGET_DIR="${EXTRACTED_FIRM_DIR}/system/system/priv-app/SecSettings"
    local INPUT_APK="${TARGET_DIR}/SecSettings.apk"
    local MOD_DIR="${QT_DIR}/ProjectDozG/Mods/settings/SecSettings.apk"
    local APKTOOL_JAR="${QT_DIR}/external-bin/java/apktool.jar"
    local FW_DIR="${QT_DIR}/external-bin/java/apktool/framework"
    local SIGNAPK_JAR="${QT_DIR}/external-bin/signapk/signapk.jar"
    local SIGNAPK_BIN="${QT_DIR}/external-bin/signapk/signapk"
    local CERT_PEM="${QT_DIR}/security/aosp_platform.x509.pem"
    local KEY_PK8="${QT_DIR}/security/aosp_platform.pk8"
    local TAG="ONEUI"
    local BASE_WORK="${WORK_DIR:-${QT_DIR}/work}"
    local WORK_TMP="${BASE_WORK}/secsettings_tmp"
    local OUT_APK="${WORK_TMP}/SecSettings_patched.apk"

    if [ ! -f "$INPUT_APK" ]; then
        echo -e "! Warning: SecSettings.apk not found at $INPUT_APK. Skipping."
        return 0
    fi

    if [ ! -d "$MOD_DIR" ]; then
        echo -e "! Warning: Settings mod directory not found at $MOD_DIR. Skipping."
        return 0
    fi

    rm -rf "$WORK_TMP"
    mkdir -p "$WORK_TMP" "$FW_DIR"


    echo "- Found extracted SecSettings.apk: $INPUT_APK"
    _RUN_APKTOOL_QT if -p "$FW_DIR" -t "$TAG" "${EXTRACTED_FIRM_DIR}/system/system/framework/framework-res.apk" >/dev/null 2>&1 || true
    echo "[-] Decoding SecSettings..."
    _RUN_APKTOOL_QT d -f -p "$FW_DIR" -t "$TAG" -o "$WORK_TMP/d" "$INPUT_APK"

    [ -d "$MOD_DIR/smali_classes4" ] && {
        mkdir -p "$WORK_TMP/d/smali_classes4"
        cp -a "$MOD_DIR/smali_classes4/." "$WORK_TMP/d/smali_classes4/"
    }

    for d in layout drawable drawable-nodpi; do
        [ -d "$MOD_DIR/res/$d" ] && {
            mkdir -p "$WORK_TMP/d/res/$d"
            cp -a "$MOD_DIR/res/$d/." "$WORK_TMP/d/res/$d/"
        }
    done

    for xml_file in unica_top_settings.xml unica_extra_settings.xml unica_ui_settings.xml artisanrom_about_settings.xml unica_spoof_settings.xml; do
        if [ -f "$MOD_DIR/res/xml/$xml_file" ]; then
            mkdir -p "$WORK_TMP/d/res/xml"
            cp "$MOD_DIR/res/xml/$xml_file" "$WORK_TMP/d/res/xml/"
        fi
    done

    if [ -f "$MOD_DIR/AndroidManifest.xml" ]; then
        tail -n +2 "$MOD_DIR/AndroidManifest.xml" > "$WORK_TMP/manifest_snippet"
        sed -i '/<\/application>/{
            r '"$WORK_TMP/manifest_snippet"'
            a\<\/application>
            d
        }' "$WORK_TMP/d/AndroidManifest.xml"
    fi

    if [ -f "$MOD_DIR/res/xml/sec_top_level_settings.xml" ] && [ -f "$WORK_TMP/d/res/xml/sec_top_level_settings.xml" ]; then
        sed -i '/TopLevelAdvancedFeatures/{
            r '"$MOD_DIR/res/xml/sec_top_level_settings.xml"'
        }' "$WORK_TMP/d/res/xml/sec_top_level_settings.xml"
    fi

    if [ -f "$MOD_DIR/res/xml/sec_software_info_settings.xml" ]; then
        for target in sec_software_info.xml sec_about_device_software_info.xml software_info.xml; do
            if [ -f "$WORK_TMP/d/res/xml/$target" ]; then
                sed -i '/one_ui_version/{
                    r '"$MOD_DIR/res/xml/sec_software_info_settings.xml"'
                }' "$WORK_TMP/d/res/xml/$target"
                break
            fi
        done
    fi

    for f in "$MOD_DIR"/res/values/*.xml; do
        [ -f "$f" ] || continue
        n=$(basename "$f")
        if [ -f "$WORK_TMP/d/res/values/$n" ]; then
            sed -e '/?xml/d' -e '/<\/\?resources>/d' "$f" > "$WORK_TMP/e_$n"
            sed -i '/<\/resources>/{
                r '"$WORK_TMP/e_$n"'
                a\</resources>
                d
            }' "$WORK_TMP/d/res/values/$n"
        else
            mkdir -p "$WORK_TMP/d/res/values"
            cp "$f" "$WORK_TMP/d/res/values/$n"
        fi
    done

    for dir in "$MOD_DIR"/res/values-*; do
        [ ! -d "$dir" ] && continue
        loc=$(basename "$dir")
        [ ! -f "$WORK_TMP/d/res/$loc/strings.xml" ] && continue
        sed -e '/?xml/d' -e '/<\/\?resources>/d' "$dir/strings.xml" > "$WORK_TMP/e_$loc"
        sed -i '/<\/resources>/{
            r '"$WORK_TMP/e_$loc"'
            a\</resources>
            d
        }' "$WORK_TMP/d/res/$loc/strings.xml"
    done

    [ -d "$MOD_DIR/smali" ] && { mkdir -p "$WORK_TMP/d/smali"; cp -a "$MOD_DIR/smali/." "$WORK_TMP/d/smali/"; }
    [ -d "$MOD_DIR/smali_classes2" ] && { mkdir -p "$WORK_TMP/d/smali_classes2"; cp -a "$MOD_DIR/smali_classes2/." "$WORK_TMP/d/smali_classes2/"; }
    [ -d "$MOD_DIR/smali_classes5" ] && { mkdir -p "$WORK_TMP/d/smali_classes5"; cp -a "$MOD_DIR/smali_classes5/." "$WORK_TMP/d/smali_classes5/"; }

    echo "[-] [SecSettings] Applying SecOutDoorModePreferenceController dynamic patch..."
    OUTDOOR_CTRL="$(find "$WORK_TMP/d" -type f -name 'SecOutDoorModePreferenceController.smali' | sed -n '1p')"
    if [ -n "${OUTDOOR_CTRL:-}" ]; then
        python3 -c '
import re, sys
filepath = sys.argv[1]
with open(filepath, "r", encoding="utf-8") as f:
    content = f.read()
pattern = re.compile(r"(\.method\s+(?:[^ \n]+\s+)*isAvailable\(\)Z.*?\.end method)", re.DOTALL)
def replacement(match):
    header_match = re.search(r"(\.method\s+[^ \n]+(?: [^ \n]+)*\s+isAvailable\(\)Z)", match.group(1))
    header = header_match.group(1) if header_match else ".method public isAvailable()Z"
    return f"""{header}
    .registers 1

    const/4 v0, 0x1

    return v0
.end method"""
new_content, count = pattern.subn(replacement, content)
if count > 0:
    with open(filepath, "w", encoding="utf-8") as f:
        f.write(new_content)
' "$OUTDOOR_CTRL"
    fi

    echo "[-] Applying DexModePreferenceController dynamic patch..."
    DEX_CONTROLLER="$(find "$WORK_TMP/d" -type f -name 'DexModePreferenceController.smali' | sed -n '1p')"
    if [ -n "${DEX_CONTROLLER:-}" ]; then
        python3 -c '
import re, sys
filepath = sys.argv[1]
with open(filepath, "r", encoding="utf-8") as f:
    content = f.read()
pattern = re.compile(r"(\.method\s+(?:[^ \n]+\s+)*getAvailabilityStatus\(\)I.*?\.end method)", re.DOTALL)
def replacement(match):
    header_match = re.search(r"(\.method\s+[^ \n]+(?: [^ \n]+)*\s+getAvailabilityStatus\(\)I)", match.group(1))
    header = header_match.group(1) if header_match else ".method public getAvailabilityStatus()I"
    return f"""{header}
    .registers 1

    const/4 v0, 0x0

    return v0
.end method"""
new_content, count = pattern.subn(replacement, content)
if count > 0:
    with open(filepath, "w", encoding="utf-8") as f:
        f.write(new_content)
' "$DEX_CONTROLLER"
    fi

    MOD_SOFTWARE_XML="$MOD_DIR/res/xml/sec_software_info_settings.xml"
    if [ -f "$MOD_SOFTWARE_XML" ]; then
        target_xml=""
        for candidate in sec_software_info_settings.xml sec_software_info.xml sec_about_device_software_info.xml software_info.xml; do
            if [ -f "$WORK_TMP/d/res/xml/$candidate" ]; then
                target_xml="$WORK_TMP/d/res/xml/$candidate"
                break
            fi
        done

        if [ -n "$target_xml" ]; then
            python3 -c '
import re, sys
target_file, mod_file = sys.argv[1], sys.argv[2]
with open(target_file, "r", encoding="utf-8", errors="ignore") as tf:
    target_content = tf.read()
with open(mod_file, "r", encoding="utf-8", errors="ignore") as mf:
    mod_content = mf.read()

tag_pattern = re.compile(r"(<[a-zA-Z0-9\._:]+\s+[^>]*android:key=\"([^\"]+)\"[^>]*(?:/>|</[a-zA-Z0-9\._:]+>))", re.DOTALL)
mod_items = tag_pattern.findall(mod_content)

logo_tag = None
other_items = []
for full_tag, key_name in mod_items:
    if key_name == "od_logo":
        logo_tag = full_tag
    else:
        other_items.append((full_tag, key_name))

for full_tag, key_name in other_items:
    item_pattern = re.compile(r"<[a-zA-Z0-9\._:]+\s+[^>]*android:key=\"" + re.escape(key_name) + r"\"[^>]*(?:/>|</[a-zA-Z0-9\._:]+>)", re.DOTALL)
    if item_pattern.search(target_content):
        target_content = item_pattern.sub(full_tag, target_content)
    else:
        screen_match = re.search(r"(<PreferenceScreen[^>]*>)", target_content, re.DOTALL)
        if screen_match:
            open_tag = screen_match.group(1)
            target_content = target_content.replace(open_tag, open_tag + f"\n    {full_tag}", 1)

if logo_tag:
    logo_pattern = re.compile(r"\s*<[a-zA-Z0-9\._:]+\s+[^>]*android:key=\"od_logo\"[^>]*(?:/>|</[a-zA-Z0-9\._:]+>)", re.DOTALL)
    target_content = logo_pattern.sub("", target_content)
    screen_match = re.search(r"(<PreferenceScreen[^>]*>)", target_content, re.DOTALL)
    if screen_match:
        open_tag = screen_match.group(1)
        target_content = target_content.replace(open_tag, open_tag + f"\n    {logo_tag}", 1)

with open(target_file, "w", encoding="utf-8") as tf:
    tf.write(target_content)
' "$target_xml" "$MOD_SOFTWARE_XML"
        fi
    fi

    CHOOSE_LOCK_FRAGMENT="$(find "$WORK_TMP/d" -type f -name 'ChooseLockPassword\$ChooseLockPasswordFragment.smali' | sed -n '1p')"
    if [ -n "${CHOOSE_LOCK_FRAGMENT:-}" ]; then
        python3 -c '
import re, sys
filepath = sys.argv[1]
with open(filepath, "r", encoding="utf-8") as f:
    content = f.read()

p1 = re.compile(r"(\.method\s+.*?handleNext\$2\(\)V.*?\.end method)", re.DOTALL)
content, _ = p1.subn(lambda m: re.subn(r"0x6", "0x4", m.group(1))[0], content)

p2 = re.compile(r"(\.method\s+.*?setAutoPinConfirmOption\(IZ\)V.*?\.end method)", re.DOTALL)
content, _ = p2.subn(lambda m: re.subn(r"0x6", "0x4", m.group(1))[0], content)

with open(filepath, "w", encoding="utf-8") as f:
    f.write(content)
' "$CHOOSE_LOCK_FRAGMENT"
    fi

    SEC_DEVICE_UTILS="$(find "$WORK_TMP/d" -type f -name 'SecDeviceInfoUtils.smali' | sed -n '1p')"
    if [ -n "${SEC_DEVICE_UTILS:-}" ]; then
        python3 -c '
import re, sys
filepath = sys.argv[1]
with open(filepath, "r", encoding="utf-8") as f:
    content = f.read()

if "sIsImeiRevealed" not in content:
    content = content.replace(".class", "\n.field public static sIsImeiRevealed:Z\n.class", 1)

pattern = re.compile(r"(\.method.*?getImei\(.*?\).*?\.locals \d+)(.*?)(?=\.end method)", re.DOTALL)
def patch_sec_imei(match):
    header, body = match.group(1), match.group(2)
    if "sIsImeiRevealed" in body:
        return match.group(0)
    toggle_logic = """
    sget-boolean v0, Lcom/samsung/android/settings/deviceinfo/SecDeviceInfoUtils;->sIsImeiRevealed:Z
    if-nez v0, :cond_real_imei
    const-string v0, "Tap to view IMEI"
    return-object v0
    :cond_real_imei
"""
    return header + toggle_logic + body

content, _ = pattern.subn(patch_sec_imei, content)
with open(filepath, "w", encoding="utf-8") as f:
    f.write(content)
' "$SEC_DEVICE_UTILS"
    fi

    IMEI_INFO_CTRL="$(find "$WORK_TMP/d" -type f -name 'ImeiInfoPreferenceController.smali' | sed -n '1p')"
    if [ -n "${IMEI_INFO_CTRL:-}" ]; then
        python3 -c '
import re, sys
filepath = sys.argv[1]
with open(filepath, "r", encoding="utf-8") as f:
    content = f.read()

tree_click_pattern = re.compile(r"(\.method public handlePreferenceTreeClick\(Landroidx/preference/Preference;\)Z[^\n]*\n\s*\.locals\s+)(\d+)(.*?)(?=\.end method)", re.DOTALL)
def patch_tree_click(match):
    prefix, locals_val, body = match.group(1), int(match.group(2)), match.group(3)
    new_locals = max(locals_val, 2)
    hook_code = """
    sget-boolean v0, Lcom/samsung/android/settings/deviceinfo/SecDeviceInfoUtils;->sIsImeiRevealed:Z
    if-nez v0, :cond_already_revealed
    const/4 v0, 0x1
    sput-boolean v0, Lcom/samsung/android/settings/deviceinfo/SecDeviceInfoUtils;->sIsImeiRevealed:Z
    invoke-virtual {p0, p1}, Lcom/samsung/android/settings/deviceinfo/imei/ImeiInfoPreferenceController;->updateState(Landroidx/preference/Preference;)V
    const/4 v0, 0x1
    return v0
    :cond_already_revealed
"""
    return prefix + str(new_locals) + hook_code + body

if tree_click_pattern.search(content):
    content, _ = tree_click_pattern.subn(patch_tree_click, content)
else:
    content += """
.method public handlePreferenceTreeClick(Landroidx/preference/Preference;)Z
    .locals 2
    sget-boolean v0, Lcom/samsung/android/settings/deviceinfo/SecDeviceInfoUtils;->sIsImeiRevealed:Z
    if-nez v0, :cond_already_revealed
    const/4 v0, 0x1
    sput-boolean v0, Lcom/samsung/android/settings/deviceinfo/SecDeviceInfoUtils;->sIsImeiRevealed:Z
    invoke-virtual {p0, p1}, Lcom/samsung/android/settings/deviceinfo/imei/ImeiInfoPreferenceController;->updateState(Landroidx/preference/Preference;)V
    const/4 v0, 0x1
    return v0
    :cond_already_revealed
    invoke-super {p0, p1}, Lcom/android/settings/core/BasePreferenceController;->handlePreferenceTreeClick(Landroidx/preference/Preference;)Z
    move-result v0
    return v0
.end method
"""

with open(filepath, "w", encoding="utf-8") as f:
    f.write(content)
' "$IMEI_INFO_CTRL"
    fi

    _RUN_APKTOOL_QT b -p "$FW_DIR" -o "$OUT_APK" "$WORK_TMP/d"
    _SIGN_APK_QT "$OUT_APK" || { rm -rf "$WORK_TMP"; return 1; }
    cp -f "$OUT_APK" "$INPUT_APK"

    rm -rf "$WORK_TMP"
    echo "[-] Done patching extracted SecSettings.apk: $INPUT_APK"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_SEC_SETTINGS"
        exit 1
    fi
    "$@"
fi
