#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""يتحقق من مانيفست تحديث: ينزّل الملف من الرابط ويقارن الـsha256 والحجم.

Usage:
  python3 tools/verify_release.py --manifest update_manifest.json
"""
import argparse, hashlib, json, os, sys, tempfile, urllib.request


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True)
    args = ap.parse_args()
    m = json.load(open(args.manifest, encoding="utf-8"))
    url = m["apk_url"]
    with tempfile.TemporaryDirectory() as tmp:
        target = os.path.join(tmp, "download.apk")
        urllib.request.urlretrieve(url, target)
        size = os.path.getsize(target)
        digest = sha256_of(target)
    ok_size = size == int(m["size"])
    ok_sha = digest.lower() == str(m["sha256"]).lower()
    print("url       :", url)
    print("size      :", size, "expected", m["size"], "OK" if ok_size else "MISMATCH")
    print("sha256    :", digest, "OK" if ok_sha else "MISMATCH (expected %s)" % m["sha256"])
    sys.exit(0 if (ok_size and ok_sha) else 1)


if __name__ == "__main__":
    main()
