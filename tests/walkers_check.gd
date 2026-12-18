extends Node2D
## يتأكد إن الماشيين موجودين وبيتحركوا فعلًا، وياخد لقطة كاملة.
const SHOTS := "user://shots"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false
	var ws: Array = cafe.get("walkers")
	print("WALKERS count=%d" % ws.size())
	var p0: Array = []
	var f0: Array = []
	for w in ws:
		p0.append(w.position.x)
		f0.append(w.phase)
	await get_tree().create_timer(1.0).timeout
	var moved := 0
	for i in ws.size():
		var d: float = ws[i].position.x - float(p0[i])
		print("WALKER %d dx=%.1f x=%.0f range=%.0f..%.0f" % [i, d, ws[i].position.x, ws[i].min_x, ws[i].max_x])
		if ws[i].phase - float(f0[i]) > 0.3:
			moved += 1
	print("WALKERS moved=%d of %d" % [moved, ws.size()])
	var shadows := 0
	for w in ws:
		if w.get_node_or_null("Shadow") != null:
			shadows += 1
	print("WALKERS shadows=%d" % shadows)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/30_walkers.png")
	print("RESULT %s" % ("PASS" if (ws.size() >= 6 and moved == ws.size() and shadows == ws.size()) else "FAIL"))
	get_tree().quit(0)
