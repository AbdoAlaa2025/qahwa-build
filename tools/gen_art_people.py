# -*- coding: utf-8 -*-
"""Genrate customer figures v2 + dish sprites, then patch main() to use them.

Run from the project root: python3 tools/gen_art_people.py
"""
import json
import os

SRC = "tools/gen_art.py"
s = open(SRC, encoding="utf-8").read()

if "def customer_v2(" not in s:
    people = '''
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
    d.polygon([(cx - 24 * SS, 64 * SS), (cx - 8 * SS, 64 * SS), (cx - 6 * SS, body[2][1]), (cx - body and 0 or 0) + body[3][0] + 4 * SS, body[3][1]]) if False else None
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
    """شكل الطبق أو الكوباية اللي بيبان على الترابيزة وقت الأكل."""
    import random
    random.seed(seed or (abs(hash(recipe_id)) % 9999))
    W, H = 72, 72
    img = new(W, H)
    d = ImageDraw.Draw(img)
    cx, cy = W * SS / 2, H * SS / 2
    OL = PAL["outline"]
    os.makedirs(os.path.join(ART, "dishes"), exist_ok=True)

    if category in ("drinks_egyptian", "juices", "world_drinks"):
        # كوبايات و أكواب بأشكال مختلفة حسب النوع
        hot = category == "drinks_egyptian"
        if hot and recipe_id in ("coffee_mazbooth", "coffee_mazboot", "tea_plain", "tea_mint"):
            # فنجان قهوة/شاي على طبق
            d.ellipse([cx - 24 * SS, cy + 8 * SS, cx + 24 * SS, cy + 22 * SS], fill=PAL["cream"], outline=OL)
            d.polygon([(cx - 14 * SS, cy - 14 * SS), (cx + 14 * SS, cy - 14 * SS),
                       (cx + 10 * SS, cy + 10 * SS), (cx - 10 * SS, cy + 10 * SS)], fill=PAL["cream"], outline=OL)
            d.ellipse([cx - 12 * SS, cy - 16 * SS, cx + 12 * SS, cy - 8 * SS],
                      fill=(120, 70, 40, 255) if "coffee" in recipe_id else (168, 96, 46, 255), outline=OL)
            d.arc([cx + 12 * SS, cy - 8 * SS, cx + 26 * SS, cy + 4 * SS], start=270, end=90, fill=OL, width=3 * SS)
        elif hot:
            # كوباية شاي/سحلب طويلة
            d.polygon([(cx - 13 * SS, cy - 22 * SS), (cx + 13 * SS, cy - 22 * SS),
                       (cx + 9 * SS, cy + 16 * SS), (cx - 9 * SS, cy + 16 * SS)], fill=PAL["glass"], outline=OL)
            liquid = (196, 122, 54, 235)
            if recipe_id == "karkadeh":
                liquid = (150, 36, 52, 235)
            elif recipe_id == "sahlab":
                liquid = (238, 226, 200, 245)
            d.polygon([(cx - 11 * SS, cy - 12 * SS), (cx + 11 * SS, cy - 12 * SS),
                       (cx + 8 * SS, cy + 14 * SS), (cx - 8 * SS, cy + 14 * SS)], fill=liquid)
            d.ellipse([cx - 12 * SS, cy - 16 * SS, cx + 12 * SS, cy - 8 * SS], fill=PAL["brass"], outline=OL)
        else:
            # كوباية عصير طويلة بشفاطة
            d.polygon([(cx - 12 * SS, cy - 20 * SS), (cx + 12 * SS, cy - 20 * SS),
                       (cx + 9 * SS, cy + 20 * SS), (cx - 9 * SS, cy + 20 * SS)], fill=PAL["glass"], outline=OL)
            liquid = (240, 160, 60, 240)
            if recipe_id == "strawberry_juice":
                liquid = (206, 74, 84, 240)
            elif recipe_id == "lemon_mint":
                liquid = (222, 226, 132, 240)
            elif recipe_id == "orange_juice":
                liquid = (238, 154, 52, 240)
            elif recipe_id == "mango_juice":
                liquid = (246, 190, 66, 240)
            d.polygon([(cx - 10 * SS, cy - 12 * SS), (cx + 10 * SS, cy - 12 * SS),
                       (cx + 8 * SS, cy + 18 * SS), (cx - 8 * SS, cy + 18 * SS)], fill=liquid)
            d.line([(cx + 4 * SS, cy - 26 * SS), (cx + 1 * SS, cy - 2 * SS)], fill=(226, 90, 110, 255), width=4 * SS)
    else:
        # طبق أكل: طبق + كومة أكل + لمسات
        d.ellipse([cx - 26 * SS, cy - 6 * SS, cx + 26 * SS, cy + 20 * SS], fill=PAL["cream"], outline=OL)
        d.ellipse([cx - 20 * SS, cy - 4 * SS, cx + 20 * SS, cy + 14 * SS], fill=shade(PAL["cream"], 0.94), outline=OL)
        palettes = [(178, 120, 62), (150, 96, 48), (198, 148, 84), (146, 110, 66), (206, 172, 96),
                    (168, 84, 72), (120, 132, 84), (188, 128, 96)]
        base = palettes[seed % len(palettes)]
        d.ellipse([cx - 16 * SS, cy - 14 * SS, cx + 16 * SS, cy + 8 * SS], fill=base + (255,), outline=OL)
        d.ellipse([cx - 11 * SS, cy - 16 * SS, cx + 11 * SS, cy + 2 * SS], fill=shade(base + (255,), 1.12), outline=OL)
        for _ in range(6):
            px = random.uniform(cx - 12 * SS, cx + 12 * SS)
            py = random.uniform(cy - 12 * SS, cy + 4 * SS)
            r = random.uniform(1.4, 2.6) * SS
            d.ellipse([px - r, py - r, px + r, py + r], fill=(196, 74, 58, 255) if random.random() < 0.5 else (108, 150, 84, 255))
        if category in ("sweets", "bakery"):
            d.ellipse([cx - 4 * SS, cy - 22 * SS, cx + 4 * SS, cy - 12 * SS], fill=(214, 158, 72, 255), outline=OL)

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

if "def customer_v2(" not in s:
    pass
'''
    s = s.replace("# ------------------------------------------------------------------ ui",
                  people + "\n# ------------------------------------------------------------------ ui", 1)

    # استبدال النداءات في main
    old_calls = '''    items.append(customer("customer_saidi", (198, 146, 104, 255), (226, 216, 196, 255), (150, 150, 158, 255),
                          (52, 40, 34, 255), "tarboosh"))
    items.append(customer("customer_student", (184, 132, 92, 255), (72, 110, 150, 255), (60, 62, 72, 255),
                          (36, 30, 28, 255), "hair"))
    items.append(customer("customer_sitta", (206, 158, 118, 255), (140, 62, 90, 255), (90, 60, 70, 255),
                          (78, 44, 62, 255), "hijab"))'''
    new_calls = '''    for pname, pskin, pshirt, ppants, phair, paccent, pstyle in PEOPLE:
        items.append(_figure(pname, pskin + (255,), pshirt + (255,), ppants + (255,),
                             phair + (255,), paccent, pstyle))'''
    if old_calls in s:
        s = s.replace(old_calls, new_calls, 1)
    else:
        print("WARN: customer calls not found")

    # أطباق لكل وصفة
    old_loop = '''            it = ui_food(r["id"], base, top)
            manifest["items"][it["file"]] = {k: it[k] for k in ("w", "h", "base_x", "base_y")}
            items.append(it)'''
    new_loop = '''            it = ui_food(r["id"], base, top)
            manifest["items"][it["file"]] = {k: it[k] for k in ("w", "h", "base_x", "base_y")}
            items.append(it)
            plate = dish_sprite(r["id"], r.get("category", ""), idx)
            manifest["items"][plate["file"]] = {k: plate[k] for k in ("w", "h", "base_x", "base_y")}
            items.append(plate)'''
    if old_loop in s:
        s = s.replace(old_loop, new_loop, 1)
    else:
        print("WARN: dish loop not found")

    open(SRC, "w", encoding="utf-8").write(s)
    print("gen_art.py patched")
else:
    print("already patched")
