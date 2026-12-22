#!/usr/bin/env bash
# اختبار الترقية: تثبيت نسخة قديمة ثم الترقية من جوّه التطبيق.
# بيتنادى من upgrade-test.yml بسطر واحد — عشان الـscript block ما يتنفذش سطر سطر بـsh.
set -uo pipefail
OLD_URL="${1:?old_apk_url مطلوب}"
EXPECT="${2:?expect_version_code مطلوب}"
export PATH="$PATH:${ANDROID_HOME:-/usr/local/lib/android/sdk}/platform-tools:${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}/platform-tools"
command -v adb || { echo "FAIL: adb مش موجود في PATH"; exit 1; }
adb wait-for-device
# استنى الإقلاع يكتمل، وصحّي الشاشة وخليها مولعة — الشاشة السودة معناها مفيش لعبة ظاهرة
for i in $(seq 1 60); do
  [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break
  sleep 5
done
adb shell svc power stayon true >/dev/null 2>&1 || true
adb shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1 || true
adb shell wm dismiss-keyguard >/dev/null 2>&1 || true
adb shell input keyevent 82 >/dev/null 2>&1 || true
echo "boot_completed=$(adb shell getprop sys.boot_completed | tr -d '\r')"
adb shell settings put global hide_error_dialogs 1 >/dev/null 2>&1 || true
adb shell settings put global anr_show_background 0 >/dev/null 2>&1 || true
adb shell settings put secure user_setup_complete 1 >/dev/null 2>&1 || true
adb shell settings put global device_provisioned 1 >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.google.android.apps.nexuslauncher >/dev/null 2>&1 || true
adb shell pm disable-user --user 0 com.android.launcher3 >/dev/null 2>&1 || true
curl -fsSL -o /tmp/old.apk "$OLD_URL" || { echo "FAIL: تنزيل النسخة القديمة فشل"; exit 1; }
ls -l /tmp/old.apk
OLD_APK_URL="$OLD_URL" EXPECT_VERSION_CODE="$EXPECT" OUT_DIR="$PWD/upgrade-shots" \
  bash tools/tests/upgrade_smoke.sh
