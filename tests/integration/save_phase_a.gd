extends Node
## المرحلة الأولى من اختبار إعادة التشغيل: نلعب، نحفظ، ونسجّل القيم المتوقعة.
## Restart test, phase A: play, save, and write the expected values for phase B.

func _ready() -> void:
	SaveManager.new_game()
	L.set_locale("ar")
	Missions.update_all()

	# نلعب فعليًا: نطبخ شاي، نستلمه، ونخدم زبون
	var station := Station.new()
	add_child(station)
	station.setup("drinks_machine", 1)
	station.start("tea_plain")
	station._process(7.0)
	station.collect_all()

	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 2)

	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().process_frame
	cafe.spawner.running = false
	var c: Customer = cafe.spawner.spawn_now("student")
	c.set_process(false)
	for i in 400:
		if not is_instance_valid(c) or c.state == Customer.State.GONE:
			break
		c._process(0.15)
	await get_tree().process_frame

	var expected := {
		"gold": GameState.gold,
		"xp": GameState.xp,
		"level": GameState.level,
		"customers_served": GameState.get_stat("customers_served"),
		"dishes_cooked": GameState.get_stat("dishes_cooked"),
		"placed": GameState.placed.size(),
		"tea_cooked": GameState.get_stat("recipe_cooked:tea_plain"),
	}
	var saved := SaveManager.save_game()
	expected["saved"] = saved
	var f := FileAccess.open("user://expect.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(expected))
	f.close()
	print("PHASE_A: ", JSON.stringify(expected))
	get_tree().quit(0 if saved else 1)
