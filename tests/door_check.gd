extends Node2D
## يتأكد إن الباب بيتفتح فعلًا: بيقيس عرض ورقة الباب قبل وبعد استدعاء swing_door.
const SHOTS := "user://shots"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false
	var leaf: Sprite2D = cafe.get("door_leaf")
	if leaf == null:
		print("FAIL مفيش ورقة باب")
		get_tree().quit(1); return
	var before := leaf.scale.x
	print("DOOR before=%.2f" % before)
	# لقطة مقفول
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/24_door_closed.png")
	cafe.swing_door()
	await get_tree().create_timer(0.34).timeout
	var mid := leaf.scale.x
	print("DOOR mid=%.2f" % mid)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/25_door_open.png")
	await get_tree().create_timer(1.2).timeout
	var after := leaf.scale.x
	print("DOOR after=%.2f" % after)
	print("RESULT %s" % ("PASS" if (mid < before * 0.4 and absf(after - before) < before * 0.05) else "FAIL"))
	get_tree().quit(0)
