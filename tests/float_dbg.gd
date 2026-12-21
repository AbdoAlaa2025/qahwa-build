extends Node2D
## تشخيص: ليه ليبل الفلوس مش باين
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	L.set_locale("ar")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	var c = cafe.spawner.spawn_now()
	await get_tree().create_timer(1.0).timeout
	cafe._on_order_paid_float({"customer_uid": c.uid, "price": 65, "tip": 0})
	await get_tree().create_timer(0.2).timeout
	var found := 0
	for ch in cafe.bubble_layer.get_children():
		if ch is Label:
			found += 1
			var l: Label = ch
			print("LABEL text=", l.text, " rect=", l.get_global_rect(), " vis=", l.visible,
				" mod=", l.modulate, " theme_font=", l.get_theme_font("font") != null)
	print("LABELS ", found)
	print("CANVAS ", get_viewport().get_canvas_transform())
	print("CUST pos=", c.position, " uid=", c.uid)
	get_tree().quit(0)
