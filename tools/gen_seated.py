#!/usr/bin/env python3
"""يولّد صور قعاد حقيقية لكل زبون من صورته الواقفة.

Legs are rebuilt from the same trousers/shoe pixels so the seated sprite keeps
the standing sprite's palette and scale: hip on the seat surface, thigh running
forward (horizontal), shin dropping to the floor, shoe flat in front of the chair.

Output: assets/art/customers/seated/<id>_sit<0..3>.png
Base anchor (base_y) sits on the hip row so gameplay can place the hip exactly
on the chair seat.
"""
import json
import os
from PIL import Image, ImageDraw

SRC = "assets/art/customers"
OUT = "assets/art/customers/seated"
HIP_ROW = 116          # row where trousers start in the standing art
FOOT_ROW = 172         # shoe bottom: exactly the chair seat height below the hip
CANVAS_W, CANVAS_H = 96, 180


def sample(im, y, x=48):
    px = im.getpixel((x, y))
    return px[:3]


def shade(rgb, k):
    return tuple(max(0, min(255, int(c * k))) for c in rgb)


def rounded(draw, box, radius, fill, outline=None):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline)


def avg_color(im, y0, y1):
    """متوسط لون المنطقة (البكسلات المعتمة بس) — نفس بنطلون/جزمة الزبون بالظبط."""
    px = im.load()
    tot = [0, 0, 0]
    n = 0
    for y in range(y0, y1):
        for x in range(24, 72):
            r, g, b, a = px[x, y]
            if a > 200:
                tot[0] += r
                tot[1] += g
                tot[2] += b
                n += 1
    if n == 0:
        return (60, 60, 70)
    return tuple(int(c / n) for c in tot)


def build(im, pose):
    """يبني صورة قعاد واحدة. pose: 0 مستقيم · 1 رجل على رجل · 2 إيد على الترابيزة · 3 ميل لورا"""
    body = im.crop((0, 0, CANVAS_W, HIP_ROW + 6)).copy()   # القميص بينزل فوق الفخذ شوية
    trousers = avg_color(im, 122, 146)
    shoes = avg_color(im, 150, 159)
    shirt = avg_color(im, 80, 100)
    skin = avg_color(im, 40, 52)

    out = Image.new("RGBA", (CANVAS_W, CANVAS_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(out)

    hip_y = HIP_ROW
    foot_y = FOOT_ROW            # الجزمة على الأرض تحت الحوض بمقدار ارتفاع القعدة بالظبط
    knee_x = 80
    # الرجل البعيدة (أغمق شوية): فخذ أفقي + ساق نازلة + جزمة مفرودة
    rounded(draw, (44, hip_y - 1, knee_x - 2, hip_y + 13), 6, shade(trousers, 0.80))
    rounded(draw, (knee_x - 15, hip_y + 11, knee_x - 5, foot_y - 6), 4, shade(trousers, 0.74))
    draw.ellipse((knee_x - 20, foot_y - 12, knee_x + 1, foot_y), fill=shade(shoes, 0.85))
    # الرجل القريبة
    if pose == 1:
        # رجل على رجل: الفخذ التاني مايل فوق الأول والجزمة معلّقة
        rounded(draw, (44, hip_y - 5, knee_x + 2, hip_y + 9), 6, trousers)
        rounded(draw, (knee_x - 8, hip_y + 3, knee_x + 18, hip_y + 13), 5, trousers)
        rounded(draw, (knee_x + 10, hip_y + 9, knee_x + 20, hip_y + 26), 4, shade(trousers, 0.92))
        draw.ellipse((knee_x + 6, hip_y + 22, knee_x + 27, hip_y + 33), fill=shoes)
    else:
        rounded(draw, (44, hip_y, knee_x, hip_y + 14), 6, trousers)
        rounded(draw, (knee_x - 11, hip_y + 12, knee_x, foot_y - 5), 4, shade(trousers, 0.90))
        draw.ellipse((knee_x - 16, foot_y - 12, knee_x + 7, foot_y), fill=shoes)

    # الجسم فوق الرجلين: القميص بيغطي أول الفخذ فمفيش حد حاد
    torso = body
    if pose == 3:
        torso = body.rotate(-7, resample=Image.BICUBIC, center=(48, HIP_ROW))
    elif pose == 2:
        torso = Image.new("RGBA", (CANVAS_W, HIP_ROW + 6), (0, 0, 0, 0))
        torso.paste(body, (1, 0))
        d2 = ImageDraw.Draw(torso)
        rounded(d2, (64, 92, 88, 101), 5, shirt)
        rounded(d2, (82, 93, 92, 102), 4, skin)
    out.alpha_composite(torso, (0, 0))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    manifest_path = "assets/art/manifest.json"
    manifest = json.load(open(manifest_path, encoding="utf-8"))
    ids = []
    data = json.load(open("data/customers/customers.json", encoding="utf-8"))
    for entry in data.get("items", []):
        ids.append((entry["id"], entry["sprite"].replace("res://assets/art/", "")))
    made = 0
    for cid, rel in ids:
        src = Image.open(os.path.join("assets/art", rel)).convert("RGBA")
        for pose in range(4):
            img = build(src, pose)
            name = "%s_sit%d.png" % (cid, pose)
            path = os.path.join(OUT, name)
            img.save(path)
            key = "customers/seated/" + name
            manifest["items"][key] = {"w": CANVAS_W, "h": CANVAS_H, "base_x": 48, "base_y": HIP_ROW}
            made += 1
    json.dump(manifest, open(manifest_path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print("seated sprites:", made)


if __name__ == "__main__":
    main()
