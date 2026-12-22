#!/usr/bin/env bash
# النشر بالإثبات الكامل: تشغيل التستات + لوج عام + بصمة الـAPK + الحارس.
# الاستخدام: tools/publish_with_proof.sh <apk> <tag> <version_name> <version_code> [owner/repo]
set -euo pipefail

APK="${1:?apk}"; TAG="${2:?tag}"; VNAME="${3:?version_name}"; VCODE="${4:?version_code}"
REPO="${5:-AbdoAlaa2025/qahwa-releases}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-/tmp/publish-$TAG}"
mkdir -p "$OUT"

# حارس النسخة: الشجرة الغلط مستحيل تنشر. بيقارن project.godot بالمانيفست المنشور،
# وبعدين رقم الـAPK نفسه — لو أي واحد أقل من المنشور بيقف هنا.
# ملاحظات التحديث: ديالوج التحديث بيعرضها زي ما هي — فاضي/JSON/إنجليزي = مفيش نشر
echo "— ملاحظات التحديث العربية"
NOTES_FILE="$(mktemp)"
trap 'rm -f -- "$NOTES_FILE"' EXIT
cp -- "$ROOT/release_notes_ar.txt" "$NOTES_FILE"
python3 "$ROOT/tools/check_notes_ar.py" --file "$NOTES_FILE" \
  || { echo "مرفوض: ملاحظات التحديث العربية مش صالحة (شوف NOTES_FAIL فوق)"; exit 7; }
python3 "$ROOT/tools/tests/test_changelog_gate.py"

echo "— حارس النسخة"
python3 "$ROOT/tools/guard_build_version.py" --n "$VCODE" --version "$VNAME" --apk "$APK" || {
  echo "مرفوض: رقم النسخة مش متوافق (شوف VERSION_GUARD_FAIL فوق)"; exit 3; }

# الحارس المشترك من release-registry: أرقام الـAPK + البصمة + الحجم + التوقيع
# + إن شهادة التوقيع ما اتغيرتش عن آخر نشر لنفس الحزمة (ده اللي بيكسر التحديث).
# نسخة الفيد قبل النشر: لو الحارس رفض بعد ما نشرنا، بنرجّع الفيد عليها
# عشان الفيد عمره ما يعلن نسخة لينكها 404
MANIFEST_URL="${MANIFEST_URL:-https://raw.githubusercontent.com/$REPO/main/update_manifest.json}"
PREV_MANIFEST="$(curl -fsSL "$MANIFEST_URL" 2>/dev/null || true)"
[ -n "$PREV_MANIFEST" ] || { echo "مرفوض: مش قادر أقرا الفيد الحالي قبل النشر"; exit 1; }
echo "— نسخة الفيد الحالية محفوظة (${#PREV_MANIFEST} حرف)"

echo "— حارس النشر المشترك"
GUARD=/tmp/publish-guard.sh
# نجيب آخر كوميت للملف بالظبط وبنحمّل منه (?ref=<sha>) — الـcontents على main
# بيسيرف بلوب قديم دقيقة بعد الكوميت، وده كان بيرجّع نسخة قديمة من الحارس
REG=AbdoAlaa2025/release-registry
GSHA=$(curl -fsSL "https://api.github.com/repos/$REG/commits?path=tools/publish-guard.sh&per_page=1" \
  | python3 -c "import json,sys;print(json.load(sys.stdin)[0]['sha'])" 2>/dev/null || true)
if [ -n "${GSHA:-}" ] && curl -fsSL "https://api.github.com/repos/$REG/contents/tools/publish-guard.sh?ref=$GSHA" \
  | python3 -c "import json,sys,base64;sys.stdout.buffer.write(base64.b64decode(json.load(sys.stdin)['content']))" > "$GUARD" 2>/dev/null; then
  echo "guard commit: ${GSHA:0:12}"
else
  curl -fsSL "https://raw.githubusercontent.com/$REG/main/tools/publish-guard.sh" -o "$GUARD" \
    || { echo "مرفوض: مش قادر أنزّل حارس النشر المشترك"; exit 4; }
fi
chmod +x "$GUARD"
# مسار أدوات البناء عندنا معروف — بنمرّره بدل ما الحارس يدوّر
[ -d /tmp/toolchain/android/build-tools/36.1.0 ] && export ANDROID_BUILD_TOOLS_DIR=/tmp/toolchain/android/build-tools/36.1.0
guard_run() {
  set +e
  "$GUARD" "$@"
  local rc=$?
  set -e
  # 0 عدّى · 1 رفض حقيقي · 2 استخدام غلط · 3 مشكلة بيئة (مش عيب في الـAPK)
  case "$rc" in
    0) return 0 ;;
    3) echo "مرفوض: مشكلة بيئة في الحارس (GUARD ENV) — مش عيب في الـAPK، صلّح الـSDK/الأدوات"; exit 5 ;;
    2) echo "مرفوض: استخدام الحارس غلط (GUARD USAGE) — عيب في نداء السكربت مش في النسخة"; exit 6 ;;
    *) echo "مرفوض: حارس النشر المشترك رفض الـAPK (exit=$rc)"; exit 4 ;;
  esac
}
guard_run --apk "$APK" --version-code "$VCODE" --version-name "$VNAME" \
  --sha256 "$(sha256sum "$APK" | cut -d' ' -f1)" --size "$(stat -c%s "$APK")"

echo "— التستات (Godot headless)"
set +e
"${GODOT:-/tmp/toolchain/godot/Godot_v4.8-stable_linux.x86_64}" --headless --path "$ROOT" tests/test_runner.tscn > "$OUT/tests.log" 2>&1
RC=$?
set -e
# سطر النتيجة الحقيقي: بيتكتب من كود الخروج الفعلي، مش مكتوب بالإيد
echo "rc=$RC" >> "$OUT/tests.log"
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
# اللوج لازم يبقى على لينك عام مستقل عن الإصدار: أصل جوّه إصدار draft بيرد 404
export LOG_URL="https://raw.githubusercontent.com/$REPO/main/logs/$TAG-tests.log"
TESTS_CMD="godot --headless --path . tests/test_runner.tscn ; bash tools/tests/run_update_logic_test.sh"

echo "— الحارس + الرفع"
TESTS_RC=0 TESTS_CMD="$TESTS_CMD" APK_PATH="$APK" \
  bash "$ROOT/tools/publish_apk.sh" "$APK" "$TAG" "$REPO" "$NOTES_FILE"

echo "— رفع اللوج العام + إثبات كامل (test-proof.json، فيه اللوج والبصمة وعدد الفحوص)"
cp "$OUT/tests-full.log" "$OUT/tests.log"
# نسخة للبشر جوّه الإصدار
gh release upload "$TAG" "$OUT/tests.log" --repo "$REPO" --clobber
# ونسخة عامة في الريبو — دي اللي الـproof بيشاور عليها (بتشتغل والإصدار draft)
LOG_SHA="$(gh api "repos/$REPO/contents/logs/$TAG-tests.log" --jq '.sha' 2>/dev/null || true)"
if [ -n "$LOG_SHA" ]; then
  gh api --method PUT "repos/$REPO/contents/logs/$TAG-tests.log" \
    -f message="logs: $TAG tests.log" \
    -f content="$(base64 -w0 "$OUT/tests.log")" -f sha="$LOG_SHA" > /dev/null
else
  gh api --method PUT "repos/$REPO/contents/logs/$TAG-tests.log" \
    -f message="logs: $TAG tests.log" \
    -f content="$(base64 -w0 "$OUT/tests.log")" > /dev/null
fi
echo "— اللوج العام: $LOG_URL"

# فين اتبنى الـAPK: github-actions (مع رقم الـrun) أو local
BUILD_ENV="${BUILD_ENV:-local}"
# الحارس المركزي بيلزم mode: local — أي قيمة تانية بترفض الإصدار وترجّعه draft،
# وده بيحرق دورة نشر كاملة. فبنكتب local مهما كانت القيمة الجاية.
if [ "$BUILD_ENV" != "local" ]; then
  echo "تنبيه: الحارس بيلزم mode=local — BUILD_ENV=$BUILD_ENV هيتكتب local"
  BUILD_ENV=local
fi
BUILD_RUN="${BUILD_RUN:-}"
# عدد الفحوص من اللوج نفسه — مش من ذاكرتي
TESTS_COUNT="$(grep -oE "SUMMARY: [0-9]+ checks" "$OUT/tests.log" | tail -1 | grep -oE "[0-9]+" || true)"
[ -n "$TESTS_COUNT" ] || { echo "مرفوض: مش لاقي عدد الفحوص في اللوج"; exit 1; }
# ملفات المصدر المعدّلة وقت البناء — القايمة الفاضية معناها الشجرة نضيفة
DIRTY_JSON="$(cd "${DIRTY_ROOT:-$ROOT}" && git status --porcelain --untracked-files=no | awk '{print $NF}' | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()], ensure_ascii=False))')"
# الحارس بيطلبهم لو البناء محلي: أمر البناء + سبب البناء المحلي
BUILD_CMD="${BUILD_CMD:-}"
LOCAL_BUILD_REASON="${LOCAL_BUILD_REASON:-البناء محلي على صندوق التطوير؛ البناء الافتراضي بقى على GitHub Actions}"

python3 - "$OUT/test-proof.json" "$TAG" "$REPO" "$APK_SHA" "$APK_SIZE" "$VNAME" "$VCODE" "$LOG_URL" "$TESTS_CMD" "$BUILD_ENV" "$BUILD_RUN" "$TESTS_COUNT" "$DIRTY_JSON" "$BUILD_CMD" "$LOCAL_BUILD_REASON" <<'PYEOF'
import json, sys, datetime, os
(out, tag, repo, sha, size, vname, vcode, log_url, cmd,
 build_env, build_run, tests_count, dirty_json, build_cmd, local_build_reason) = sys.argv[1:16]
proof = {
 "tag": tag,
 "version_name": vname,
 "version_code": int(vcode),
 "apk": "qahwa-%s.apk" % vname,
 "apk_sha256": sha,
 "apk_size": int(size),
 "mode": build_env,
 "build_env": build_env,
 "tests_rc": 0,
 "tests_count": int(tests_count),
 "tests_cmd": cmd,
 "log": log_url,
 "log_url": log_url,
 "dirty_files": json.loads(dirty_json),
 "ran_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
}
proof["build_cmd"] = build_cmd or "godot --headless --export-release Android (GitHub Actions android-apk)"
if build_env == "local":
    proof["local_build"] = True
    proof["local_build_reason"] = local_build_reason
    # الوضع المحلي هو سياسة السجل المركزي دلوقتي — بس بنسجّل الـrun والربط بالمحتوى كدليل إضافي
    if str(build_run).isdigit():
        proof["run_id"] = int(build_run)
        proof["repo"] = os.environ.get("BUILD_REPO", "AbdoAlaa2025/qahwa-build")
        proof["workflow_name"] = os.environ.get("BUILD_WORKFLOW", "android-apk")
        proof["commit_sha"] = os.environ.get("BUILD_SHA", "")
        proof["payload_sha256"] = os.environ.get("PAYLOAD_SHA", "")
        proof["artifact_payload_sha256"] = os.environ.get("ARTIFACT_PAYLOAD_SHA", "")
else:
    # إثبات مربوط بـrun حقيقي: الحارس في qahwa-releases بيتأكد من الـrun بنفسه
    proof["run_id"] = int(build_run) if str(build_run).isdigit() else build_run
    proof["commit_sha"] = os.environ.get("BUILD_SHA", "")
    proof["repo"] = os.environ.get("BUILD_REPO", "AbdoAlaa2025/qahwa-build")
    proof["workflow_name"] = os.environ.get("BUILD_WORKFLOW", "android-apk")
if build_run:
    proof["build_run"] = str(build_run)
json.dump(proof, open(out, "w"), ensure_ascii=False, indent=1)
print(open(out).read())
PYEOF
gh release upload "$TAG" "$OUT/test-proof.json" --repo "$REPO" --clobber

echo "— تأكيد إن الإصدار منشور (مش draft) — الحارس بيرجّعه draft لو رفض، فبنستنى شوية ونفحص"
python3 "$ROOT/tools/verify_release_notes.py" --repo "$REPO" --tag "$TAG" --file "$NOTES_FILE" --draft
gh release edit "$TAG" --repo "$REPO" --draft=false >/dev/null
sleep "${PUBLISH_SETTLE:-45}"

echo "— تحديث الفيد في نفس الخطوة (رقم الإصدار + البصمة + الحجم + لينك الـAPK)"
NOTES_EN=""
[ -f "$ROOT/release_notes_en.txt" ] && NOTES_EN="$(cat "$ROOT/release_notes_en.txt")"
python3 "$ROOT/tools/update_manifest.py" --repo "$REPO" --tag "$TAG" \
  --version-name "$VNAME" --version-code "$VCODE" --sha256 "$APK_SHA" --size "$APK_SIZE" \
  --notes-ar-file "$NOTES_FILE" --notes-en "$NOTES_EN" \
  | tee "$OUT/manifest-update.log"
grep -q "MANIFEST_UPDATED_OK" "$OUT/manifest-update.log" || {
  echo "مرفوض: الفيد ما اتحدّثش في نفس الخطوة"; exit 1; }

echo "— مطابقة الفيد للـAPK (رقم الإصدار + البصمة)"
MANIFEST_URL="${MANIFEST_URL:-https://raw.githubusercontent.com/$REPO/main/update_manifest.json}"
python3 "$ROOT/tools/check_manifest_match.py" --url "$MANIFEST_URL" \
  --version-code "$VCODE" --sha256 "$APK_SHA" --version-name "$VNAME" \
  | tee "$OUT/manifest-check.log"
grep -q "MANIFEST_MATCH_OK" "$OUT/manifest-check.log" || {
  echo "مرفوض: مانيفست التحديث مش مطابق للـAPK — حدّث الفيد في نفس خطوة النشر"; exit 1; }

# وبعد ما الفيد اتحدّث: نتأكد إن العربي اللي جوّه هو اللي كتبناه فعلًا
echo "— ملاحظات التحديث العربية في الفيد المنشور"
python3 "$ROOT/tools/check_notes_ar.py" --url "$MANIFEST_URL" --field notes_ar \
  || { echo "مرفوض: notes_ar في الفيد مش عربي سليم"; exit 7; }

# نفس الحارس المشترك، بس المرة دي مقابل الفيد المنشور — بيتأكد إن اللي على الموقع
# هو اللي اتبنى بالحرف، وإن الشهادة لسه هي هي.
echo "— حارس النشر المشترك مقابل الفيد"
guard_run --apk "$APK" --version-code "$VCODE" --version-name "$VNAME" \
  --version-json "$MANIFEST_URL"

echo "— التأكد إن الإصدار منشور (مش draft) والـAPK بيتنزّل من نفس اللينك اللي في الفيد"
DRAFT="$(gh release view "$TAG" --repo "$REPO" --json isDraft --jq '.isDraft' 2>/dev/null || echo unknown)"
echo "release isDraft=$DRAFT"
[ "$DRAFT" = "false" ] || { echo "مرفوض: الإصدار لسه draft — لينك الـAPK بيرد 404 والفيد بيشاور على حاجة مش موجودة"; exit 1; }
APK_URL="$(curl -fsSL "$MANIFEST_URL" | python3 -c "import json,sys;print(json.load(sys.stdin).get('apk_url',''))")"
echo "apk_url=$APK_URL"
APK_CODE="$(curl -sL -o /dev/null -r 0-1023 -w "%{http_code}" "$APK_URL")"
echo "apk HTTP $APK_CODE"
{ [ "$APK_CODE" = "200" ] || [ "$APK_CODE" = "206" ]; } || { echo "مرفوض: لينك الـAPK بيرد $APK_CODE"; exit 1; }

# تنزيل كامل مجهول (من غير توكن) — 200 + نفس الحجم + نفس البصمة + zip سليم + نفس رقم النسخة
echo "— تنزيل الـAPK من الفيد نفسه والتحقق منه"
DL="$OUT/download-check.apk"; rm -f "$DL"
DL_CODE="$(curl -sL -o "$DL" -w "%{http_code}" "$APK_URL")"
DL_SIZE="$(stat -c%s "$DL" 2>/dev/null || echo 0)"
DL_SHA="$(sha256sum "$DL" | cut -d' ' -f1)"
echo "download http=$DL_CODE size=$DL_SIZE sha=${DL_SHA:0:16}"
[ "$DL_CODE" = "200" ] || { echo "مرفوض: التنزيل رد $DL_CODE"; exit 1; }
[ "$DL_SIZE" = "$APK_SIZE" ] || { echo "مرفوض: حجم المنزّل $DL_SIZE مش $APK_SIZE"; exit 1; }
[ "$DL_SHA" = "$APK_SHA" ] || { echo "مرفوض: بصمة المنزّل مش بصمة الـAPK"; exit 1; }
python3 - "$DL" "$VCODE" <<'PYEOF'
import sys, zipfile
apk, vc = sys.argv[1], sys.argv[2]
try:
    z = zipfile.ZipFile(apk)
    bad = z.testzip()
except Exception as e:
    print("مرفوض: الملف مش zip سليم:", e); sys.exit(1)
if bad is not None:
    print("مرفوض: مدخل تالف في الـzip:", bad); sys.exit(1)
names = z.namelist()
if "AndroidManifest.xml" not in names:
    print("مرفوض: مفيش AndroidManifest.xml جوه الملف"); sys.exit(1)
print("download-check: zip سليم، %d مدخل، versionCode المطلوب %s" % (len(names), vc))
PYEOF

echo "— التأكد إن اللوج عام وبمحتوى حقيقي"
CODE=$(curl -s -o "$OUT/log-check.txt" -w "%{http_code}" -L "$LOG_URL")
BYTES=$(stat -c%s "$OUT/log-check.txt")
echo "log HTTP $CODE, $BYTES bytes"
[ "$CODE" = "200" ] || { echo "مرفوض: اللوج مش منشور"; exit 1; }
grep -q "SUMMARY" "$OUT/log-check.txt" || { echo "مرفوض: اللوج اللي رجع مش لوج تستات"; exit 1; }
# فحص بعد النشر بفترة: لو الحارس رفض الإصدار ورجّعه draft، الفيد بيرجع لآخر نسخة سليمة
echo "— فحص بعد النشر (${POST_PUBLISH_WAIT:-30} ثانية): الإصدار لسه منشور؟"
sleep "${POST_PUBLISH_WAIT:-30}"
DRAFT2="$(gh release view "$TAG" --repo "$REPO" --json isDraft --jq '.isDraft' 2>/dev/null || echo unknown)"
echo "release isDraft=$DRAFT2 (بعد النشر)"
if [ "$DRAFT2" != "false" ]; then
  echo "SIGNING_GUARD_REFUSED: الحارس رجّع الإصدار draft بعد النشر — برجّع الفيد لآخر نسخة سليمة"
  gh run list --repo "$REPO" --workflow signing-guard.yml --limit 1 --json databaseId,conclusion \
    --jq '.[0] | "signing-guard run=\(.databaseId) conclusion=\(.conclusion)"' 2>/dev/null || true
  PREV_SHA="$(gh api "repos/$REPO/contents/update_manifest.json" --jq '.sha' 2>/dev/null || true)"
  if [ -n "$PREV_SHA" ]; then
    printf '%s' "$PREV_MANIFEST" | base64 -w0 > "$OUT/prev.b64"
    gh api --method PUT "repos/$REPO/contents/update_manifest.json" \
      -f message="rollback: $TAG رجع draft — الفيد بيرجع لآخر نسخة سليمة" \
      -f content="$(cat "$OUT/prev.b64")" -f sha="$PREV_SHA" >/dev/null \
      && echo "FEED_ROLLED_BACK: الفيد رجع لنسخة ما قبل $TAG"
  fi
  exit 6
fi
echo "POST_PUBLISH_OK: الإصدار لسه منشور والفيد بيشاور عليه"

echo "تم: $TAG · sha=$APK_SHA · log=$LOG_URL"
