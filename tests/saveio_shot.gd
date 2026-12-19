extends Node2D
## لقطات تصدير/استيراد الحفظ: البانل، رسالة التصدير، ونافذة تأكيد الاستيراد.

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1250
	GameState.level = 9
	GameState.day_number = 4
	SaveManager.save_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.5).timeout
	var p: PanelBase = cafe.hud.open_panel("settings")
	await get_tree().create_timer(0.9).timeout
	p.scroll.scroll_vertical = 100000
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/78_save_io.png")
	print("SHOT save_io panel")

	# تصدير حقيقي (على الديسكتوب بيكتب ملف في user://exports)
	p._on_export()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/79_export_done.png")
	print("SHOT export done status=%s size=%s vis=%s col=%s" % [p._io_status.text, p._io_status.size, p._io_status.visible, p._io_status.get_theme_color("font_color")])

	# استيراد: بيلاقي الملف اللي لسه اتصدّر وبيطلع نافذة التأكيد
	p._on_import()
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/80_import_confirm.png")
	print("SHOT import confirm")

	# اقفل نافذة الاستيراد وافتح نافذة مسح الحفظ
	for c in p.get_children():
		if c is ConfirmationDialog:
			c.hide()
			c.queue_free()
	await get_tree().create_timer(0.4).timeout
	p._on_delete()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/81_delete_confirm.png")
	print("SHOT delete confirm")

	for c in p.get_children():
		if c is ConfirmationDialog:
			c.hide()
			c.queue_free()
	await get_tree().create_timer(0.4).timeout
	var mp: PanelBase = cafe.hud.open_panel("missions")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/82_missions.png")
	print("SHOT missions")
	get_tree().quit(0)
