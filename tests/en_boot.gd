extends Node2D
const SHOTS := "user://shots"
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	GameState.settings["locale"] = "en"
	L.set_locale("en")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false
	var hud: Node = cafe.get_node_or_null("HUD")
	hud.open_panel("missions")
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/95_en_boot.png" % SHOTS)
	print("SHOT 95_en_boot")
	get_tree().quit(0)
