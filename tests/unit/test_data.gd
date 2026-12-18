extends TestCase
## اختبار قواعد البيانات: تكامل، معرفات فريدة، وربط الوصفات بالمعدات والمكونات.
## Data integrity: unique ids, required fields, valid references.

func run() -> Array:
	await host.get_tree().process_frame
	truthy("Data loaded without errors", Data.loaded, str(Data.load_errors))
	truthy("At least 5 playable recipes", Data.recipe_ids.size() >= 5, "count=%d" % Data.recipe_ids.size())

	var required := ["id", "name_ar", "name_en", "category", "station", "prep_time", "sell_price",
		"cost", "unlock_level", "ingredients", "output_qty", "xp", "icon"]
	for rid in Data.recipe_ids:
		var r: Dictionary = Data.recipe(rid)
		var missing: Array[String] = []
		for key in required:
			if not r.has(key):
				missing.append(key)
		check("recipe %s has required fields" % rid, missing.is_empty(), str(missing))
		truthy("recipe %s station exists" % rid, Data.equipment.has(String(r.get("station", ""))))
		var ings: Dictionary = r.get("ingredients", {})
		var bad: Array[String] = []
		for iid in ings:
			if not Data.ingredients.has(String(iid)):
				bad.append(String(iid))
		check("recipe %s ingredients exist" % rid, bad.is_empty(), str(bad))
		truthy("recipe %s sprite exists" % rid, ResourceLoader.exists(String(r.get("icon", ""))), String(r.get("icon", "")))
		truthy("recipe %s price above cost" % rid, int(r.get("sell_price", 0)) > int(r.get("cost", 0)))

	var bad_sprite: Array[String] = []
	for fid in Data.furniture_ids:
		if not ResourceLoader.exists(String(Data.furniture_item(fid).get("sprite", ""))):
			bad_sprite.append(fid)
	check("all furniture sprites exist", bad_sprite.is_empty(), str(bad_sprite))

	var levels_ok := true
	var prev := -1
	for l in Data.levels:
		var xp := int((l as Dictionary).get("xp_total", 0))
		if xp <= prev:
			levels_ok = false
		prev = xp
	truthy("level xp thresholds strictly increase", levels_ok)

	var counts := Data.catalog_counts()
	eq("catalog counts match item list", int(counts.get("total", 0)), Data.catalog.get("items", []).size())
	eq("catalog implemented count equals playable recipes", int(counts.get("implemented", -1)), Data.recipe_ids.size())

	var mission_ids: Array[String] = []
	var dup := false
	for m in Data.missions:
		var mid := String((m as Dictionary).get("id", ""))
		if mission_ids.has(mid):
			dup = true
		mission_ids.append(mid)
	truthy("mission ids unique", not dup)
	eq("missions: 5 main", Data.missions_of("main").size(), 5)
	eq("missions: 4 daily", Data.missions_of("daily").size(), 4)
	eq("missions: 5 achievements", Data.missions_of("achievements").size(), 5)
	return results
