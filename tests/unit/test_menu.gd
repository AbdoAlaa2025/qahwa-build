extends TestCase
## مكتبة الأكل: كل وصفة ليها محطة موجودة ومكونات موجودة وأيقونة موجودة، والربح موجب.
## Menu integrity: every recipe points at a real station, real ingredients and real art.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()

	var max_level := Data.max_level()
	truthy("there are at least ٣٠ playable recipes", Data.recipe_ids.size() >= 30,
		"count=%d" % Data.recipe_ids.size())

	var bad_station: Array[String] = []
	var bad_ingredient: Array[String] = []
	var bad_icon: Array[String] = []
	var bad_price: Array[String] = []
	var bad_level: Array[String] = []
	var seen_categories := {}
	for rid in Data.recipe_ids:
		var r := Data.recipe(rid)
		var station := String(r.get("station", ""))
		if Data.equipment_def(station).is_empty():
			bad_station.append(rid)
		var ings: Dictionary = r.get("ingredients", {})
		if ings.is_empty():
			bad_ingredient.append(rid + ":empty")
		for k in ings:
			if Data.ingredient(String(k)).is_empty():
				bad_ingredient.append(rid + ":" + String(k))
			if int(ings[k]) <= 0:
				bad_ingredient.append(rid + ":qty")
		var icon := String(r.get("icon", ""))
		if icon.is_empty() or not ResourceLoader.exists(icon):
			bad_icon.append(rid)
		if int(r.get("sell_price", 0)) <= int(r.get("cost", 0)):
			bad_price.append(rid)
		var lvl := int(r.get("unlock_level", 1))
		if lvl < 1 or lvl > max_level:
			bad_level.append(rid)
		seen_categories[String(r.get("category", ""))] = true

	check("every recipe has a real station", bad_station.is_empty(), str(bad_station))
	check("every recipe has real ingredients", bad_ingredient.is_empty(), str(bad_ingredient))
	check("every recipe has real icon art", bad_icon.is_empty(), str(bad_icon))
	check("every recipe sells above its cost", bad_price.is_empty(), str(bad_price))
	check("every unlock level fits the level table", bad_level.is_empty(), str(bad_level))
	truthy("menu covers several categories", seen_categories.size() >= 5, str(seen_categories.keys()))

	# كل محطة ليها وصفة واحدة على الأقل وأثاث حقيقي يتشترى
	var stations_with_recipes := {}
	for rid in Data.recipe_ids:
		stations_with_recipes[String(Data.recipe(rid).get("station", ""))] = true
	for eq_id in Data.equipment:
		if int(Data.equipment[eq_id].get("queue_size", 0)) <= 0:
			continue
		truthy("station %s has recipes" % eq_id, stations_with_recipes.has(eq_id))
		var furniture_ok := false
		for fid in Data.furniture_ids:
			var f := Data.furniture_item(fid)
			if bool(f.get("is_station", false)) and String(f.get("station", "")) == eq_id:
				furniture_ok = true
				break
		truthy("station %s has buyable furniture" % eq_id, furniture_ok)

	# طبخ فعلي على المحطة الجديدة (قلاية)
	var fryer_recipe := ""
	for rid in Data.recipe_ids:
		if String(Data.recipe(rid).get("station", "")) == "fryer":
			fryer_recipe = rid
			break
	truthy("found a fryer recipe", not fryer_recipe.is_empty())
	GameState.level = 6
	GameState.unlocked_recipes = Data.recipes_unlocked(6)
	for k in Data.recipe(fryer_recipe).get("ingredients", {}):
		GameState.add_ingredient(String(k), 30)
	var fryer := Station.new()
	fryer.setup("fryer", 77)
	truthy("fryer station starts its recipe", fryer.start(fryer_recipe))
	var before := GameState.ready_count(fryer_recipe)
	GameState.add_ready_meal(fryer_recipe, 1)
	eq("ready meal counted", GameState.ready_count(fryer_recipe), before + 1)
	truthy("ready meal can be taken", GameState.take_ready_meal(fryer_recipe))
	eq("ready meal count goes back", GameState.ready_count(fryer_recipe), before)
	fryer.free()

	# وصفة على المحطة الغلط تترفض
	var wrong := Station.new()
	wrong.setup("stove", 78)
	truthy("wrong station refuses the recipe", not wrong.start(fryer_recipe))
	wrong.free()

	# الفهرس متسق مع الوصفات القابلة للعب
	var counts := Data.catalog_counts()
	eq("catalog counts match list", int(counts.get("total", 0)), Data.catalog.get("items", []).size())
	eq("catalog implemented equals playable", int(counts.get("implemented", -1)), Data.recipe_ids.size())
	return results
