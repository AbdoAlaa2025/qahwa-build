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
	Orders.pending = []
	var want := {"delivery": false, "takeaway": false, "catering": false}
	for i in 300:
		var o: Dictionary = Orders.offer()
		var k := String(o.get("kind", ""))
		if want.has(k) and not bool(want[k]):
			want[k] = true
		else:
			Orders.pending.pop_back()
		if bool(want["delivery"]) and bool(want["takeaway"]) and bool(want["catering"]):
			break
	print("KINDS ", want)
	# نوّره جزئيًا: أول صنف في كل طلب يبقى جاهز، والباقي ناقص — عشان السطرين يبانوا
	for o in Orders.pending:
		var ds: Array = o.get("dishes", [])
		if not ds.is_empty():
			GameState.add_ready_meal(String(ds[0]), 3)
	var p: PanelBase = cafe.hud.open_panel("orders")
	await get_tree().create_timer(0.8).timeout
	for o in Orders.pending:
		print("PRINT ORDERS ", o.get("kind"), " left=", o.get("deadline_left"), " total=", o.get("deadline_total"), " -> ", L.duration(int(ceil(float(o.get("deadline_left", 0.0))))))
	if p.fade != null:
		print("FADE visible=", p.fade.visible, " rect=", p.fade.get_global_rect(), " scroll=", p.scroll.get_global_rect(), " content=", p.content.size)
	await _shot("101_orders_kinds")
	print("SHOT orders done")
	get_tree().quit(0)
