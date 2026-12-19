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
	var p: PanelBase = cafe.hud.open_panel("settings")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/87_settings_idle.png")
	print("BARW idle=", p.scroll_bar.size.x, " alpha=", p.scroll_bar.modulate.a, " vis=", p.scroll_bar.visible)
	# حالة التمرير: الشريط بيبان
	p.scroll.scroll_vertical = 240
	p.show_scroll_bar()
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/88_settings_scrolling.png")
	print("BARW scroll=", p.scroll_bar.size.x, " alpha=", p.scroll_bar.modulate.a)
	# بعد ثانية سكون لازم يختفي تاني
	await get_tree().create_timer(1.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/89_settings_after_idle.png")
	print("BARW afteridle=", p.scroll_bar.size.x, " alpha=", p.scroll_bar.modulate.a)
	print("SHOT scroll idle/scroll/idle2")
	get_tree().quit(0)
