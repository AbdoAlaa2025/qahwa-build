extends Node2D
## لقطة للوحة الطبخ (المحطة) — اللوحة دي مش مغطّاة بجولة الشاشات.
const SHOTS := "user://shots"

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	cafe.spawner.running = false
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 1)
	var st: Station = null
	for it in cafe.items:
		if it.is_station() and it.station != null:
			st = it.station
			break
	print("PROBE station=", st)
	if st != null:
		cafe.hud.open_cooking(st)
		await get_tree().create_timer(0.6).timeout
		await _shot("88_cook_panel")
	get_tree().quit(0)
