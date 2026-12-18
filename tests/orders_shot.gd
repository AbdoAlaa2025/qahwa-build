extends Node2D
## لقطة لوحة الطلبات: طلب معروض + طلب شغال فيه طبق ناقص، والرايل فيه زرار الطلبات.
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
	get_tree().create_timer(60.0).timeout.connect(func() -> void: print("WATCHDOG"); get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	cafe.spawner.running = false

	# طلبين: واحد معروض، وواحد مقبول (مش كل أطباقه جاهزة عشان يبان زرار التسليم مقفول)
	Orders.pending.clear()
	Orders.active.clear()
	var o1: Dictionary = Orders.offer()
	var o2: Dictionary = Orders.offer()
	var o3: Dictionary = Orders.offer()
	# أعداد مختلفة عشان يبان العدّ الصح: 1 طبق / 2 طبق / 3 أطباق
	var pool: Array = Data.recipes_unlocked(GameState.level)
	if not o1.is_empty() and pool.size() >= 1:
		o1["dishes"] = [String(pool[0])]
	if not o2.is_empty() and pool.size() >= 2:
		o2["dishes"] = [String(pool[0]), String(pool[1])]
	if not o3.is_empty() and pool.size() >= 3:
		o3["dishes"] = [String(pool[0]), String(pool[1]), String(pool[2])]
	print("ORDERS offered=%d active=%d" % [Orders.pending.size(), Orders.active.size()])
	if not Orders.pending.is_empty():
		print("DISHES ", str(Orders.pending[0].get("dishes", [])), " recipe0=", str(Data.recipe(String((Orders.pending[0].get("dishes", []) as Array)[0]))).substr(0, 80))
	if not o1.is_empty():
		for rid in (o1.get("dishes", []) as Array):
			GameState.add_ready_meal(String(rid), 2)
	if not o2.is_empty():
		Orders.accept(int(o2.get("uid", 0)))
		var first: String = String((o2.get("dishes", []) as Array)[0])
		GameState.add_ready_meal(first, 2)
	if not Orders.active.is_empty():
		Orders.active[0]["deadline_left"] = 96.0
	if not Orders.pending.is_empty():
		Orders.pending[0]["deadline_left"] = 140.0
	var hud: Node = cafe.get_node_or_null("HUD")
	print("HUD=%s rail_buttons=%d" % [str(hud), hud.rail_buttons.size() if hud else -1])
	var panel: PanelBase = hud.open_panel("orders")
	await get_tree().create_timer(0.6).timeout
	print("PANEL visible=%s title=%s" % [str(panel.visible if panel else false), panel.title_label.text if panel else ""])
	await _shot("60_orders_panel")
	if panel:
		panel.scroll.scroll_vertical = 400
		await get_tree().create_timer(0.2).timeout
		await _shot("62_orders_scrolled")
		panel.close()
	await get_tree().create_timer(0.3).timeout
	await _shot("61_orders_rail")
	get_tree().quit(0)
