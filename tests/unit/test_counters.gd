extends TestCase
## كاونترات العرض: كل نوع أكل على كاونتره، والخانات محدودة، والأكل مايضيعش لو الكاونتر مليان.
## Display counters: category gating, slot limits, and nothing is lost when a counter is full.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	GameState.level = 6
	GameState.unlocked_recipes = Data.recipes_unlocked(6)

	# التخطيط الافتراضي لازم يبقى فيه كاونتر أكل وكاونتر مشروبات
	truthy("default layout can display egyptian food", Kitchen.displayable("food_egyptian"))
	truthy("default layout can display drinks", Kitchen.displayable("drinks_egyptian"))
	truthy("food counter has slots", Kitchen.display_slots_for("food_egyptian") > 0,
		"slots=%d" % Kitchen.display_slots_for("food_egyptian"))
	truthy("drinks counter has slots", Kitchen.display_slots_for("drinks_egyptian") > 0)

	# نوع مش موجود له كاونتر (حلويات) مايقبلش عرض
	truthy("sweets have no counter yet", not Kitchen.displayable("sweets"))
	var sweets_recipe := ""
	var food_recipe := ""
	for rid in Data.recipe_ids:
		var cat := String(Data.recipe(rid).get("category", ""))
		if cat == "sweets" and sweets_recipe.is_empty():
			sweets_recipe = rid
		if cat == "food_egyptian" and food_recipe.is_empty():
			food_recipe = rid
	truthy("found a sweets recipe", not sweets_recipe.is_empty())
	truthy("found a food recipe", not food_recipe.is_empty())
	truthy("sweets cannot be collected without a counter", not Kitchen.can_collect(sweets_recipe))
	truthy("food can be collected", Kitchen.can_collect(food_recipe))

	# محطة فيها حلويات: الاستلام يترفض والأكل يفضل على المحطة
	var oven := Station.new()
	oven.setup("oven", 900)
	oven.ready_meals.append(sweets_recipe)
	eq("collecting sweets moves nothing", oven.collect_all(), 0)
	eq("the sweets stay on the station", oven.ready_meals.size(), 1)
	eq("nothing reached the display", GameState.ready_count(sweets_recipe), 0)

	# نضيف كاونتر حلويات: بقى ينفع
	GameState.add_placed_item("counter_sweets", Vector2i(9, 8))
	truthy("sweets counter makes sweets displayable", Kitchen.displayable("sweets"))
	eq("collecting sweets now works", oven.collect_all(), 1)
	eq("sweets are on display", GameState.ready_count(sweets_recipe), 1)
	oven.free()

	# الخانات محدودة: نملأ كاونتر الحلويات (٦ خانات)
	var slots := Kitchen.display_slots_for("sweets")
	truthy("sweets counter has slots", slots > 0, "slots=%d" % slots)
	GameState.ready_meals.erase(sweets_recipe)
	for i in slots:
		GameState.add_ready_meal(sweets_recipe, 1)
	eq("counter is full", Kitchen.ready_in_category("sweets"), slots)
	truthy("a full counter refuses more", not Kitchen.can_collect(sweets_recipe))

	var oven2 := Station.new()
	oven2.setup("oven", 901)
	oven2.ready_meals.append(sweets_recipe)
	eq("nothing moves into a full counter", oven2.collect_all(), 0)
	eq("dish waits on the station", oven2.ready_meals.size(), 1)
	oven2.free()

	# كاونتر مشروبات تاني بيزود الخانات
	var before_slots := Kitchen.display_slots_for("drinks_egyptian")
	GameState.add_placed_item("counter_drinks", Vector2i(9, 6))
	truthy("a second drinks counter adds slots", Kitchen.display_slots_for("drinks_egyptian") > before_slots,
		"before=%d after=%d" % [before_slots, Kitchen.display_slots_for("drinks_egyptian")])

	# الملخص بيتكلم بالعائلات
	var summary := Kitchen.display_summary()
	truthy("summary lists families", summary.size() >= 3, "families=%d" % summary.size())
	var found_food := false
	for entry in summary:
		if String(entry["category"]) == "food_egyptian":
			found_food = int(entry["slots"]) > 0
	truthy("summary reports food slots", found_food)

	# الحفظ والاستعادة: الكاونترات جزء من الأثاث الموضوع
	GameState.gold = 5000
	truthy("save wrote", SaveManager.save_game())
	truthy("load read", SaveManager.load_game())
	truthy("counters survive save/load", Kitchen.displayable("sweets") and Kitchen.displayable("food_egyptian"))
	return results
