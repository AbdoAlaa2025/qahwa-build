#!/usr/bin/env bash
set -euo pipefail
SDK="${ANDROID_HOME:-/usr/local/lib/android/sdk}"
JAR="$(ls -d "$SDK"/platforms/android-*/android.jar 2>/dev/null | tail -1)"
[ -n "$JAR" ] || { echo "no android.jar in $SDK/platforms"; exit 2; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OUT="$(mktemp -d)"
# org.json داخل android.jar مجرد stub بيرمي "Stub!" على الـJVM، فبنجيب تنفيذ حقيقي
JSON_JAR="$OUT/json.jar"
curl -fsSL "https://repo1.maven.org/maven2/org/json/json/20240303/json-20240303.jar" -o "$JSON_JAR"
[ -s "$JSON_JAR" ] || { echo "no org.json"; exit 2; }
AUTH=()
if [ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]; then AUTH=(-H "Authorization: token ${GH_TOKEN:-$GITHUB_TOKEN}"); fi
curl -fsSL "${AUTH[@]}" "https://api.github.com/repos/AbdoAlaa2025/qahwa-releases/releases?per_page=100" -o "$OUT/releases.json"
javac -nowarn -encoding UTF-8 -cp "$JSON_JAR:$JAR" -d "$OUT" \
  "$ROOT/tools/android/updater/UpdateNotifier.java" \
  "$ROOT/tools/android/updater/UpdateCheckReceiver.java" \
  "$ROOT/tools/tests/UpdateLogicTest.java"
java -cp "$OUT:$JSON_JAR:$JAR" com.aladdinadv.qahwetmasryeen.updater.UpdateLogicTest "$OUT/releases.json"
