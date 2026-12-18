extends Control
const SHOTS := "user://shots"
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	theme = UITheme.build()
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.08, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 20
	box.offset_top = 20
	add_child(box)
	var lvl := "مستوى " + "1"
	var v := "38 ج.م"
	var cases := [
		["A_lri", "\u2066+%s\u2069 من زبون" % v],
		["B_plain", "+%s من زبون" % v],
		["C_rlm", "\u200F+%s من زبون" % v],
		["D_words_first", "من زبون +%s" % v],
		["E_amount_only", "\u2066+%s\u2069" % v],
		["F_lri_num", "\u2066+38\u2069 ج.م من زبون"],
	]
	for c in cases:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var tag := Label.new()
		tag.text = String(c[0])
		tag.add_theme_color_override("font_color", Color(0.6, 0.9, 0.6))
		tag.add_theme_font_size_override("font_size", 16)
		tag.custom_minimum_size = Vector2(160, 0)
		row.add_child(tag)
		var l := UITheme.label(String(c[1]), 26, Color(0.55, 0.95, 0.55))
		l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		row.add_child(l)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/50_bidi.png")
	print("SHOT bidi ok")
	get_tree().quit(0)
