# قواعد البيانات — DATABASE_SCHEMA

كل البيانات في `res://data/**` بصيغة JSON. مفيش قاعدة بيانات خارجية ومفيش سيرفر.

## 1. `game_config.json`

| الحقل | النوع | الوصف |
|---|---|---|
| `config_version` | int | إصدار شكل الإعدادات |
| `starting_gold` / `starting_gems` / `starting_level` | int | حالة البداية |
| `autosave_interval_sec` | int | كل قد إيه نحفظ تلقائي |
| `max_customers` | int | أقصى عدد زباين في القهوة |
| `spawn_min_sec` / `spawn_max_sec` | float | مدى زمن ظهور زبون جديد |
| `customer_walk_speed` | float | سرعة افتراضية |
| `default_locale` / `supported_locales` | string / array | اللغة |
| `grid_width` / `grid_height` | int | أبعاد الشبكة (١١×١٠) |

## 2. `recipes/*.json` (drinks_egyptian, food_egyptian, world_kitchen)

```json
{
  "id": "tea_plain",
  "name_ar": "شاي سادة", "name_en": "Plain tea",
  "category": "drinks_egyptian",
  "station": "drinks_machine",
  "icon": "res://assets/art/ui/dish_tea.png",
  "prep_time": 6.0, "sell_price": 8, "cost": 2,
  "unlock_level": 1,
  "ingredients": {"tea_leaves": 1, "sugar": 1, "water": 1},
  "output_qty": 1, "shelf_life": 0,
  "xp": 3, "eat_time": 8.0, "tags": ["hot"],
  "status": "implemented"
}
```

قواعد: `station` لازم يكون موجود في `equipment.json`، وكل مفتاح في `ingredients` لازم
يكون في `ingredients.json`، و`sell_price > cost`. الاختبار `test_data` بيتأكد من ده.

## 3. `recipes/catalog_planned.json`

فهرس كل الأسماء المطلوبة (٦٣ اسم): `id`, `name_ar`, `name_en`, `category`,
`category_ar`, `status` (`implemented` أو `planned`)، والعدادات في `counts`.
`test_data` بيتأكد إن عدد `implemented` = عدد الوصفات القابلة للتشغيل (٨).

## 4. `ingredients/ingredients.json`

`id`, `name_ar`, `name_en`, `unit_ar`, `buy_price`, `pack_size`. الكميات الفعلية
في `GameState.inventory` (id → كمية).

## 5. `equipment/equipment.json`

`id`, `name_ar`, `name_en`, `station_type`, `queue_size`, `accepts[]`.
المحطات: `stove`, `drinks_machine`, `counter`, `fridge`, `cashier`.

## 6. `furniture/furniture.json`

`id`, `name_ar`, `name_en`, `type`, `category` (`furnishing`/`decor`), `style`,
`price`, `footprint` [w,h], `seats`, `blocks`, `is_station`, `station`,
`unlock_level`, `sprite`, `icon`, `refund_ratio`.

الأنماط: شعبي مصري، ريفي، إسكندراني، نوبي، مودرن، كلاسيكي، فاخر، موسمي.

## 7. `customers/customers.json`

`id`, `name_ar`, `name_en`, `sprite`, `patience_sec`, `budget`, `prefer[]`,
`tip_chance`, `walk_speed`, `weight`, `line_ar`, `line_en`.

## 8. `missions/missions.json`

`id`, `kind` (`main`/`daily`/`achievements`), `title_ar`, `title_en`, `metric`,
`target`, `reward{gold,xp,gems}`, `unlock_level`, `order`.

المقياس إما إحصائية (`dishes_cooked`, `customers_served`, `meals_sold`,
`drinks_sold`, `gold_earned`, `furniture_bought`, `recipes_mastered`, `level`)
أو مقياس مركّب زي `recipe_cooked:tea_plain` و`recipe_sold:koshary`.
التقدم = الإجمالي − خط الأساس، وخط الأساس بيتصفّر مع اليوم الجديد للمهام اليومية.

## 9. `levels/levels.json`

`level`, `xp_total`, `title_ar`, `reward_gold`, `reward_gems`,
`unlock_recipes[]`, `unlock_furniture[]`. الشرط: `xp_total` تصاعدي.

## 10. `cafe_layout.json`

`door.tile` [x,y] + `items[]` فيها `item_id`, `tile` [x,y], `rot`. ده التخطيط الأول
اللي بيتحول لـ`GameState.placed` عند أول تشغيل؛ بعدها اللاعب بيدير المكان.

## 11. حالة اللاعب (`user://savegame.json`)

```json
{
  "save_version": 1, "game": "qahwet_el_masryeen",
  "saved_at": "2026-12-17T04:50:00",
  "gold": 365, "gems": 5, "xp": 18, "level": 1,
  "unlocked_recipes": ["tea_plain"],
  "unlocked_furniture": ["table_baladi"],
  "inventory": {"sugar": 20},
  "ready_meals": {"tea_plain": 1},
  "placed": [{"uid": 1, "item_id": "table_baladi", "tile_x": 3, "tile_y": 5, "rot": 0}],
  "stats": {"dishes_cooked": 1, "customers_served": 1},
  "mission_state": {"m_first_tea": {"progress": 1, "baseline": 0, "status": "completed"}},
  "settings": {"locale": "ar", "music": 0.7, "sfx": 0.9},
  "next_uid": 14, "daily_date": "2026-12-17", "day_number": 1
}
```

## 12. `update_config.json`

`enabled`, `manifest_url` (فاضي في نسخة التطوير = سكوت تام), `check_timeout_sec`,
`download_dir` (`user://updates`), `release_notes_locale`.

## 13. ثوابت ومحاذير

- كل `id` فريد داخل نوعه، ومفيش مراجع مكسورة (مختبرة).
- أي نص عربي بيظهر للاعب ممنوع فيه رقم لاتيني (مختبر آليًا).
- أي إضافة لازم تعدي على `test_data` و`test_localization` قبل ما تتحسب شغالة.
