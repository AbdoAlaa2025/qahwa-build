extends Node2D
## لقطة نافذة التحديث جوه شاشة الدخول (ثيم ٢٠٢٧) — بملف تشخيصي في user://force_update.json.

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	var vp := get_viewport_rect().size
	var boot: Control = load("res://scenes/boot/boot_loader.tscn").instantiate()
	add_child(boot)
	boot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	boot.position = Vector2.ZERO
	boot.size = vp
	await get_tree().create_timer(2.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/upd_boot.png")
	print("SHOT upd_boot")
	get_tree().quit(0)
