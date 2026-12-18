# هيكل المشروع — PROJECT_ARCHITECTURE

## 1. شجرة المجلدات

```
res://
  project.godot            إعدادات المشروع (720×1280، بورتريه، RTL، gl_compatibility)
  export_presets.cfg       preset أندرويد (com.aladdinadv.qahwetmasryeen)
  assets/art/              كل الرسومات + manifest.json فيه مرساة كل صورة
  assets/fonts/            Cairo-Variable.ttf
  assets/audio/sfx/        مؤثرات مولّدة
  scenes/main/             main_menu.tscn
  scenes/cafe/             cafe.tscn
  scripts/core/            EventBus, L, Data, GameState, Economy, Progression,
                           Missions, SaveManager, Router, Audio
  scripts/gameplay/        cafe_view, furniture_item, station, iso_grid,
                           placement_controller, art_catalog
  scripts/customers/       customer, customer_spawner
  scripts/ui/              ui_theme, panel_base, hud, main_menu, cooking_panel,
                           recipe_book, missions_panel, shop_panel,
                           inventory_panel, settings_panel, update_panel
  scripts/update/          update_service (autoload Updater), android_bridge
  data/                    كل قواعد البيانات (JSON)
  localization/{ar,en}/    strings.json
  tests/                   runner + unit + integration + screenshot_driver
  tools/                   gen_art.py, gen_audio.py, make_manifest.py, verify_release.py
  docs/                    الوثائق الثمانية + UPDATER.md
  android/plugin/          بلجن التثبيت (Java) + manifest + gradle
```

## 2. الـAutoloads ودور كل واحد

| الاسم | الملف | مسؤوليته | مش مسؤوليته |
|---|---|---|---|
| `EventBus` | core/event_bus.gd | إشارات فقط | أي منطق |
| `L` | core/localization.gd | نصوص + أرقام عربية | تنسيق واجهة |
| `Data` | core/data_manager.gd | تحميل وفهرسة JSON | تعديل البيانات وقت اللعب |
| `GameState` | core/game_state.gd | كل تقدّم اللاعب + التحويل لـdict | حفظ على القرص |
| `Economy` | core/economy_manager.gd | فلوس ومكافآت ومنع التكرار | قواعد اللعب |
| `Progression` | core/progression_manager.gd | خبرة ومستويات وفتح محتوى | عرض الواجهة |
| `Missions` | core/mission_manager.gd | تقدّم المهام من الإحصاءات | صرف المكافأة بنفسه |
| `SaveManager` | core/save_manager.gd | كتابة/قراءة/نسخة احتياطية | معرفة شكل اللعبة |
| `Router` | core/scene_router.gd | تغيير المشاهد | تحميل بيانات |
| `Audio` | core/audio_manager.gd | مؤثرات ومستويات صوت | موسيقى (لسه) |
| `Updater` | update/update_service.gd | فحص/تنزيل/تحقق/تسليم | التثبيت نفسه (أندرويد) |

ترتيب التحميل: `EventBus → L → Data → GameState → Economy → Progression →
Missions → SaveManager → Router → Audio → Updater`.

## 3. اتجاه البيانات

```
JSON (data/)  ──>  Data (فهرسة)
                     │
الواجهة (ui) ──> GameState / Economy / Progression / Missions ──> EventBus
                     │                                              │
                     └──> SaveManager (user://)                      └──> HUD/Panels
```

قواعد ثابتة:

1. مفيش رقم بيخص اللعب مكتوب في الكود: الأسعار والمدد والمستويات والمهام كلها JSON.
2. الواجهة مبتعدلش حالة مباشرة: بتنادي Manager، والـManager بيبعت إشارة، والواجهة بتتحدث منها.
3. الفلوس مبتتغيرش برّه `Economy`.
4. `GameState` هي اللي بتتحفظ، مش المشهد ولا الواجهة.

## 4. قرارات تقنية وسببها

| القرار | السبب |
|---|---|
| `gl_compatibility` بدل Vulkan | أجهزة أندرويد ضعيفة (OPPO A3x) وأقل استهلاك للرام |
| رسم الواجهة بالكود بدل مشاهد .tscn ضخمة | نوافذ ديناميكية من البيانات، وأقل عرضة لأخطاء التحرير اليدوي |
| تنسيق الأرقام في `L` فقط | قاعدة واحدة قابلة للاختبار: مفيش رقم لاتيني في الواجهة |
| حفظ JSON مش binary | يتقرأ ويتصلح بسهولة، وفيه نسخة احتياطية |
| المهام من إحصاءات مجمّعة | إضافة مهمة = صف JSON واحد، مفيش كود |
| `art/manifest.json` للمرساة | استبدال الرسومات نهائيًا بدون تعديل كود اللعب |
| بلجن Java للتثبيت | Godot مالوش وصول مباشر لـintent تثبيت الحزم |

## 5. نقاط التوسعة

- **وصفة جديدة:** صف في `data/recipes/*.json` + أيقونة.
- **محطة جديدة:** صف في `equipment.json` + عنصر أثاث `is_station: true`.
- **نوع زبون:** صف في `customers.json` + صورة.
- **مهمة/إنجاز:** صف في `missions.json` بمقياس موجود أو مقياس جديد عبر `GameState.add_stat`.
- **مستوى:** صف في `levels.json`.
- **لغة جديدة:** `localization/<code>/strings.json` + إضافة الكود في `L.LOCALES`.

## 6. الأداء

- عدد العقد ثابت تقريبًا: ١١٠ بلاطة + ~١٣ عنصر + ٤ زباين.
- مفيش تخصيص كل فريم في الأنظمة الأساسية؛ الطبخ والزباين بمؤقتات.
- نصوص الواجهة بتتبني عند فتح النافذة، ما عدا نافذة الطبخ (تحديث خفيف للتقدم).
- كل الأصول مجتمعة أقل من ٢ ميجا.
