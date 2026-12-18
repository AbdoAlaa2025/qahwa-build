extends TestCase
## الطبخ: مكونات بتتصرف، المؤقت بيكمل، والجاهز بيتنقل للمخزون.
## Cooking: ingredients are consumed, the timer completes, ready meals move to stock.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	Missions.update_all()
	var station := Station.new()
	station.setup("drinks_machine", 1)

	var tea := Data.recipe("tea_plain")
	var leaves_before := GameState.ingredient_count("tea_leaves")
	truthy("can start tea", station.can_start("tea_plain"))
	truthy("start returns true", station.start("tea_plain"))
	eq("ingredients consumed", GameState.ingredient_count("tea_leaves"), leaves_before - int(tea["ingredients"]["tea_leaves"]))
	truthy("station is busy", station.active_recipe == "tea_plain")

	# مفيش دبل سبند للمكونات لو الطابور مليان
	station.start("tea_plain")
	station.start("coffee_mazboot")
	check("queue respects capacity", station.busy_slots() <= station.capacity, "busy=%d capacity=%d" % [station.busy_slots(), station.capacity])

	# نقدم الوقت يدويًا بدل ما نستنى ٦ ثواني حقيقية
	station._process(float(tea["prep_time"]) + 0.1)
	truthy("tea is ready after prep time", station.ready_meals.has("tea_plain"))
	eq("ready count is 1", station.ready_meals.size(), 1)

	var dishes_before := GameState.get_stat("dishes_cooked")
	var collected := station.collect_all()
	eq("collect_all returns 1", collected, 1)
	eq("ready meal in stock", GameState.ready_count("tea_plain"), 1)
	eq("dishes_cooked incremented", GameState.get_stat("dishes_cooked"), dishes_before + 1)
	eq("recipe counter incremented", GameState.get_stat("recipe_cooked:tea_plain"), 1)
	eq("ready list cleared", station.ready_meals.size(), 0)

	# مكونات ناقصة
	GameState.inventory["tea_leaves"] = 0
	truthy("cannot start without ingredients", not station.can_start("tea_plain"))
	GameState.inventory["tea_leaves"] = 5

	# محطة تانية مش بتقبل وصفة الآلة
	var stove := Station.new()
	stove.setup("stove", 2)
	truthy("stove rejects a drinks recipe", not stove.can_start("tea_plain"))
	truthy("stove accepts foul", stove.can_start("foul_medames"))
	station.free()
	stove.free()
	return results
