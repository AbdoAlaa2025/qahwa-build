extends Node2D
func _shot(n: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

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
	DayClock.minute_of_day = 12 * 60 + 30
	cafe.hud.refresh()
	await get_tree().create_timer(0.4).timeout
	await _shot("99_clock_hud")
	GameState.session_earned = 480
	GameState.session_spent = 210
	GameState.session_lost = 3
	GameState.session_orders_failed = 2
	DayClock.minute_of_day = 480 + 718
	DayClock.advance(3)
	await get_tree().create_timer(0.8).timeout
	await _shot("100_shift_end")
	var panel: PanelBase = cafe.hud.active_panel
	if panel != null:
		print("MEASURE panel_w=", panel.panel.size.x, " panel_h=", panel.panel.size.y)
		var widest := 0.0
		for c in panel.content.get_children():
			if c is Label:
				widest = maxf(widest, (c as Label).get_minimum_size().x)
		print("MEASURE widest_line=", widest)
	print("SHOT shift done")
	get_tree().quit(0)
