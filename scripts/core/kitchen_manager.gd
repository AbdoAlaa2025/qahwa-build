extends Node
## Kitchen — تطوير المعدات وصلاحية الأكل الجاهز.
## كل الأرقام من data/equipment/equipment.json و data/recipes/*.json.
## التطوير بيرفع سرعة المحطة، وآخر مستوى بيوسّع طابورها.

func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)

# ------------------------------------------------------------ upgrades
func max_level(station_type: String) -> int:
	var eq := Data.equipment_def(station_type)
	return maxi(1, int(eq.get("max_level", 3)))

func station_level(station_type: String) -> int:
	return clampi(int(GameState.station_levels.get(station_type, 1)), 1, max_level(station_type))

func speed_multiplier(station_type: String) -> float:
	var eq := Data.equipment_def(station_type)
	var per_level := float(eq.get("speed_per_level", 0.12))
	return 1.0 / (1.0 + per_level * float(station_level(station_type) - 1))

func capacity_bonus(station_type: String) -> int:
	var eq := Data.equipment_def(station_type)
	if station_level(station_type) < max_level(station_type):
		return 0
	return int(eq.get("capacity_at_max", 1))

func upgrade_cost(station_type: String) -> int:
	var eq := Data.equipment_def(station_type)
	if eq.is_empty():
		return 0
	var base := int(eq.get("upgrade_cost_base", 300))
	return base * station_level(station_type)

func can_upgrade(station_type: String) -> bool:
	if Data.equipment_def(station_type).is_empty():
		return false
	if station_level(station_type) >= max_level(station_type):
		return false
	return Economy.can_afford(upgrade_cost(station_type))

func upgrade(station_type: String) -> bool:
	if station_level(station_type) >= max_level(station_type):
		EventBus.notify.emit(L.t("kitchen_maxed"), "info")
		return false
	var cost := upgrade_cost(station_type)
	if not Economy.spend_gold(cost, "upgrade:" + station_type):
		EventBus.notify.emit(L.t("staff_no_gold"), "error")
		return false
	GameState.station_levels[station_type] = station_level(station_type) + 1
	GameState.add_stat("stations_upgraded", 1)
	EventBus.notify.emit(L.t("kitchen_upgraded", {
		"name": L.name_of(Data.equipment_def(station_type)),
		"value": L.num(station_level(station_type)),
	}), "success")
	EventBus.station_upgraded.emit(station_type, station_level(station_type))
	return true

# ------------------------------------------------------- كاونترات العرض
## كل كاونتر بيقبل عائلات أكل معينة وبعدد خانات محدود. الأكل الجاهز مايتحطش
## على محطة ملهاش كاونتر، والكاونتر لما يتملى بيوقف الاستلام.
func counters() -> Array:
	var out: Array = []
	for entry in GameState.placed:
		var placed_item: Dictionary = entry
		var item := Data.furniture_item(String(placed_item.get("item_id", "")))
		if item.is_empty() or not bool(item.get("is_station", false)):
			continue
		var def := Data.equipment_def(String(item.get("station", "")))
		if def.is_empty():
			continue
		var slots := int(def.get("display_slots", 0))
		if slots <= 0:
			continue
		out.append({"item": item, "def": def, "slots": slots})
	return out

func display_slots_for(category: String) -> int:
	var total := 0
	for entry in counters():
		var def: Dictionary = entry["def"]
		var accepts: Array = def.get("accepts", [])
		if accepts.has(category):
			total += int(entry["slots"])
	return total

func displayable(category: String) -> bool:
	return display_slots_for(category) > 0

func ready_in_category(category: String) -> int:
	var n := 0
	for rid in GameState.ready_meals.keys():
		if String(Data.recipe(String(rid)).get("category", "")) == category:
			n += int(GameState.ready_meals[rid])
	return n

## هل ينفع نستلم الوصفة دي على كاونتر؟ لازم يكون في كاونتر بيقبل نوعها وفيه خانة فاضية.
func can_collect(recipe_id: String) -> bool:
	var recipe := Data.recipe(recipe_id)
	if recipe.is_empty():
		return false
	var category := String(recipe.get("category", ""))
	if not displayable(category):
		return false
	return ready_in_category(category) < display_slots_for(category)

## ملخص لكل نوع: عدد الخانات والمستخدم منها.
func display_summary() -> Array:
	var seen: Dictionary = {}
	for entry in counters():
		var def: Dictionary = entry["def"]
		for category in def.get("accepts", []):
			seen[String(category)] = true
	var out: Array = []
	for category in seen:
		out.append({
			"category": String(category),
			"slots": display_slots_for(String(category)),
			"used": ready_in_category(String(category)),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["category"]) < String(b["category"]))
	return out

# ------------------------------------------------------------ freshness
## الأكل الجاهز بيبوظ بعد shelf_life يوم من يوم الطبخ (0 = مايبوظش).
func _on_day_started(today: String) -> void:
	spoil_stale_meals(today)

func days_between(from_day: String, to_day: String) -> int:
	if from_day.is_empty() or to_day.is_empty():
		return 0
	var a := Time.get_unix_time_from_datetime_string(from_day + "T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(to_day + "T00:00:00")
	return int(round((b - a) / 86400.0))

func spoil_stale_meals(today: String) -> Dictionary:
	var discarded: Dictionary = {}
	for rid in GameState.ready_meals.keys():
		var recipe_id := String(rid)
		var shelf := int(Data.recipe(recipe_id).get("shelf_life", 0))
		if shelf <= 0:
			continue
		var cooked_day := String(GameState.ready_meals_day.get(recipe_id, today))
		if days_between(cooked_day, today) < shelf:
			continue
		var qty := int(GameState.ready_meals.get(recipe_id, 0))
		GameState.ready_meals.erase(recipe_id)
		GameState.ready_meals_day.erase(recipe_id)
		discarded[recipe_id] = qty
		GameState.add_stat("meals_spoiled", qty)
	if not discarded.is_empty():
		var total := 0
		for k in discarded:
			total += int(discarded[k])
		EventBus.notify.emit(L.t("meals_spoiled", {"value": L.num(total)}), "error")
	return discarded
