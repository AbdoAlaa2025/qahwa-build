extends Node2D
## لقطة لشاشة التحميل الأولى: بنصوّرها في لحظتين عشان نبين الخطوة والشريط بيتحركوا بجد.

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	var boot: Control = load("res://scenes/boot/boot_loader.tscn").instantiate()
	add_child(boot)
	# المشهد الحقيقي بيبقى ابن الـviewport، فهنا بنفرض الحجم عشان اللقطة تبان صح
	boot.position = Vector2.ZERO
	boot.size = Vector2(1280, 720)
	await get_tree().process_frame
	await _shot("200_boot_start")
	await get_tree().create_timer(0.35).timeout
	await _shot("201_boot_mid")
	await get_tree().create_timer(1.2).timeout
	await _shot("202_boot_full")
	print("BOOT SHOT done")
	get_tree().quit(0)
