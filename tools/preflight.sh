#!/bin/bash
# بوابة قبل أي بناء أو شحن: فحص مفاتيح التخطيط + كل الاختبارات.
# أي FAIL هنا يوقف البناء — مفيش شحن بحاجة مش متأكدين إنها شغالة.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/tmp/toolchain/godot/Godot_v4.8-stable_linux.x86_64}"
fail=0

echo "== 1/2 فحص التخطيط =="
out=$(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . tests/layout_audit.tscn 2>&1)
echo "$out" | grep -E "TOPKEY|DOOR |ITEMKEYS|COUNTS|POSTER |AUDIT"
if ! echo "$out" | grep -q "AUDIT RESULT: OK"; then
	echo "PREFLIGHT FAIL: layout_audit"
	fail=1
fi

echo "== 2/2 الاختبارات =="
tout=$(timeout 150 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --headless tests/test_runner.tscn 2>&1)
echo "$tout" | grep -E "SUMMARY|RESULT:"
if ! echo "$tout" | grep -q "RESULT: PASS"; then
	echo "PREFLIGHT FAIL: test_runner"
	fail=1
fi

if [ "$fail" -ne 0 ]; then
	echo "PREFLIGHT: STOP — مفيش بناء"
	exit 1
fi
echo "PREFLIGHT: OK — البناء مسموح"
