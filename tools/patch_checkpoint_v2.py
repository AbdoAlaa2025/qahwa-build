import json

p = "docs/CHECKPOINT.md"
s = open(p, encoding="utf-8").read()

old = "| الإصدار المنشور | **v0.1.0** — versionCode ١، sha256 `ff3a20ade4584d534fa044049bc46109dc63732d915cabad1fa0a274963dc79f`، ٦٩٬٥٣٣٬٨٣٩ بايت |\n| الرابط | `https://github.com/AbdoAlaa2025/qahwa-releases/releases/download/v0.1.0/qahwa-0.1.0.apk` |"
new = ("| الإصدار المنشور | **v0.2.0** — versionCode ٢، versionName `0.2.0`، sha256 `455feb34c993b5d0c7c531da675a0ee1027cb0c7f64447de12164dca02becad5`، ٦٩٬٧٩٣٬٢٨٦ بايت |\n"
       "| الرابط | `https://github.com/AbdoAlaa2025/qahwa-releases/releases/download/v0.2.0/qahwa-0.2.0.apk` |\n"
       "| الإصدار السابق | v0.1.0 — versionCode ١، sha256 `ff3a20ad…c79f` |")
assert old in s
s = s.replace(old, new)

s = s.replace("| الاختبارات | ٤١٧ فحص، ٤١٧ ناجح، ٠ فاشل |", "| الاختبارات | ٤١٩ فحص، ٤١٩ ناجح، ٠ فاشل |")

old2 = "1. **كاونترات العرض بالنوع** (آخر بند في المرحلة ٢): كل نوع أكل على كاونتره.\n2. **المرحلة ٦:**"
new2 = ("1. **المرحلة ٦ (الشغل الحالي):** التوسعة (data/expansions/expansions.json + `scripts/core/decor_manager.gd` اتكتبوا\n"
        "   وباقي ربطهم: GameState.grid_w/grid_h/floor_style، إعادة بناء الأرض والكاميرا، حدود الوضع، لوحة توسعة،\n"
        "   واختبارات). أرضية نوبية `floor_c` اتولّدت في gen_art.\n"
        "2. **كاونترات العرض بالنوع** (آخر بند في المرحلة ٢): كل نوع أكل على كاونتره.\n"
        "3. **المرحلة ٦:**")
assert old2 in s
s = s.replace(old2, new2)

# أرقام النشر الحقيقية في قسم الإصدار
s = s.replace("| مصفوفة الميزات | `docs/FEATURE_MATRIX.md` |",
              "| مصفوفة الميزات | `docs/FEATURE_MATRIX.md` |\n| أسعار المنيو | `docs/PRICING.md` (قاعدة واحدة لكل الـ٣١ وصفة) |")

open(p, "w", encoding="utf-8").write(s)
print("checkpoint updated")

# ROADMAP: سطر الإصدار
p2 = "docs/ROADMAP.md"
r = open(p2, encoding="utf-8").read()
r = r.replace("- [x] ٤١٧ فحص اختبار آلي (منها لقطات من اللعبة الحقيقية).",
              "- [x] ٤١٩ فحص اختبار آلي (منها لقطات من اللعبة الحقيقية).")
if "v0.2.0" not in r:
    r = r.replace("- [ ] تجربة التثبيت والتشغيل على OPPO A3x وقياس الـfps.",
                  "- [x] نشر v0.2.0 (versionCode ٢) — ٣١ وصفة، ٤ محطات، تطوير معدات، صلاحية أكل، ٥ وظائف عمال.\n"
                  "- [ ] تجربة التثبيت والتشغيل على OPPO A3x وقياس الـfps.")
open(p2, "w", encoding="utf-8").write(r)
print("roadmap updated")
