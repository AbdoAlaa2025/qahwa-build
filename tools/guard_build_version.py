#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""حارس النسخة قبل البناء: الشجرة الغلط مستحيل تبني.

بيقرا رقم النسخة من المصدرين:
  ١. project.godot (config/version + config/version_code) — اللي الشجرة بتقوله.
  ٢. manifest.json بتاع آخر إصدار منشور — اللي الناس شايفاه.
وبعدين:
  • لو الشجرة أقدم من المنشور  → خطأ (ده معناه إنك بتشتغل على نسخة قديمة).
  • لو النسخة اللي هتنشرها أقدم من الشجرة أو من المنشور → خطأ.
  • لو الـAPK اتبنى، بيقرا versionCode منه ويقارنه بالمانيفست.

الاستخدام:
  python3 tools/guard_build_version.py                      # فحص الشجرة مقابل المنشور
  python3 tools/guard_build_version.py --n 43 --version 0.8.2
  python3 tools/guard_build_version.py --apk build/app.apk --n 43
"""
import argparse
import json
import os
import re
import subprocess
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST_URL = "https://raw.githubusercontent.com/AbdoAlaa2025/qahwa-releases/main/update_manifest.json"


def read_project() -> tuple:
    path = os.path.join(ROOT, "project.godot")
    text = open(path, encoding="utf-8").read()
    name = re.search(r'^config/version="([^"]+)"', text, re.M)
    code = re.search(r"^config/version_code=(\d+)", text, re.M)
    if not name or not code:
        fail("project.godot مفيهوش config/version أو config/version_code")
    return name.group(1), int(code.group(1))


def read_published() -> tuple:
    """(version_name, n) لآخر إصدار منشور. None لو الشبكة وقعت."""
    try:
        with urllib.request.urlopen(MANIFEST_URL, timeout=20) as r:
            m = json.loads(r.read().decode("utf-8"))
        return str(m.get("version_name", m.get("version", ""))), int(m.get("version_code", m.get("n", 0)))
    except Exception as exc:  # noqa: BLE001
        print("تنبيه: مقدرتش أقرا المانيفست المنشور (%s) — بكمّل بفحص الشجرة بس" % exc)
        return None


def read_published_size() -> int:
    """حجم آخر APK منشور بالبايت — None لو الشبكة وقعت أو الرقم مش موجود."""
    try:
        with urllib.request.urlopen(MANIFEST_URL, timeout=20) as r:
            m = json.loads(r.read().decode("utf-8"))
        return int(m.get("size", 0)) or None
    except Exception as exc:
        print("تنبيه: مقدرتش اقرا حجم المنشور (%s) — مش هفحص الزيادة" % exc)
        return None


def read_apk_code(apk: str) -> int:
    """versionCode من الـAPK نفسه بـaapt2."""
    aapt = os.environ.get("AAPT2") or "/tmp/toolchain/android/build-tools/36.1.0/aapt2"
    if not os.path.exists(aapt):
        fail("مش لاقي aapt2 في %s — مش هينفع أقرا رقم الـAPK" % aapt)
    out = subprocess.run([aapt, "dump", "badging", apk], capture_output=True, text=True)
    m = re.search(r"versionCode='(\d+)'", out.stdout)
    if not m:
        fail("مقدرتش أقرا versionCode من %s" % apk)
    return int(m.group(1))


def fail(msg: str) -> None:
    print("VERSION_GUARD_FAIL: " + msg)
    sys.exit(2)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--n", type=int, default=None, help="versionCode اللي هينشر")
    ap.add_argument("--version", default=None, help="اسم النسخة اللي هتنشر")
    ap.add_argument("--apk", default=None, help="ملف APK مبني للفحص بعد البناء")
    ap.add_argument("--allow-growth", default=None,
                    help="سبب مقبول لزيادة حجم الـAPK اكتر من 5% (بدونه الفحص يفشل)")
    args = ap.parse_args()

    tree_name, tree_code = read_project()
    print("الشجرة : %s (%d)" % (tree_name, tree_code))

    pub = read_published()
    if pub:
        print("المنشور: %s (%d)" % pub)
        if tree_code < pub[1]:
            fail("الشجرة أقدم من المنشور: الشجرة %d والمنشور %d. "
                 "ده معناه إنك على نسخة قديمة — اعمل fetch للكوميت الصح قبل أي بناء." % (tree_code, pub[1]))

    want_code = args.n if args.n is not None else tree_code
    want_name = args.version or tree_name
    if args.n is not None and args.n < tree_code:
        fail("النسخة اللي هتنشر (%d) أقدم من الشجرة (%d)" % (args.n, tree_code))
    if pub and want_code < pub[1]:
        fail("النسخة اللي هتنشر (%d) أقدم من المنشور (%d)" % (want_code, pub[1]))

    if args.apk:
        code = read_apk_code(args.apk)
        print("الـAPK  : (%d)" % code)
        if code != want_code:
            fail("رقم الـAPK (%d) مش رقم النسخة اللي هتنشر (%d)" % (code, want_code))
        size = os.path.getsize(args.apk)
        print("الحجم  : %d بايت" % size)
        if not args.allow_growth:
            pub_size = read_published_size()
            if pub_size:
                growth = 100.0 * (float(size) / float(pub_size) - 1.0)
                print("المنشور: %d بايت (فرق %+.1f%%)" % (pub_size, growth))
                if size > pub_size * 1.05:
                    fail("الـAPK كبر %.1f%% عن المنشور (%d ← %d بايت). "
                         "لو الزيادة مقصودة اكتب السبب في --allow-growth." % (growth, pub_size, size))

    print("VERSION_GUARD_OK: %s (%d)" % (want_name, want_code))
    return 0


if __name__ == "__main__":
    sys.exit(main())
