extends Node2D
## قياس مكان سطر التلميح (Toast) بالنسبة للشاشة
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	L.set_locale("ar")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(1020)}), "success")
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/toast.png")
	print("SHOT toast")
	var lbl: Control = get_tree().root.find_child("Toast", true, false)
	print("VIEW ", get_viewport().get_visible_rect())
	if lbl == null:
		print("TOAST not found")
	else:
		print("TOAST rect=", lbl.get_global_rect(), " size=", lbl.size, " min=", lbl.get_minimum_size())
		var n: Node = lbl.get_parent()
		var depth := 0
		while n != null and depth < 4:
			if n is Control:
				print("  PARENT ", n.name, " size=", (n as Control).size, " rect=", (n as Control).get_global_rect())
			n = n.get_parent()
			depth += 1
	get_tree().quit(0)
