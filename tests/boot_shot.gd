extends Node2D
## لقطة لشاشة التحميل الأولى: بنصوّرها بعد ما حركة الدخول تخلص،
## وبنقيس مكان النص وأحجامه عشان نقارنها بمستطيلات الطبق المعتمد.

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	var vp := get_viewport_rect().size
	print("BOOT SHOT viewport=", vp, " window=", DisplayServer.window_get_size(), " visible=", get_viewport().get_visible_rect().size)
	var boot: Control = load("res://scenes/boot/boot_loader.tscn").instantiate()
	add_child(boot)
	boot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	boot.position = Vector2.ZERO
	boot.size = vp
	await get_tree().process_frame
	boot._set_ratio(0.62)
	boot._set_step_text("تجهيز الصوت")
	await get_tree().process_frame
	print("DIAG boot_size=", boot.size, " children=", boot.get_child_count())
	for i in range(boot.get_child_count()):
		var c: Control = boot.get_child(i) as Control
		if c != null:
			print("  child", i, c.get_class(), " pos=", c.position, " size=", c.size, " scale=", c.scale, " grect=", c.get_global_rect())
	print("  paint items=", boot._paint.items.size(), " bar_ratio=", boot._bar_ratio)
	await _shot("210_boot_final")
	print("BOOT SHOT done")
	get_tree().quit(0)
