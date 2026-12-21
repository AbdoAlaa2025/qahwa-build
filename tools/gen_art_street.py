# -*- coding: utf-8 -*-
"""ماشيي الشارع + مباني الشارع بالأسلوب الجديد."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw
import gen_art_chibi as chibi

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")

WALKERS = {
    "walker_a": (chibi.SKINS[1], (250, 160, 180, 255), (110, 150, 210, 255), chibi.HAIRS[0], "shirt", "long"),
    "walker_b": (chibi.SKINS[3], (150, 210, 200, 255), (90, 100, 130, 255), chibi.HAIRS[1], "shirt", "short"),
    "walker_c": (chibi.SKINS[0], (255, 214, 120, 255), (140, 120, 200, 255), chibi.HAIRS[4], "skirt", "bun"),
}


def walkers():
    for name, (skin, shirt, pants, hair, style, hs) in WALKERS.items():
        fig = chibi.figure(skin, shirt, pants, hair, style, hs, None)
        big = fig.resize((906, 1640), Image.LANCZOS)
        big.save(os.path.join(ART, "people", name + ".png"))
    print("walkers", len(WALKERS))


def buildings():
    W, H = 1916, 821
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    colors = [(252, 240, 226, 255), (250, 220, 226, 255), (224, 244, 238, 255), (236, 240, 252, 255)]
    x = 0
    i = 0
    while x < W:
        bw = 300 + (i % 3) * 60
        bh = 560 + (i % 4) * 60
        c = colors[i % len(colors)]
        d.rectangle([x, H - bh, x + bw, H], fill=c, outline=(150, 132, 118, 255), width=6)
        # مظلة مخططة
        d.polygon([(x - 14, H - bh + 90), (x + bw + 14, H - bh + 90), (x + bw + 14, H - bh + 40), (x - 14, H - bh + 40)],
                  fill=(250, 190, 200, 255) if i % 2 else (150, 214, 196, 255), outline=(150, 132, 118, 255), width=5)
        # شبابيك
        for r in range(2):
            for cc in range(2):
                wx = x + 60 + cc * (bw - 160)
                wy = H - bh + 150 + r * 150
                d.rounded_rectangle([wx, wy, wx + 90, wy + 100], radius=12, fill=(190, 226, 246, 255),
                                    outline=(150, 132, 118, 255), width=5)
        # باب
        d.rounded_rectangle([x + bw / 2 - 55, H - 190, x + bw / 2 + 55, H], radius=10,
                            fill=(232, 200, 156, 255), outline=(150, 132, 118, 255), width=5)
        x += bw
        i += 1
    img.save(os.path.join(ART, "street", "street_buildings.png"))
    print("buildings")


if __name__ == "__main__":
    walkers()
    buildings()
