#!/usr/bin/env python3
"""يكتب assets/art/load_list.json — ليستة كل صور الفن بمسارات res:// (مش manifest.json بتاع art_catalog).

ليه: جوه الـAPK الصور بتتحوّل لصيغة مضغوطة، وDirAccess على res://assets/art
بيرجّع ملف واحد بدل ٢٩١، فشريط التحميل بيقيس شغل مش حقيقي.
الليستة دي بتتولّد وقت البناء من الشجرة نفسها، والاختبار بيثبت إنها مطابقة للواقع.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
OUT = os.path.join(ART, "load_list.json")


def collect():
    paths = []
    for dirpath, dirnames, filenames in os.walk(ART):
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]
        for name in sorted(filenames):
            if name.endswith(".png"):
                full = os.path.join(dirpath, name)
                rel = os.path.relpath(full, ROOT).replace(os.sep, "/")
                paths.append("res://" + rel)
    return sorted(paths)


def main() -> int:
    paths = collect()
    if not paths:
        print("ART_MANIFEST_FAIL: مفيش صور فن", file=sys.stderr)
        return 1
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump({"count": len(paths), "paths": paths}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("ART_MANIFEST_OK: %d صورة -> %s" % (len(paths), OUT))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
