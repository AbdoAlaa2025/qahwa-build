# -*- coding: utf-8 -*-
from PIL import Image
import os

ROOT = "/workspace/qahwet-el-masryeen"
files = [
    "assets/art/customers/customer_saidi.png",
    "assets/art/customers/customer_worker.png",
    "assets/art/customers/seated/saidi_sit0.png",
    "assets/art/staff/staff_waiter.png",
    "assets/art/people/walker_a.png",
]
imgs = []
for f in files:
    p = os.path.join(ROOT, f)
    if os.path.exists(p):
        imgs.append((f.split("/")[-1], Image.open(p).convert("RGBA")))
W = sum(i.width for _, i in imgs) + 10 * len(imgs)
H = max(i.height for _, i in imgs) + 10
sheet = Image.new("RGBA", (W, H), (250, 250, 250, 255))
x = 5
for name, im in imgs:
    sheet.alpha_composite(im, (x, 5))
    x += im.width + 10
sheet.resize((W * 2, H * 2), Image.LANCZOS).save("/downloads/qa/sprite_check.png")
print([n for n, _ in imgs])
