extends Node2D
## لقطات شريط التنقل الجديد (٤ أيقونات) على ١٢٨٠×٧٢٠ و١٦٠٠×٧٢٠ و١٩٢٠×١٠٨٠
## + بانل «المزيد» مفتوح، مع طباعة مستطيلات الأزرار للتحقق بالبكسل.

func _shot(n: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)


func _find_hud(n: Node) -> Node:
	if n.get_class() == "CanvasLayer" and String(n.name).to_lower().contains("hud"):
		return n
	for c in n.get_children():
		var r := _find_hud(c)
		if r != null:
			return r
	return null


func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1350
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.8).timeout
	DayClock.running = true
	var spawner: Node = null
	for n in cafe.get_children():
		if n.has_method("spawn_now"):
			spawner = n
	if spawner != null:
		for i in range(3):
			spawner.spawn_now()
		print("SPAWNED 3")
	else:
		print("NO SPAWNER")
	await get_tree().create_timer(6.0).timeout
	Orders.pending = []
	Orders.active = []
	var o: Dictionary = Orders.offer()
	o["kind"] = "delivery"
	o["pay"] = 55
	Orders.offer()

	var hud := _find_hud(self)
	if hud == null:
		print("ERR no hud")
		get_tree().quit(1)
		return
	hud.refresh()
	await get_tree().create_timer(0.4).timeout

	# هل الماشي على الرصيف بيتحرك فعلًا ولا واقف؟
	var w1 := ""
	var w2 := ""
	for n in cafe.get_children():
		if String(n.name).begins_with("Walker"):
			w1 += "%s x=%.1f min=%.1f max=%.1f y=%.1f lim=%.1f dir=%.0f | " % [String(n.name), n.position.x, n.min_x, n.max_x, n.position.y, n._screen_limit_y(), n.dir]
	await get_tree().create_timer(2.0).timeout
	for n in cafe.get_children():
		if String(n.name).begins_with("Walker"):
			w2 += "%s x=%.1f " % [String(n.name), n.position.x]
	print("WALKERS_T0 ", w1)
	print("WALKERS_T2 ", w2)

	var sizes := [Vector2i(1280, 720)]
	for s in sizes:
		await get_tree().create_timer(0.5).timeout
		await get_tree().process_frame
		hud._layout_nav()
		await get_tree().process_frame
		var view: Vector2 = get_viewport().get_visible_rect().size
		print("VIEW %dx%d" % [int(view.x), int(view.y)])
		var nav: Node = hud.nav_root
		if nav != null:
			var nr: Rect2 = nav.get_global_rect()
			print("NAV rect=(%.0f,%.0f %.0fx%.0f) right_gap=%.0f bottom_gap=%.0f" % [
				nr.position.x, nr.position.y, nr.size.x, nr.size.y,
				view.x - nr.end.x, view.y - nr.end.y])
			for i in range(hud.nav_buttons.size()):
				var b: TextureButton = hud.nav_buttons[i]
				var br: Rect2 = b.get_global_rect()
				print("  BTN %-8s x=%.0f..%.0f y=%.0f..%.0f size=%.0f" % [
					String(hud.nav_keys[i]), br.position.x, br.end.x, br.position.y, br.end.y, br.size.x])
			if hud.orders_badge != null:
				var brr: Rect2 = hud.orders_badge.get_global_rect()
				print("  BADGE visible=%s rect=(%.0f,%.0f %.0fx%.0f) text=«%s»" % [
					str(hud.orders_badge.visible), brr.position.x, brr.position.y,
					brr.size.x, brr.size.y, hud.orders_badge.text])
			if hud.table_chip != null:
				var tr: Rect2 = hud.table_chip.get_global_rect()
				print("  CHIP rect=(%.0f,%.0f %.0fx%.0f) title=«%s» req=«%s»" % [
					tr.position.x, tr.position.y, tr.size.x, tr.size.y,
					hud.table_chip_title.text, hud.table_chip_req.text])
		var tag := "%dx%d" % [s.x, s.y]
		await _shot("nav_" + tag)
		if s == sizes[0]:
			hud._toggle_more()
			await get_tree().create_timer(0.5).timeout
			print("  CHIPMIN %s rowmin %s" % [str(hud.table_chip.get_combined_minimum_size()), str(hud.table_chip.get_child(0).get_combined_minimum_size())])
			var mr: Rect2 = hud.more_popup.get_global_rect()
			print("  MORE rect=(%.0f,%.0f %.0fx%.0f)" % [mr.position.x, mr.position.y, mr.size.x, mr.size.y])
			await _shot("nav_more_open")
			hud._close_more()
			await get_tree().create_timer(0.3).timeout
	print("NAV SHOTS done")
	get_tree().quit(0)
