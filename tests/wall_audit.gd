extends Node2D
## تقرير: كل حاجة متعلّقة على الحيطة الشمالية بإحداثيات الشاشة
const SHOTS := "user://shots"

func _walk(n: Node, out: Array, xf: Transform2D) -> void:
	if n is Sprite2D and (n as Sprite2D).texture != null:
		var s := n as Sprite2D
		var sz: Vector2 = s.texture.get_size() * s.global_scale.abs()
		var c: Vector2 = xf * s.global_position
		out.append([String(s.name), c.x - sz.x * 0.5, c.x + sz.x * 0.5, c.y - sz.y * 0.5, c.y + sz.y * 0.5])
	for c in n.get_children():
		_walk(c, out, xf)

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
	var xf := get_viewport().get_canvas_transform()
	var out: Array = []
	_walk(cafe, out, xf)
	# حدود الحيطة الشمالية على الشاشة
	var cc: Array = cafe._plate_corners()
	print("WALLX nw=%.0f ne=%.0f y_nw=%.0f y_ne=%.0f" % [(xf * cc[0]).x, (xf * cc[1]).x, (xf * cc[0]).y, (xf * cc[1]).y])
	for t in range(0, int(GameState.grid_w) + 1):
		var p: Vector2 = xf * IsoGrid.tile_to_world(Vector2i(t, 0))
		print("TILE %d  x=%.0f y=%.0f" % [t, p.x, p.y])
	for r in out:
		var nm: String = r[0]
		if r[4] < (xf * cc[0]).y + 120.0:
			print("ART %-24s x %.0f..%.0f  y %.0f..%.0f" % [nm, r[1], r[2], r[3], r[4]])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/33_audit.png")
	get_tree().quit(0)
