#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""حارس الفيد: يرفض النشر لو مانيفست التحديث المنشور مش مطابق للـAPK.

بيقارن رقم الإصدار (version_code) وبصمة الملف (sha256) — لو أي واحد فيهم
مختلف، النشر بيتوقف. السبب: مانيفست قديم معناه إن محدش هيشوف التحديث،
أو هيشوف تحديث لبصمة تانية والتنزيل يفشل في التحقق.

Usage:
  python3 tools/check_manifest_match.py --url <manifest_url> \
      --version-code 43 --sha256 <apk_sha256> [--version-name 0.8.2]
"""
import argparse
import json
import sys
import urllib.request


def fetch(url: str) -> dict:
    with urllib.request.urlopen(url, timeout=30) as r:
        raw = r.read().decode("utf-8")
    data = json.loads(raw)
    if not isinstance(data, dict):
        raise ValueError("manifest is not a JSON object")
    return data


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", required=True)
    ap.add_argument("--version-code", type=int, required=True)
    ap.add_argument("--sha256", required=True)
    ap.add_argument("--version-name", default="")
    args = ap.parse_args()

    try:
        m = fetch(args.url)
    except Exception as e:  # noqa: BLE001 - أي فشل شبكة معناه مفيش إثبات
        print("FAIL: مش قادر أقرا المانيفست: %s" % e)
        return 2

    m_code = int(m.get("version_code", 0))
    m_sha = str(m.get("sha256", "")).strip().lower()
    m_name = str(m.get("version_name", ""))
    want_sha = args.sha256.strip().lower()

    print("manifest: version_code=%d version_name=%s sha256=%s" % (m_code, m_name, m_sha[:16]))
    print("apk     : version_code=%d version_name=%s sha256=%s" % (
        args.version_code, args.version_name or "-", want_sha[:16]))

    ok = True
    if m_code != args.version_code:
        print("FAIL: رقم الفيد %d مش رقم الـAPK %d" % (m_code, args.version_code))
        ok = False
    if m_sha != want_sha:
        print("FAIL: بصمة الفيد مش بصمة الـAPK")
        ok = False
    if args.version_name and m_name != args.version_name:
        print("FAIL: اسم الفيد %s مش اسم الـAPK %s" % (m_name, args.version_name))
        ok = False

    if ok:
        print("MANIFEST_MATCH_OK")
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
