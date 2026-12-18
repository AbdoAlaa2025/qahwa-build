extends TestCase
## المطبخ: تطوير المعدات وصلاحية الأكل الجاهز.
## Kitchen: equipment upgrades and cooked-food freshness, both data driven.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	GameState.level = 6
	GameState.gold = 5000

	# -------------------------------------------------- تطوير المعدات
	eq("stove starts at level 1", Kitchen.station_level("stove"), 1)
	near("level 1 has no speed bonus", Kitchen.speed_multiplier("stove"), 1.0, 0.001)
	var cost := Kitchen.upgrade_cost("stove")
	truthy("upgrade has a price", cost > 0, "cost=%d" % cost)
	truthy("can afford the upgrade", Kitchen.can_upgrade("stove"))
	truthy("upgrade worked", Kitchen.upgrade("stove"))
	eq("stove is level 2", Kitchen.station_level("stove"), 2)
	truthy("level 2 cooks faster", Kitchen.speed_multiplier("stove") < 1.0,
		"mult=%f" % Kitchen.speed_multiplier("stove"))
	eq("upgrade cost rises with level", Kitchen.upgrade_cost("stove"), cost * 2)
	eq("no capacity bonus before max", Kitchen.capacity_bonus("stove"), 0)

	truthy("second upgrade worked", Kitchen.upgrade("stove"))
	eq("stove is level 3", Kitchen.station_level("stove"), 3)
	truthy("max level adds a queue slot", Kitchen.capacity_bonus("stove") >= 1)
	truthy("cannot upgrade past max", not Kitchen.upgrade("stove"))
	eq("level stays at max", Kitchen.station_level("stove"), Kitchen.max_level("stove"))

	# محطة حقيقية: التطوير بيقلل الزمن فعلًا
	var recipe_id := ""
	for rid in Data.recipe_ids:
		if String(Data.recipe(rid).get("station", "")) == "drinks_machine":
			recipe_id = rid
			break
	truthy("found a drinks recipe", not recipe_id.is_empty())
	GameState.unlocked_recipes = Data.recipes_unlocked(6)
	for k in Data.recipe(recipe_id).get("ingredients", {}):
		GameState.add_ingredient(String(k), 40)

	var plain := Station.new()
	plain.setup("drinks_machine", 1)
	truthy("station brews", plain.start(recipe_id))
	var plain_total := plain.active_total
	GameState.gold = 5000
	Kitchen.upgrade("drinks_machine")
	var upgraded := Station.new()
	upgraded.setup("drinks_machine", 2)
	truthy("upgraded station brews", upgraded.start(recipe_id))
	truthy("upgrade really shortens the brew", upgraded.active_total < plain_total,
		"base=%f upgraded=%f" % [plain_total, upgraded.active_total])
	plain.free()
	upgraded.free()

	# التطوير بيتحفظ
	GameState.gold = 5000
	truthy("save wrote", SaveManager.save_game())
	truthy("load read", SaveManager.load_game())
	eq("station level survives save/load", Kitchen.station_level("stove"), 3)

	# ------------------------------------------ صلاحية الأكل الجاهز
	GameState.ready_meals = {}
	GameState.ready_meals_day = {}
	var juice := ""
	for rid in Data.recipe_ids:
		if int(Data.recipe(rid).get("shelf_life", 0)) == 1:
			juice = rid
			break
	truthy("found a one-day recipe", not juice.is_empty())
	GameState.add_ready_meal(juice, 3)
	eq("meal counted", GameState.ready_count(juice), 3)
	eq("cook day recorded", String(GameState.ready_meals_day.get(juice, "")), GameState.today_string())

	var today := GameState.today_string()
	var fresh := Kitchen.spoil_stale_meals(today)
	truthy("today's meals do not spoil", fresh.is_empty())
	eq("meals still there", GameState.ready_count(juice), 3)

	# نرجع يوم الطبخ لورا ٣ أيام
	var past := Time.get_datetime_string_from_unix_time(
		int(Time.get_unix_time_from_datetime_string(today + "T00:00:00")) - 3 * 86400)
	past = past.substr(0, 10)
	GameState.ready_meals_day[juice] = past
	eq("days between counts correctly", Kitchen.days_between(past, today), 3)
	var spoiled := Kitchen.spoil_stale_meals(today)
	truthy("old meals are discarded", spoiled.has(juice), str(spoiled))
	eq("discarded meals are gone", GameState.ready_count(juice), 0)
	truthy("spoilage recorded in stats", GameState.get_stat("meals_spoiled") >= 3)

	# الوصفات اللي من غير صلاحية مايتبوّظش
	var keeper := ""
	for rid in Data.recipe_ids:
		if int(Data.recipe(rid).get("shelf_life", 0)) == 0:
			keeper = rid
			break
	if not keeper.is_empty():
		GameState.add_ready_meal(keeper, 2)
		GameState.ready_meals_day[keeper] = past
		Kitchen.spoil_stale_meals(today)
		eq("no shelf life means it keeps", GameState.ready_count(keeper), 2)

	# كل وصفة ليها صلاحية معقولة (٠ أو ١–٥ أيام)
	var bad_shelf: Array[String] = []
	for rid in Data.recipe_ids:
		var shelf := int(Data.recipe(rid).get("shelf_life", 0))
		if shelf < 0 or shelf > 5:
			bad_shelf.append(rid)
	check("shelf life values are sane", bad_shelf.is_empty(), str(bad_shelf))
	return results
