extends Node2D
## لقطة الحيطة من غير باب + الأربع ميول + طول كل حيطة + إحداثيات الزاوية العلوية.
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
	for n in ["DoorHole", "DoorLeaf", "DoorInnerGlow", "DoorGlow", "DoorSill", "DoorShadow",
			"DoorFrame0", "DoorFrame1", "DoorFrame2"]:
		var node := cafe.find_child(n, true, false)
		if node != null:
			node.visible = false
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var cc: Array = cafe._plate_corners()
	var nw: Vector2 = cc[0]
	var ne: Vector2 = cc[1]
	var se: Vector2 = cc[2]
	var sw: Vector2 = cc[3]
	print("CORNER NW=%s NE=%s SE=%s SW=%s" % [str(nw), str(ne), str(se), str(sw)])
	var fails := 0
	for p in [["NW-NE", nw, ne], ["NE-SE", ne, se], ["SE-SW", se, sw], ["SW-NW", sw, nw]]:
		var a: Vector2 = p[1]
		var b: Vector2 = p[2]
		var slope: float = absf((b.y - a.y) / (b.x - a.x))
		var ok := absf(slope - 0.5) <= 0.005
		if not ok:
			fails += 1
		print("PLATE %-6s slope=%.4f %s" % [p[0], slope, "OK" if ok else "FAIL"])
	# الحيطة: نقط القاعدة على الشاشة
	var l_a: Vector2 = nw
	var l_b: Vector2 = ne
	var r_a: Vector2 = ne
	var r_b: Vector2 = se
	print("WALL left  %s -> %s length=%.0f px slope=%.4f" % [str(l_a), str(l_b), (l_b - l_a).length(), (l_b.y - l_a.y) / (l_b.x - l_a.x)])
	print("WALL right %s -> %s length=%.0f px slope=%.4f" % [str(r_a), str(r_b), (r_b - r_a).length(), (r_b.y - r_a.y) / (r_b.x - r_a.x)])
	print("WALL corner (top) = %s" % str(ne))
	for nm in ["BackWallLeft", "BackWallRight", "BackWallCorner"]:
		if cafe.find_child(nm, true, false) == null:
			print("WALL missing %s" % nm)
			fails += 1
	# إحداثيات الأركان على الشاشة فعليًا
	var xf := get_viewport().get_canvas_transform()
	print("SCREEN NW=%s NE=%s SE=%s" % [str(xf * nw), str(xf * ne), str(xf * se)])
	for nm in ["BackWallLeft", "BackWallRight"]:
		var nd := cafe.find_child(nm, true, false)
		if nd is Polygon2D:
			var pts: PackedVector2Array = nd.polygon
			var scr := []
			for pt in pts:
				scr.append(str(xf * (nd.get_global_transform() * pt)))
			print("FACE %s %s" % [nm, " | ".join(scr)])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/32_wall.png")
	print("RESULT %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	get_tree().quit(0)
