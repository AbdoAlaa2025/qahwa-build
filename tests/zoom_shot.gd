extends Node2D
## لقطة من نفس اللحظة بزوم محدد — للمقارنة قبل/بعد
func _ready() -> void:
	await get_tree().process_frame
	var z := float(OS.get_environment("QAHWA_ZOOM"))
	var scr: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	scr.zoom_override = z
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1350
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.8).timeout
	DayClock.running = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/zoom_%s.png" % String.num(z, 3))
	print("SHOT zoom=", z)
	get_tree().quit(0)
