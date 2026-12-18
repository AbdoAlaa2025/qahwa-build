#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""يبني مانيفست التحديث من ملف APK حقيقي: الإصدار، الرابط، الـsha256، الحجم، وملاحظات عربية.

Usage:
  python3 tools/make_manifest.py --apk build/qahwa.apk \
      --version-code 2 --version-name 0.2.0 \
      --apk-url https://example.com/releases/qahwa-0.2.0.apk \
      --notes-ar "أول تحديث: إصلاحات وتحسينات" \
      --out build/update_manifest.json
"""
import argparse, hashlib, json, os


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apk", required=True)
    ap.add_argument("--version-code", type=int, required=True)
    ap.add_argument("--version-name", required=True)
    ap.add_argument("--apk-url", required=True)
    ap.add_argument("--notes-ar", default="")
    ap.add_argument("--notes-en", default="")
    ap.add_argument("--out", default="update_manifest.json")
    args = ap.parse_args()

    if not os.path.isfile(args.apk):
        raise SystemExit("APK not found: %s" % args.apk)

    manifest = {
        "app": "com.aladdinadv.qahwetmasryeen",
        "version_code": args.version_code,
        "version_name": args.version_name,
        "apk_url": args.apk_url,
        "sha256": sha256_of(args.apk),
        "size": os.path.getsize(args.apk),
        "notes_ar": args.notes_ar,
        "notes_en": args.notes_en,
    }
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    print(json.dumps(manifest, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main()
