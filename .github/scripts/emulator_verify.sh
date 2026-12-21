#!/usr/bin/env bash
# التحقق على المحاكي من الـAPK المنشور نفسه.
# الدليل مش كلمة success: versionCode من الجهاز + ui.xml + focus + serve-log + اللقطات.
set -uo pipefail
APK_URL="${1:?apk_url مطلوب}"
PKG="com.aladdinadv.qahwetmasryeen"
SHOTS="$PWD/shots"
mkdir -p "$SHOTS"

# مفيش tee على فحص: كود الخروج الحقيقي هو اللي يوقف الرن، مش نجاح tee
APK_URL="$APK_URL" OUT_DIR="$SHOTS" bash tools/tests/emulator_smoke.sh > "$SHOTS/smoke.log" 2>&1
rc=$?
echo "smoke_rc=$rc" >> "$SHOTS/smoke.log"
cat "$SHOTS/smoke.log"

echo "— اللي متثبت على الجهاز فعلاً"
adb shell dumpsys package "$PKG" 2>/dev/null | grep -E "versionName|versionCode" | head -4 > "$SHOTS/installed-version.txt"
adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus > "$SHOTS/focus.txt"
adb logcat -d 2>/dev/null | grep -E "HUD_MONEY|HUD_STARS|LOADER_DONE|SERVE gold" | tail -40 > "$SHOTS/serve-log.txt"
cat "$SHOTS/installed-version.txt" "$SHOTS/focus.txt"
grep -q "versionCode=" "$SHOTS/installed-version.txt" || { echo "FAIL: مفيش versionCode من الجهاز"; exit 1; }
grep -q "com.aladdinadv.qahwetmasryeen" "$SHOTS/focus.txt" || { echo "FAIL: الـfocus مش على اللعبة"; exit 1; }

exit "$rc"
