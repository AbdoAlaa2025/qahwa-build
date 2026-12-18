extends Node2D
## جولة على كل شاشة فيها كلام: صورة لكل لوحة + رسائل النجاح والخطأ.
const SHOTS := "user://shots"
const KEYS := ["recipes", "missions", "orders", "shop", "inventory", "staff", "expansion", "settings"]

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(120.0).timeout.connect(func() -> void: print("WATCHDOG"); get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	cafe.spawner.running = false

	# بيانات عشان الشاشات تبان مليانة مش فاضية
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 2)
	Orders.pending.clear()
	Orders.active.clear()
	var o: Dictionary = Orders.offer()
	if not o.is_empty():
		Orders.accept(int(o.get("uid", 0)))

	var hud: Node = cafe.get_node_or_null("HUD")
	for k in KEYS:
		var panel: PanelBase = hud.open_panel(String(k))
		await get_tree().create_timer(0.5).timeout
		await _shot("80_tour_" + String(k))
		if panel:
			panel.close()
		await get_tree().create_timer(0.2).timeout

	# نافذة تأكيد مسح الحفظ
	var sp: PanelBase = hud.open_panel("settings")
	await get_tree().create_timer(0.5).timeout
	sp.call("_on_delete")
	await get_tree().create_timer(0.6).timeout
	await _shot("83_delete_confirm")
	for c in sp.get_children():
		if c is ConfirmationDialog:
			(c as ConfirmationDialog).hide()
	sp.close()
	await get_tree().create_timer(0.2).timeout

	# التوسعة لتحت: أزرار الشراء
	var ep: PanelBase = hud.open_panel("expansion")
	await get_tree().create_timer(0.5).timeout
	ep.scroll.scroll_vertical = 0
	await get_tree().create_timer(0.2).timeout
	await _shot("84_expansion_top")
	ep.scroll.scroll_vertical = 560
	await get_tree().create_timer(0.4).timeout
	await _shot("86_floors")
	ep.scroll.scroll_vertical = 760
	await get_tree().create_timer(0.4).timeout
	await _shot("87_floors2")
	ep.scroll.scroll_vertical = int(ep.content.size.y)
	await get_tree().create_timer(0.4).timeout
	await _shot("85_expansion_bottom")
	ep.close()
	await get_tree().create_timer(0.2).timeout

	# رسائل: نجاح + تحذير
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(38)}), "success")
	await get_tree().create_timer(0.4).timeout
	await _shot("81_toast_success")
	EventBus.notify.emit(L.t("order_not_ready"), "warn")
	await get_tree().create_timer(0.4).timeout
	await _shot("82_toast_warn")
	get_tree().quit(0)
