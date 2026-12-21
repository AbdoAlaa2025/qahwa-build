# -*- coding: utf-8 -*-
"""قبل/بعد جنب بعض في صورة واحدة (الليبل بالإنجليزي لأن الرسم العربي محتاج libraqm)."""
from PIL import Image, ImageDraw, ImageFont

BEFORE = "/downloads/qa/300_busy_full_080.png"
AFTER = "/downloads/qa/after_style_v1.png"
OUT = "/downloads/qa/style_before_after.png"

FONT = "/usr/share/fonts/truetype/cairo/Cairo-Bold.ttf"

b = Image.open(BEFORE).convert("RGB")
a = Image.open(AFTER).convert("RGB")
w = 900
h = int(b.height * (w / b.width))
b = b.resize((w, h), Image.LANCZOS)
a = a.resize((w, h), Image.LANCZOS)

pad = 24
label_h = 58
sheet = Image.new("RGB", (w * 2 + pad * 3, h + label_h + pad * 2), (246, 242, 234))
sheet.paste(b, (pad, pad + label_h))
sheet.paste(a, (pad * 2 + w, pad + label_h))

d = ImageDraw.Draw(sheet)
try:
    f = ImageFont.truetype(FONT, 32)
except Exception:
    f = ImageFont.load_default()

d.text((pad + 6, pad + 12), "BEFORE", font=f, fill=(150, 104, 74))
d.text((pad * 2 + w + 6, pad + 12), "AFTER", font=f, fill=(46, 140, 116))
# خط فاصل
d.rectangle([pad + w + pad // 2 - 1, pad + label_h, pad + w + pad // 2 + 1, pad + label_h + h], fill=(210, 198, 182))
sheet.save(OUT)
print("saved", OUT, sheet.size)
