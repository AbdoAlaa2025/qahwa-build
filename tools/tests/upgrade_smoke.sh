#!/usr/bin/env bash
# اختبار ترقية حقيقي من جوّه التطبيق.
# جودوت بترسم واجهتها بنفسها، فـuiautomator مش شايف الزراير — كل الأدلة من لوج التطبيق:
#   UPDATE_FOUND  → الديالوج اتعرض
#   UPDATE_UI     → موضع زر «حدّث الآن» الحقيقي
#   UPDATE_TAP    → الدوسة وصلت للزر
#   Installer.install start / FAILED → نتيجة تسليم الملف لمثبّت النظام
# وبعدها versionCode من الجهاز.
set -uo pipefail
OLD_URL="${OLD_APK_URL:?OLD_APK_URL مطلوب}"
PKG="com.aladdinadv.qahwetmasryeen"
OUT="${OUT_DIR:-/tmp/upgrade-shots}"
EXPECT_CODE="${EXPECT_VERSION_CODE:-}"
mkdir -p "$OUT"
: > "$OUT/upgrade.log"

say() { echo "$@" | tee -a "$OUT/upgrade.log"; }
shot() { adb exec-out screencap -p > "$OUT/$1" 2>/dev/null || true; }
logcat_has() { adb logcat -d 2>/dev/null | grep -q "$1"; }
logcat_get() { adb logcat -d 2>/dev/null | grep "$1" | tail -1; }
focus() { adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus; }

say "— تثبيت النسخة القديمة"
adb logcat -c >/dev/null 2>&1
adb install -r -g /tmp/old.apk || { say "FAIL: تثبيت النسخة القديمة فشل"; exit 1; }
adb shell am force-stop "$PKG" >/dev/null 2>&1
adb shell am start -n "$PKG/com.godot.game.GodotAppLauncher" >/dev/null 2>&1

say "— استنى UPDATE_FOUND (ديالوج التحديث اتعرض)"
found=0
for i in $(seq 1 24); do
	sleep 5
	if logcat_has "UPDATE_FOUND"; then found=1; say "$(logcat_get UPDATE_FOUND)"; break; fi
done
if [ "$found" != "1" ]; then
	say "FAIL: الديالوج ما اتعرضش — مفيش UPDATE_FOUND في اللوج"
	adb logcat -d 2>/dev/null | grep -iE "QahwaUpdate|Updater|update" | tail -15 | tee -a "$OUT/upgrade.log"
	shot 0_no_dialog.png
	exit 1
fi
shot 1_update_dialog.png

say "— استنى UPDATE_UI (موضع زر «حدّث الآن»)"
ui=0
for i in $(seq 1 12); do
	sleep 2
	line="$(logcat_get 'UPDATE_UI now=')"
	if [ -n "$line" ]; then ui=1; say "$line"; break; fi
done
if [ "$ui" != "1" ]; then say "FAIL: مفيش UPDATE_UI — الزر ماترسمش"; shot 1b_no_ui.png; exit 1; fi
COORDS=$(echo "$line" | sed -n 's/.*now=\([0-9]*\),\([0-9]*\),\([0-9]*\),\([0-9]*\).*/\1 \2 \3 \4/p')
read -r X Y W H <<< "$COORDS"
CX=$((X + W / 2)); CY=$((Y + H / 2))
say "— دوس «حدّث الآن» عند $CX,$CY (مستطيل $X,$Y,$W,$H)"
adb shell input tap "$CX" "$CY"

say "— استنى الدوسة توصل للزر (UPDATE_TAP)"
tapped=0
for i in $(seq 1 10); do
	sleep 2
	if logcat_has "UPDATE_TAP"; then tapped=1; say "$(logcat_get UPDATE_TAP)"; break; fi
done
[ "$tapped" = "1" ] || { say "FAIL: الدوسة ما وصلتش للزر — الإحداثيات غلط"; shot 2_no_tap.png; exit 1; }
sleep 5; shot 2_downloading.png

say "— استنى نتيجة التسليم للمثبّت (Installer.install)"
result=""
for i in $(seq 1 60); do
	sleep 5
	if logcat_has "Installer.install FAILED"; then result="failed"; say "$(logcat_get 'Installer.install FAILED')"; break; fi
	if logcat_has "Installer.install start"; then result="started"; say "$(logcat_get 'Installer.install start')"; break; fi
done
if [ "$result" = "failed" ]; then
	say "FAIL: Installer.install رما استثناء — السبب في السطر اللي فوق"
	shot 3_install_failed.png
	exit 1
fi
[ "$result" = "started" ] || { say "FAIL: التنزيل ما خلصش خلال ٥ دقايق"; adb logcat -d | grep -i "updater\|download" | tail -10 | tee -a "$OUT/upgrade.log"; shot 3_no_install.png; exit 1; }

say "— شاشة التثبيت بتاعة النظام"
inst=0
for i in $(seq 1 12); do
	sleep 3
	f="$(focus)"
	case "$f" in *ackageinstaller*|*permissioncontroller*) inst=1; say "installer focus: $f"; break ;; esac
done
shot 3_installer.png
[ "$inst" = "1" ] || say "WARN: شاشة التثبيت مش في الفوكس — focus=$(focus)"

say "— استنى التثبيت يخلص واقرا versionCode من الجهاز"
for i in $(seq 1 24); do
	sleep 5
	code=$(adb shell dumpsys package "$PKG" 2>/dev/null | grep -m1 versionCode | tr -dc '0-9')
	if [ -n "$EXPECT_CODE" ] && [ "$code" = "$EXPECT_CODE" ]; then
		say "UPGRADE_OK: versionCode=$code"
		shot 4_after_install.png
		exit 0
	fi
done
say "FAIL: التطبيق ماتحدّثش — آخر versionCode=$code (المطلوب $EXPECT_CODE)"
adb logcat -d 2>/dev/null | grep -iE "QahwaUpdate|installApk|Installer|PackageInstaller" | tail -20 | tee -a "$OUT/upgrade.log"
shot 4_after_install.png
exit 1
