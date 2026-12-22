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
	GameState.gold = 5000
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	var p: PanelBase = cafe.hud.open_panel("shop")
	await get_tree().create_timer(0.8).timeout
	await _shot("72_shop_top")
	var sc: ScrollContainer = null
	for n in p.find_children("*", "ScrollContainer", true, false):
		sc = n as ScrollContainer
		break
	if sc != null:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
		await get_tree().create_timer(0.5).timeout
	await _shot("73_shop_bottom")
	print("SHOP ingredients=%d" % Data.ingredients.size())
	get_tree().quit(0)
