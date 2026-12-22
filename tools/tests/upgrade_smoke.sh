#!/usr/bin/env bash
# اختبار ترقية حقيقي: تثبيت نسخة قديمة، نخلي التطبيق يلاقي الجديدة في الفيد،
# ندوس «تحديث» جوّه اللعبة، ونتأكد إن شاشة التثبيت بتاعة النظام فتحت والتطبيق اتحدّث.
# الهدف: نثبت إن زر التحديث بيفتح شاشة التثبيت فعلًا (كان الـauthority غلط والاستثناء مبلوع).
set -uo pipefail

OLD_URL="${OLD_APK_URL:?OLD_APK_URL مطلوب}"
PKG="com.aladdinadv.qahwetmasryeen"
OUT="${OUT_DIR:-/tmp/upgrade-shots}"
mkdir -p "$OUT"
EXPECT_CODE="${EXPECT_VERSION_CODE:-}"

shot() { adb exec-out screencap -p > "$OUT/$1" 2>/dev/null || true; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb shell cat /sdcard/ui.xml 2>/dev/null; }

# بيدوّر على نص في ui.xml ويدوس في نص العنصر. بيرجع 0 لو داس.
tap_text() {
	local want="$1"
	dump > "$OUT/ui_now.xml"
	python3 - "$OUT/ui_now.xml" "$want" <<'PY'
import re, subprocess, sys
xml, want = sys.argv[1], sys.argv[2]
try:
    data = open(xml, encoding='utf-8').read()
except Exception:
    sys.exit(2)
for m in re.finditer(r'<node[^>]*>', data):
    tag = m.group(0)
    t = re.search(r'text="([^"]*)"', tag)
    if not t:
        continue
    got = t.group(1).strip()
    if got != want:          # مطابقة كاملة: «تحديث» موجودة جوه «التأكد من التحديث»
        continue
    b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
    if not b:
        continue
    x1, y1, x2, y2 = map(int, b.groups())
    cx, cy = (x1 + x2) // 2, (y1 + y2) // 2
    print("tap '%s' at %d,%d (bounds %d,%d-%d,%d)" % (want, cx, cy, x1, y1, x2, y2))
    subprocess.run(["adb", "shell", "input", "tap", str(cx), str(cy)], check=False)
    sys.exit(0)
print("NOT FOUND: %s" % want)
sys.exit(1)
PY
}

focus() { adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus; }

echo "— تثبيت النسخة القديمة"
adb install -r -g /tmp/old.apk || { echo "FAIL: تثبيت النسخة القديمة فشل"; exit 1; }
adb shell am force-stop "$PKG" >/dev/null 2>&1
adb shell am start -n "$PKG/com.godot.game.GodotAppLauncher" >/dev/null 2>&1

echo "— استنى ديالوج التحديث يظهر (من غير sleep أعمى)"
seen=0
for i in $(seq 1 24); do
	sleep 5
	if dump | grep -q "في تحديث جديد"; then seen=1; echo "dialog seen after $((i*5))s"; break; fi
done
[ "$seen" = "1" ] || { echo "FAIL: ديالوج التحديث مظهرش — التطبيق مش شايف نسخة أحدث في الفيد"; shot 0_no_dialog.png; exit 1; }
shot 1_update_dialog.png

echo "— دوس «حدّث الآن» جوّه اللعبة"
tap_text "حدّث الآن" || { echo "FAIL: مفيش زر «حدّث الآن» في الـui"; cp "$OUT/ui_now.xml" "$OUT/ui_fail.xml"; shot 1b_no_button.png; exit 1; }
sleep 5; shot 2_downloading.png
# نستنى التنزيل والتحقق يخلصوا (46 ميجا على محاكي)
for i in $(seq 1 36); do
	sleep 5
	if dump | grep -q "التحديث جاهز للتثبيت"; then echo "ready after $((i*5))s"; break; fi
done
shot 2b_ready.png

echo "— استنى شاشة التثبيت بتاعة النظام"
inst=0
for i in $(seq 1 30); do
	sleep 5
	f="$(focus)"
	case "$f" in
		*packageinstaller*|*PackageInstaller*|*permissioncontroller*)
			inst=1; echo "installer focus: $f"; break ;;
	esac
done
if [ "$inst" != "1" ]; then
	echo "FAIL: شاشة التثبيت مفتحتش — focus=$(focus)"
	adb logcat -d 2>/dev/null | grep -E "QahwaUpdate|installApk" | tail -15
	shot 3_no_installer.png
	exit 1
fi
shot 3_installer.png

echo "— دوس تثبيت/تحديث في شاشة النظام"
tap_text "تحديث" || tap_text "تثبيت" || tap_text "تحديث التطبيق" || tap_text "Install" || tap_text "Update" || true
for i in $(seq 1 18); do
	sleep 5
	code=$(adb shell dumpsys package "$PKG" 2>/dev/null | grep -m1 versionCode | tr -dc '0-9')
	echo "installed versionCode=$code"
	if [ -n "$EXPECT_CODE" ] && [ "$code" = "$EXPECT_CODE" ]; then
		echo "UPGRADE_OK: التطبيق بقى vc$code"
		shot 4_after_install.png
		exit 0
	fi
done
echo "FAIL: التطبيق ماتحدّثش — آخر versionCode=$code (المطلوب $EXPECT_CODE)"
adb logcat -d 2>/dev/null | grep -E "QahwaUpdate|installApk|PackageInstaller" | tail -20
shot 4_after_install.png
exit 1
