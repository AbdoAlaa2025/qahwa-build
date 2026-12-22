#!/usr/bin/env python3
"""تحديث update_manifest.json في ريبو الإصدارات في نفس خطوة النشر.

بيقرا المانيفست الحالي من الـAPI، بيحطّ رقم النسخة والبصمة والحجم ولينك الـAPK،
بيرفع، وبعدين بيستنى لحد ما اللينك العام يرجّع البصمة الجديدة (كاش raw بياخد دقايق).
لو مارجعتش في الوقت المحدد بيرجع بكود فشل — عشان النشر ما يخلصش على فيد قديم.
"""
import argparse, base64, json, os, sys, time, urllib.request, urllib.error

from pathlib import Path
from check_notes_ar import check
from verify_release_notes import verify

def api(url, token, method="GET", body=None):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", "Bearer " + token)
    req.add_header("Accept", "application/vnd.github+json")
    req.add_header("User-Agent", "qahwa-publish")
    if data:
        req.add_header("Content-Type", "application/json")
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode())

def raw(url, token=None):
    req = urllib.request.Request(url + ("?cb=%d" % time.time()), headers={"User-Agent": "qahwa-publish"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode("utf-8", "replace"))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--tag", required=True)
    ap.add_argument("--version-name", required=True)
    ap.add_argument("--version-code", required=True)
    ap.add_argument("--sha256", required=True)
    ap.add_argument("--size", required=True)
    notes = ap.add_mutually_exclusive_group(required=True)
    notes.add_argument("--notes-ar")
    notes.add_argument("--notes-ar-file", type=Path)
    ap.add_argument("--notes-en", default="")
    ap.add_argument("--wait", type=int, default=240)
    a = ap.parse_args()
    try:
        notes_ar = a.notes_ar_file.read_text(encoding="utf-8").strip() if a.notes_ar_file else a.notes_ar.strip()
    except (OSError, UnicodeError):
        print("NOTES_FAIL: ملف وصف الإصدار مش مقروء")
        return 1
    if check(notes_ar, "notes_ar", a.tag):
        return 1
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if not token:
        print("MISSING_TOKEN: مفيش GH_TOKEN"); return 2
    if verify(a.repo, a.tag, notes_ar, draft=False):
        return 1
    base = "https://api.github.com/repos/" + a.repo
    cur = api(base + "/contents/update_manifest.json", token)
    doc = json.loads(base64.b64decode(cur["content"]).decode("utf-8"))
    doc["version_code"] = int(a.version_code)
    doc["version_name"] = a.version_name
    doc["apk_url"] = ("https://github.com/%s/releases/download/%s/qahwa-%s.apk"
                      % (a.repo, a.tag, a.version_name))
    doc["sha256"] = a.sha256
    doc["size"] = int(a.size)
    doc["notes_ar"] = notes_ar
    if a.notes_en:
        doc["notes_en"] = a.notes_en
    payload = {
        "message": "release: update manifest %s (vc%s)" % (a.version_name, a.version_code),
        "content": base64.b64encode(json.dumps(doc, ensure_ascii=False, indent=1).encode()).decode(),
        "branch": "main",
        "sha": cur["sha"],
    }
    api(base + "/contents/update_manifest.json", token, "PUT", payload)
    live = "https://raw.githubusercontent.com/%s/main/update_manifest.json" % a.repo
    deadline = time.time() + a.wait
    while time.time() < deadline:
        try:
            got = raw(live)
            if str(got.get("sha256", "")).lower() == a.sha256.lower() and int(got.get("version_code", 0)) == int(a.version_code) and got.get("notes_ar") == notes_ar:
                print("MANIFEST_UPDATED_OK: %s (vc%s) sha=%s" % (a.version_name, a.version_code, a.sha256[:12]))
                return 0
        except Exception:
            pass
        time.sleep(8)
    print("MANIFEST_UPDATE_FAIL: الفيد العام لسه مش راجع البصمة الجديدة بعد %ds" % a.wait)
    return 1

if __name__ == "__main__":
    sys.exit(main())
