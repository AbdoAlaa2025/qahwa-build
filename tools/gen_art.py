#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Qahwet El Masryeen - original placeholder art generator.

All art is generated from scratch by this script (no external assets, nothing
copied from any other game). It is intentionally simple placeholder art for
Phase 0 and is documented as such in docs/PHASE_0_REPORT.md.

Run:  python3 tools/gen_art.py
Out:  assets/art/**.png + assets/art/manifest.json
"""
import json, math, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
SS = 3  # supersampling factor

TW, TH = 128, 64  # iso tile size (2:1)

# لوحة كافيه مشرقة: خشب فاتح، كريمي، نعناعي، ولمسات وردي/أزرق.
PAL = {
    "outline": (92, 70, 58, 255),
    "sand": (250, 234, 208, 255),
    "sand_d": (232, 212, 182, 255),
    "terracotta": (150, 214, 196, 255),
    "terracotta_d": (110, 178, 162, 255),
    "wood": (222, 186, 138, 255),
    "wood_d": (186, 146, 100, 255),
    "wood_l": (242, 214, 174, 255),
    "steel": (214, 220, 226, 255),
    "steel_d": (168, 178, 188, 255),
    "brass": (248, 200, 126, 255),
    "teal": (128, 196, 236, 255),
    "teal_d": (92, 160, 208, 255),
    "cream": (253, 248, 238, 255),
    "glass": (214, 238, 244, 210),
    "green": (146, 204, 154, 255),
    "green_d": (108, 168, 120, 255),
}


def shade(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))),
            max(0, min(255, int(c[2] * f))), c[3] if len(c) > 3 else 255)


def new(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def save(img, w, h, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((w, h), Image.LANCZOS).save(path)


def dia(cx, cy, w, h):
    return [(cx, cy - h / 2), (cx + w / 2, cy), (cx, cy + h / 2), (cx - w / 2, cy)]


def iso_box(d, cx, cy, w, h, height, top, left, right, outline=True):
    """Iso box: top face diamond centred at (cx,cy), extruded down by height."""
    t = dia(cx, cy, w, h)
    lf = [(cx - w / 2, cy), (cx, cy + h / 2), (cx, cy + h / 2 + height), (cx - w / 2, cy + height)]
    rf = [(cx + w / 2, cy), (cx, cy + h / 2), (cx, cy + h / 2 + height), (cx + w / 2, cy + height)]
    d.polygon(lf, fill=left, outline=PAL["outline"] if outline else None)
    d.polygon(rf, fill=right, outline=PAL["outline"] if outline else None)
    d.polygon(t, fill=top, outline=PAL["outline"] if outline else None)


def shadow(d, cx, cy, w, h):
    d.ellipse([cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2], fill=(0, 0, 0, 60))


def outline_pass(img, w, h):
    """Downscale, then add a soft contact shadow already baked where needed."""
    return img.resize((w, h), Image.LANCZOS)


# ---------------------------------------------------------------- tiles
def tile_floor(name, base, grout, speck=None, seed=1):
    W, H = TW, TH
    img = new(W, H)
    d = ImageDraw.Draw(img)
    d.polygon(dia(W * SS / 2, H * SS / 2, W * SS, H * SS), fill=base, outline=grout)
    # inner grout line for a tiled look
    d.line([(W * SS / 2, H * SS * 0.08), (W * SS * 0.92, H * SS / 2)], fill=grout, width=SS)
    d.line([(W * SS / 2, H * SS * 0.08), (W * SS * 0.08, H * SS / 2)], fill=grout, width=SS)
    if speck:
        import random
        random.seed(seed)
        for _ in range(26):
            x = random.uniform(W * SS * 0.18, W * SS * 0.82)
            y = random.uniform(H * SS * 0.25, H * SS * 0.75)
            r = random.uniform(1.0, 2.4) * SS
            d.ellipse([x - r, y - r, x + r, y + r], fill=speck)
    save(img, W, H, os.path.join(ART, "tiles", name + ".png"))
    return {"file": "tiles/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


def tile_wall(name):
    """Wall panel sitting on the two back edges of a floor tile."""
    W, H = TW, 150
    img = new(W, H)
    d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, H * SS - 30 * SS      # base tile centre
    height = 74 * SS
    face_l = [(cx - TW * SS / 2, cy), (cx, cy - TH * SS / 2), (cx, cy - TH * SS / 2 - height),
              (cx - TW * SS / 2, cy - height)]
    face_r = [(cx, cy - TH * SS / 2), (cx + TW * SS / 2, cy), (cx + TW * SS / 2, cy - height),
              (cx, cy - TH * SS / 2 - height)]
    d.polygon(face_l, fill=shade(PAL["cream"], 0.94), outline=PAL["outline"])
    d.polygon(face_r, fill=shade(PAL["cream"], 0.78), outline=PAL["outline"])
    # skirting
    sk = 10 * SS
    d.polygon([(cx - TW * SS / 2, cy), (cx, cy - TH * SS / 2), (cx, cy - TH * SS / 2 - sk), (cx - TW * SS / 2, cy - sk)],
              fill=shade(PAL["terracotta"], 0.92), outline=PAL["outline"])
    d.polygon([(cx, cy - TH * SS / 2), (cx + TW * SS / 2, cy), (cx + TW * SS / 2, cy - sk),
               (cx, cy - TH * SS / 2 - sk)], fill=shade(PAL["terracotta"], 0.8), outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "tiles", name + ".png"))
    return {"file": "tiles/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": H - 30}


# ------------------------------------------------------------ furniture
def f_table():
    W, H = 128, 128
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 56 * SS
    shadow(d, cx, 96 * SS, 92 * SS, 30 * SS)
    iso_box(d, cx, cy, 84 * SS, 42 * SS, 10 * SS, PAL["wood_l"], PAL["wood_d"], PAL["wood"])
    # legs
    for dx, dy in ((-32, 10), (32, 10), (0, 30)):
        d.line([(cx + dx * SS, cy + dy * SS), (cx + dx * SS, cy + dy * SS + 30 * SS)],
               fill=PAL["wood_d"], width=4 * SS)
    # a tea glass + plate on the table
    d.ellipse([cx - 20 * SS, cy - 6 * SS, cx - 2 * SS, cy + 6 * SS], fill=PAL["cream"], outline=PAL["outline"])
    d.polygon([(cx - 16 * SS, cy - 12 * SS), (cx - 6 * SS, cy - 12 * SS), (cx - 8 * SS, cy - 2 * SS), (cx - 14 * SS, cy - 2 * SS)],
              fill=(196, 120, 58, 220), outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "table.png"))
    return {"file": "furniture/table.png", "w": W, "h": H, "base_x": W // 2, "base_y": 96}


def f_chair():
    W, H = 96, 110
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 56 * SS
    shadow(d, cx, 86 * SS, 56 * SS, 18 * SS)
    iso_box(d, cx, cy, 44 * SS, 22 * SS, 8 * SS, PAL["wood_l"], PAL["wood_d"], PAL["wood"])
    d.polygon([(cx - 22 * SS, cy - 30 * SS), (cx, cy - 18 * SS), (cx, cy + 4 * SS), (cx - 22 * SS, cy - 8 * SS)],
              fill=PAL["wood"])
    for dx in (-18, 18):
        d.line([(cx + dx * SS, cy + 8 * SS), (cx + dx * SS, cy + 30 * SS)], fill=PAL["wood_d"], width=3 * SS)
    save(img, W, H, os.path.join(ART, "furniture", "chair.png"))
    return {"file": "furniture/chair.png", "w": W, "h": H, "base_x": W // 2, "base_y": 86}


def f_counter():
    W, H = 160, 140
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 58 * SS
    shadow(d, cx, 108 * SS, 128 * SS, 36 * SS)
    iso_box(d, cx, cy, 128 * SS, 64 * SS, 34 * SS, PAL["terracotta"], PAL["terracotta_d"], shade(PAL["terracotta"], 1.08))
    # top lip
    iso_box(d, cx, cy - 4 * SS, 128 * SS, 64 * SS, 4 * SS, PAL["brass"], shade(PAL["brass"], 0.8), shade(PAL["brass"], 0.92))
    save(img, W, H, os.path.join(ART, "furniture", "counter.png"))
    return {"file": "furniture/counter.png", "w": W, "h": H, "base_x": W // 2, "base_y": 108}


def f_counter_variant(name, body, body_d, top):
    """كاونتر عرض بلون تاني (مشروبات / حلويات)."""
    W, H = 160, 140
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 58 * SS
    shadow(d, cx, 108 * SS, 128 * SS, 36 * SS)
    iso_box(d, cx, cy, 128 * SS, 64 * SS, 34 * SS, body, body_d, shade(body, 1.08))
    iso_box(d, cx, cy - 4 * SS, 128 * SS, 64 * SS, 4 * SS, top, shade(top, 0.8), shade(top, 0.92))
    # كوبايات أو أطباق على السطح
    for i, dx in enumerate((-34, -10, 14, 38)):
        if name == "counter_drinks":
            d.rectangle([cx + (dx - 5) * SS, cy - 16 * SS, cx + (dx + 5) * SS, cy - 2 * SS],
                        fill=PAL["glass"], outline=PAL["outline"])
            d.rectangle([cx + (dx - 4) * SS, cy - 12 * SS, cx + (dx + 4) * SS, cy - 3 * SS],
                        fill=(206, 138, 62, 235))
        else:
            d.ellipse([cx + (dx - 8) * SS, cy - 12 * SS, cx + (dx + 8) * SS, cy - 2 * SS],
                      fill=PAL["cream"], outline=PAL["outline"])
            d.ellipse([cx + (dx - 5) * SS, cy - 10 * SS, cx + (dx + 5) * SS, cy - 4 * SS],
                      fill=(200, 156, 82, 255))
    save(img, W, H, os.path.join(ART, "furniture", name + ".png"))
    return {"file": "furniture/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": 108}


def f_stove():
    W, H = 128, 132
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 56 * SS
    shadow(d, cx, 100 * SS, 96 * SS, 30 * SS)
    iso_box(d, cx, cy, 92 * SS, 46 * SS, 30 * SS, PAL["steel"], PAL["steel_d"], shade(PAL["steel"], 1.1))
    for dx, dy in ((-18, -2), (18, -2), (0, 12)):
        d.ellipse([cx + (dx - 12) * SS, cy + (dy - 6) * SS, cx + (dx + 12) * SS, cy + (dy + 6) * SS],
                  fill=(70, 62, 58, 255), outline=PAL["outline"])
    d.ellipse([cx - 6 * SS, cy - 4 * SS, cx + 6 * SS, cy + 4 * SS], fill=(214, 96, 52, 235))
    save(img, W, H, os.path.join(ART, "furniture", "stove.png"))
    return {"file": "furniture/stove.png", "w": W, "h": H, "base_x": W // 2, "base_y": 100}


def f_drinks():
    W, H = 120, 150
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 52 * SS
    shadow(d, cx, 116 * SS, 88 * SS, 26 * SS)
    iso_box(d, cx, cy, 80 * SS, 40 * SS, 58 * SS, PAL["teal"], PAL["teal_d"], shade(PAL["teal"], 1.12))
    # glass window + cups
    d.polygon([(cx - 30 * SS, cy + 10 * SS), (cx - 4 * SS, cy + 23 * SS), (cx - 4 * SS, cy + 45 * SS),
               (cx - 30 * SS, cy + 32 * SS)], fill=PAL["glass"], outline=PAL["outline"])
    for i in range(3):
        x = cx - 22 * SS + i * 8 * SS
        d.rectangle([x, cy + 34 * SS - i * 4 * SS, x + 5 * SS, cy + 42 * SS - i * 4 * SS], fill=PAL["cream"])
    d.rectangle([cx - 6 * SS, cy - 18 * SS, cx + 6 * SS, cy - 10 * SS], fill=PAL["brass"], outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "drinks_machine.png"))
    return {"file": "furniture/drinks_machine.png", "w": W, "h": H, "base_x": W // 2, "base_y": 116}


def f_fridge():
    W, H = 116, 150
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 52 * SS
    shadow(d, cx, 116 * SS, 84 * SS, 26 * SS)
    iso_box(d, cx, cy, 76 * SS, 38 * SS, 62 * SS, PAL["cream"], shade(PAL["cream"], 0.86), PAL["cream"])
    d.line([(cx - 34 * SS, cy + 14 * SS), (cx, cy + 31 * SS)], fill=PAL["steel_d"], width=2 * SS)
    d.line([(cx, cy + 31 * SS), (cx + 34 * SS, cy + 14 * SS)], fill=PAL["steel_d"], width=2 * SS)
    d.rectangle([cx - 2 * SS, cy + 4 * SS, cx + 2 * SS, cy + 16 * SS], fill=PAL["steel_d"])
    save(img, W, H, os.path.join(ART, "furniture", "fridge.png"))
    return {"file": "furniture/fridge.png", "w": W, "h": H, "base_x": W // 2, "base_y": 116}


def f_cashier():
    W, H = 128, 130
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 58 * SS
    shadow(d, cx, 100 * SS, 92 * SS, 28 * SS)
    iso_box(d, cx, cy, 88 * SS, 44 * SS, 28 * SS, PAL["wood_l"], PAL["wood_d"], PAL["wood"])
    # register
    iso_box(d, cx + 6 * SS, cy - 14 * SS, 34 * SS, 18 * SS, 16 * SS, PAL["steel"], PAL["steel_d"], shade(PAL["steel"], 1.1))
    d.rectangle([cx - 6 * SS, cy - 30 * SS, cx + 22 * SS, cy - 22 * SS], fill=(90, 150, 140, 255), outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "cashier.png"))
    return {"file": "furniture/cashier.png", "w": W, "h": H, "base_x": W // 2, "base_y": 100}


def f_plant():
    W, H = 90, 140
    img = new(W, H); d = ImageDraw.Draw(img)
    cx = W * SS / 2
    shadow(d, cx, 122 * SS, 52 * SS, 16 * SS)
    d.polygon([(cx - 20 * SS, 92 * SS), (cx + 20 * SS, 92 * SS), (cx + 14 * SS, 124 * SS), (cx - 14 * SS, 124 * SS)],
              fill=PAL["terracotta"], outline=PAL["outline"])
    for ang, ln in ((-0.9, 46), (-0.35, 58), (0.25, 54), (0.85, 44), (0.0, 62)):
        x2 = cx + math.sin(ang) * ln * SS
        y2 = 92 * SS - math.cos(ang) * ln * SS
        d.line([(cx, 92 * SS), (x2, y2)], fill=PAL["green_d"], width=4 * SS)
        d.ellipse([x2 - 9 * SS, y2 - 7 * SS, x2 + 9 * SS, y2 + 7 * SS], fill=PAL["green"], outline=PAL["green_d"])
    save(img, W, H, os.path.join(ART, "furniture", "plant.png"))
    return {"file": "furniture/plant.png", "w": W, "h": H, "base_x": W // 2, "base_y": 122}


def f_rug():
    W, H = 200, 110
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, H * SS / 2
    d.polygon(dia(cx, cy, 180 * SS, 88 * SS), fill=(148, 62, 54, 235), outline=PAL["outline"])
    d.polygon(dia(cx, cy, 140 * SS, 66 * SS), fill=None, outline=(214, 170, 84, 235), width=3 * SS)
    d.polygon(dia(cx, cy, 70 * SS, 32 * SS), fill=(196, 140, 70, 200))
    save(img, W, H, os.path.join(ART, "furniture", "rug.png"))
    return {"file": "furniture/rug.png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


def f_poster():
    W, H = 70, 110
    img = new(W, H); d = ImageDraw.Draw(img)
    d.rectangle([6 * SS, 6 * SS, 64 * SS, 104 * SS], fill=PAL["cream"], outline=PAL["outline"], width=2 * SS)
    d.rectangle([12 * SS, 14 * SS, 58 * SS, 60 * SS], fill=shade(PAL["teal"], 1.1), outline=PAL["outline"])
    d.ellipse([24 * SS, 22 * SS, 46 * SS, 44 * SS], fill=PAL["brass"])
    for i in range(3):
        d.line([(16 * SS, (74 + i * 9) * SS), (54 * SS, (74 + i * 9) * SS)], fill=PAL["wood_d"], width=2 * SS)
    save(img, W, H, os.path.join(ART, "furniture", "poster.png"))
    return {"file": "furniture/poster.png", "w": W, "h": H, "base_x": W // 2, "base_y": 104}


def f_shelf():
    W, H = 128, 150
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 56 * SS
    shadow(d, cx, 120 * SS, 92 * SS, 26 * SS)
    iso_box(d, cx, cy, 88 * SS, 44 * SS, 56 * SS, PAL["wood"], PAL["wood_d"], PAL["wood_l"])
    for i in range(2):
        y = cy + (18 + i * 22) * SS
        d.line([(cx - 40 * SS, y), (cx, y + 20 * SS)], fill=PAL["wood_l"], width=3 * SS)
        for j in range(3):
            x = cx - 32 * SS + j * 12 * SS
            d.rectangle([x, y - 10 * SS, x + 8 * SS, y - 1 * SS], fill=PAL["brass"] if j % 2 else PAL["cream"],
                        outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "shelf.png"))
    return {"file": "furniture/shelf.png", "w": W, "h": H, "base_x": W // 2, "base_y": 120}


# ------------------------------------------------------------ customers
def customer(name, skin, shirt, pants, hair, accent, seed=0):
    W, H = 92, 150
    img = new(W, H); d = ImageDraw.Draw(img)
    cx = W * SS / 2
    shadow(d, cx, 138 * SS, 56 * SS, 18 * SS)
    # legs
    d.rectangle([cx - 15 * SS, 96 * SS, cx - 3 * SS, 134 * SS], fill=pants, outline=PAL["outline"])
    d.rectangle([cx + 3 * SS, 96 * SS, cx + 15 * SS, 134 * SS], fill=shade(pants, 0.86), outline=PAL["outline"])
    # body (galabeya / shirt shape)
    d.polygon([(cx - 24 * SS, 52 * SS), (cx + 24 * SS, 52 * SS), (cx + 20 * SS, 100 * SS), (cx - 20 * SS, 100 * SS)],
              fill=shirt, outline=PAL["outline"])
    d.line([(cx, 56 * SS), (cx, 96 * SS)], fill=shade(shirt, 0.86), width=2 * SS)
    # arms
    d.line([(cx - 24 * SS, 58 * SS), (cx - 30 * SS, 88 * SS)], fill=shade(shirt, 0.92), width=7 * SS)
    d.line([(cx + 24 * SS, 58 * SS), (cx + 30 * SS, 88 * SS)], fill=shade(shirt, 0.92), width=7 * SS)
    d.ellipse([cx - 34 * SS, 84 * SS, cx - 26 * SS, 92 * SS], fill=skin)
    d.ellipse([cx + 26 * SS, 84 * SS, cx + 34 * SS, 92 * SS], fill=skin)
    # neck + head
    d.rectangle([cx - 6 * SS, 42 * SS, cx + 6 * SS, 54 * SS], fill=skin, outline=PAL["outline"])
    d.ellipse([cx - 20 * SS, 8 * SS, cx + 20 * SS, 50 * SS], fill=skin, outline=PAL["outline"])
    # hair / headwear
    if accent == "tarboosh":
        d.polygon([(cx - 16 * SS, 16 * SS), (cx + 16 * SS, 16 * SS), (cx + 13 * SS, 4 * SS), (cx - 13 * SS, 4 * SS)],
                  fill=(150, 46, 46, 255), outline=PAL["outline"])
        d.line([(cx - 13 * SS, 12 * SS), (cx + 13 * SS, 12 * SS)], fill=(70, 30, 30, 255), width=2 * SS)
    elif accent == "hijab":
        d.ellipse([cx - 24 * SS, 4 * SS, cx + 24 * SS, 56 * SS], fill=hair, outline=PAL["outline"])
        d.ellipse([cx - 16 * SS, 14 * SS, cx + 16 * SS, 48 * SS], fill=skin)
        d.polygon([(cx - 24 * SS, 40 * SS), (cx + 24 * SS, 40 * SS), (cx + 20 * SS, 66 * SS), (cx - 20 * SS, 66 * SS)],
                  fill=hair, outline=PAL["outline"])
    else:
        d.ellipse([cx - 20 * SS, 4 * SS, cx + 20 * SS, 30 * SS], fill=hair, outline=PAL["outline"])
    # eyes + smile
    d.ellipse([cx - 9 * SS, 24 * SS, cx - 4 * SS, 29 * SS], fill=(40, 30, 26, 255))
    d.ellipse([cx + 4 * SS, 24 * SS, cx + 9 * SS, 29 * SS], fill=(40, 30, 26, 255))
    d.arc([cx - 8 * SS, 28 * SS, cx + 8 * SS, 40 * SS], start=20, end=160, fill=(120, 70, 60, 255), width=2 * SS)
    save(img, W, H, os.path.join(ART, "customers", name + ".png"))
    return {"file": "customers/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": 138}


# ---------------------------------------------------------------- staff
def staff_member(name, skin, uniform, accent, role):
    """فريق العمل: نفس بنية الزبون بس بزيّ شغل وعلامة وظيفة."""
    W, H = 92, 150
    img = new(W, H); d = ImageDraw.Draw(img)
    cx = W * SS / 2
    shadow(d, cx, 138 * SS, 56 * SS, 18 * SS)
    # legs
    d.rectangle([cx - 15 * SS, 96 * SS, cx - 3 * SS, 134 * SS], fill=(62, 54, 50, 255), outline=PAL["outline"])
    d.rectangle([cx + 3 * SS, 96 * SS, cx + 15 * SS, 134 * SS], fill=(48, 42, 40, 255), outline=PAL["outline"])
    # body
    d.polygon([(cx - 24 * SS, 52 * SS), (cx + 24 * SS, 52 * SS), (cx + 20 * SS, 100 * SS), (cx - 20 * SS, 100 * SS)],
              fill=uniform, outline=PAL["outline"])
    d.line([(cx, 56 * SS), (cx, 96 * SS)], fill=shade(uniform, 0.86), width=2 * SS)
    # arms
    d.line([(cx - 24 * SS, 58 * SS), (cx - 30 * SS, 88 * SS)], fill=shade(uniform, 0.92), width=7 * SS)
    d.line([(cx + 24 * SS, 58 * SS), (cx + 30 * SS, 88 * SS)], fill=shade(uniform, 0.92), width=7 * SS)
    d.ellipse([cx - 34 * SS, 84 * SS, cx - 26 * SS, 92 * SS], fill=skin)
    d.ellipse([cx + 26 * SS, 84 * SS, cx + 34 * SS, 92 * SS], fill=skin)
    # neck + head
    d.rectangle([cx - 6 * SS, 42 * SS, cx + 6 * SS, 54 * SS], fill=skin, outline=PAL["outline"])
    d.ellipse([cx - 20 * SS, 8 * SS, cx + 20 * SS, 50 * SS], fill=skin, outline=PAL["outline"])
    # role extras
    if role == "chef":
        # طاقية شيف
        d.rectangle([cx - 17 * SS, 4 * SS, cx + 17 * SS, 16 * SS], fill=PAL["cream"], outline=PAL["outline"])
        d.ellipse([cx - 19 * SS, -10 * SS, cx - 2 * SS, 8 * SS], fill=PAL["cream"], outline=PAL["outline"])
        d.ellipse([cx + 2 * SS, -10 * SS, cx + 19 * SS, 8 * SS], fill=PAL["cream"], outline=PAL["outline"])
        # مريلة
        d.rectangle([cx - 14 * SS, 66 * SS, cx + 14 * SS, 100 * SS], fill=shade(PAL["cream"], 0.96), outline=PAL["outline"])
    elif role == "waiter":
        # بيبيون + صينية
        d.polygon([(cx - 10 * SS, 52 * SS), (cx + 10 * SS, 52 * SS), (cx, 70 * SS)], fill=shade(uniform, 0.7), outline=PAL["outline"])
        d.ellipse([cx + 16 * SS, 70 * SS, cx + 46 * SS, 84 * SS], fill=PAL["steel"], outline=PAL["outline"])
        d.ellipse([cx + 26 * SS, 60 * SS, cx + 38 * SS, 72 * SS], fill=PAL["cream"], outline=PAL["outline"])
    elif role == "cashier":
        # كرافتة وشريط كاشير
        d.polygon([(cx - 5 * SS, 52 * SS), (cx + 5 * SS, 52 * SS), (cx, 78 * SS)], fill=PAL["brass"], outline=PAL["outline"])
        d.rectangle([cx - 22 * SS, 74 * SS, cx - 10 * SS, 82 * SS], fill=PAL["cream"], outline=PAL["outline"])
    elif role == "cleaner":
        # طاقية ومقشة
        d.rectangle([cx - 18 * SS, 8 * SS, cx + 18 * SS, 18 * SS], fill=shade(uniform, 0.7), outline=PAL["outline"])
        d.line([(cx + 34 * SS, 40 * SS), (cx + 40 * SS, 126 * SS)], fill=PAL["wood"], width=5 * SS)
        d.polygon([(cx + 28 * SS, 126 * SS), (cx + 52 * SS, 126 * SS), (cx + 48 * SS, 142 * SS), (cx + 32 * SS, 142 * SS)],
                  fill=PAL["sand_d"], outline=PAL["outline"])
    else:
        # مساعد مطبخ: بندانة ومريلة
        d.rectangle([cx - 19 * SS, 10 * SS, cx + 19 * SS, 20 * SS], fill=accent, outline=PAL["outline"])
        d.rectangle([cx - 13 * SS, 68 * SS, cx + 13 * SS, 100 * SS], fill=accent, outline=PAL["outline"])
    # eyes + smile
    d.ellipse([cx - 9 * SS, 24 * SS, cx - 4 * SS, 29 * SS], fill=(40, 30, 26, 255))
    d.ellipse([cx + 4 * SS, 24 * SS, cx + 9 * SS, 29 * SS], fill=(40, 30, 26, 255))
    d.arc([cx - 8 * SS, 28 * SS, cx + 8 * SS, 40 * SS], start=20, end=160, fill=(120, 70, 60, 255), width=2 * SS)
    os.makedirs(os.path.join(ART, "staff"), exist_ok=True)
    save(img, W, H, os.path.join(ART, "staff", name + ".png"))
    return {"file": "staff/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": 138}


def f_oven():
    W, H = 128, 140
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 58 * SS
    shadow(d, cx, 104 * SS, 96 * SS, 30 * SS)
    iso_box(d, cx, cy, 92 * SS, 46 * SS, 40 * SS, PAL["terracotta"], PAL["terracotta_d"], shade(PAL["terracotta"], 1.12))
    d.rectangle([cx - 22 * SS, cy + 6 * SS, cx + 22 * SS, cy + 30 * SS], fill=(60, 34, 24, 255), outline=PAL["outline"])
    d.ellipse([cx - 14 * SS, cy + 10 * SS, cx + 14 * SS, cy + 26 * SS], fill=(226, 132, 62, 235), outline=PAL["outline"])
    d.rectangle([cx - 28 * SS, cy - 8 * SS, cx + 28 * SS, cy + 2 * SS], fill=PAL["brass"], outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "oven.png"))
    return {"file": "furniture/oven.png", "w": W, "h": H, "base_x": W // 2, "base_y": 104}


def f_fryer():
    W, H = 120, 136
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 56 * SS
    shadow(d, cx, 102 * SS, 88 * SS, 28 * SS)
    iso_box(d, cx, cy, 84 * SS, 42 * SS, 34 * SS, PAL["steel"], PAL["steel_d"], shade(PAL["steel"], 1.1))
    d.rectangle([cx - 26 * SS, cy + 2 * SS, cx + 26 * SS, cy + 18 * SS], fill=(84, 74, 62, 255), outline=PAL["outline"])
    d.rectangle([cx - 30 * SS, cy - 22 * SS, cx + 30 * SS, cy - 12 * SS], fill=PAL["brass"], outline=PAL["outline"])
    d.line([(cx + 30 * SS, cy - 17 * SS), (cx + 44 * SS, cy - 30 * SS)], fill=PAL["steel_d"], width=5 * SS)
    save(img, W, H, os.path.join(ART, "furniture", "fryer.png"))
    return {"file": "furniture/fryer.png", "w": W, "h": H, "base_x": W // 2, "base_y": 102}


def f_grill():
    W, H = 128, 138
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 58 * SS
    shadow(d, cx, 104 * SS, 92 * SS, 30 * SS)
    iso_box(d, cx, cy, 92 * SS, 46 * SS, 26 * SS, (86, 74, 66, 255), (58, 48, 42, 255), (108, 94, 84, 255))
    for dx in (-24, 0, 24):
        d.line([(cx + (dx - 10) * SS, cy - 4 * SS), (cx + (dx + 10) * SS, cy + 10 * SS)], fill=PAL["wood_l"], width=3 * SS)
        d.ellipse([cx + (dx - 4) * SS, cy - 8 * SS, cx + (dx + 4) * SS, cy], fill=(206, 132, 72, 235))
    d.rectangle([cx - 34 * SS, cy + 16 * SS, cx + 34 * SS, cy + 26 * SS], fill=PAL["terracotta_d"], outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "grill.png"))
    return {"file": "furniture/grill.png", "w": W, "h": H, "base_x": W // 2, "base_y": 104}


def f_juicer():
    W, H = 116, 136
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, 54 * SS
    shadow(d, cx, 100 * SS, 84 * SS, 26 * SS)
    iso_box(d, cx, cy, 80 * SS, 40 * SS, 32 * SS, PAL["teal"], PAL["teal_d"], shade(PAL["teal"], 1.15))
    d.ellipse([cx - 18 * SS, cy - 26 * SS, cx + 18 * SS, cy - 4 * SS], fill=PAL["glass"], outline=PAL["outline"])
    d.rectangle([cx - 10 * SS, cy + 4 * SS, cx + 10 * SS, cy + 16 * SS], fill=(232, 152, 62, 235), outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "juicer.png"))
    return {"file": "furniture/juicer.png", "w": W, "h": H, "base_x": W // 2, "base_y": 100}



# ------------------------------------------------------ customers v2 (2026-12)
def _figure(name, skin, shirt, pants, hair, accent, style="shirt", age="adult", seed=0):
    """شخصية بشرية بأسلوب 2D isometric واضح على الموبايل:
    خط خارجي غامق، تلات درجات لكل قماش، راس كبيرة شوية، وسيليت مميز لكل نمط."""
    W, H = 96, 168
    img = new(W, H)
    d = ImageDraw.Draw(img)
    cx = W * SS / 2
    OL = PAL["outline"]
    dark = shade(shirt, 0.78)
    light = shade(shirt, 1.14)
    skin_d = shade(skin, 0.84)

    shadow(d, cx, 156 * SS, 62 * SS, 20 * SS)

    # رجلين و جزمة
    d.rectangle([cx - 17 * SS, 112 * SS, cx - 3 * SS, 150 * SS], fill=pants, outline=OL)
    d.rectangle([cx + 3 * SS, 112 * SS, cx + 17 * SS, 150 * SS], fill=shade(pants, 0.86), outline=OL)
    d.rectangle([cx - 19 * SS, 150 * SS, cx - 1 * SS, 158 * SS], fill=(70, 52, 40, 255), outline=OL)
    d.rectangle([cx + 1 * SS, 150 * SS, cx + 19 * SS, 158 * SS], fill=(58, 42, 32, 255), outline=OL)

    # جسم
    if style == "galabeya":
        body = [(cx - 26 * SS, 62 * SS), (cx + 26 * SS, 62 * SS), (cx + 30 * SS, 140 * SS), (cx - 30 * SS, 140 * SS)]
    elif style == "dress":
        body = [(cx - 24 * SS, 62 * SS), (cx + 24 * SS, 62 * SS), (cx + 32 * SS, 132 * SS), (cx - 32 * SS, 132 * SS)]
    elif style == "overalls":
        body = [(cx - 25 * SS, 62 * SS), (cx + 25 * SS, 62 * SS), (cx + 23 * SS, 118 * SS), (cx - 23 * SS, 118 * SS)]
    else:
        body = [(cx - 24 * SS, 62 * SS), (cx + 24 * SS, 62 * SS), (cx + 21 * SS, 116 * SS), (cx - 21 * SS, 116 * SS)]
    d.polygon(body, fill=shirt, outline=OL)
    # درجة ظل على الجنب الشمال و لمعة على اليمين
    d.line([(cx - 18 * SS, 66 * SS), (cx - 16 * SS, body[2][1] - 6 * SS)], fill=dark, width=6 * SS)
    d.line([(cx + 16 * SS, 66 * SS), (cx + 14 * SS, body[2][1] - 6 * SS)], fill=light, width=4 * SS)

    # تفاصيل الزي
    if style == "galabeya":
        d.line([(cx, 66 * SS), (cx, 138 * SS)], fill=dark, width=2 * SS)
        d.line([(cx - 10 * SS, 66 * SS), (cx, 78 * SS), (cx + 10 * SS, 66 * SS)], fill=light, width=2 * SS)
    elif style == "overalls":
        d.rectangle([cx - 16 * SS, 84 * SS, cx + 16 * SS, 118 * SS], fill=shade(pants, 1.05), outline=OL)
        d.line([(cx - 20 * SS, 66 * SS), (cx - 12 * SS, 86 * SS)], fill=shade(pants, 1.05), width=5 * SS)
        d.line([(cx + 20 * SS, 66 * SS), (cx + 12 * SS, 86 * SS)], fill=shade(pants, 1.05), width=5 * SS)
    elif style == "dress":
        for i in range(3):
            y = (96 + i * 12) * SS
            d.line([(cx - 22 * SS, y), (cx + 22 * SS, y)], fill=dark, width=2 * SS)
    elif style == "vest":
        d.polygon([(cx - 24 * SS, 62 * SS), (cx - 6 * SS, 62 * SS), (cx - 10 * SS, 112 * SS), (cx - 22 * SS, 112 * SS)],
                  fill=dark, outline=OL)
        d.polygon([(cx + 24 * SS, 62 * SS), (cx + 6 * SS, 62 * SS), (cx + 10 * SS, 112 * SS), (cx + 22 * SS, 112 * SS)],
                  fill=dark, outline=OL)
        d.polygon([(cx - 6 * SS, 62 * SS), (cx + 6 * SS, 62 * SS), (cx, 76 * SS)], fill=PAL["cream"], outline=OL)
    else:
        # قبة القميص و الكرافتة
        d.line([(cx - 8 * SS, 62 * SS), (cx, 74 * SS), (cx + 8 * SS, 62 * SS)], fill=light, width=2 * SS)
        d.line([(cx - 14 * SS, 96 * SS), (cx + 14 * SS, 96 * SS)], fill=dark, width=2 * SS)

    # دراعات
    d.line([(cx - 24 * SS, 68 * SS), (cx - 31 * SS, 104 * SS)], fill=dark, width=9 * SS)
    d.line([(cx + 24 * SS, 68 * SS), (cx + 31 * SS, 104 * SS)], fill=light, width=9 * SS)
    d.ellipse([cx - 37 * SS, 100 * SS, cx - 25 * SS, 112 * SS], fill=skin, outline=OL)
    d.ellipse([cx + 25 * SS, 100 * SS, cx + 37 * SS, 112 * SS], fill=skin, outline=OL)

    # رقبة و راس
    d.rectangle([cx - 7 * SS, 52 * SS, cx + 7 * SS, 66 * SS], fill=skin_d, outline=OL)
    d.ellipse([cx - 22 * SS, 10 * SS, cx + 22 * SS, 58 * SS], fill=skin, outline=OL)
    d.ellipse([cx - 24 * SS, 30 * SS, cx - 19 * SS, 40 * SS], fill=skin_d, outline=OL)
    d.ellipse([cx + 19 * SS, 30 * SS, cx + 24 * SS, 40 * SS], fill=skin_d, outline=OL)

    # عينين و حواجب و بق
    for ex in (-9, 6):
        d.ellipse([cx + (ex - 4) * SS, 28 * SS, cx + (ex + 4) * SS, 37 * SS], fill=(252, 248, 242, 255), outline=OL)
        d.ellipse([cx + (ex - 1) * SS, 30 * SS, cx + (ex + 3) * SS, 36 * SS], fill=(48, 34, 26, 255))
    d.line([(cx - 13 * SS, 23 * SS), (cx - 4 * SS, 21 * SS)], fill=OL, width=2 * SS)
    d.line([(cx + 3 * SS, 21 * SS), (cx + 12 * SS, 23 * SS)], fill=OL, width=2 * SS)
    d.line([(cx - 1 * SS, 38 * SS), (cx + 2 * SS, 42 * SS)], fill=skin_d, width=2 * SS)
    d.arc([cx - 8 * SS, 42 * SS, cx + 8 * SS, 52 * SS], start=15, end=165, fill=(126, 66, 58, 255), width=2 * SS)

    # شعر / غطا راس / دقن
    if accent == "tarboosh":
        d.polygon([(cx - 17 * SS, 14 * SS), (cx + 17 * SS, 14 * SS), (cx + 13 * SS, -2 * SS), (cx - 13 * SS, -2 * SS)],
                  fill=(158, 44, 44, 255), outline=OL)
        d.line([(cx - 13 * SS, 10 * SS), (cx + 13 * SS, 10 * SS)], fill=(84, 26, 26, 255), width=2 * SS)
        d.line([(cx + 12 * SS, 2 * SS), (cx + 20 * SS, 8 * SS)], fill=(60, 44, 30, 255), width=2 * SS)
    elif accent == "hijab":
        d.ellipse([cx - 27 * SS, 2 * SS, cx + 27 * SS, 64 * SS], fill=hair, outline=OL)
        d.ellipse([cx - 19 * SS, 14 * SS, cx + 19 * SS, 56 * SS], fill=skin)
        d.polygon([(cx - 27 * SS, 44 * SS), (cx + 27 * SS, 44 * SS), (cx + 22 * SS, 74 * SS), (cx - 22 * SS, 74 * SS)],
                  fill=hair, outline=OL)
    elif accent == "cap":
        d.ellipse([cx - 21 * SS, 4 * SS, cx + 21 * SS, 30 * SS], fill=hair, outline=OL)
        d.polygon([(cx - 21 * SS, 18 * SS), (cx + 21 * SS, 18 * SS), (cx + 21 * SS, 10 * SS), (cx - 21 * SS, 10 * SS)],
                  fill=shade(hair, 1.1), outline=OL)
        d.line([(cx + 16 * SS, 14 * SS), (cx + 34 * SS, 14 * SS)], fill=shade(hair, 0.9), width=4 * SS)
    elif accent == "turban":
        d.ellipse([cx - 23 * SS, -2 * SS, cx + 23 * SS, 26 * SS], fill=hair, outline=OL)
        d.line([(cx - 22 * SS, 8 * SS), (cx + 22 * SS, 12 * SS)], fill=shade(hair, 0.8), width=3 * SS)
        d.line([(cx - 20 * SS, 16 * SS), (cx + 20 * SS, 20 * SS)], fill=shade(hair, 0.8), width=3 * SS)
    elif accent == "bun":
        d.ellipse([cx - 21 * SS, 4 * SS, cx + 21 * SS, 30 * SS], fill=hair, outline=OL)
        d.ellipse([cx + 12 * SS, 2 * SS, cx + 30 * SS, 20 * SS], fill=hair, outline=OL)
        d.polygon([(cx - 21 * SS, 16 * SS), (cx - 12 * SS, 30 * SS), (cx - 21 * SS, 34 * SS)], fill=hair, outline=OL)
    elif accent == "grey":
        d.ellipse([cx - 21 * SS, 2 * SS, cx + 21 * SS, 28 * SS], fill=hair, outline=OL)
        d.polygon([(cx - 12 * SS, 44 * SS), (cx + 12 * SS, 44 * SS), (cx + 9 * SS, 58 * SS), (cx - 9 * SS, 58 * SS)],
                  fill=hair, outline=OL)
        d.ellipse([cx - 9 * SS, 42 * SS, cx + 9 * SS, 50 * SS], fill=skin, outline=OL)
    else:  # hair
        d.ellipse([cx - 22 * SS, 2 * SS, cx + 22 * SS, 30 * SS], fill=hair, outline=OL)
        d.polygon([(cx - 22 * SS, 14 * SS), (cx - 14 * SS, 34 * SS), (cx - 22 * SS, 36 * SS)], fill=hair, outline=OL)
        d.polygon([(cx + 22 * SS, 14 * SS), (cx + 14 * SS, 34 * SS), (cx + 22 * SS, 36 * SS)], fill=hair, outline=OL)

    os.makedirs(os.path.join(ART, "customers"), exist_ok=True)
    save(img, W, H, os.path.join(ART, "customers", name + ".png"))
    return {"file": "customers/" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": 156}


def dish_sprite(recipe_id, category, seed=0):
    """شكل الطبق أو الكوباية اللي بيبان على الترابيزة وقت الأكل.
    كل نوع أكل له شكل مختلف: مشويات على أسياخ، مقليات ذهبية، حلويات بطبقات، عيش مدور، وأكل على طبق."""
    import random
    random.seed(seed or (abs(hash(recipe_id)) % 9999))
    W, H = 76, 76
    img = new(W, H)
    d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, H * SS / 2 + 4 * SS
    OL = PAL["outline"]
    os.makedirs(os.path.join(ART, "dishes"), exist_ok=True)

    if category in ("drinks_egyptian", "juices", "world_drinks"):
        coffee_like = recipe_id.startswith("coffee") or recipe_id.startswith("nescafe")
        tea_like = recipe_id.startswith("tea")
        mug_like = recipe_id in ("sahlab", "sahlab_milk", "homos_sham")
        if coffee_like or mug_like:
            # فنجان/مَج على طبق صغير
            d.ellipse([cx - 24 * SS, cy + 8 * SS, cx + 24 * SS, cy + 22 * SS], fill=PAL["cream"], outline=OL)
            top = cy - 16 * SS if mug_like else cy - 14 * SS
            d.polygon([(cx - 15 * SS, top), (cx + 15 * SS, top),
                       (cx + 11 * SS, cy + 10 * SS), (cx - 11 * SS, cy + 10 * SS)], fill=PAL["cream"], outline=OL)
            liquid = (238, 226, 200, 245) if mug_like else (112, 66, 40, 255)
            d.ellipse([cx - 13 * SS, top - 3 * SS, cx + 13 * SS, top + 5 * SS], fill=liquid, outline=OL)
            d.arc([cx + 13 * SS, top - 2 * SS, cx + 28 * SS, cy + 4 * SS], start=270, end=90, fill=OL, width=3 * SS)
        elif tea_like:
            # كوباية شاي رفيعة على استكانة
            d.ellipse([cx - 18 * SS, cy + 10 * SS, cx + 18 * SS, cy + 20 * SS], fill=PAL["brass"], outline=OL)
            d.polygon([(cx - 12 * SS, cy - 24 * SS), (cx + 12 * SS, cy - 24 * SS),
                       (cx + 8 * SS, cy + 12 * SS), (cx - 8 * SS, cy + 12 * SS)], fill=PAL["glass"], outline=OL)
            liquid = (196, 122, 54, 235)
            if recipe_id == "karkadeh":
                liquid = (150, 36, 52, 235)
            elif recipe_id == "sahlab":
                liquid = (240, 230, 206, 245)
            d.polygon([(cx - 10 * SS, cy - 14 * SS), (cx + 10 * SS, cy - 14 * SS),
                       (cx + 7 * SS, cy + 10 * SS), (cx - 7 * SS, cy + 10 * SS)], fill=liquid)
            d.ellipse([cx - 11 * SS, cy - 27 * SS, cx + 11 * SS, cy - 19 * SS], fill=PAL["brass"], outline=OL)
        else:
            # كوباية عصير طويلة بشفاطة و شريحة فاكهة
            d.polygon([(cx - 13 * SS, cy - 24 * SS), (cx + 13 * SS, cy - 24 * SS),
                       (cx + 10 * SS, cy + 22 * SS), (cx - 10 * SS, cy + 22 * SS)], fill=PAL["glass"], outline=OL)
            liquid = (240, 160, 60, 240)
            if recipe_id.startswith("strawberry"):
                liquid = (206, 74, 84, 240)
            elif recipe_id.startswith("lemon"):
                liquid = (222, 226, 132, 240)
            elif recipe_id.startswith("orange"):
                liquid = (238, 154, 52, 240)
            elif recipe_id.startswith("mango"):
                liquid = (246, 190, 66, 240)
            elif recipe_id.startswith("guava"):
                liquid = (226, 128, 108, 240)
            d.polygon([(cx - 11 * SS, cy - 14 * SS), (cx + 11 * SS, cy - 14 * SS),
                       (cx + 8 * SS, cy + 20 * SS), (cx - 8 * SS, cy + 20 * SS)], fill=liquid)
            d.line([(cx + 5 * SS, cy - 30 * SS), (cx + 2 * SS, cy - 4 * SS)], fill=(226, 90, 110, 255), width=4 * SS)
            d.ellipse([cx + 4 * SS, cy - 30 * SS, cx + 16 * SS, cy - 18 * SS], fill=(246, 208, 96, 255), outline=OL)
    else:
        # طبق
        d.ellipse([cx - 27 * SS, cy - 4 * SS, cx + 27 * SS, cy + 22 * SS], fill=PAL["cream"], outline=OL)
        d.ellipse([cx - 21 * SS, cy - 2 * SS, cx + 21 * SS, cy + 16 * SS], fill=shade(PAL["cream"], 0.93), outline=OL)
        palettes = [(178, 120, 62), (150, 96, 48), (198, 148, 84), (146, 110, 66), (206, 172, 96),
                    (168, 84, 72), (120, 132, 84), (188, 128, 96)]
        base = palettes[seed % len(palettes)]
        if category == "grilled":
            # أسياخ مشوية
            for i, dx in enumerate((-14, 0, 14)):
                d.line([(cx + (dx - 12) * SS, cy + 10 * SS), (cx + (dx + 12) * SS, cy - 6 * SS)], fill=PAL["steel_d"], width=2 * SS)
                for k in range(3):
                    px = cx + (dx - 8 + k * 8) * SS
                    py = cy + (6 - k * 5) * SS
                    d.rectangle([px - 4 * SS, py - 4 * SS, px + 4 * SS, py + 4 * SS], fill=shade(base + (255,), 0.9 + 0.06 * k), outline=OL)
        elif category == "fried":
            # قطع ذهبية مقرمشة
            for i in range(7):
                px = cx + random.uniform(-15, 15) * SS
                py = cy + random.uniform(-8, 12) * SS
                r = random.uniform(3.2, 5.0) * SS
                d.ellipse([px - r, py - r, px + r, py + r], fill=(212, 158, 74, 255), outline=OL)
        elif category in ("sweets", "bakery"):
            # قطعة بطبقات و شربات
            d.polygon([(cx - 16 * SS, cy + 12 * SS), (cx - 16 * SS, cy - 6 * SS), (cx + 4 * SS, cy - 14 * SS),
                       (cx + 18 * SS, cy - 4 * SS), (cx + 18 * SS, cy + 12 * SS)],
                      fill=shade(base + (255,), 1.05), outline=OL)
            d.polygon([(cx - 16 * SS, cy - 6 * SS), (cx + 4 * SS, cy - 14 * SS), (cx + 18 * SS, cy - 4 * SS),
                       (cx - 2 * SS, cy + 2 * SS)], fill=shade(base + (255,), 1.25), outline=OL)
            d.ellipse([cx - 2 * SS, cy - 12 * SS, cx + 6 * SS, cy - 4 * SS], fill=(214, 158, 72, 255), outline=OL)
        elif category == "bakery":
            pass
        else:
            # كومة أكل + لمسات
            d.ellipse([cx - 16 * SS, cy - 12 * SS, cx + 16 * SS, cy + 10 * SS], fill=base + (255,), outline=OL)
            d.ellipse([cx - 11 * SS, cy - 14 * SS, cx + 11 * SS, cy + 2 * SS], fill=shade(base + (255,), 1.12), outline=OL)
            for _ in range(6):
                px = random.uniform(cx - 12 * SS, cx + 12 * SS)
                py = random.uniform(cy - 10 * SS, cy + 4 * SS)
                r = random.uniform(1.4, 2.6) * SS
                d.ellipse([px - r, py - r, px + r, py + r],
                          fill=(196, 74, 58, 255) if random.random() < 0.5 else (108, 150, 84, 255))

    save(img, W, H, os.path.join(ART, "dishes", recipe_id + ".png"))
    return {"file": "dishes/" + recipe_id + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


PEOPLE = [
    # name, skin, shirt, pants, hair, accent, style
    ("customer_saidi", (196, 146, 104), (232, 224, 204), (150, 150, 158), (52, 40, 34), "tarboosh", "galabeya"),
    ("customer_student", (184, 132, 92), (64, 106, 148), (58, 60, 72), (36, 30, 28), "hair", "shirt"),
    ("customer_sitta", (206, 158, 118), (146, 66, 96), (96, 62, 74), (86, 48, 68), "hijab", "dress"),
    ("customer_worker", (168, 118, 82), (214, 196, 150), (92, 108, 132), (44, 34, 30), "cap", "overalls"),
    ("customer_grandpa", (198, 152, 112), (238, 232, 218), (156, 148, 132), (206, 202, 196), "grey", "galabeya"),
    ("customer_grandma", (204, 158, 122), (104, 84, 124), (78, 64, 92), (196, 192, 188), "hijab", "dress"),
    ("customer_tourist", (228, 186, 150), (232, 122, 88), (110, 128, 148), (176, 138, 78), "hair", "shirt"),
    ("customer_businessman", (188, 138, 98), (78, 88, 108), (58, 62, 74), (40, 32, 28), "hair", "vest"),
    ("customer_teacher", (200, 150, 110), (86, 140, 120), (70, 80, 96), (54, 40, 34), "bun", "shirt"),
    ("customer_farmer", (172, 122, 86), (188, 172, 132), (84, 92, 72), (48, 38, 30), "turban", "galabeya"),
]


# ------------------------------------------------------------------ ui
def ui_logo():
    W, H = 320, 320
    img = new(W, H); d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, H * SS / 2
    d.ellipse([cx - 148 * SS, cy - 148 * SS, cx + 148 * SS, cy + 148 * SS], fill=(38, 26, 20, 235))
    d.ellipse([cx - 140 * SS, cy - 140 * SS, cx + 140 * SS, cy + 140 * SS], fill=None, outline=PAL["brass"], width=5 * SS)
    # finjan (cup) with saucer
    d.ellipse([cx - 92 * SS, cy + 34 * SS, cx + 92 * SS, cy + 86 * SS], fill=PAL["cream"], outline=PAL["outline"])
    d.polygon([(cx - 56 * SS, cy - 26 * SS), (cx + 56 * SS, cy - 26 * SS), (cx + 34 * SS, cy + 46 * SS),
               (cx - 34 * SS, cy + 46 * SS)], fill=PAL["cream"], outline=PAL["outline"])
    d.ellipse([cx - 56 * SS, cy - 40 * SS, cx + 56 * SS, cy - 12 * SS], fill=(120, 74, 42, 255), outline=PAL["outline"])
    d.arc([cx + 50 * SS, cy - 12 * SS, cx + 84 * SS, cy + 22 * SS], start=280, end=90, fill=PAL["outline"], width=5 * SS)
    # steam
    for i, off in enumerate((-26, 0, 26)):
        d.arc([cx + (off - 14) * SS, cy - 108 * SS, cx + (off + 14) * SS, cy - 56 * SS], start=200, end=20,
              fill=(246, 236, 214, 190), width=3 * SS)
    save(img, W, H, os.path.join(ART, "ui", "logo.png"))
    return {"file": "ui/logo.png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


def ui_icon(name, kind):
    W = H = 64
    img = new(W, H); d = ImageDraw.Draw(img)
    c = (246, 236, 214, 255)
    s = SS
    if kind == "book":
        d.polygon([(14 * s, 16 * s), (50 * s, 16 * s), (50 * s, 50 * s), (14 * s, 50 * s)], fill=None, outline=c, width=3 * s)
        d.line([(32 * s, 16 * s), (32 * s, 50 * s)], fill=c, width=3 * s)
        for i in range(3):
            d.line([(18 * s, (24 + i * 8) * s), (29 * s, (24 + i * 8) * s)], fill=c, width=2 * s)
            d.line([(35 * s, (24 + i * 8) * s), (46 * s, (24 + i * 8) * s)], fill=c, width=2 * s)
    elif kind == "stove":
        d.rectangle([14 * s, 26 * s, 50 * s, 50 * s], fill=None, outline=c, width=3 * s)
        for dx in (22, 32, 42):
            d.ellipse([(dx - 4) * s, 20 * s, (dx + 4) * s, 28 * s], fill=None, outline=c, width=2 * s)
        d.line([(20 * s, 38 * s), (44 * s, 38 * s)], fill=c, width=2 * s)
    elif kind == "missions":
        for i, y in enumerate((20, 32, 44)):
            d.rectangle([14 * s, (y - 4) * s, 22 * s, (y + 4) * s], fill=None, outline=c, width=2 * s)
            d.line([(28 * s, y * s), (50 * s, y * s)], fill=c, width=3 * s)
    elif kind == "shop":
        d.polygon([(14 * s, 24 * s), (50 * s, 24 * s), (46 * s, 50 * s), (18 * s, 50 * s)], fill=None, outline=c, width=3 * s)
        d.arc([24 * s, 12 * s, 40 * s, 30 * s], start=180, end=360, fill=c, width=3 * s)
    elif kind == "decor":
        d.rectangle([16 * s, 30 * s, 48 * s, 50 * s], fill=None, outline=c, width=3 * s)
        d.polygon([(12 * s, 30 * s), (52 * s, 30 * s), (44 * s, 18 * s), (20 * s, 18 * s)], fill=None, outline=c, width=3 * s)
    elif kind == "workers":
        d.ellipse([26 * s, 12 * s, 38 * s, 24 * s], fill=None, outline=c, width=3 * s)
        d.arc([18 * s, 24 * s, 46 * s, 54 * s], start=180, end=360, fill=c, width=3 * s)
    elif kind == "settings":
        d.ellipse([22 * s, 22 * s, 42 * s, 42 * s], fill=None, outline=c, width=3 * s)
        d.ellipse([28 * s, 28 * s, 36 * s, 36 * s], fill=c)
        for ang in range(0, 360, 45):
            x = 32 + math.cos(math.radians(ang)) * 22
            y = 32 + math.sin(math.radians(ang)) * 22
            d.line([(32 + math.cos(math.radians(ang)) * 14, 32 + math.sin(math.radians(ang)) * 14), (x, y)], fill=c, width=3 * s)
    elif kind == "inventory":
        d.rectangle([14 * s, 22 * s, 50 * s, 50 * s], fill=None, outline=c, width=3 * s)
        d.line([(14 * s, 32 * s), (50 * s, 32 * s)], fill=c, width=3 * s)
        d.line([(32 * s, 32 * s), (32 * s, 50 * s)], fill=c, width=2 * s)
    elif kind == "close":
        d.line([(18 * s, 18 * s), (46 * s, 46 * s)], fill=c, width=4 * s)
        d.line([(46 * s, 18 * s), (18 * s, 46 * s)], fill=c, width=4 * s)
    elif kind == "coin":
        d.ellipse([14 * s, 14 * s, 50 * s, 50 * s], fill=None, outline=c, width=4 * s)
        d.line([(26 * s, 24 * s), (38 * s, 24 * s)], fill=c, width=3 * s)
        d.line([(32 * s, 24 * s), (32 * s, 42 * s)], fill=c, width=3 * s)
    elif kind == "star":
        pts = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            r = 22 if i % 2 == 0 else 10
            pts.append((32 * s + math.cos(ang) * r * s, 32 * s + math.sin(ang) * r * s))
        d.polygon(pts, fill=None, outline=c, width=3 * s)
    save(img, W, H, os.path.join(ART, "ui", "icon_" + name + ".png"))
    return {"file": "ui/icon_" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


def ui_food(name, base, top):
    """Small dish icon used by the recipe list (original placeholder)."""
    W = H = 96
    img = new(W, H); d = ImageDraw.Draw(img)
    d.ellipse([8 * SS, 34 * SS, 88 * SS, 82 * SS], fill=PAL["cream"], outline=PAL["outline"])
    d.ellipse([20 * SS, 30 * SS, 76 * SS, 66 * SS], fill=base, outline=PAL["outline"])
    d.ellipse([30 * SS, 34 * SS, 66 * SS, 56 * SS], fill=top)
    save(img, W, H, os.path.join(ART, "ui", "dish_" + name + ".png"))
    return {"file": "ui/dish_" + name + ".png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}



def bg_room():
    """خلفية غرفة القهوة: تدرّج دافئ مع نقش خفيف."""
    W, H = 720, 1280
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        f = y / float(H)
        r = int(252 - 10 * f)
        g = int(240 - 10 * f)
        b = int(228 - 8 * f)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))
    for i in range(0, W + H, 90):
        d.line([(i, 0), (i - H, H)], fill=(226, 212, 194, 70), width=2)
    os.makedirs(os.path.join(ART, "backgrounds"), exist_ok=True)
    img.save(os.path.join(ART, "backgrounds", "room_bg.png"))
    return {"file": "backgrounds/room_bg.png", "w": W, "h": H, "base_x": W // 2, "base_y": H // 2}


def f_door():
    W, H = 130, 190
    img = new(W, H); d = ImageDraw.Draw(img)
    cx = W * SS / 2
    d.polygon([(cx - 46 * SS, 178 * SS), (cx + 46 * SS, 178 * SS), (cx + 46 * SS, 40 * SS),
               (cx, 8 * SS), (cx - 46 * SS, 40 * SS)], fill=PAL["wood_d"], outline=PAL["outline"])
    d.polygon([(cx - 36 * SS, 172 * SS), (cx + 36 * SS, 172 * SS), (cx + 36 * SS, 46 * SS),
               (cx, 18 * SS), (cx - 36 * SS, 46 * SS)], fill=PAL["wood"], outline=PAL["outline"])
    d.ellipse([cx + 22 * SS, 104 * SS, cx + 30 * SS, 112 * SS], fill=PAL["brass"])
    d.rectangle([cx - 50 * SS, 172 * SS, cx + 50 * SS, 182 * SS], fill=PAL["terracotta_d"], outline=PAL["outline"])
    save(img, W, H, os.path.join(ART, "furniture", "door.png"))
    return {"file": "furniture/door.png", "w": W, "h": H, "base_x": W // 2, "base_y": 178}

def main():
    manifest = {"note": "Original placeholder art generated by tools/gen_art.py", "items": {}}
    items = []
    items.append(tile_floor("floor_a", (252, 244, 228, 255), (234, 220, 196, 255), (246, 236, 214, 255), 1))
    items.append(tile_floor("floor_b", (244, 226, 198, 255), (222, 200, 168, 255), (236, 216, 186, 255), 2))
    items.append(tile_floor("floor_c", (234, 212, 184, 255), (210, 184, 152, 255), (226, 202, 172, 255), 3))
    items.append(tile_wall("wall"))
    for fn in (f_table, f_chair, f_counter, f_stove, f_drinks, f_fridge, f_cashier, f_plant, f_rug, f_poster, f_shelf,
               f_oven, f_fryer, f_grill, f_juicer,
               lambda: f_counter_variant("counter_drinks", PAL["teal"], PAL["teal_d"], PAL["steel"]),
               lambda: f_counter_variant("counter_sweets", PAL["wood"], PAL["wood_d"], PAL["cream"])):
        items.append(fn())
    for pname, pskin, pshirt, ppants, phair, paccent, pstyle in PEOPLE:
        items.append(_figure(pname, pskin + (255,), pshirt + (255,), ppants + (255,),
                             phair + (255,), paccent, pstyle))
    items.append(staff_member("staff_chef", (200, 150, 108, 255), (240, 236, 226, 255), PAL["brass"], "chef"))
    items.append(staff_member("staff_waiter", (186, 134, 94, 255), (58, 120, 116, 255), PAL["cream"], "waiter"))
    items.append(staff_member("staff_cashier", (198, 146, 104, 255), (96, 108, 130, 255), PAL["brass"], "cashier"))
    items.append(staff_member("staff_cleaner", (176, 126, 88, 255), (86, 132, 74, 255), PAL["sand"], "cleaner"))
    items.append(staff_member("staff_helper", (204, 156, 114, 255), (226, 216, 196, 255), (176, 96, 62, 255), "helper"))
    items.append(bg_room())
    items.append(f_door())
    items.append(ui_logo())
    for name, kind in (("recipes", "book"), ("kitchen", "stove"), ("missions", "missions"), ("shop", "shop"),
                       ("decor", "decor"), ("workers", "workers"), ("settings", "settings"),
                       ("inventory", "inventory"), ("close", "close"), ("coin", "coin"), ("star", "star")):
        items.append(ui_icon(name, kind))
    items.append(ui_food("koshary", (196, 132, 62, 255), (150, 92, 44, 255)))
    items.append(ui_food("foul", (166, 120, 70, 255), (198, 158, 96, 255)))
    items.append(ui_food("taameya", (150, 116, 60, 255), (176, 142, 74, 255)))
    items.append(ui_food("tea", (120, 86, 52, 255), (176, 132, 80, 255)))
    items.append(ui_food("coffee", (86, 58, 36, 255), (120, 82, 52, 255)))
    items.append(ui_food("sahlab", (232, 220, 196, 255), (214, 190, 150, 255)))
    for it in items:
        manifest["items"][it["file"]] = {k: it[k] for k in ("w", "h", "base_x", "base_y")}
    # أيقونات أطباق لكل وصفة قابلة للعب: بتتولّد من بيانات الوصفات نفسها
    dish_colors = [
        ((196, 132, 62, 255), (150, 92, 44, 255)), ((166, 120, 70, 255), (198, 158, 96, 255)),
        ((150, 116, 60, 255), (176, 142, 74, 255)), ((180, 92, 64, 255), (214, 138, 88, 255)),
        ((120, 146, 88, 255), (168, 190, 116, 255)), ((198, 164, 96, 255), (232, 204, 132, 255)),
        ((148, 74, 86, 255), (196, 116, 128, 255)), ((92, 132, 116, 255), (140, 178, 156, 255)),
    ]
    recipe_files = ("drinks_egyptian", "food_egyptian", "world_kitchen", "fried_grilled",
                    "bakery_sweets", "juices")
    idx = 0
    for rf in recipe_files:
        path = os.path.join(ROOT, "data", "recipes", rf + ".json")
        if not os.path.exists(path):
            continue
        doc = json.load(open(path, encoding="utf-8"))
        for r in doc.get("items", []):
            base, top = dish_colors[idx % len(dish_colors)]
            idx += 1
            it = ui_food(r["id"], base, top)
            manifest["items"][it["file"]] = {k: it[k] for k in ("w", "h", "base_x", "base_y")}
            items.append(it)
            plate = dish_sprite(r["id"], r.get("category", ""), idx)
            manifest["items"][plate["file"]] = {k: plate[k] for k in ("w", "h", "base_x", "base_y")}
            items.append(plate)
    with open(os.path.join(ART, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    print("art files:", len(items))


if __name__ == "__main__":
    main()
