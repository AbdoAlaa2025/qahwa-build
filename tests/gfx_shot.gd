extends Node2D
## لقطة شاشة التحميل التانية (الجرافيك) في نص التحميل — عشان نحكم على الشكل بعيننا.

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	var vp := get_viewport_rect().size
	var gl: Control = load("res://scenes/boot/graphics_loader.tscn").instantiate()
	add_child(gl)
	gl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	gl.position = Vector2.ZERO
	gl.size = vp
	await get_tree().create_timer(0.35).timeout
	await _shot("gfx_mid")
	if gl.bar != null:
		print("GFX pct=", int(gl.bar.value))
	get_tree().quit(0)
