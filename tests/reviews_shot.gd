extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	Reviews.add(5, "تسلم إيدك، أحلى شاي في الحتة.")
	Reviews.add(4, "كويس والله، بس نفسي الشاي يبقى سخن زيادة.")
	Reviews.add(2, "استنيت كتير أوي على فنجان قهوة.")
	Reviews.add(5, "الخدمة زي الفل، هرجع تاني أكيد.")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/75_hud_chip.png")
	var p: PanelBase = cafe.hud.open_panel("reviews")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/76_reviews.png")
	print("SHOT reviews avg=%s count=%d" % [Reviews.average_text(), Reviews.count()])
	get_tree().quit(0)
