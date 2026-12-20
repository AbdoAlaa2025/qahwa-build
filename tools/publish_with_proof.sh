#!/usr/bin/env bash
# النشر بالإثبات الكامل: تشغيل التستات + لوج عام + بصمة الـAPK + الحارس.
# الاستخدام: tools/publish_with_proof.sh <apk> <tag> <version_name> <version_code> [owner/repo]
set -euo pipefail

APK="${1:?apk}"; TAG="${2:?tag}"; VNAME="${3:?version_name}"; VCODE="${4:?version_code}"
REPO="${5:-AbdoAlaa2025/qahwa-releases}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-/tmp/publish-$TAG}"
mkdir -p "$OUT"

echo "— التستات (Godot headless)"
set +e
"${GODOT:-/tmp/toolchain/godot/Godot_v4.8-stable_linux.x86_64}" --headless --path "$ROOT" tests/test_runner.tscn > "$OUT/tests.log" 2>&1
RC=$?
set -e
tail -3 "$OUT/tests.log"
[ "$RC" -eq 0 ] || { echo "مرفوض: التستات فشلت rc=$RC"; exit 1; }
grep -q "RESULT: PASS" "$OUT/tests.log" || { echo "مرفوض: مفيش RESULT: PASS"; exit 1; }
grep -q "0 failed" "$OUT/tests.log" || { echo "مرفوض: فيه فشل"; exit 1; }

echo "— اختبار منطق التحديث (JVM على الفيد الحقيقي)"
export JAVA_HOME="${JAVA_HOME:-/tmp/toolchain/jdk17x}"
export PATH="$JAVA_HOME/bin:$PATH"
export ANDROID_HOME="${ANDROID_HOME:-/tmp/toolchain/android}"
bash "$ROOT/tools/tests/run_update_logic_test.sh" > "$OUT/logic.log" 2>&1 || { tail -20 "$OUT/logic.log"; echo "مرفوض: اختبار المنطق فشل"; exit 1; }
grep -q "LOGIC_OK" "$OUT/logic.log" || { echo "مرفوض: مفيش LOGIC_OK"; exit 1; }
cat "$OUT/tests.log" "$OUT/logic.log" > "$OUT/tests-full.log"

APK_SHA="$(sha256sum "$APK" | cut -d' ' -f1)"
APK_SIZE="$(stat -c%s "$APK")"
LOG_URL="https://github.com/$REPO/releases/download/$TAG/tests.log"
TESTS_CMD="godot --headless --path . tests/test_runner.tscn ; bash tools/tests/run_update_logic_test.sh"

echo "— الحارس + الرفع"
TESTS_RC=0 TESTS_CMD="$TESTS_CMD" APK_PATH="$APK" \
  bash /tmp/tools/publish_apk.sh "$APK" "$TAG" "$REPO"

echo "— رفع اللوج العام + إثبات كامل (proof.json واحد، فيه اللوج والبصمة)"
cp "$OUT/tests-full.log" "$OUT/tests.log"
gh release upload "$TAG" "$OUT/tests.log" --repo "$REPO" --clobber

# فين اتبنى الـAPK: github-actions (مع رقم الـrun) أو local — عشان نعرف بعدين كل نسخة جاية منين
BUILD_ENV="${BUILD_ENV:-local}"
BUILD_RUN="${BUILD_RUN:-}"

python3 - "$OUT/proof.json" "$TAG" "$REPO" "$APK_SHA" "$APK_SIZE" "$VNAME" "$VCODE" "$LOG_URL" "$TESTS_CMD" "$BUILD_ENV" "$BUILD_RUN" <<'PY'
import json, sys, datetime
out, tag, repo, sha, size, vname, vcode, log_url, cmd, build_env, build_run = sys.argv[1:12]
proof = {
 "tag": tag, "version_name": vname, "version_code": int(vcode),
 "apk": "qahwa-%s.apk" % vname, "apk_sha256": sha, "apk_size": int(size),
 "tests_rc": 0, "tests_cmd": cmd, "log": log_url,
 "build_env": build_env,
 "ran_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
}
if build_run:
    proof["build_run"] = str(build_run)
json.dump(proof, open(out, "w"), ensure_ascii=False, indent=1)
print(open(out).read())
PY
gh release upload "$TAG" "$OUT/proof.json" --repo "$REPO" --clobber

echo "— التأكد إن اللوج عام وبمحتوى حقيقي"
CODE=$(curl -s -o "$OUT/log-check.txt" -w "%{http_code}" -L "$LOG_URL")
BYTES=$(stat -c%s "$OUT/log-check.txt")
echo "log HTTP $CODE, $BYTES bytes"
[ "$CODE" = "200" ] || { echo "مرفوض: اللوج مش منشور"; exit 1; }
grep -q "SUMMARY" "$OUT/log-check.txt" || { echo "مرفوض: اللوج اللي رجع مش لوج تستات"; exit 1; }
echo "تم: $TAG · sha=$APK_SHA · log=$LOG_URL"
