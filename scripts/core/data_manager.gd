extends Node
## Data — تحميل كل قواعد البيانات من res://data/ مرة واحدة.
## مفيش أسماء وصفات أو أسعار مكتوبة جوه الكود: كل حاجة من JSON.
## Loads and indexes every JSON database. Nothing gameplay-facing is hardcoded.

const RECIPE_FILES: Array[String] = [
	"res://data/recipes/drinks_egyptian.json",
	"res://data/recipes/food_egyptian.json",
	"res://data/recipes/fried_grilled.json",
	"res://data/recipes/bakery_sweets.json",
	"res://data/recipes/juices.json",
	"res://data/recipes/world_kitchen.json",
]

var config: Dictionary = {}
var recipes: Dictionary = {}
var recipe_ids: Array[String] = []
var ingredients: Dictionary = {}
var ingredient_ids: Array[String] = []
var equipment: Dictionary = {}
var furniture: Dictionary = {}
var furniture_ids: Array[String] = []
var customer_types: Array = []
var missions: Array = []
var levels: Array = []
var catalog: Dictionary = {}
var layout: Dictionary = {}
var staff_types: Array = []
var staff_names_ar: Array = []
var staff_names_en: Array = []
var expansion_list: Array = []
var floor_list: Array = []
var load_errors: Array[String] = []
var loaded: bool = false

func _ready() -> void:
	load_all()

func load_all() -> bool:
	load_errors.clear()
	recipes.clear(); recipe_ids.clear()
	ingredients.clear(); ingredient_ids.clear()
	equipment.clear(); furniture.clear(); furniture_ids.clear()
	customer_types.clear(); missions.clear(); levels.clear(); staff_types.clear()

	config = _dict_from("res://data/game_config.json")
	if config.is_empty():
		load_errors.append("game_config.json")

	for path in RECIPE_FILES:
		var doc := _dict_from(path)
		for entry in doc.get("items", []):
			var r: Dictionary = entry
			var rid: String = String(r.get("id", ""))
			if rid.is_empty():
				load_errors.append("recipe without id in %s" % path)
				continue
			if recipes.has(rid):
				load_errors.append("duplicate recipe id: %s" % rid)
				continue
			recipes[rid] = r
			recipe_ids.append(rid)

	for entry in _dict_from("res://data/ingredients/ingredients.json").get("items", []):
		var ing: Dictionary = entry
		ingredients[String(ing.get("id", ""))] = ing
		ingredient_ids.append(String(ing.get("id", "")))

	for entry in _dict_from("res://data/equipment/equipment.json").get("items", []):
		var eq: Dictionary = entry
		equipment[String(eq.get("id", ""))] = eq

	for entry in _dict_from("res://data/furniture/furniture.json").get("items", []):
		var f: Dictionary = entry
		furniture[String(f.get("id", ""))] = f
		furniture_ids.append(String(f.get("id", "")))

	customer_types = _dict_from("res://data/customers/customers.json").get("items", [])
	missions = _dict_from("res://data/missions/missions.json").get("items", [])
	levels = _dict_from("res://data/levels/levels.json").get("items", [])
	catalog = _dict_from("res://data/recipes/catalog_planned.json")
	layout = _dict_from("res://data/cafe_layout.json")
	var staff_doc := _dict_from("res://data/staff/staff.json")
	staff_types = staff_doc.get("items", [])
	staff_names_ar = staff_doc.get("names_ar", [])
	staff_names_en = staff_doc.get("names_en", [])
	var expand_doc := _dict_from("res://data/expansions/expansions.json")
	expansion_list = expand_doc.get("expansions", [])
	floor_list = expand_doc.get("floors", [])

	levels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("level", 0)) < int(b.get("level", 0)))

	loaded = load_errors.is_empty()
	for err in load_errors:
		push_error("Data: %s" % err)
	return loaded

func _dict_from(path: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string(path)
	if raw.is_empty():
		load_errors.append("missing or empty: " + path)
		return {}
	var json := JSON.new()
	if json.parse(raw) != OK:
		load_errors.append("invalid JSON: " + path)
		return {}
	if typeof(json.data) != TYPE_DICTIONARY:
		load_errors.append("invalid JSON root: " + path)
		return {}
	return json.data as Dictionary

func recipe(id: String) -> Dictionary:
	return recipes.get(id, {})

func ingredient(id: String) -> Dictionary:
	return ingredients.get(id, {})

func furniture_item(id: String) -> Dictionary:
	return furniture.get(id, {})

func equipment_def(id: String) -> Dictionary:
	return equipment.get(id, {})

func customer_type(id: String) -> Dictionary:
	for c in customer_types:
		if String((c as Dictionary).get("id", "")) == id:
			return c
	return {}

func expansion_def(id: String) -> Dictionary:
	for e in expansion_list:
		if String((e as Dictionary).get("id", "")) == id:
			return e
	return {}

func floor_def(id: String) -> Dictionary:
	for f in floor_list:
		if String((f as Dictionary).get("id", "")) == id:
			return f
	return {}

func staff_type(id: String) -> Dictionary:
	for s in staff_types:
		if String((s as Dictionary).get("id", "")) == id:
			return s
	return {}

func recipes_for_station(station_type: String) -> Array[String]:
	var out: Array[String] = []
	for rid in recipe_ids:
		if String(recipes[rid].get("station", "")) == station_type:
			out.append(rid)
	return out

func recipes_unlocked(level: int) -> Array[String]:
	var out: Array[String] = []
	for rid in recipe_ids:
		if int(recipes[rid].get("unlock_level", 1)) <= level:
			out.append(rid)
	return out

func missions_of(kind: String) -> Array:
	var out: Array = []
	for m in missions:
		if String((m as Dictionary).get("kind", "")) == kind:
			out.append(m)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out

func level_def(level: int) -> Dictionary:
	for l in levels:
		if int((l as Dictionary).get("level", 0)) == level:
			return l
	return {}

func xp_total_for_level(level: int) -> int:
	return int(level_def(level).get("xp_total", 0))

func max_level() -> int:
	if levels.is_empty():
		return 1
	return int((levels[levels.size() - 1] as Dictionary).get("level", 1))

func level_from_xp(xp: int) -> int:
	var result := 1
	for l in levels:
		if xp >= int((l as Dictionary).get("xp_total", 0)):
			result = int((l as Dictionary).get("level", 1))
	return result

func furniture_of_category(category: String) -> Array[String]:
	var out: Array[String] = []
	for fid in furniture_ids:
		if String(furniture[fid].get("category", "")) == category:
			out.append(fid)
	return out

func catalog_counts() -> Dictionary:
	return catalog.get("counts", {})
