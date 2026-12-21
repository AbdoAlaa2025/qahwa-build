extends Node2D
## لقطة لإثبات إن الفلوس بتطلع فوق الزبون مش تحت الشاشة
func _ready() -> void:
	await get_tree().process_frame
	var scr: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	scr.zoom_override = 0.80
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	DayClock.running = true
	await get_tree().create_timer(8.0).timeout
	for i in 6:
		cafe.spawner.spawn_now()
		await get_tree().create_timer(0.4).timeout
	await get_tree().create_timer(9.0).timeout
	var target = null
	for c in cafe.customers:
		if is_instance_valid(c) and c.seat != null:
			target = c
			break
	if target != null:
		cafe._on_order_paid_float({"customer_uid": target.uid, "price": 65, "tip": 0})
		print("FLOAT for uid=", target.uid, " cust_pos=", target.position)
	await get_tree().create_timer(0.2).timeout
	for ch in cafe.bubble_layer.get_children():
		if ch is Label:
			var l: Label = ch
			print("LABEL rect=", l.get_global_rect(), " text=", l.text, " a=", l.modulate.a)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/301_money_float.png")
	print("SHOT money")
	get_tree().quit(0)
