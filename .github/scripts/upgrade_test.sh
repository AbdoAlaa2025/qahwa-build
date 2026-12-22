#!/usr/bin/env bash
# فحص مسار التحديث على الجهاز — كله من اللوج، مفيش uiautomator
# (جودوت بترسم بنفسها، فمفيش عناصر أندرويد تتقرا).
# العلم ملف: <external files>/qahwa-selftest.txt  (لينك · sha · حجم)
# التطبيق بيعرض كارت التحديث وبعد ثانيتين بينادي نفس دالة زر «حدّث الآن».
set -uo pipefail
APK_URL_IN="${1:?apk_url مطلوب}"
EXPECT_LINE="${2:-install: VIEW intent handed}"
PKG="com.aladdinadv.qahwetmasryeen"
OUT="${OUT_DIR:-/tmp/upgrade-shots}"
mkdir -p "$OUT"
say() { echo "$@" | tee -a "$OUT/upgrade.log"; }
dump_full() {
	adb logcat -d > "$OUT/logcat-full.txt" 2>/dev/null || true
	say "— آخر ٤٠ سطر من ActivityManager/AndroidRuntime/DEBUG/libc:"
	adb logcat -d 2>/dev/null | grep -iE "ActivityManager|AndroidRuntime|DEBUG|libc|FATAL|died|signal" | tail -40 | tee -a "$OUT/upgrade.log" || true
}
shot() { adb exec-out screencap -p > "$OUT/$1" 2>/dev/null || true; }

adb wait-for-device
for i in $(seq 1 60); do
  [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
  sleep 5
done
adb shell svc power stayon true >/dev/null 2>&1 || true
adb shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1 || true
adb shell wm dismiss-keyguard >/dev/null 2>&1 || true
say "boot_completed=$(adb shell getprop sys.boot_completed | tr -d '\r')"

say "— تنزيل الـAPK اللي فيه الفحص الذاتي وتثبيته"
curl -fsSL -o /tmp/app.apk "$APK_URL_IN" || { say "FAIL: تنزيل الـAPK فشل"; exit 1; }
ls -l /tmp/app.apk | tee -a "$OUT/upgrade.log"
adb logcat -c >/dev/null 2>&1
adb install -r -g /tmp/app.apk || { say "FAIL: التثبيت فشل"; exit 1; }
# صلاحية «تثبيت من مصادر غير معروفة»: من غيرها التطبيق بيفتح الإعدادات بدل المثبّت،
# والفحص هنا للتثبيت نفسه — فالصلاحية بتتفتح للأداة مش للاعب
adb shell appops set com.aladdinadv.qahwetmasryeen REQUEST_INSTALL_PACKAGES allow || say "WARN: appops grant failed"

say "— تنزيل نفس الـAPK محليًا لحساب sha وحجم الملف"
curl -fsSL -o /tmp/selftest-target.apk "$APK_URL_IN" || { say "FAIL: تنزيل ملف الاختبار فشل"; exit 1; }
SHA=$(sha256sum /tmp/selftest-target.apk | cut -d' ' -f1)
SIZE=$(stat -c%s /tmp/selftest-target.apk)
say "target sha=${SHA:0:16} size=$SIZE"

EXT="/sdcard/Android/data/$PKG/files"
adb shell mkdir -p "$EXT" >/dev/null 2>&1 || true
printf '%s\n%s\n%s\n' "$APK_URL_IN" "$SHA" "$SIZE" > /tmp/qahwa-selftest.txt
adb push /tmp/qahwa-selftest.txt "$EXT/qahwa-selftest.txt" || { say "FAIL: push العلم فشل"; exit 1; }
adb shell run-as "$PKG" ls >/dev/null 2>&1 || true

say "— تشغيل اللعبة"
adb shell am force-stop "$PKG" >/dev/null 2>&1
adb shell am start -n "$PKG/com.godot.game.GodotAppLauncher" >/dev/null 2>&1

say "— استنى سطر selftest: armed"
armed=0
for i in $(seq 1 24); do
	sleep 5
	if adb logcat -d 2>/dev/null | grep -q "selftest: armed"; then armed=1; say "$(adb logcat -d | grep 'selftest: armed' | tail -1)"; break; fi
done
[ "$armed" = "1" ] || { say "FAIL: التطبيق ماقراش ملف الفحص"; adb logcat -d | grep -iE "godot|selftest" | tail -10 | tee -a "$OUT/upgrade.log"; shot 0_no_selftest.png; exit 1; }

say "— استنى سطر التثبيت (install:)"
got=""
for i in $(seq 1 60); do
	sleep 5
	# بنستثني سطر الجدولة (install: schedule) — ده بيتكتب أول ما اللعبة تفتح ومش سطر التثبيت
	line=$(adb logcat -d 2>/dev/null | grep "install: " | grep -v "install: begin" | grep -v "install: schedule" | tail -1)
	if [ -n "$line" ]; then got="$line"; break; fi
done
say "install-line: ${got:-<none>}"
shot 1_after_install_call.png

if [ -z "$got" ]; then
	say "FAIL: مفيش أي سطر install: — المسار ماتناداش"
	dump_full
	exit 1
fi
case "$got" in
	*"$EXPECT_LINE"*) say "SELFTEST_OK: $EXPECT_LINE" ;;
	*) say "FAIL: السطر مش متوقع — متوقع '$EXPECT_LINE'"; exit 1 ;;
esac

say "— الفوكس على شاشة التثبيت؟"
inst=0
for i in $(seq 1 10); do
	sleep 3
	f=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)
	case "$f" in *ackageinstaller*|*permissioncontroller*) inst=1; say "installer focus: $f"; break ;; esac
done
shot 2_installer.png
if [ "$inst" = "1" ]; then say "INSTALLER_OPENED: شاشة التثبيت بتاعة النظام فتحت"; else say "WARN: شاشة التثبيت مش في الفوكس — focus=$(adb shell dumpsys window | grep -m1 mCurrentFocus)"; fi
say "DONE"
