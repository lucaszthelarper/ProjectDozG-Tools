#!/bin/bash

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)/scripts/lib/common.sh"

PATCH_SEC_SETUPWIZARD() {
    echo " "
    echo -e "Patch SecSetupWizard"
    echo -e "Processing..."

    if [ "$#" -ne 1 ]; then
        echo -e "Usage: ${FUNCNAME[0]} <EXTRACTED_FIRM_DIR>"
        return 1
    fi

    local EXTRACTED_FIRM_DIR="$1"
    local SDK_FULL
    SDK_FULL="$(GET_PROP "$EXTRACTED_FIRM_DIR" "system" "ro.build.version.sdk_full")"

    case "$SDK_FULL" in
        33.0|34.0|35.0|36.0|36.1|37.0)
            echo "- Supported ro.build.version.sdk_full=$SDK_FULL for SetupWizard patch."
            ;;
        *)
            echo "- Unsupported or missing ro.build.version.sdk_full ('${SDK_FULL:-unset}') for SetupWizard patch. Skipping."
            return 0
            ;;
    esac

    local TARGET_DIR="${EXTRACTED_FIRM_DIR}/system/system/priv-app/SecSetupWizard_Global"
    local INPUT_APK="${TARGET_DIR}/SecSetupWizard_Global.apk"
    if [ ! -f "$INPUT_APK" ]; then
        INPUT_APK="$(find "${EXTRACTED_FIRM_DIR}/system" -type f -name 'SecSetupWizard_Global.apk' | sed -n '1p')"
        if [ -z "${INPUT_APK:-}" ]; then
            INPUT_APK="$(find "${EXTRACTED_FIRM_DIR}/system" -type f -name 'SecSetupWizard*.apk' | sed -n '1p')"
        fi
    fi

    local MOD_DIR="${QT_DIR}/ProjectDozG/Mods/setupwizard/SecSetupWizard_Global.apk"
    local APKTOOL_JAR="${QT_DIR}/external-bin/java/apktool.jar"
    local FW_DIR="${QT_DIR}/external-bin/java/apktool/framework"
    local SIGNAPK_JAR="${QT_DIR}/external-bin/signapk/signapk.jar"
    local SIGNAPK_BIN="${QT_DIR}/external-bin/signapk/signapk"
    local CERT_PEM="${QT_DIR}/security/aosp_platform.x509.pem"
    local KEY_PK8="${QT_DIR}/security/aosp_platform.pk8"
    local TAG="ONEUI"
    local BASE_WORK="${WORK_DIR:-${QT_DIR}/work}"
    local WORK_TMP="${BASE_WORK}/secsetupwizard_tmp"
    local OUT_APK="${WORK_TMP}/SecSetupWizard_Global_patched.apk"

    if [ -z "${INPUT_APK:-}" ] || [ ! -f "$INPUT_APK" ]; then
        echo "! Warning: SetupWizard APK not found in ${EXTRACTED_FIRM_DIR}/system. Skipping."
        return 0
    fi

    if [ ! -d "$MOD_DIR" ]; then
        echo "! Warning: SetupWizard mod directory not found at $MOD_DIR. Skipping."
        return 0
    fi

    rm -rf "$WORK_TMP"
    mkdir -p "$WORK_TMP" "$FW_DIR"


    echo "- Found extracted SetupWizard APK: $INPUT_APK"
    _RUN_APKTOOL_QT if -p "$FW_DIR" -t "$TAG" "${EXTRACTED_FIRM_DIR}/system/system/framework/framework-res.apk" >/dev/null 2>&1 || true
    echo "Decoding SetupWizard..."
    _RUN_APKTOOL_QT d -f -p "$FW_DIR" -t "$TAG" -o "$WORK_TMP/d" "$INPUT_APK"

    for smali_dir in smali smali_classes2 smali_classes3 smali_classes4 smali_classes5; do
        if [ -d "$MOD_DIR/$smali_dir" ]; then
            echo "Copying $smali_dir"
            mkdir -p "$WORK_TMP/d/$smali_dir"
            cp -a "$MOD_DIR/$smali_dir/." "$WORK_TMP/d/$smali_dir/"
        fi
    done

    for res_dir_path in "$MOD_DIR"/res/*; do
        if [ -d "$res_dir_path" ]; then
            res_dir_name=$(basename "$res_dir_path")
            if [[ "$res_dir_name" != "values"* ]]; then
                echo "Copying res/$res_dir_name"
                mkdir -p "$WORK_TMP/d/res/$res_dir_name"
                cp -a "$res_dir_path/." "$WORK_TMP/d/res/$res_dir_name/"
            fi
        fi
    done

    for f in "$MOD_DIR"/res/values/*.xml; do
        [ -f "$f" ] || continue
        n=$(basename "$f")
        target_xml="$WORK_TMP/d/res/values/$n"
        if [ -f "$target_xml" ]; then
            python3 -c '
import re, sys
target_file, mod_file = sys.argv[1], sys.argv[2]
with open(target_file, "r", encoding="utf-8", errors="ignore") as tf:
    target_content = tf.read()
with open(mod_file, "r", encoding="utf-8", errors="ignore") as mf:
    mod_content = mf.read()
pattern = re.compile(r"(<string\s+name=\"([^\"]+)\"[^>]*>.*?</string>|<string\s+name=\"([^\"]+)\"[^>]*/>)", re.DOTALL)
mod_items = pattern.findall(mod_content)
for full_tag, name1, name2 in mod_items:
    res_name = name1 or name2
    item_pattern = re.compile(r"<string\s+name=\"" + re.escape(res_name) + r"\"[^>]*>.*?</string>|<string\s+name=\"" + re.escape(res_name) + r"\"[^>]*/>", re.DOTALL)
    if item_pattern.search(target_content):
        target_content = item_pattern.sub(full_tag, target_content)
    else:
        target_content = target_content.replace("</resources>", f"    {full_tag}\n</resources>")
with open(target_file, "w", encoding="utf-8") as tf:
    tf.write(target_content)
' "$target_xml" "$f"
        else
            mkdir -p "$WORK_TMP/d/res/values"
            cp "$f" "$target_xml"
        fi
    done

    for dir in "$MOD_DIR"/res/values-*; do
        [ ! -d "$dir" ] && continue
        loc=$(basename "$dir")
        for val_file in "$dir"/*.xml; do
            [ -f "$val_file" ] || continue
            vf_name=$(basename "$val_file")
            target_xml="$WORK_TMP/d/res/$loc/$vf_name"
            if [ -f "$target_xml" ]; then
                python3 -c '
import re, sys
target_file, mod_file = sys.argv[1], sys.argv[2]
with open(target_file, "r", encoding="utf-8", errors="ignore") as tf:
    target_content = tf.read()
with open(mod_file, "r", encoding="utf-8", errors="ignore") as mf:
    mod_content = mf.read()
pattern = re.compile(r"(<string\s+name=\"([^\"]+)\"[^>]*>.*?</string>|<string\s+name=\"([^\"]+)\"[^>]*/>)", re.DOTALL)
mod_items = pattern.findall(mod_content)
for full_tag, name1, name2 in mod_items:
    res_name = name1 or name2
    item_pattern = re.compile(r"<string\s+name=\"" + re.escape(res_name) + r"\"[^>]*>.*?</string>|<string\s+name=\"" + re.escape(res_name) + r"\"[^>]*/>", re.DOTALL)
    if item_pattern.search(target_content):
        target_content = item_pattern.sub(full_tag, target_content)
    else:
        target_content = target_content.replace("</resources>", f"    {full_tag}\n</resources>")
with open(target_file, "w", encoding="utf-8") as tf:
    tf.write(target_content)
' "$target_xml" "$val_file"
            else
                mkdir -p "$WORK_TMP/d/res/$loc"
                cp "$val_file" "$target_xml"
            fi
        done
    done

    if [ -f "$MOD_DIR/AndroidManifest.xml" ]; then
        tail -n +2 "$MOD_DIR/AndroidManifest.xml" > "$WORK_TMP/manifest_patch"
        sed -i '/<\/application>/{
            r '"$WORK_TMP/manifest_patch"'
            a\<\/application>
            d
        }' "$WORK_TMP/d/AndroidManifest.xml"
    fi

    echo "Applying SetupWizard patches..."
    local SETUPWIZARD_APK="$WORK_TMP/d"

    NAV_STEP_FILE="$(find "$SETUPWIZARD_APK" -type f -name '*.smali' \
        -exec grep -lF '"navigationbar_setting"' {} + 2>/dev/null \
        | grep -v '/com/sec/android/app/SecSetupWizard/SecSetupWizardActivity.smali$' | sed -n '1p')" || true

    if [ -n "${NAV_STEP_FILE:-}" ]; then
        NAV_STEP_METHOD="$(awk '/^\.method/{method=$0} /"navigationbar_setting"/{print method; exit}' "$NAV_STEP_FILE" \
            | sed -E 's/^\.method ([^ ]+ )*//')"
        python3 -c '
import sys
filepath, method_sig, target, rep = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
with open(filepath, "r", encoding="utf-8") as f:
    lines = f.read().split("\n")
new_lines, in_m = [], False
for line in lines:
    if line.strip().startswith(".method") and method_sig in line:
        in_m = True
    elif line.strip() == ".end method":
        in_m = False
    if in_m:
        line = line.replace(target, rep)
    new_lines.append(line)
with open(filepath, "w", encoding="utf-8") as f:
    f.write("\n".join(new_lines))
' "$NAV_STEP_FILE" "$NAV_STEP_METHOD" "navigationbar_setting" "this_string_does_not_exist"
    fi

    SETUPWIZARD_ACTIVITY="smali/com/sec/android/app/SecSetupWizard/SecSetupWizardActivity.smali"
    if [ -f "$SETUPWIZARD_APK/$SETUPWIZARD_ACTIVITY" ]; then
        SETUPWIZARD_ACTIVITY_METHOD="$(awk '/^\.method/{method=$0} /"navigationbar_setting"/{print method; exit}' \
            "$SETUPWIZARD_APK/$SETUPWIZARD_ACTIVITY" | sed -E 's/^\.method ([^ ]+ )*//')"
        python3 -c '
import sys
filepath, method_sig, target, rep = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
with open(filepath, "r", encoding="utf-8") as f:
    lines = f.read().split("\n")
new_lines, in_m = [], False
for line in lines:
    if line.strip().startswith(".method") and method_sig in line:
        in_m = True
    elif line.strip() == ".end method":
        in_m = False
    if in_m:
        line = line.replace(target, rep)
    new_lines.append(line)
with open(filepath, "w", encoding="utf-8") as f:
    f.write("\n".join(new_lines))
' "$SETUPWIZARD_APK/$SETUPWIZARD_ACTIVITY" "$SETUPWIZARD_ACTIVITY_METHOD" "navigationbar_setting" "this_string_does_not_exist"
    fi

    if [ -f "$WORK_TMP/d/res/values/arrays.xml" ]; then
        sed -i "/omcagent/d" "$WORK_TMP/d/res/values/arrays.xml"
    fi

    local SETUPWIZARD_PUBLIC="$SETUPWIZARD_APK/res/values/public.xml"
    if [ -f "$SETUPWIZARD_PUBLIC" ]; then
        if ! grep -q 'name="suw_ic_unica"' "$SETUPWIZARD_PUBLIC"; then
            LAST_DRAWABLE_ID="$(grep '<public type="drawable"' "$SETUPWIZARD_PUBLIC" \
                | tail -n 1 | sed -n 's/.* id="\(0x[0-9a-fA-F]*\)".*/\1/p')"
            DISCLAIMER_ICON_ID="$(printf '0x%08x' "$((LAST_DRAWABLE_ID + 1))")"
            awk -v entry="    <public type=\"drawable\" name=\"suw_ic_unica\" id=\"$DISCLAIMER_ICON_ID\" />" '
                !inserted && /<public type="id"/ { print entry; inserted = 1 }
                { print }
            ' "$SETUPWIZARD_PUBLIC" > "$SETUPWIZARD_PUBLIC.tmp"
            mv "$SETUPWIZARD_PUBLIC.tmp" "$SETUPWIZARD_PUBLIC"
        else
            DISCLAIMER_ICON_ID="$(sed -n 's/.*name="suw_ic_unica" id="\(0x[0-9a-fA-F]*\)".*/\1/p' "$SETUPWIZARD_PUBLIC")"
        fi

        if ! grep -q 'name="disclaimer_unica_description"' "$SETUPWIZARD_PUBLIC"; then
            LAST_STRING_ID="$(grep '<public type="string"' "$SETUPWIZARD_PUBLIC" \
                | tail -n 1 | sed -n 's/.* id="\(0x[0-9a-fA-F]*\)".*/\1/p')"
            DISCLAIMER_STRING_ID="$(printf '0x%08x' "$((LAST_STRING_ID + 1))")"
            awk -v entry="    <public type=\"string\" name=\"disclaimer_unica_description\" id=\"$DISCLAIMER_STRING_ID\" />" '
                !inserted && /<public type="style"/ { print entry; inserted = 1 }
                { print }
            ' "$SETUPWIZARD_PUBLIC" > "$SETUPWIZARD_PUBLIC.tmp"
            mv "$SETUPWIZARD_PUBLIC.tmp" "$SETUPWIZARD_PUBLIC"
        else
            DISCLAIMER_STRING_ID="$(sed -n 's/.*name="disclaimer_unica_description" id="\(0x[0-9a-fA-F]*\)".*/\1/p' "$SETUPWIZARD_PUBLIC")"
        fi

        DISCLAIMER_STEP_FILE="$(find "$SETUPWIZARD_APK" -type f -name '*.smali' \
            -exec grep -lF '"disclaimer"' {} + 2>/dev/null | sed -n '1p')" || true

        if [ -n "${DISCLAIMER_STEP_FILE:-}" ]; then
            DISCLAIMER_STEP_METHOD="$(awk '/^\.method/{method=$0} /"disclaimer"/{print method; exit}' \
                "$DISCLAIMER_STEP_FILE" | sed -E 's/^\.method ([^ ]+ )*//')"
            python3 -c '
import sys
filepath, method_sig, target, rep = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
with open(filepath, "r", encoding="utf-8") as f:
    lines = f.read().split("\n")
new_lines, in_m = [], False
for line in lines:
    if line.strip().startswith(".method") and method_sig in line:
        in_m = True
    elif line.strip() == ".end method":
        in_m = False
    if in_m:
        line = line.replace(target, rep)
    new_lines.append(line)
with open(filepath, "w", encoding="utf-8") as f:
    f.write("\n".join(new_lines))
' "$DISCLAIMER_STEP_FILE" "$DISCLAIMER_STEP_METHOD" "disclaimer" "this_string_does_not_exist"
        fi

        DISCLAIMER_ACTIVITY="$(find "$SETUPWIZARD_APK" -type f -name 'DisclaimerActivity.smali' | sed -n '1p')"
        if [ -n "${DISCLAIMER_ACTIVITY:-}" ] && [ -f "$DISCLAIMER_ACTIVITY" ]; then
            DISCLAIMER_BASE_CLASS="$(sed -n 's/^\.super //p' "$DISCLAIMER_ACTIVITY" | sed -n '1p')"
            DISCLAIMER_BASE_SMALI="$SETUPWIZARD_APK/smali/${DISCLAIMER_BASE_CLASS#L}"
            DISCLAIMER_BASE_SMALI="${DISCLAIMER_BASE_SMALI%;}.smali"
            DISCLAIMER_ICON_METHOD="$(sed -n -E 's/^\.method .* ([^ ]+)\(Landroid\/graphics\/drawable\/Drawable;\)V$/\1/p' \
                "$DISCLAIMER_BASE_SMALI" | sed -n '1p')"

            if [ -n "${DISCLAIMER_ICON_METHOD:-}" ]; then
                awk -v icon_id="$DISCLAIMER_ICON_ID" -v string_id="$DISCLAIMER_STRING_ID" \
                    -v base_class="$DISCLAIMER_BASE_CLASS" -v icon_method="$DISCLAIMER_ICON_METHOD" '
                    /^\.method .* onCreate\(Landroid\/os\/Bundle;\)V$/ { in_on_create = 1 }
                    in_on_create && !icon_added && /->setContentView\(I\)V$/ {
                        print
                        print ""
                        print "    const p1, " icon_id
                        print ""
                        print "    invoke-virtual {p0, p1}, Landroid/content/Context;->getDrawable(I)Landroid/graphics/drawable/Drawable;"
                        print ""
                        print "    move-result-object p1"
                        print ""
                        print "    invoke-virtual {p0, p1}, " base_class "->" icon_method "(Landroid/graphics/drawable/Drawable;)V"
                        icon_added = 1
                        next
                    }
                    in_on_create && /check-cast p1, Landroid\/widget\/TextView;/ {
                        print
                        print ""
                        print "    const v0, " string_id
                        print ""
                        print "    invoke-virtual {p0, v0}, Landroid/content/Context;->getString(I)Ljava/lang/String;"
                        print ""
                        print "    move-result-object p0"
                        print ""
                        print "    invoke-virtual {p1, p0}, Landroid/widget/TextView;->setText(Ljava/lang/CharSequence;)V"
                        print ""
                        print "    return-void"
                        replace_tail = 1
                        next
                    }
                    replace_tail && /^\.end method$/ {
                        print
                        replace_tail = 0
                        in_on_create = 0
                        next
                    }
                    replace_tail { next }
                    { print }
                ' "$DISCLAIMER_ACTIVITY" > "$DISCLAIMER_ACTIVITY.tmp"
                mv "$DISCLAIMER_ACTIVITY.tmp" "$DISCLAIMER_ACTIVITY"
            fi
        fi
    fi

    echo "Rebuilding SetupWizard APK..."
    _RUN_APKTOOL_QT b -p "$FW_DIR" -o "$OUT_APK" "$WORK_TMP/d"
    _SIGN_APK_QT "$OUT_APK" || { rm -rf "$WORK_TMP"; return 1; }
    cp -f "$OUT_APK" "$INPUT_APK"

    rm -rf "$WORK_TMP"
    echo "Done patching extracted SetupWizard APK: $INPUT_APK"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    if [ "$#" -eq 0 ]; then
        echo "Usage: $0 <FUNCTION> [ARGS...]"
        echo "Functions: PATCH_SEC_SETUPWIZARD"
        exit 1
    fi
    "$@"
fi
