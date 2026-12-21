# -*- coding: utf-8 -*-
"""ظل الجزيرة تحت البلاطة: بنخففه عشان مايبقاش بقعة غامقة على خلفية فاتحة."""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
path = os.path.join(ROOT, "assets", "art", "street", "island_shadow.png")
img = Image.open(path).convert("RGBA")
r, g, b, a = img.split()
a = a.point(lambda p: int(p * 0.34))
out = Image.merge("RGBA", (r, g, b, a))
out.save(path)
print("shadow softened", img.size)
