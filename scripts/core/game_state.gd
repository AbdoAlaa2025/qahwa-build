extends Node
## GameState — كل بيانات اللاعب في مكان واحد، وهي اللي بتتحفظ.
## The single source of truth for player progress; SaveManager serialises it.

const SAVE_VERSION := 1
const MASTERY_COOKS := 5

var save_version: int = SAVE_VERSION
var gold: int = 0
var gems: int = 0
var xp: int = 0
var level: int = 1
var cafe_name: String = ""
var unlocked_recipes: Array[String] = []
var unlocked_furniture: Array[String] = []
var inventory: Dictionary = {}
var ready_meals: Dictionary = {}
var ready_meals_day: Dictionary = {}
var station_levels: Dictionary = {}
var placed: Array = []
var stats: Dictionary = {}
var reviews: Array = []
var mission_state: Dictionary = {}
var settings: Dictionary = {"locale": "ar", "music": 0.7, "sfx": 0.9}
var staff: Array = []
var staff_next_uid: int = 1
var wage_date: String = ""
var cleanliness: float = 100.0
var grid_w: int = 11
var grid_h: int = 10
var floor_style: String = "floor_baladi"
var floors_owned: Array[String] = []
var expansions: Array[String] = []
var storage: Array = []
var next_uid: int = 1
var daily_date: String = ""
var daily_streak: int = 0
var daily_claim_date: String = ""
var day_number: int = 1
var session_earned: int = 0
var session_spent: int = 0
var session_lost: int = 0
## طلبات تليفون ضاعت في الشيفت (المدة خلصت قبل التسليم)
var session_orders_failed: int = 0
var started: bool = false

func _ready() -> void:
	if not started:
		reset_new_game()

## بيصفّر عدادات الشيفت من غير ما يلمس أي حاجة تانية.
func reset_session() -> void:
	session_earned = 0
	session_spent = 0
	session_lost = 0
	session_orders_failed = 0

func reset_new_game() -> void:
	var cfg: Dictionary = Data.config
	save_version = SAVE_VERSION
	gold = int(cfg.get("starting_gold", 300))
	gems = int(cfg.get("starting_gems", 5))
	xp = 0
	level = int(cfg.get("starting_level", 1))
	cafe_name = String(cfg.get("cafe_name_ar", "قهوة المصريين"))
	inventory = {}
	# مخزون بداية: كل مكوّن له كمية بسيطة عشان المطبخ يشتغل من أول يوم
	# من غير ما اللاعب يضطر يشتري قبل ما يشوف زبون واحد.
	var stock_each := int(cfg.get("starting_stock_each", 30))
	if stock_each > 0:
		for ing_id in Data.ingredient_ids:
			inventory[String(ing_id)] = stock_each
	ready_meals = {}
	ready_meals_day = {}
	station_levels = {}
	placed = []
	stats = {}
	reviews = []
	mission_state = {}
	next_uid = 1
	session_earned = 0
	session_spent = 0
	session_lost = 0
	session_orders_failed = 0
	day_number = 1
	daily_date = today_string()
	staff = []
	staff_next_uid = 1
	wage_date = daily_date
	cleanliness = 100.0
	grid_w = int(cfg.get("grid_width", 11))
	grid_h = int(cfg.get("grid_height", 10))
	floor_style = "floor_baladi"
	floors_owned = ["floor_baladi"]
	expansions = []
	storage = []
	settings = {"locale": String(cfg.get("default_locale", "ar")), "music": 0.7, "sfx": 0.9}

	unlocked_recipes = Data.recipes_unlocked(level)
	unlocked_furniture = []
	for fid in Data.furniture_ids:
		if int(Data.furniture[fid].get("unlock_level", 1)) <= level:
			unlocked_furniture.append(fid)

	# مخزون البداية: كفاية لأول شوية طلبات
	var starter := {
		"tea_leaves": 12, "mint": 8, "coffee_beans": 10, "sugar": 20, "water": 20,
		"milk": 6, "hibiscus": 8, "fava_beans": 8, "taameya_mix": 8,
		"cooking_oil": 6, "rice": 6, "pasta": 6, "bread": 14, "onion": 8, "coconut": 6
	}
	for k in starter:
		inventory[k] = int(starter[k])

	# تخطيط القهوة الافتراضي من البيانات
	for entry in Data.layout.get("items", []):
		var e: Dictionary = entry
		var tile_data: Array = e.get("tile", [0, 0])
		var uid := add_placed_item(String(e.get("item_id", "")), Vector2i(int(tile_data[0]), int(tile_data[1])), int(e.get("rot", 0)))
		# خصائص إضافية من التخطيط: إزاحة، ارتفاع تعليق، مقاس على الحيطة
		var p := find_placed(uid)
		for k in ["dx", "dy", "wall_scale", "hang"]:
			if e.has(k):
				p[k] = e[k]

	for m in Data.missions:
		var md: Dictionary = m
		mission_state[String(md.get("id", ""))] = {"progress": 0, "baseline": 0, "status": "active"}
	started = true
	var econ := get_node_or_null("/root/Economy")
	if econ != null and econ.has_method("reset"):
		econ.reset()

func today_string() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [int(t["year"]), int(t["month"]), int(t["day"])]

# ------------------------------------------------------------------ stats
func add_stat(key: String, amount: int = 1) -> void:
	if amount == 0:
		return
	stats[key] = int(stats.get(key, 0)) + amount
	EventBus.stat_changed.emit(key, int(stats[key]), amount)

func set_stat(key: String, value: int) -> void:
	var delta := value - int(stats.get(key, 0))
	stats[key] = value
	EventBus.stat_changed.emit(key, value, delta)

func get_stat(key: String) -> int:
	return int(stats.get(key, 0))

## يسجل طبخة كاملة: عدد الأكلات، عدّاد الوصفة، وإتقان الوصفة بعد MASTERY_COOKS.
func note_recipe_cooked(recipe_id: String) -> void:
	add_stat("dishes_cooked", 1)
	add_stat("recipe_cooked:" + recipe_id, 1)
	if get_stat("recipe_cooked:" + recipe_id) == MASTERY_COOKS:
		add_stat("recipes_mastered", 1)

# -------------------------------------------------------------- inventory
func add_ingredient(id: String, qty: int) -> void:
	inventory[id] = int(inventory.get(id, 0)) + qty
	EventBus.inventory_changed.emit(id, int(inventory[id]))

func ingredient_count(id: String) -> int:
	return int(inventory.get(id, 0))

func has_ingredients(recipe: Dictionary) -> bool:
	var need: Dictionary = recipe.get("ingredients", {})
	for k in need:
		if ingredient_count(String(k)) < int(need[k]):
			return false
	return true

func missing_ingredients(recipe: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var need: Dictionary = recipe.get("ingredients", {})
	for k in need:
		if ingredient_count(String(k)) < int(need[k]):
			out.append(String(k))
	return out

func take_ingredients(recipe: Dictionary) -> bool:
	if not has_ingredients(recipe):
		return false
	var need: Dictionary = recipe.get("ingredients", {})
	for k in need:
		add_ingredient(String(k), -int(need[k]))
	return true

func add_ready_meal(recipe_id: String, qty: int = 1) -> void:
	if int(ready_meals.get(recipe_id, 0)) <= 0:
		ready_meals_day[recipe_id] = today_string()
	ready_meals[recipe_id] = int(ready_meals.get(recipe_id, 0)) + qty

func ready_count(recipe_id: String) -> int:
	return int(ready_meals.get(recipe_id, 0))

func take_ready_meal(recipe_id: String) -> bool:
	var have := ready_count(recipe_id)
	if have <= 0:
		return false
	if have == 1:
		ready_meals.erase(recipe_id)
		ready_meals_day.erase(recipe_id)
	else:
		ready_meals[recipe_id] = have - 1
	return true

# ------------------------------------------------------------- unlocking
func is_recipe_unlocked(id: String) -> bool:
	return unlocked_recipes.has(id)

func unlock_recipe(id: String) -> void:
	if unlocked_recipes.has(id):
		return
	unlocked_recipes.append(id)
	EventBus.recipe_unlocked.emit(id)

func is_furniture_unlocked(id: String) -> bool:
	return unlocked_furniture.has(id)

func unlock_furniture(id: String) -> void:
	if unlocked_furniture.has(id):
		return
	unlocked_furniture.append(id)

# -------------------------------------------------------------- placement
func add_placed_item(item_id: String, tile: Vector2i, rot: int = 0) -> int:
	var uid := next_uid
	next_uid += 1
	placed.append({"uid": uid, "item_id": item_id, "tile_x": tile.x, "tile_y": tile.y, "rot": rot})
	EventBus.furniture_placed.emit(uid, item_id)
	return uid

func find_placed(uid: int) -> Dictionary:
	for p in placed:
		if int((p as Dictionary).get("uid", -1)) == uid:
			return p
	return {}

func update_placed(uid: int, tile: Vector2i, rot: int) -> bool:
	for p in placed:
		var d: Dictionary = p
		if int(d.get("uid", -1)) == uid:
			d["tile_x"] = tile.x
			d["tile_y"] = tile.y
			d["rot"] = rot
			return true
	return false

func remove_placed_item(uid: int) -> Dictionary:
	for i in placed.size():
		var d: Dictionary = placed[i]
		if int(d.get("uid", -1)) == uid:
			placed.remove_at(i)
			EventBus.furniture_removed.emit(uid, String(d.get("item_id", "")))
			return d
	return {}

# ------------------------------------------------------------ serialising
func to_dict() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"gold": gold,
		"gems": gems,
		"xp": xp,
		"level": level,
		"cafe_name": cafe_name,
		"unlocked_recipes": unlocked_recipes,
		"unlocked_furniture": unlocked_furniture,
		"inventory": inventory,
		"ready_meals": ready_meals,
		"ready_meals_day": ready_meals_day,
		"station_levels": station_levels,
		"placed": placed,
		"stats": stats,
		"mission_state": mission_state,
		"settings": settings,
		"next_uid": next_uid,
		"daily_date": daily_date,
		"daily_streak": daily_streak,
		"daily_claim_date": daily_claim_date,
		"day_number": day_number,
		"staff": staff,
		"staff_next_uid": staff_next_uid,
		"wage_date": wage_date,
		"cleanliness": cleanliness,
		"grid_w": grid_w,
		"grid_h": grid_h,
		"floor_style": floor_style,
		"floors_owned": floors_owned,
		"expansions": expansions,
		"storage": storage,
		"reviews": reviews,
	}

func apply_dict(d: Dictionary) -> bool:
	if not d.has("gold") or not d.has("placed"):
		push_error("GameState.apply_dict: required keys missing")
		return false
	save_version = int(d.get("save_version", 1))
	gold = int(d.get("gold", 0))
	gems = int(d.get("gems", 0))
	xp = int(d.get("xp", 0))
	level = int(d.get("level", 1))
	cafe_name = String(d.get("cafe_name", "قهوة المصريين"))
	unlocked_recipes = _string_array(d.get("unlocked_recipes", []))
	unlocked_furniture = _string_array(d.get("unlocked_furniture", []))
	inventory = _int_dict(d.get("inventory", {}))
	ready_meals = _int_dict(d.get("ready_meals", {}))
	ready_meals_day = {}
	for k in d.get("ready_meals_day", {}):
		ready_meals_day[String(k)] = String(d["ready_meals_day"][k])
	station_levels = {}
	for k in d.get("station_levels", {}):
		station_levels[String(k)] = clampi(int(d["station_levels"][k]), 1, 9)
	reviews = []
	for r in d.get("reviews", []):
		var rr: Dictionary = r
		reviews.append({"stars": clampi(int(rr.get("stars", 3)), 1, 5), "text": String(rr.get("text", "")), "dish": String(rr.get("dish", "")), "day": int(rr.get("day", 1))})
	placed = []
	for entry in d.get("placed", []):
		var p: Dictionary = entry
		placed.append({
			"uid": int(p.get("uid", 0)),
			"item_id": String(p.get("item_id", "")),
			"tile_x": int(p.get("tile_x", 0)),
			"tile_y": int(p.get("tile_y", 0)),
			"rot": int(p.get("rot", 0)),
		})
	stats = _int_dict(d.get("stats", {}))
	mission_state = d.get("mission_state", {})
	var st: Dictionary = d.get("settings", {})
	settings = {
		"locale": String(st.get("locale", "ar")),
		"music": float(st.get("music", 0.7)),
		"sfx": float(st.get("sfx", 0.9)),
	}
	next_uid = int(d.get("next_uid", 1))
	daily_date = String(d.get("daily_date", today_string()))
	daily_streak = int(d.get("daily_streak", 0))
	daily_claim_date = String(d.get("daily_claim_date", ""))
	day_number = int(d.get("day_number", 1))
	staff = []
	for entry in d.get("staff", []):
		var s: Dictionary = entry
		staff.append({
			"uid": int(s.get("uid", 0)),
			"type": String(s.get("type", "")),
			"level": clampi(int(s.get("level", 1)), 1, 99),
			"name": String(s.get("name", "")),
		})
	staff_next_uid = int(d.get("staff_next_uid", staff.size() + 1))
	wage_date = String(d.get("wage_date", today_string()))
	cleanliness = clampf(float(d.get("cleanliness", 100.0)), 0.0, 100.0)
	grid_w = clampi(int(d.get("grid_w", int(Data.config.get("grid_width", 11)))), 6, 40)
	grid_h = clampi(int(d.get("grid_h", int(Data.config.get("grid_height", 10)))), 6, 40)
	floor_style = String(d.get("floor_style", "floor_baladi"))
	floors_owned = _string_array(d.get("floors_owned", ["floor_baladi"]))
	expansions = _string_array(d.get("expansions", []))
	storage = []
	for entry in d.get("storage", []):
		var stored_entry: Dictionary = entry
		storage.append({"item_id": String(stored_entry.get("item_id", "")), "rot": int(stored_entry.get("rot", 0))})
	started = true
	return true

func _string_array(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(value) == TYPE_ARRAY:
		for v in value:
			out.append(String(v))
	return out

func _int_dict(value: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(value) == TYPE_DICTIONARY:
		for k in value:
			out[String(k)] = int(value[k])
	return out
