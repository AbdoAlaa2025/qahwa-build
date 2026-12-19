extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	L.set_locale("ar")
	var y := 40.0
	for size in [19, 40, 72]:
		var lb := Label.new()
		lb.add_theme_font_override("font", UITheme.font())
		lb.add_theme_font_size_override("font_size", size)
		lb.add_theme_color_override("color", UITheme.COL_CREAM)
		lb.add_theme_color_override("font_color", UITheme.COL_CREAM)
		lb.text = "استنيت كتير أوي"
		lb.layout_direction = Control.LAYOUT_DIRECTION_RTL
		lb.position = Vector2(40, y)
		add_child(lb)
		y += size + 30.0
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/78_word.png")
	get_tree().quit(0)
