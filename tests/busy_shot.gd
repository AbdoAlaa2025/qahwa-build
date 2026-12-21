extends Node2D
## لقطة صالة مليانة: زباين دخلوا وقعدوا — بزوم ٠٫٨٠
func _ready() -> void:
	await get_tree().process_frame
	var scr: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	scr.zoom_override = 0.80
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 5000
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	print("SEATS capacity=", cafe.seat_capacity(), " free=", cafe.free_seat_count())
	DayClock.running = true
	# تحضير قبل الفتح: المحطات بتطبخ مخزون زي ما اللاعب بيعمل قبل ما يفتح
	await get_tree().create_timer(60.0).timeout
	print("STOCK ", GameState.ready_meals)
	var made := 0
	for i in 9:
		var c = cafe.spawner.spawn_now()
		print("SPAWN ", i, " -> ", "ok" if c != null else "null")
		if c != null:
			made += 1
		await get_tree().create_timer(0.5).timeout
	print("SPAWNED ", made)
	for t in 2:
		await get_tree().create_timer(5.0).timeout
		var states := {}
		for c in cafe.customers:
			if is_instance_valid(c):
				var k := str(c.state)
				states[k] = int(states.get(k, 0)) + 1
		print("T", (t + 1) * 5, " count=", cafe.customer_count(), " states=", states,
			" served=", int(GameState.stats.get("customers_served", 0)))
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/300_busy_080.png")
	print("SHOT busy")
	get_tree().quit(0)
