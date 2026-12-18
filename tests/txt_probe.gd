extends Node2D
const SHOTS := "user://shots"
func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	L.set_locale("ar")
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.layout_direction = Control.LAYOUT_DIRECTION_RTL
	add_child(root)
	var y := 40.0
	for s in ["بياكل", "مستني طلبه", "بيطلب", "بيقل", "بيروح"]:
		var a := Label.new()
		a.text = s
		a.add_theme_font_override("font", UITheme.font())
		a.add_theme_font_size_override("font_size", 18)
		a.add_theme_color_override("font_color", Color(1, 1, 1))
		a.position = Vector2(80, y)
		root.add_child(a)
		var b := Label.new()
		b.text = s
		b.add_theme_font_override("font", UITheme.font())
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
		b.layout_direction = Control.LAYOUT_DIRECTION_RTL
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size = Vector2(83, 34)
		b.position = Vector2(400, y - 4)
		root.add_child(b)
		print("PROBE [%s] min=%s" % [s, str(a.get_minimum_size())])
		y += 70.0
	await get_tree().create_timer(0.3).timeout
	await _shot("97_txt")
	get_tree().quit(0)
