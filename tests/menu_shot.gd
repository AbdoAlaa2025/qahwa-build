extends CanvasLayer
## لقطتين: الواجهة الرئيسية بكارت البروفايل، وشاشة تحميل الجرافيك.
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	L.set_locale("ar")
	UITheme.build()

	var menu: Control = load("res://scenes/main/main_menu.tscn").instantiate()
	add_child(menu)
	menu.size = get_viewport().get_visible_rect().size
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/400_menu.png")
	print("SHOT menu")
	menu.queue_free()
	await get_tree().process_frame

	var loader: Control = load("res://scenes/boot/graphics_loader.tscn").instantiate()
	add_child(loader)
	loader.size = get_viewport().get_visible_rect().size
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/401_loader.png")
	print("SHOT loader")
	get_tree().quit(0)
