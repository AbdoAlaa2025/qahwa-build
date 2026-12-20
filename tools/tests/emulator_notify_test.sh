#!/usr/bin/env bash
# اختبار الإشعار على محاكي حقيقي: (أ) الإذن ممنوح → إشعار، (ب) مرفوض → صامت، (ج) اللعبة تفتح.
set -uo pipefail
PKG=com.aladdinadv.qahwetmasryeen
RCV=$PKG/$PKG.updater.UpdateCheckReceiver
SHOT="${GITHUB_WORKSPACE:-/tmp}/notif.png"

has_notif() { adb shell dumpsys notification --noredact | grep -q "pkg=$PKG"; }

echo "===== install ====="
adb install -r /tmp/qahwa-test.apk

echo "===== case A: permission granted ====="
adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS || true
# التطبيق متثبت جديد = stopped؛ بنفتحه مرة، وبنبعت البرودكاست بفلاج INCLUDE_STOPPED كمان.
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
for i in $(seq 1 15); do adb shell pidof "$PKG" >/dev/null 2>&1 && break; sleep 2; done
adb logcat -c || true
OK=0
for try in 1 2 3; do
  adb shell am broadcast -f 32 -a "$PKG.UPDATE_CHECK" -n "$RCV" || true
  sleep 12
  if has_notif; then echo "try $try: notification present"; OK=1; break; fi
  echo "try $try: not yet"
done
echo "===== permission state ====="
adb shell dumpsys package "$PKG" | grep -i POST_NOTIFICATIONS || true
echo "===== LOGCAT ====="
adb logcat -d | grep -aiE "qahwa|UpdateNotifier|UpdateCheck|AndroidRuntime|Stub!" | tail -60 || true
adb shell dumpsys notification --noredact | grep -A4 "$PKG" || true
if [ "$OK" -eq 1 ]; then echo "A_NOTIFICATION_OK"; else echo "A_NOTIFICATION_MISSING"; exit 1; fi

adb shell cmd statusbar expand-notifications || true
sleep 3
adb exec-out screencap -p > "$SHOT" || true
ls -l "$SHOT" || true

echo "===== case B: permission denied ====="
adb shell pm revoke "$PKG" android.permission.POST_NOTIFICATIONS || true
adb shell cmd notification cancel_all >/dev/null 2>&1 || true
adb shell am force-stop "$PKG" || true
adb shell am broadcast -f 32 -a "$PKG.UPDATE_CHECK" -n "$RCV" || true
sleep 10
if has_notif; then echo "B_UNEXPECTED_NOTIFICATION"; exit 1; else echo "B_SILENT_OK"; fi

echo "===== case C: app opens, no crash ====="
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1 || true
sleep 8
if adb shell pidof "$PKG" >/dev/null 2>&1; then echo "C_APP_RUNNING"; else echo "C_APP_CRASHED"; exit 1; fi
