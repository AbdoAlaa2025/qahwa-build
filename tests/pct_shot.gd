extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1350
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/83_pct_A.png")
	# نسبة غير صفر عشان تتقري بالعين
	var span := Progression.level_span()
	GameState.xp = Progression.xp_span_start() + int(round(float(span) * 0.45))
	cafe.hud.refresh()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/86_pct_45.png")
	var p: PanelBase = cafe.hud.open_panel("settings")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/84_settings_055.png")
	p.close()
	await get_tree().create_timer(0.4).timeout
	L.set_pct_style("B")
	cafe.hud.refresh()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/85_pct_B.png")
	print("SHOT pct A/B + settings")
	get_tree().quit(0)
