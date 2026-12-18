extends Node2D
const SHOTS := "user://shots"
func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.level = 6
	GameState.unlocked_recipes = Data.recipes_unlocked(6)
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	var p: PanelBase = cafe.hud.open_panel("recipes")
	await get_tree().create_timer(0.8).timeout
	await _shot("70_recipes_top")
	var sc: ScrollContainer = null
	for n in p.find_children("*", "ScrollContainer", true, false):
		sc = n as ScrollContainer
		break
	if sc != null:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value * 0.55)
		await get_tree().create_timer(0.5).timeout
		await _shot("71_recipes_mid")
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await get_tree().create_timer(0.5).timeout
		await _shot("72_recipes_bottom")
	print("RECIPES unlocked=%d" % Data.recipes_unlocked(6).size())
	get_tree().quit(0)
