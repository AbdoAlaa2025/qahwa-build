extends Node2D
## لقطة مقربة لسطر الأصناف: «عرقسوس» و«سوبيا» بالقاف والباء على حجم الشاشة الحقيقي.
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
	Orders.pending = []
	Orders.active = []
	var o: Dictionary = Orders.offer()
	o["kind"] = "catering"
	o["kind_id"] = "order_catering"
	o["dishes"] = ["erk_sous", "soubia", "tamarhindi", "tea_mint"]
	o["pay"] = 88
	o["deadline_left"] = 300.0
	o["deadline_total"] = 320.0
	Orders.pending = [o]
	GameState.add_ready_meal("erk_sous", 2)
	GameState.add_ready_meal("soubia", 2)
	var p: PanelBase = cafe.hud.open_panel("orders")
	await get_tree().create_timer(0.8).timeout
	await _shot("106_dishes_1600")
	print("SHOT dishes done")
	get_tree().quit(0)
