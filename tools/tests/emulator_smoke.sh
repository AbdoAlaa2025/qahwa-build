#!/usr/bin/env bash
# اختبار دخان على محاكي أندرويد: بينزّل الـAPK المنشور، يركّبه، يفتحه، وبيوصل للكافيه.
# بيسيب ٤ لقطات في /tmp/smoke-shots: لودينج أولى · قائمة · لودينج جرافيك · كافيه.
set -uo pipefail

URL="${APK_URL:?APK_URL مطلوب}"
PKG="com.aladdinadv.qahwetmasryeen"
# لازم الـalias المصدَّر (GodotApp مش exported → Permission Denial)
ACT="$PKG/com.godot.game.GodotAppLauncher"
OUT="${OUT_DIR:-/tmp/smoke-shots}"
mkdir -p "$OUT"

png_size() {
	python3 - "$1" <<'PY'
import struct, sys
d = open(sys.argv[1], 'rb').read(33)
w, h = struct.unpack('>II', d[16:24])
print(w, h)
PY
}

shot() {
	local name="$1"
	adb exec-out screencap -p > "$OUT/$name" 2>/dev/null
	local md5
	md5=$(md5sum "$OUT/$name" | cut -d' ' -f1)
	local size
	size=$(stat -c%s "$OUT/$name")
	echo "SHOT $name md5=$md5 bytes=$size"
}

focus() {
	adb shell dumpsys window 2>/dev/null | grep -m1 "mCurrentFocus" || echo "focus: ?"
}

tap_ratio() {
	local x y
	x=$(python3 -c "print(int(float('$1') * $SW))")
	y=$(python3 -c "print(int(float('$2') * $SH))")
	adb shell input tap "$x" "$y"
	echo "tap $1,$2 -> $x,$y"
}

echo "— استنى المحاكي يخلص إقلاع"
adb wait-for-device
for i in $(seq 1 60); do
	booted=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d "\r")
	[ "$booted" = "1" ] && { echo "booted after $((i*5))s"; break; }
	sleep 5
done

echo "— تنزيل الـAPK المنشور"
code=$(curl -sIL -o /dev/null -w "%{http_code}" "$URL")
echo "HEAD $code"
curl -fsSL --retry 5 --retry-delay 3 -o /tmp/app.apk "$URL" || { echo "FAIL: التنزيل فشل (HEAD $code)"; curl -sI "$URL" | head -5; exit 1; }
ls -l /tmp/app.apk
sha256sum /tmp/app.apk

echo "— التركيب"
adb install -r -g /tmp/app.apk || { echo "FAIL: التركيب فشل"; exit 1; }
adb shell am force-stop "$PKG" >/dev/null 2>&1
# اللانشر بيعمل ANR وياكل اللمس على المحاكي البطيء
adb shell pm disable-user --user 0 com.google.android.apps.nexuslauncher >/dev/null 2>&1
adb shell pm disable-user --user 0 com.android.launcher3 >/dev/null 2>&1

echo "— استنى اللانشر يبقى جاهز فعلًا (مش بس boot_completed)"
# دايالوجات «التطبيق مش بيستجيب» بتاخد الفوكس وتاكل الدوسات — تتقفل من الأصل
adb shell settings put global hide_error_dialogs 1 >/dev/null 2>&1
adb shell settings put global anr_show_background 0 >/dev/null 2>&1
adb shell settings put global device_provisioned 1 >/dev/null 2>&1
adb shell settings put secure user_setup_complete 1 >/dev/null 2>&1
adb shell settings put global window_animation_scale 0 >/dev/null 2>&1
adb shell input keyevent 82 >/dev/null 2>&1
adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME >/dev/null 2>&1
for i in $(seq 1 24); do
	f=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)
	case "$f" in
		*launcher*|*Launcher*|*NexusLauncher*) echo "launcher ready: $f"; break ;;
		*FallbackHome*) [ $((i % 12)) -eq 0 ] && adb shell am start -a android.intent.action.MAIN -c android.intent.category.HOME >/dev/null 2>&1 ;;
	esac
	sleep 5
done
adb shell wm size 1280x720 >/dev/null 2>&1
adb shell settings put system accelerometer_rotation 0 >/dev/null 2>&1
adb shell settings put system user_rotation 1 >/dev/null 2>&1
sleep 3

# خطّاف تشخيصي: نافذة التحديث تظهر من نفس البناء ده (ملف في user://) — من غير أي downgrade
if [ "${FORCE_UPDATE_DEMO:-}" = "1" ]; then
	echo "— عرض نافذة التحديث بخطّاف تشخيصي"
	adb root >/dev/null 2>&1
	sleep 3
	adb shell "mkdir -p /data/data/$PKG/files" >/dev/null 2>&1
	adb shell "cat > /data/data/$PKG/files/force_update.json" <<'JSON'
{"version_name":"0.9.9","version_code":999,"size":46398492,"apk_url":"https://example.invalid/qahwa-0.9.9.apk","sha256":"","notes_ar":"ده نص طويل قوي للتجربة: بنشوف هل النافذة بتفضل جوه الشاشة وزر «بعدين» بيفضل باين مهما طال الكلام. الشاشة الأولى بقت بتعرض التحديث من جواها، وبعدها الواجهة الرئيسية بالاسم والشكل، وبعدها تحميل الجرافيك، وبعدها اللعب. وده سطر زيادة عشان نطوّل النص أكتر ونختبر إن المحتوى بيتسكرول والأزرار ثابتة تحت. وسطر تالت كمان عشان نضمن إن النافذة مش هتكبر لحد ما الأزرار تخرج بره الكادر، وده اللي كان بيحصل قبل كده.","notes_en":"Long test notes for the update panel layout check."}
JSON
	adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$ACT" >/dev/null 2>&1
	sleep 22
	shot 0a_update_panel.png
	focus
	adb shell rm -f /data/data/$PKG/files/force_update.json >/dev/null 2>&1
	adb shell am force-stop "$PKG" >/dev/null 2>&1
	sleep 3
fi

echo "— التشغيل"
adb shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$ACT" >/dev/null 2>&1
launched=0
for i in $(seq 1 24); do
	f=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)
	case "$f" in
		*$PKG*) launched=1; echo "app focused: $f"; break ;;
	esac
	sleep 5
done
if [ "$launched" != "1" ]; then
	echo "FAIL: التطبيق مش في المقدمة — $f"
	adb logcat -d | grep -iE "godot|qahwetmasryeen" | tail -20
	shot 0_fail.png
	exit 1
fi
# شاشة البداية بتترسم بعد أول كام فريم — بناخد كذا لقطة عشان واحدة منهم تلقطها
sleep 2
shot 1_loading.png
sleep 2
shot 1b_loading.png
sleep 2
shot 1c_loading.png
focus

# شاشة التحميل الأولى بتاخد وقت على المحاكي (خطوات حقيقية + انتظار فيد التحديث)
sleep 18
shot 2_menu.png
focus

# إشعارات التحديث: لازم يكون فيه ألارم مسجّل للتطبيق، وإلا يعني صفر إشعارات للأبد
adb shell dumpsys alarm 2>/dev/null | grep -i "qahwetmasryeen" | head -5 > "$OUT/alarm.txt" || true
ALARM_LINES=$(wc -l < "$OUT/alarm.txt")
echo "update alarm lines: $ALARM_LINES"
if [ "$ALARM_LINES" -lt 1 ]; then
	echo "FAIL: مفيش ألارم فحص تحديث مسجّل للتطبيق — يعني مفيش إشعارات تحديث خالص"
	adb logcat -d 2>/dev/null | grep -E "QahwaUpdate" | tail -10 || true
	exit 1
fi
cat "$OUT/alarm.txt"

read -r SW SH < <(png_size "$OUT/2_menu.png")
echo "screen $SW x $SH"

# البروفايل: خانة الاسم + كراكتر + احفظ (النسب من كادر ١٢٨٠×٧٢٠ الفعلي)
tap_ratio 0.742 0.496
sleep 1.0
adb shell input text "Test"
sleep 0.8
tap_ratio 0.260 0.497
sleep 0.8
tap_ratio 0.174 0.497
sleep 1.2
shot 3_profile.png

# لعبة جديدة
before=$(md5sum "$OUT/3_profile.png" | cut -d' ' -f1)
tap_ratio 0.500 0.686
sleep 0.4
shot 4_gfx_loading.png
sleep 2.0
shot 4b_after_tap.png
after=$(md5sum "$OUT/4b_after_tap.png" | cut -d' ' -f1)
if [ "$before" = "$after" ]; then
	echo "tap on new game had no effect - trying the other spot"
	tap_ratio 0.500 0.780
	sleep 0.4
	shot 4_gfx_loading.png
	sleep 2.0
	shot 4b_after_tap.png
fi

sleep 12
shot 5_cafe.png
focus

# فقاعة الطلب المزدوج (0.10.4): بنجبر «راجل شغل» (max_dishes=2) بخطّاف تشخيصي
# في user:// — والعدّاد لازم يبان جنب صورة الطبق. الحالة دي مش بتيجي بالصدفة في الجولة.
echo "— الطلب المزدوج: بنجبر راجل شغل"
adb root >/dev/null 2>&1
sleep 3
adb logcat -c >/dev/null 2>&1
adb shell "mkdir -p /data/data/$PKG/files" >/dev/null 2>&1
adb shell "cat > /data/data/$PKG/files/qa_spawn.json" <<'JSON'
{"type":"businessman","delay_sec":2}
JSON
spawned=0
for i in $(seq 1 15); do
	if adb logcat -d 2>/dev/null | grep -q "QA_SPAWN OK"; then spawned=1; break; fi
	sleep 2
done
echo "qa_spawn=$spawned"
ordered=0
for i in $(seq 1 15); do
	if adb logcat -d 2>/dev/null | grep "QA_ORDER" | grep -q "dishes=2"; then ordered=1; break; fi
	sleep 2
done
echo "qa_double_order=$ordered"
adb logcat -d 2>/dev/null | grep -E "QA_SPAWN|QA_ORDER" | tail -6 > "$OUT/qa_double.txt" || true
cat "$OUT/qa_double.txt"
if [ "$spawned" != "1" ] || [ "$ordered" != "1" ]; then
	echo "FAIL: الزبون المزدوج ماوصلش لطلب فيه صنفين — العدّاد مش هيتشاف"
	exit 1
fi
sleep 1
shot 9a_double_start.png

# بند أول ٦٠ ثانية: كارت الطبق على الشريط تحت نص الشاشة — بنلمسه بإيد حقيقية
shot 7a_before_serve.png
adb shell uiautomator dump /sdcard/ui_before.xml >/dev/null 2>&1 && adb pull /sdcard/ui_before.xml "$OUT/ui_before.xml" >/dev/null 2>&1 || echo "ui_before: FAIL"
tap_ratio 0.500 0.655
sleep 1.2
shot 7b_after_serve.png
adb shell uiautomator dump /sdcard/ui_after.xml >/dev/null 2>&1 && adb pull /sdcard/ui_after.xml "$OUT/ui_after.xml" >/dev/null 2>&1 || echo "ui_after: FAIL"
sleep 10
shot 7c_after_paid.png
# بعد ما طبق يتقدّم: العدّاد لازم يبقى «١/٢» بدل «٠/٢»
shot 9b_double_after_serve.png

# السوق (0.10.2): بحث بالاسم + فلاتر — بنلمس أيقونة السوق في شريط الأيقونات تحت يمين
tap_ratio 0.400 0.910
sleep 2.5
shot 8_shop.png

# نفس البناء المنشور على مقاس تاني: 1600×720 (الشمال واليمين بيوسّعوا، والـHUD ثابت)
adb shell wm size 1600x720 >/dev/null 2>&1
sleep 5
shot 6_cafe_1600.png
adb shell wm size 1280x720 >/dev/null 2>&1
sleep 2

echo "— ملخص"
for f in "$OUT"/*.png; do
	echo "$(basename "$f") $(md5sum "$f" | cut -d' ' -f1) $(stat -c%s "$f")"
done
uniq_count=$(md5sum "$OUT"/*.png | cut -d' ' -f1 | sort -u | wc -l)
total=$(ls "$OUT"/*.png | wc -l)
echo "لقطات مختلفة: $uniq_count من $total"
if [ "$uniq_count" -lt 3 ]; then
	echo "FAIL: اللقطات متطابقة — الدوسات مش واصلة"
	exit 1
fi
echo "SMOKE_OK"
