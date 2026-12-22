#!/usr/bin/env python3
"""حارس ملاحظات التحديث العربية — ديالوج التحديث بيعرض الحقل ده زي ما هو للمستخدم.

بيفشل (exit 1) لو الملاحظات: فاضية · فيها JSON خام أو أقواس · فيها مفتاح إنجليزي
(version_code / app_name / sha256 / apk_url) · مفيش فيها حرف عربي · أو إنجليزي بحت.

الاستخدام:
  python3 tools/check_notes_ar.py --file release_notes_ar.txt
  python3 tools/check_notes_ar.py --url  https://.../update_manifest.json
"""
import argparse
import json
import re
import sys
import urllib.request

BAD_KEYS = ("version_code", "version_code", "app_name", "sha256", "apk_url", "apkUrl", "notes_en", "versionName", "versionCode")
ARABIC = re.compile(r"[\u0600-\u06FF]")


def fail(msg: str) -> int:
    print("NOTES_FAIL: " + msg)
    return 1


def check(notes: str, label: str = "notes") -> int:
    text = (notes or "").strip()
    if not text:
        return fail("%s فاضية — لازم سطر عربي يقول اللي اتغير" % label)
    if text.startswith("{") or text.startswith("[") or re.search(r'"[A-Za-z_]+\s*:', text):
        return fail("%s شكلها JSON خام، مش كلام للمستخدم" % label)
    for ch in ('{', '}', '"'):
        if ch in text:
            return fail("%s فيها الرمز %r — ده بيظهر للمستخدم زي ما هو" % (label, ch))
    low = text.lower()
    for key in BAD_KEYS:
        if key.lower() in low:
            return fail("%s فيها مفتاح إنجليزي %r" % (label, key))
    if not ARABIC.search(text):
        return fail("%s مفيهاش حرف عربي واحد" % label)
    lines = [l for l in text.splitlines() if l.strip()]
    if len(lines) > 8:
        return fail("%s طويلة جدًا (%d سطر) — ديالوج التحديث مش بيستوعبها" % (label, len(lines)))
    # سطر إنجليزي بحت وسط ملاحظات عربية = تسريب
    for l in lines:
        if not ARABIC.search(l) and re.search(r"[A-Za-z]{4,}", l):
            return fail("%s فيها سطر إنجليزي بحت: %r" % (label, l[:40]))
    print("NOTES_OK: %s — %d سطر · %d حرف عربي" % (label, len(lines), len(ARABIC.findall(text))))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--file")
    ap.add_argument("--url")
    ap.add_argument("--field", default="notes_ar")
    a = ap.parse_args()
    if a.file:
        try:
            text = open(a.file, encoding="utf-8").read()
        except FileNotFoundError:
            return fail("مفيش ملف ملاحظات: %s" % a.file)
        return check(text, a.file)
    if a.url:
        try:
            with urllib.request.urlopen(a.url, timeout=30) as r:
                data = json.load(r)
        except Exception as e:
            return fail("مش قادر أقرا الفيد: %s" % e)
        return check(str(data.get(a.field, "")), "الفيد:%s" % a.field)
    return fail("حدد --file أو --url")


if __name__ == "__main__":
    raise SystemExit(main())
