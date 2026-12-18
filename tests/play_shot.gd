extends Node2D
## لقطة لعب حقيقية: زباين بحالات مختلفة + الفلوس بتتغيّر + مهمة مفتوحة.
const SHOTS := "user://shots"

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)

func _states(cafe: Node) -> String:
	var out: Array = []
	for c in cafe.customers:
		out.append("%s:%s" % [String(c.archetype.get("id", "?")), String(c.state_name())])
	return ", ".join(out)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(80.0).timeout.connect(func() -> void: print("WATCHDOG"); get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	var spawner: Node = cafe.spawner
	spawner.running = false
	var gold0: int = GameState.gold
	print("GOLD start=%d" % gold0)

	# أكل جاهز عشان الزباين يتخدموا وياكلوا ويدفعوا في نفس اللقطة
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 3)

	# ٦ زباين من أنواع مختلفة → حالات مختلفة في نفس اللحظة
	for t in ["saidi", "student", "sitta", "worker", "grandpa", "teacher"]:
		spawner.spawn_now(t)
	await get_tree().create_timer(3.0).timeout
	print("STATES t3  = %s" % _states(cafe))
	await get_tree().create_timer(4.0).timeout
	print("STATES t7  = %s" % _states(cafe))
	# نخليهم يطلبوا ويكلوا
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 3)
	await get_tree().create_timer(5.0).timeout
	print("STATES t12 = %s" % _states(cafe))
	print("GOLD mid=%d" % GameState.gold)
	# نستنى لحد ما فلوس فعلاً تتغيّر (دفع زبون) وبعدين نصوّر
	var waited := 0.0
	while GameState.gold == gold0 and waited < 45.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	print("GOLD paid_at=%.1fs gold=%d" % [waited, GameState.gold])
	await _shot("40_play_floor")
	await get_tree().create_timer(5.0).timeout
	print("STATES t17 = %s" % _states(cafe))
	print("GOLD end=%d" % GameState.gold)
	await _shot("41_play_floor2")
	# مهمة مفتوحة
	var mp: PanelBase = cafe.hud.open_panel("missions")
	await get_tree().create_timer(0.5).timeout
	await _shot("42_play_missions")
	if mp != null:
		mp.close()
	print("GOLD_DELTA %d -> %d" % [gold0, GameState.gold])
	get_tree().quit(0)
