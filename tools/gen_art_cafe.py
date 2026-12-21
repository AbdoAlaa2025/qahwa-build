# -*- coding: utf-8 -*-
"""أصول كافيه كاملة بالأسلوب الجديد: حيطة فاتحة، خشب فاتح، نعناعي، وردي.

بترسم بنفس مقاسات الملفات القديمة ونفس نقاط الارتكاز، فاللعبة مش محتاجة
أي تعديل في الأماكن — بس الشكل بيتغير.

Run: python3 tools/gen_art_cafe.py
"""
import json
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")

OUTLINE = (96, 76, 66, 255)
CREAM = (253, 249, 242, 255)
CREAM_D = (240, 232, 220, 255)
WOOD = (232, 200, 156, 255)
WOOD_D = (206, 170, 124, 255)
WOOD_L = (246, 224, 190, 255)
MINT = (150, 214, 196, 255)
MINT_D = (116, 182, 164, 255)
PINK = (250, 190, 200, 255)
BLUE = (160, 208, 240, 255)
GREEN = (150, 204, 154, 255)
GREEN_D = (116, 172, 122, 255)
WHITE = (255, 255, 255, 255)
GREY = (222, 226, 230, 255)
GREY_D = (186, 192, 198, 255)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(img, rel):
    path = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


def para(d, x0, y0, x1, y1, h, fill, outline=None, width=3):
    """متوازي أضلاع: قاعدة من (x0,y0) لـ(x1,y1) وارتفاع h لفوق."""
    pts = [(x0, y0), (x1, y1), (x1, y1 - h), (x0, y0 - h)]
    d.polygon(pts, fill=fill, outline=outline, width=width)
    return pts


# --------------------------------------------------------------- الحيطة
def wall_face(w, h, x0, y0, x1, y1, art_h, panels=True, window=True):
    img = new(w, h)
    d = ImageDraw.Draw(img)
    para(d, x0, y0, x1, y1, art_h, CREAM)
    # شريط نعناعي عند الأرضية
    para(d, x0, y0, x1, y1, 58, MINT)
    para(d, x0, y0 - 58, x1, y1 - 58, 12, MINT_D)
    # خطوط بانوهات رأسية
    if panels:
        steps = 10
        for i in range(1, steps):
            t = i / float(steps)
            px = x0 + (x1 - x0) * t
            py = y0 + (y1 - y0) * t
            d.line([(px, py - 70), (px, py - art_h + 26)], fill=CREAM_D, width=4)
    # رفوف خشب فاتح عليها برطمانات ولوحات بسيطة — الحيطة متبقاش فاضية
    span = x1 - x0
    for k, t in enumerate((0.12, 0.30, 0.62, 0.84)):
        px = x0 + span * t
        py = y0 + (y1 - y0) * t
        top = py - art_h + 90
        # لوحة مؤطرة
        d.rounded_rectangle([px - 78, top, px + 78, top + 110], radius=10,
                            fill=CREAM_D, outline=WOOD_D, width=6)
        d.ellipse([px - 46, top + 24, px + 10, top + 80], fill=[PINK, MINT, BLUE, GREEN][k % 4])
        d.rectangle([px + 16, top + 40, px + 54, top + 80], fill=[GREEN, PINK, MINT, BLUE][k % 4])
        # رف ببرطمانات تحت اللوحة
        shelf_y = top + 190
        d.rectangle([px - 92, shelf_y, px + 92, shelf_y + 12], fill=WOOD, outline=OUTLINE, width=4)
        for j in range(3):
            jx = px - 58 + j * 58
            d.rounded_rectangle([jx - 18, shelf_y - 56, jx + 18, shelf_y], radius=8,
                                fill=[MINT, PINK, CREAM][(k + j) % 3], outline=OUTLINE, width=4)
    if window:
        # شباك صغير بإطار خشب فاتح وسماء نعناعي
        wx0 = x0 + span * 0.44
        wx1 = x0 + span * 0.56
        wy0 = y0 + (y1 - y0) * 0.44
        wy1 = y0 + (y1 - y0) * 0.56
        d.polygon([(wx0, wy0 - 300), (wx1, wy1 - 300), (wx1, wy1 - 470), (wx0, wy0 - 470)],
                  fill=BLUE, outline=WOOD_D, width=8)
        d.line([((wx0 + wx1) / 2, (wy0 + wy1) / 2 - 300), ((wx0 + wx1) / 2, (wy0 + wy1) / 2 - 470)],
               fill=WOOD_D, width=8)
    return img


def gen_walls():
    # الوش الشمال (wall_back3): قاعدة (147,583) → (1527,1272)، ارتفاع الرسمة 556
    save(wall_face(1632, 1256, 147, 583, 1527, 1272, 556), "street/wall_back3.png")
    # الوش اليمين المشطوف (wall_back4_sheared): قاعدة (0,941) → (1672,1777)، ارتفاع 941
    save(wall_face(1672, 1777, 0, 941, 1672, 1777, 941, window=False), "street/wall_back4_sheared.png")


# --------------------------------------------------------------- البلاط
def gen_floors():
    TW, TH = 128, 64
    cols = [((250, 238, 218, 255), (236, 220, 196, 255), (226, 208, 182, 255)),
            ((244, 228, 202, 255), (230, 210, 184, 255), (220, 198, 170, 255)),
            ((236, 216, 188, 255), (222, 200, 172, 255), (210, 186, 158, 255))]
    for i, (base, grain, grout) in enumerate(cols):
        img = new(TW, TH)
        d = ImageDraw.Draw(img)
        d.polygon([(TW / 2, 0), (TW, TH / 2), (TW / 2, TH), (0, TH / 2)], fill=base, outline=grout)
        for k in range(1, 5):
            t = k / 5.0
            d.line([(TW * t, TH / 2 - TH * t * 0.5 + 4), (TW * t, TH / 2 + TH * t * 0.5 - 4)], fill=grain)
        save(img, "tiles/floor_%s.png" % "abc"[i])
    # حيطة البلاطة الصغيرة (مش مستخدمة في الوش الكبير بس موجودة)
    img = new(128, 150)
    d = ImageDraw.Draw(img)
    d.polygon([(64, 116), (128, 148), (128, 78), (64, 46)], fill=CREAM_D, outline=OUTLINE)
    d.polygon([(64, 116), (0, 148), (0, 78), (64, 46)], fill=CREAM, outline=OUTLINE)
    save(img, "tiles/wall.png")


# --------------------------------------------------------------- الأثاث
def _base(canvas_w, canvas_h):
    img = new(canvas_w, canvas_h)
    return img, ImageDraw.Draw(img)


def chair():
    W, H = 514, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    # ظل
    d.ellipse([cx - 150, base - 40, cx + 150, base + 10], fill=(120, 100, 84, 45))
    # أرجل
    for dx in (-96, 96):
        d.line([(cx + dx, base - 10), (cx + dx, base - 250)], fill=WOOD_D, width=26)
    # ظهر الكرسي: قوس خشب فاتح
    d.rounded_rectangle([cx - 120, base - 470, cx + 120, base - 250], radius=60,
                        fill=WOOD, outline=OUTLINE, width=8)
    d.rounded_rectangle([cx - 86, base - 430, cx + 86, base - 290], radius=44,
                        fill=CREAM, outline=OUTLINE, width=6)
    # القعدة
    d.rounded_rectangle([cx - 140, base - 300, cx + 140, base - 230], radius=26,
                        fill=WOOD_L, outline=OUTLINE, width=8)
    save(img, "furniture/chair.png")


def table():
    W, H = 435, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 150, base - 40, cx + 150, base + 10], fill=(120, 100, 84, 45))
    # رجل واحدة مركزية + قاعدة
    d.line([(cx, base - 20), (cx, base - 250)], fill=WOOD_D, width=30)
    d.ellipse([cx - 90, base - 60, cx + 90, base - 4], fill=WOOD_D, outline=OUTLINE, width=8)
    # سطح مستدير
    d.ellipse([cx - 200, base - 330, cx + 200, base - 230], fill=WOOD_L, outline=OUTLINE, width=9)
    d.ellipse([cx - 170, base - 318, cx + 170, base - 246], fill=WOOD)
    save(img, "furniture/table.png")


def counter(name="counter", w=508, body=WOOD, top=CREAM):
    W, H = w, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 200, base - 50, cx + 200, base + 10], fill=(120, 100, 84, 45))
    d.rounded_rectangle([cx - 190, base - 330, cx + 190, base - 20], radius=24,
                        fill=body, outline=OUTLINE, width=9)
    d.rounded_rectangle([cx - 210, base - 380, cx + 210, base - 320], radius=16,
                        fill=top, outline=OUTLINE, width=9)
    # مقابض
    for dx in (-90, 90):
        d.rounded_rectangle([cx + dx - 34, base - 250, cx + dx + 34, base - 236], radius=8, fill=WOOD_D)
    save(img, "furniture/%s.png" % name)


def stove():
    W, H = 518, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 190, base - 50, cx + 190, base + 10], fill=(120, 100, 84, 45))
    d.rounded_rectangle([cx - 180, base - 330, cx + 180, base - 20], radius=20,
                        fill=GREY, outline=OUTLINE, width=9)
    d.rounded_rectangle([cx - 190, base - 370, cx + 190, base - 320], radius=12,
                        fill=GREY_D, outline=OUTLINE, width=8)
    for dx in (-90, 90):
        d.ellipse([cx + dx - 56, base - 350, cx + dx + 56, base - 300], fill=(90, 96, 104, 255),
                  outline=OUTLINE, width=6)
    save(img, "furniture/stove.png")


def drinks_machine():
    W, H = 390, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 140, base - 40, cx + 140, base + 10], fill=(120, 100, 84, 45))
    d.rounded_rectangle([cx - 130, base - 430, cx + 130, base - 20], radius=22,
                        fill=MINT, outline=OUTLINE, width=9)
    d.rounded_rectangle([cx - 96, base - 380, cx + 96, base - 250], radius=14,
                        fill=CREAM, outline=OUTLINE, width=7)
    d.rounded_rectangle([cx - 40, base - 220, cx + 40, base - 120], radius=10,
                        fill=WOOD_D, outline=OUTLINE, width=7)
    save(img, "furniture/drinks_machine.png")


def fridge():
    W, H = 513, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 150, base - 40, cx + 150, base + 10], fill=(120, 100, 84, 45))
    d.rounded_rectangle([cx - 140, base - 460, cx + 140, base - 20], radius=20,
                        fill=WHITE, outline=OUTLINE, width=9)
    d.line([(cx - 140, base - 300), (cx + 140, base - 300)], fill=OUTLINE, width=8)
    d.rounded_rectangle([cx + 96, base - 420, cx + 112, base - 330], radius=6, fill=GREY_D)
    save(img, "furniture/fridge.png")


def cashier():
    W, H = 516, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 190, base - 50, cx + 190, base + 10], fill=(120, 100, 84, 45))
    d.rounded_rectangle([cx - 180, base - 300, cx + 180, base - 20], radius=20,
                        fill=WOOD, outline=OUTLINE, width=9)
    d.rounded_rectangle([cx - 200, base - 340, cx + 200, base - 290], radius=14,
                        fill=CREAM, outline=OUTLINE, width=9)
    # ماكينة كاشير
    d.rounded_rectangle([cx - 90, base - 430, cx + 40, base - 340], radius=12,
                        fill=GREY, outline=OUTLINE, width=8)
    d.rounded_rectangle([cx - 70, base - 414, cx + 20, base - 360], radius=6, fill=BLUE)
    save(img, "furniture/cashier.png")


def shelf():
    W, H = 512, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.rounded_rectangle([cx - 170, base - 470, cx + 170, base - 20], radius=18,
                        fill=WOOD_L, outline=OUTLINE, width=9)
    for i in range(3):
        y = base - 130 - i * 110
        d.rounded_rectangle([cx - 150, y - 14, cx + 150, y + 4], radius=8, fill=WOOD, outline=OUTLINE, width=6)
        # برطمانات
        for j in range(4):
            x = cx - 108 + j * 72
            d.rounded_rectangle([x - 22, y - 70, x + 22, y - 14], radius=10,
                                fill=[PINK, MINT, BLUE, CREAM][(i + j) % 4], outline=OUTLINE, width=5)
    save(img, "furniture/shelf.png")


def plant():
    W, H = 501, 512
    img, d = _base(W, H)
    cx = W // 2
    base = H - 8
    d.ellipse([cx - 120, base - 40, cx + 120, base + 10], fill=(120, 100, 84, 45))
    # أصيص أبيض
    d.polygon([(cx - 110, base - 150), (cx + 110, base - 150), (cx + 88, base - 10), (cx - 88, base - 10)],
              fill=WHITE, outline=OUTLINE, width=8)
    # ورق أخضر
    for dx, dy, r in ((0, -300, 110), (-90, -240, 80), (90, -240, 80), (-60, -360, 70), (60, -360, 70)):
        d.ellipse([cx + dx - r, base + dy - r, cx + dx + r, base + dy + r], fill=GREEN, outline=GREEN_D, width=7)
    save(img, "furniture/plant.png")


def rug():
    W, H = 200, 110
    img, d = _base(W, H)
    d.ellipse([8, 8, W - 8, H - 8], fill=PINK, outline=OUTLINE, width=5)
    d.ellipse([34, 26, W - 34, H - 26], fill=CREAM, outline=OUTLINE, width=4)
    save(img, "furniture/rug.png")


def door():
    W, H = 130, 190
    img, d = _base(W, H)
    cx = W // 2
    d.polygon([(cx - 50, 182), (cx + 50, 182), (cx + 50, 40), (cx, 10), (cx - 50, 40)],
              fill=WOOD_L, outline=OUTLINE, width=4)
    d.polygon([(cx - 36, 172), (cx + 36, 172), (cx + 36, 50), (cx, 24), (cx - 36, 50)],
              fill=BLUE, outline=OUTLINE, width=3)
    d.ellipse([cx + 20, 110, cx + 30, 120], fill=WOOD_D, outline=OUTLINE)
    save(img, "furniture/door.png")


def counter_variant(name, w, body):
    counter(name=name, w=w, body=body, top=CREAM)


def gen_furniture():
    chair()
    table()
    counter()
    stove()
    drinks_machine()
    fridge()
    cashier()
    shelf()
    plant()
    rug()
    door()
    counter_variant("counter_drinks", 473, MINT)
    counter_variant("counter_display", 508, WOOD)
    counter_variant("counter_sweets", 508, PINK)


def gen_backdrop():
    W, H = 720, 1280
    img = Image.new("RGBA", (W, H), (250, 244, 234, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        f = y / float(H)
        d.line([(0, y), (W, y)], fill=(int(252 - 8 * f), int(242 - 8 * f), int(230 - 6 * f), 255))
    save(img, "backgrounds/room_bg.png")


if __name__ == "__main__":
    gen_backdrop()
    gen_walls()
    gen_floors()
    gen_furniture()
    print("cafe art generated")
