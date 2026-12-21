# -*- coding: utf-8 -*-
"""لوحة حيطة جديدة: برواز خشب فاتح + خلفية باستيل + كوب قهوة كرتوني.

بتحل محل poster_qahwa.png الغامقة اللي كانت silhouette أسود.
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art", "furniture")

W, H = 401, 572
SS = 3  # supersample


def draw_poster(w, h):
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    Ws, Hs = w * SS, h * SS
    r = 14 * SS

    # برواز خشب فاتح
    d.rounded_rectangle([0, 0, Ws - 1, Hs - 1], radius=r, fill=(214, 176, 128, 255))
    d.rounded_rectangle([0, 0, Ws - 1, Hs - 1], radius=r, outline=(186, 146, 100, 255), width=3 * SS)
    # حواف داخلية أغمق شوية
    inset = 22 * SS
    d.rounded_rectangle([inset, inset, Ws - inset, Hs - inset], radius=8 * SS, fill=(255, 253, 246, 255))

    # خلفية اللوحة: سماوي باستيل + شمس
    pad = inset + 10 * SS
    d.rounded_rectangle([pad, pad, Ws - pad, Hs - pad], radius=6 * SS, fill=(214, 238, 248, 255))
    d.ellipse([Ws - pad - 90 * SS, pad + 22 * SS, Ws - pad - 30 * SS, pad + 82 * SS], fill=(255, 226, 150, 255))

    # أرضية اللوحة
    floor_y = Hs - pad - 120 * SS
    d.rectangle([pad, floor_y, Ws - pad, Hs - pad], fill=(238, 224, 200, 255))
    d.rounded_rectangle([pad, floor_y, Ws - pad, Hs - pad], radius=0, fill=(238, 224, 200, 255))
    d.line([pad, floor_y, Ws - pad, floor_y], fill=(222, 205, 176, 255), width=3 * SS)

    # طاولة
    cx = Ws // 2
    table_y = floor_y + 46 * SS
    d.ellipse([cx - 130 * SS, table_y - 26 * SS, cx + 130 * SS, table_y + 26 * SS], fill=(255, 255, 255, 255))
    d.ellipse([cx - 130 * SS, table_y - 26 * SS, cx + 130 * SS, table_y + 26 * SS], outline=(226, 214, 196, 255), width=3 * SS)

    # كوب قهوة
    cup_w, cup_h = 120 * SS, 92 * SS
    cup_l = cx - cup_w // 2
    cup_t = table_y - cup_h - 6 * SS
    d.rounded_rectangle([cup_l, cup_t, cup_l + cup_w, cup_t + cup_h], radius=16 * SS, fill=(255, 255, 255, 255))
    d.rounded_rectangle([cup_l, cup_t, cup_l + cup_w, cup_t + cup_h], radius=16 * SS, outline=(203, 178, 148, 255), width=3 * SS)
    # القهوة
    d.rounded_rectangle([cup_l + 9 * SS, cup_t + 12 * SS, cup_l + cup_w - 9 * SS, cup_t + 40 * SS],
                        radius=8 * SS, fill=(120, 82, 56, 255))
    # يد الكوب
    d.arc([cup_l + cup_w - 12 * SS, cup_t + 24 * SS, cup_l + cup_w + 42 * SS, cup_t + 66 * SS],
          start=-80, end=80, fill=(203, 178, 148, 255), width=7 * SS)

    # بخار
    for i, dx in enumerate((-26, 4, 34)):
        x = cx + dx * SS
        top = cup_t - (58 + i % 2 * 10) * SS
        d.arc([x - 16 * SS, top, x + 16 * SS, top + 40 * SS], start=200, end=340,
              fill=(255, 255, 255, 255), width=5 * SS)

    # حبيبات على الطاولة
    for dx, dy in ((-84, 6), (86, 10)):
        d.ellipse([cx + dx * SS - 7 * SS, table_y + dy * SS - 7 * SS,
                   cx + dx * SS + 7 * SS, table_y + dy * SS + 7 * SS], fill=(196, 168, 132, 255))

    return img.resize((w, h), Image.LANCZOS)


poster = draw_poster(W, H)
poster.save(os.path.join(ART, "poster_qahwa.png"))
poster.resize((70, 110), Image.LANCZOS).save(os.path.join(ART, "poster.png"))
print("poster rebuilt", poster.size)
