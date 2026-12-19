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
	GameState.reviews = []
	var p: PanelBase = cafe.hud.open_panel("settings")
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/96_settings_clean.png")
	p.close()
	var s: PanelBase = cafe.hud.open_panel("staff")
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/97_staff_big.png")
	s.close()
	var e: PanelBase = cafe.hud.open_panel("expansion")
	await get_tree().create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/98_expansion_big.png")
	e.close()
	print("SHOT settings/staff/expansion")
	get_tree().quit(0)
