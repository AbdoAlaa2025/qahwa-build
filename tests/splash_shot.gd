extends Node2D
## لقطة شاشة الدخول على حالتها الأولى (شريط فاضي، من غير سطر خطوة) —
## بتتحوّل لصورة الـsplash اللي المحرّك بيعرضها قبل أول فريم، فالانتقال يبقى سلس.

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	var vp := get_viewport_rect().size
	var boot: Control = load("res://scenes/boot/boot_loader.tscn").instantiate()
	add_child(boot)
	boot.set_anchors_preset(Control.PRESET_TOP_LEFT)
	boot.position = Vector2.ZERO
	boot.size = vp
	await get_tree().process_frame
	boot._set_ratio(0.0)
	boot._set_step_text("")
	# مفيش فريم بين الضبط والتصوير — وإلا خطوات التحميل الحقيقية بتكتب نصها فوق
	await _shot("splash_1280")
	print("SPLASH SHOT viewport=", vp)
	get_tree().quit(0)
