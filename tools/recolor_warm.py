# -*- coding: utf-8 -*-
"""تفتيح ألوان الحيطة والأثاث المدهون من غير ما نغيّر رسمها.

نفس الأشكال، ألوان أفتح وأقل تشبّعًا — خطوة أولى لحد ما الرسم الجديد يتعمل.
"""
import glob
import os
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGETS = ["assets/art/street/wall_back*.png", "assets/art/furniture/*.png"]

LIFT = float(sys.argv[1]) if len(sys.argv) > 1 else 0.55   # قد إيه نرفع الإضاءة
DESAT = float(sys.argv[2]) if len(sys.argv) > 2 else 0.55  # قد إيه نقلل التشبّع


def lift(img):
    hsv = img.convert("RGBA").convert("RGB").convert("HSV")
    h, s, v = hsv.split()
    s = s.point(lambda p: int(p * DESAT))
    v = v.point(lambda p: int(p * (1.0 - LIFT) + 255 * LIFT))
    out = Image.merge("HSV", (h, s, v)).convert("RGB")
    out = out.convert("RGBA")
    out.putalpha(img.convert("RGBA").split()[3])
    return out


n = 0
for pat in TARGETS:
    for path in glob.glob(os.path.join(ROOT, pat)):
        img = Image.open(path)
        lift(img).save(path)
        n += 1
print("recoloured", n, "files")
