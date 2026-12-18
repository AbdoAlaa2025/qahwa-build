extends Node2D
## فحص «مرفوعة من على الأرض» بالقياس: لكل قطعة، أقل نقطة في الصورة الشفافة
## مقابل خط الأرض في نفس الخلية.

const SHOTS := "user://shots"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false

	var items: Array = cafe.items
	print("ITEM | TILE | BOTTOM_Y | TILE_CENTER_Y | DELTA | CLASS")
	var touching := 0
	var ok_near := 0
	var floating := 0
	for it in items:
		var item: FurnitureItem = it
		var path := String(item.data.get("sprite", ""))
		if not ResourceLoader.exists(path):
			print("%s | %s | MISSING SPRITE |" % [String(item.data.get("id", "")), str(item.tile)])
			continue
		var tex: Texture2D = load(path)
		var img: Image = tex.get_image()
		var bbox_bottom := img.get_height() - 1
		for y in range(img.get_height() - 1, -1, -1):
			var found := false
			for x in range(0, img.get_width(), 2):
				if img.get_pixel(x, y).a > 0.06:
					found = true
					break
			if found:
				bbox_bottom = y
				break
		var base_y := -ArtCatalog.base_offset(path).y
		var world_bottom: float = item.position.y - base_y + float(bbox_bottom)
		var center: float = item.position.y
		var delta: float = world_bottom - center
		var cls := "TOUCH"
		if delta < -0.5:
			cls = "FLOATING"; floating += 1
		elif delta > IsoGrid.TILE_H * 0.5 + 6.0:
			cls = "OVERHANG"; ok_near += 1
		else:
			touching += 1
		print("%s | %s | %.1f | %.1f | %+.1f | %s" % [
			String(item.data.get("id", "")), str(item.tile), world_bottom, ground, delta, cls])

	print("SUMMARY touching=%d overhang=%d floating=%d total=%d" % [touching, ok_near, floating, items.size()])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/23_ground_check.png")
	get_tree().quit(0)
