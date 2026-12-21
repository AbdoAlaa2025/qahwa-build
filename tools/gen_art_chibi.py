# -*- coding: utf-8 -*-
"""Chibi cafe characters — big head, small body, bright colours, modern clothes.

Same canvas as the old art (96x168 standing) so the game's scaling, seat
anchoring and seated-pose generator keep working unchanged.
Output: assets/art/customers/customer_<id>.png, assets/art/staff/staff_<job>.png
"""
import os
from PIL import Image, ImageDraw

W, H = 96, 168
SS = 1
OUT_C = "assets/art/customers"
OUT_S = "assets/art/staff"

OUTLINE = (58, 44, 38, 255)
SKINS = [(255, 224, 196, 255), (245, 205, 170, 255), (232, 186, 148, 255), (206, 156, 118, 255)]
HAIRS = [(74, 52, 40, 255), (46, 36, 32, 255), (120, 78, 46, 255), (222, 176, 108, 255),
         (156, 96, 64, 255), (196, 198, 206, 255)]


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def new(w=W, h=H):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((img.width // SS, img.height // SS), Image.LANCZOS).save(path)


def shadow(d, cx, cy, rx, ry):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(60, 44, 34, 60))


def head(d, cx, cy, r, skin, hair, hair_style):
    """Big round head with a simple cartoon face."""
    # ears
    d.ellipse([cx - r - 3, cy - 4, cx - r + 7, cy + 12], fill=shade(skin, 0.94), outline=OUTLINE, width=2)
    d.ellipse([cx + r - 7, cy - 4, cx + r + 3, cy + 12], fill=shade(skin, 0.94), outline=OUTLINE, width=2)
    # face
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=skin, outline=OUTLINE, width=2)
    # hair cap
    if hair_style == "cap":
        d.chord([cx - r - 1, cy - r - 1, cx + r + 1, cy + r - 6], 180, 360, fill=hair, outline=OUTLINE, width=2)
    elif hair_style == "bun":
        d.chord([cx - r - 1, cy - r - 1, cx + r + 1, cy + r - 8], 180, 360, fill=hair, outline=OUTLINE, width=2)
        d.ellipse([cx - 11, cy - r - 14, cx + 11, cy - r + 8], fill=hair, outline=OUTLINE, width=2)
    elif hair_style == "long":
        d.chord([cx - r - 1, cy - r - 1, cx + r + 1, cy + r - 4], 180, 360, fill=hair, outline=OUTLINE, width=2)
        d.rounded_rectangle([cx - r - 2, cy - 8, cx - r + 10, cy + 30], radius=6, fill=hair, outline=OUTLINE, width=2)
        d.rounded_rectangle([cx + r - 10, cy - 8, cx + r + 2, cy + 30], radius=6, fill=hair, outline=OUTLINE, width=2)
    else:  # short
        d.chord([cx - r - 1, cy - r - 1, cx + r + 1, cy + r - 10], 180, 360, fill=hair, outline=OUTLINE, width=2)
    # eyes: big cartoon eyes
    ey = cy + 4
    for sx in (-1, 1):
        ex = cx + sx * 13
        d.ellipse([ex - 8, ey - 9, ex + 8, ey + 9], fill=(255, 255, 255, 255), outline=OUTLINE, width=2)
        d.ellipse([ex - 5, ey - 4, ex + 5, ey + 7], fill=(52, 40, 36, 255))
        d.ellipse([ex - 3, ey - 2, ex + 0, ey + 2], fill=(255, 255, 255, 255))
    # brows
    for sx in (-1, 1):
        ex = cx + sx * 13
        d.line([(ex - 6, ey - 14), (ex + 6, ey - 16)], fill=shade(hair, 0.9), width=3)
    # smile
    d.arc([cx - 8, ey + 6, cx + 8, ey + 20], 15, 165, fill=OUTLINE, width=3)
    # blush
    d.ellipse([cx - 26, ey + 8, cx - 16, ey + 15], fill=(255, 158, 158, 120))
    d.ellipse([cx + 16, ey + 8, cx + 26, ey + 15], fill=(255, 158, 158, 120))


def figure(skin, shirt, pants, hair, style, hair_style, apron=None):
    img = new()
    d = ImageDraw.Draw(img)
    cx = W * SS / 2
    # ---- proportions: head ~36% of the 150px body, body short, legs short
    head_r = 30
    head_cy = 43
    shoulder = head_cy + head_r - 6        # 67
    hip = 118
    foot = 152
    # shadow
    shadow(d, cx, 158 * SS, 40 * SS, 9 * SS)
    # legs
    lw = 8
    d.rounded_rectangle([cx - 17, hip - 6, cx - 17 + lw * 2, foot], radius=6,
                        fill=pants, outline=OUTLINE, width=2)
    d.rounded_rectangle([cx + 17 - lw * 2, hip - 6, cx + 17, foot], radius=6,
                        fill=shade(pants, 0.9), outline=OUTLINE, width=2)
    # shoes
    d.rounded_rectangle([cx - 20, foot - 4, cx - 1, foot + 6], radius=4,
                        fill=(250, 250, 252, 255), outline=OUTLINE, width=2)
    d.rounded_rectangle([cx + 1, foot - 4, cx + 20, foot + 6], radius=4,
                        fill=(236, 236, 240, 255), outline=OUTLINE, width=2)
    # torso
    if style == "skirt":
        body = [cx - 20, shoulder, cx + 20, shoulder, cx + 26, hip + 2, cx - 26, hip + 2]
        d.polygon(body, fill=shirt, outline=OUTLINE)
        d.line(body + [body[0], body[1]], fill=OUTLINE, width=2)
    else:
        d.rounded_rectangle([cx - 21, shoulder, cx + 21, hip + 4], radius=8,
                            fill=shirt, outline=OUTLINE, width=2)
        # side shade for volume
        d.line([(cx - 17, shoulder + 4), (cx - 17, hip)], fill=shade(shirt, 0.86), width=3)
    # arms
    for sx, col in ((-1, shirt), (1, shade(shirt, 0.92))):
        ax = cx + sx * 22
        d.rounded_rectangle([ax - 6, shoulder + 2, ax + 6, hip - 4], radius=6,
                            fill=col, outline=OUTLINE, width=2)
        d.ellipse([ax - 6, hip - 8, ax + 6, hip + 4], fill=skin, outline=OUTLINE, width=2)
    # apron for staff
    if apron is not None:
        d.rounded_rectangle([cx - 15, shoulder + 14, cx + 15, hip + 2], radius=5,
                            fill=apron, outline=OUTLINE, width=2)
    head(d, cx, head_cy, head_r, skin, hair, hair_style)
    return img


# id -> (skin, shirt, pants, hair, style, hair_style, apron)
CUSTOMERS = {
    "saidi":        (0, (94, 178, 232, 255), (66, 84, 120, 255), 0, "shirt", "cap", None),
    "student":      (1, (255, 148, 176, 255), (96, 140, 214, 255), 1, "shirt", "short", None),
    "sitta":        (2, (255, 206, 92, 255), (128, 108, 196, 255), 4, "skirt", "long", None),
    "worker":       (3, (120, 200, 140, 255), (92, 106, 128, 255), 1, "shirt", "cap", None),
    "grandpa":      (1, (168, 196, 226, 255), (128, 132, 146, 255), 5, "shirt", "short", None),
    "grandma":      (0, (232, 168, 208, 255), (150, 140, 190, 255), 5, "skirt", "bun", None),
    "tourist":      (0, (255, 176, 108, 255), (108, 196, 200, 255), 3, "shirt", "short", None),
    "businessman":  (2, (108, 122, 168, 255), (72, 78, 102, 255), 1, "shirt", "short", None),
    "teacher":      (1, (146, 208, 214, 255), (98, 112, 160, 255), 4, "skirt", "long", None),
    "farmer":       (3, (176, 208, 120, 255), (120, 132, 96, 255), 2, "shirt", "cap", None),
}

STAFF = {
    "waiter":  (1, (250, 250, 252, 255), (86, 96, 120, 255), 0, "shirt", "short", (96, 176, 236, 255)),
    "chef":    (0, (250, 250, 252, 255), (86, 96, 120, 255), 1, "shirt", "cap", (255, 255, 255, 255)),
    "cashier": (2, (250, 250, 252, 255), (86, 96, 120, 255), 4, "shirt", "bun", (255, 198, 96, 255)),
    "cleaner": (3, (250, 250, 252, 255), (86, 96, 120, 255), 1, "shirt", "short", (146, 214, 168, 255)),
    "helper":  (1, (250, 250, 252, 255), (86, 96, 120, 255), 3, "shirt", "short", (232, 168, 208, 255)),
}


def main():
    for cid, (sk, sh, pa, ha, st, hs, ap) in CUSTOMERS.items():
        img = figure(SKINS[sk], sh, pa, HAIRS[ha], st, hs, ap)
        save(img, os.path.join(OUT_C, "customer_%s.png" % cid))
    for sid, (sk, sh, pa, ha, st, hs, ap) in STAFF.items():
        img = figure(SKINS[sk], sh, pa, HAIRS[ha], st, hs, ap)
        save(img, os.path.join(OUT_S, "staff_%s.png" % sid))
    print("chibi characters written")


if __name__ == "__main__":
    main()
