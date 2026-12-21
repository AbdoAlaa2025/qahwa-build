# -*- coding: utf-8 -*-
"""أرضية وحيطان الكافيه بالمقاسات القديمة بالظبط (128×64 و128×150) لكن بالوان مشرقة.

مش بنلمس أي أصل تاني — بس البلاط والحيطة.
"""
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TILES = os.path.join(ROOT, "assets", "art", "tiles")
TW, TH = 128, 64
SS = 4
OUTLINE = (198, 172, 140, 255)


def dia(cx, cy, w, h):
    return [(cx, cy - h / 2), (cx + w / 2, cy), (cx, cy + h / 2), (cx - w / 2, cy)]


def floor(name, base, grain, grout):
    img = Image.new("RGBA", (TW * SS, TH * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = TW * SS / 2, TH * SS / 2
    d.polygon(dia(cx, cy, TW * SS, TH * SS), fill=base, outline=grout)
    # خطوط الخشب: بتوازي الحرف الطويل للبلاطة
    random.seed(hash(name) % 1000)
    for i in range(7):
        t = (i + 1) / 8.0
        x0 = cx - TW * SS / 2 + TW * SS * t
        d.line([(x0, cy - TH * SS / 2 + TH * SS * t * 0.5),
                (x0, cy + TH * SS / 2 - TH * SS * (1 - t) * 0.5)], fill=grain, width=SS)
    d.line([(cx - TW * SS / 2, cy), (cx, cy - TH * SS / 2)], fill=grout, width=SS)
    d.line([(cx - TW * SS / 2, cy), (cx, cy + TH * SS / 2)], fill=grout, width=SS)
    img.resize((TW, TH), Image.LANCZOS).save(os.path.join(TILES, name + ".png"))
    print("floor", name)


def wall():
    W, H = TW, 150
    img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = W * SS / 2
    cy = H * SS - 30 * SS
    height = 74 * SS
    left = [(cx - TW * SS / 2, cy), (cx, cy - TH * SS / 2), (cx, cy - TH * SS / 2 - height),
            (cx - TW * SS / 2, cy - height)]
    right = [(cx, cy - TH * SS / 2), (cx + TW * SS / 2, cy), (cx + TW * SS / 2, cy - height),
             (cx, cy - TH * SS / 2 - height)]
    d.polygon(left, fill=(252, 248, 240, 255), outline=OUTLINE)
    d.polygon(right, fill=(240, 234, 224, 255), outline=OUTLINE)
    # شريط نعناعي عند الأرضية
    sk = 9 * SS
    d.polygon([(cx - TW * SS / 2, cy), (cx, cy - TH * SS / 2), (cx, cy - TH * SS / 2 - sk),
               (cx - TW * SS / 2, cy - sk)], fill=(150, 214, 196, 255), outline=OUTLINE)
    d.polygon([(cx, cy - TH * SS / 2), (cx + TW * SS / 2, cy), (cx + TW * SS / 2, cy - sk),
               (cx, cy - TH * SS / 2 - sk)], fill=(126, 190, 172, 255), outline=OUTLINE)
    img.resize((W, H), Image.LANCZOS).save(os.path.join(TILES, "wall.png"))
    print("wall")


floor("floor_a", (250, 236, 214, 255), (238, 220, 194, 255), (226, 206, 178, 255))
floor("floor_b", (244, 226, 198, 255), (232, 210, 180, 255), (220, 198, 168, 255))
floor("floor_c", (236, 214, 184, 255), (222, 198, 166, 255), (210, 184, 152, 255))
wall()
