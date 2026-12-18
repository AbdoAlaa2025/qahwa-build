# تقرير Phase 0 — قهوة المصريين

## 1. حالة المشروع

| البند | القيمة |
|---|---|
| اسم المشروع | قهوة المصريين — Qahwet El Masryeen |
| إصدار المحرك | Godot 4.8.stable.official.6b1d9928d (اتنزّل واتثبت في البيئة أثناء التنفيذ) |
| مسار المشروع | `/workspace/qahwet-el-masryeen` |
| حالة Git | مستودع محلي، سلسلة commits كاملة |
| آخر commit | `f5d9c81` — «release: أول APK موقّع v0.1.0 (versionCode 1) + مانيفست تحديث + preset أندرويد (arm64, minSdk 24)» |
| الإصدار المنشور | v0.1.0 — APK موقّع على GitHub Releases (القسم ٥-ب) |
| حجم المشروع | ٢ ميجا (بدون مجلد الاستيراد) |
| الملفات المتتبعة | ٢٢٩ ملف |
| كود GDScript | ٤٩ ملف / ٤٤٠٠ سطر |
| قواعد بيانات | ١٣ ملف JSON |
| وثائق | ٨ + وثيقة التحديث |

### البيئة كما وُجدت فعلًا

- مفيش Godot مثبّت، مفيش مشروع سابق، مفيش Android SDK، مفيش JDK 17، مفيش keystore.
- اللي كان موجود: Python 3 + Pillow، Xvfb + Mesa (رسم برمجي)، ffmpeg، git، شبكة.
- اتعمل: تنزيل Godot 4.8 الرسمي، تشغيله headless للاستيراد والاختبارات، وتشغيله تحت
  Xvfb برسم برمجي (llvmpipe) لالتقاط لقطات من اللعبة الحقيقية.

## 2. ما تم تنفيذه

### المشاهد
- `scenes/main/main_menu.tscn` — شاشة البداية.
- `scenes/cafe/cafe.tscn` — القهوة الرئيسية (شبكة إيزومترك ١١×١٠، كاميرا، HUD، مولّد زباين، وضع أثاث).

### الأنظمة (١١ autoload)
`EventBus`, `L` (لغة وأرقام), `Data`, `GameState`, `Economy`, `Progression`,
`Missions`, `SaveManager`, `Router`, `Audio`, `Updater`.

### السكربتات الرئيسية
`cafe_view.gd`, `iso_grid.gd`, `furniture_item.gd`, `station.gd`,
`placement_controller.gd`, `customer.gd`, `customer_spawner.gd`,
`ui_theme.gd`, `panel_base.gd`, `hud.gd`, و٨ نوافذ واجهة، و`update_service.gd`.

### قواعد البيانات
`game_config.json`, `ingredients.json`, `equipment.json`, `furniture.json`,
`customers.json`, `missions.json`, `levels.json`, `cafe_layout.json`,
`recipes/{drinks_egyptian,food_egyptian,world_kitchen}.json`,
`recipes/catalog_planned.json`, `update_config.json`.

### الواجهات
الرئيسية، القهوة، الطبخ، كتاب الوصفات، المهام، السوق (أثاث/ديكور/مكونات)،
المخزون، الإعدادات، التحديث — كلها عربية RTL بأرقام ٠١٢٣.

## 3. ما تم اختباره (نتائج حقيقية)

**١٩٩ فحص آلي — ١٩٩ ناجح، ٠ فاشل** (`RESULT: PASS`, exit code 0).

> الواجهة اتعملت **أفقية** (١٢٨٠×٧٢٠): شريط تنقل جانبي على اليمين، اللوحات بتفتح
> كـside-sheet من ناحية البداية، الكاميرا اتظبطت، وأزرار اللمس اتكبّرت. فقاعات الزباين
> اللي كانت بتتبوّظ اتنقلت لطبقة شاشة (`CanvasLayer`) واتأكد إنها بتقرا صح.

| الملف | فحوصات | فشل |
|---|---|---|
| test_data | ٥٠ | ٠ |
| test_localization | ١١ | ٠ |
| test_economy | ١٣ | ٠ |
| test_progression | ١٠ | ٠ |
| test_cooking | ١٥ | ٠ |
| test_missions | ١١ | ٠ |
| test_save | ٢٣ | ٠ |
| test_placement | ١٧ | ٠ |
| test_offline | ٧ | ٠ |
| test_updater | ١٢ | ٠ |
| test_ui_numerals | ١٤ | ٠ |
| test_touch | ٥ | ٠ |
| test_customers | ١٠ | ٠ |

اختبار إعادة التشغيل الحقيقي: عملية أولى لعبت وحفظت (`gold=365, xp=18, customers=1,
placed=13`)، وعملية تانية تمامًا حمّلت الحفظ — كل القيم رجعت: `PHASE_B RESULT: PASS`.

### أخطاء ظهرت أثناء الاختبار واتصلحت

1. `Station.ready` كان بيتعارض مع إشارة `Node2D.ready` → اتغير لـ`ready_meals`.
2. بداية لعبة جديدة مكانتش بتصفّر دفتر المكافآت في `Economy` → مهام قديمة مكانتش
   بتتصرف في اللعبة الجديدة.
3. خلفية القهوة كانت بتاكل اللمس (mouse_filter = STOP) → اللمس بقى يوصل للشبكة.
4. أرقام عربية كانت بتتقص في شريط الجواهر بسبة الالتفاف التلقائي للنص.
5. تبويب «أثاث» في السوق كان بيدوّر على تصنيف غلط (`furniture` بدل `furnishing`)
   فالقائمة كانت فاضية.
6. نص العنوان في نافذة الطبخ كان بيظهر `{name}` بدل اسم المحطة.
7. فقاعات الزباين كانت بتظهر مربعات فاضية (خط بدون دعم عربي).
8. `test_save` كان بيفشل لأن مكافأة مهمة المستوى بتتصرف مع تغيير المستوى (سلوك صح،
   الاختبار هو اللي كان غلط).
9. مهام الإنجازات كانت مكتوبة `achievement` بدل `achievements` فمكانتش بتظهر.

### صفر أخطاء في سجل التشغيل

تشغيل المشهد الرئيسي والقهوة وكل النوافذ: مفيش `SCRIPT ERROR` ولا مرجع مفقود ولا
زر بلا وظيفة. (تحذير واحد من نظام الصوت في البيئة: مفيش كارت صوت، فالمحرك بيستخدم
السواقة الوهمية — مش خطأ في اللعبة.)

## 4. الصور

كل الصور من داخل اللعبة أثناء التشغيل (`get_viewport().get_texture()`)، مش تصميمات:

1. `01_main_menu.png` — شاشة البداية.
2. `02_cafe_main.png` — القهوة الرئيسية.
3. `03_customers.png` — زباين داخلين وقاعدين.
4. `04_cooking.png` — نافذة الطبخ أثناء التحضير.
5. `05_recipe_book.png` — كتاب الوصفات.
6. `06_missions.png` — المهام.
7. `07_shop.png` — السوق.
8. `08_service.png` — بعد استلام الأكل والدفع (الفلوس والخبرة زادوا).
9. `09_placement.png` — وضع عنصر جديد في الديكور.

## 5. الملفات (أهم المسارات)

```
project.godot, export_presets.cfg, icon.svg
scripts/core/*.gd            (١٠ ملفات)
scripts/gameplay/*.gd        (٦)
scripts/customers/*.gd       (٢)
scripts/ui/*.gd              (١١)
scripts/update/*.gd          (٢)
data/**/*.json               (١٣)
localization/ar|en/strings.json
assets/art/**                (٣٧ صورة + manifest.json)
assets/audio/sfx/*.wav       (٥)
assets/fonts/Cairo-Variable.ttf
tests/**                     (runner + ١٠ ملفات اختبار + مصوّر لقطات)
tools/{gen_art,gen_audio,make_manifest,verify_release}.py
docs/*.md                    (٨ + UPDATER.md)
android/plugin/**            (بلجن التثبيت)
```

## 5-ب. الإصدار الأول v0.1.0 (اتبني واتنشر واتحقق منه)

| البند | القيمة |
|---|---|
| الحزمة | `com.aladdinadv.qahwetmasryeen` |
| versionCode / versionName | ١ / `0.1.0` |
| minSdk / targetSdk | ٢٤ / ٣٦ |
| المعمارية | `arm64-v8a` |
| حجم الـAPK | ٦٩٬٥٣٣٬٨٣٩ بايت (٦٩٫٥ ميجا) |
| SHA-256 | `ff3a20ade4584d534fa044049bc46109dc63732d915cabad1fa0a274963dc79f` |
| التوقيع | مفتاح قهوة المصريين الجديد — `CN=Aladdin Advertising, OU=Apps, O=Aladdin, L=Cairo, C=EG` |
| بصمة الشهادة SHA-256 | `65cfcaac09ef06f3db2449d01776aa79cbdd813533a75f893f41338149545d4a` |
| أنظمة التوقيع | v2 + v3 (`apksigner verify`: Verifies) |
| الرابط | `https://github.com/AbdoAlaa2025/qahwa-releases/releases/download/v0.1.0/qahwa-0.1.0.apk` |
| المانيفست الحقيقي | `https://raw.githubusercontent.com/AbdoAlaa2025/qahwa-releases/main/update_manifest.json` |

التحقق اتعمل **بعد النشر**: الملف اتنزّل تاني من رابط GitHub نفسه، والـsha256 طابق
الرقم المسجّل، و`aapt2 dump badging` طلّع نفس الحزمة ونفس versionCode/versionName،
و`apksigner verify --print-certs` طلّع نفس شهادة مفتاح قهوة المصريين. المانيفست
المرفوع بيعلن `version_code: 1`، فالمحدّث اللي جوه اللعبة بيسكت على النسخة دي (صح).

## 6. النواقص (بصراحة)

1. **مفيش تجربة تثبيت على جهاز حقيقي (OPPO A3x)**: الـAPK اتبنى واتوقّع واتنشر
   واتحقق منه على مستوى الملف والتوقيع، بس مااتجربش يتثبّت ويتشغّل على موبايل.
2. **دورة التحديث الكاملة**: جانب Godot (فحص/تنزيل/تحقق sha256/واجهة) منفذ ومختبر،
   وبلجن أندرويد (Java + FileProvider + intent) **اتبني جوه الـAPK** — بس دورة
   «نزّل إصدار أحدث → ثبّت» مااتجربتش لسه، لأنها محتاجة إصدار تاني أعلى من ١
   وموبايل حقيقي.
4. **الرسومات بديلة**: كلها مولّدة برمجيًا (أشكال بسيطة) — أصلية ١٠٠٪ ومفيش نسخ من
   أي لعبة، لكنها مش نهائية.
5. **الزباين بيمشوا خط مستقيم** (مفيش تخطيط مسار)، ومفيش عمال بيلفّوا فعلًا.
6. **مفيش موسيقى** (مؤثرات بس)، ومفيش أنيميشن انتقال بين الشاشات.
7. **٥٥ وصفة من الفهرس لسه مخططين** ومعلّمين كده في اللعبة نفسها.
8. **مهام يومية**: منطق اليوم والخط الأساس موجود، بس مفيش تجديد محتوى يومي مختلف بعد.

## 7. الخطوة التالية — Phase 1

1. تجربة التثبيت والتشغيل على OPPO A3x، وقياس الـfps على الجهاز نفسه.
2. تجربة دورة التحديث كاملة بإصدار ٢ (رفع، تنزيل من جوه اللعبة، تثبيت).
3. رسومات نهائية (استبدال الملفات بنفس الأسماء، بدون كود).
4. عمال (جرسون/شيف) بحركة ورواتب، وتخطيط مسار على الشبكة.
5. توسعة المكان (شراء مساحة، أرضيات وجدران قابلة للتغيير).
6. ٢٠ وصفة مصرية إضافية + المطبخ العالمي.
