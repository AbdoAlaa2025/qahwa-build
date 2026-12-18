extends Node2D
## تقرير: أماكن البوسترات المقترحة على الحيطة الشمالية والحيطة اليمين
## يرسم مستطيل مرقّم في كل مكان مقترح ويطبع إحداثيات الشاشة.
const SHOTS := "user://shots"
const WALL_SINK := 4.0
const HANG := 61.0
const H := 86.0

func _quad(base: Vector2, slope: float, tex: Texture2D, dx: float) -> Array:
	var k: float = H / maxf(1.0, float(tex.get_height()))
	var hw: float = float(tex.get_width()) * k * 0.5
	var hh: float = H * 0.5
	var grp := Transform2D(Vector2(1.0, slope), Vector2(0.0, 1.0), base + Vector2(0, WALL_SINK))
	var center: Vector2 = grp * Vector2(dx, -(HANG + hh))
	var pts: Array = []
	for c in [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)]:
		pts.append(grp * (Vector2(dx, -(HANG + hh)) + c))
	return [center, pts]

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
	for pl in GameState.placed:
		if String(pl.get("item_id", "")).contains("poster"):
			print("PLACED ", pl)
	for c in cafe.get_children():
		if String(c.name).begins_with("WallPoster"):
			var s2 := c as Node2D
			for k in s2.get_children():
				var sp := k as Sprite2D
				if sp != null:
					var ctr: Vector2 = get_viewport().get_canvas_transform() * (s2.transform * sp.position)
					print("MOUNT %s center=%.0f,%.0f scale=%s xf=%s origin=%s pos=%s" % [c.name, ctr.x, ctr.y, str(sp.scale), str(s2.transform.x), str(s2.transform.origin), str(sp.position)])
	var tex: Texture2D = load("res://assets/art/furniture/poster_qahwa.png")
	if tex == null:
		print("SPOT no tex")
	var xf := get_viewport().get_canvas_transform()
	var cv := CanvasLayer.new()
	cv.layer = 120
	add_child(cv)
	var font := ThemeDB.fallback_font
	var idx := 0
	var spots: Array = []
	for y in range(1, 10):
		spots.append(["L", Vector2i(0, y), IsoGrid.tile_to_world(Vector2i(0, y)) + Vector2(-IsoGrid.HALF_W, 0), -0.5])
	for x in range(0, 6):
		spots.append(["R", Vector2i(x, 0), IsoGrid.tile_to_world(Vector2i(x, 0)) + Vector2(0, -IsoGrid.HALF_H), 0.5])
	for s in spots:
		var r: Array = _quad(s[2], s[3], tex, 0.0)
		var q: Array = r[1]
		var xs: Array = []
		var ys: Array = []
		for p in q:
			var sp: Vector2 = xf * p
			xs.append(sp.x)
			ys.append(sp.y)
		var x0: float = xs.min()
		var x1: float = xs.max()
		var y0: float = ys.min()
		var y1: float = ys.max()
		var lbl := "%s%d" % [s[0], s[1].x + s[1].y]
		print("SPOT %-4s x %.0f..%.0f  y %.0f..%.0f" % [lbl, x0, x1, y0, y1])
		var rect := ColorRect.new()
		rect.color = Color(1, 0.1, 0.1, 0.35)
		rect.position = Vector2(x0, y0)
		rect.size = Vector2(x1 - x0, y1 - y0)
		cv.add_child(rect)
		var l := Label.new()
		l.text = lbl
		l.position = Vector2(x0 + 2, y0 + 2)
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color(1, 1, 1))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 4)
		cv.add_child(l)
		idx += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/35_spots.png")
	print("SHOT ok")
	get_tree().quit(0)
