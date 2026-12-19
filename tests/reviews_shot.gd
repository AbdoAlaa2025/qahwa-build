extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	# تعليقات حقيقية من اللعبة نفسها (مش نص مكتوب في الپروب)
	Reviews.add(5, L.t("review_5_1"), "tea_plain")
	Reviews.add(4, L.t("review_4_1"), "tea_mint")
	Reviews.add(2, L.t("review_2_1"), "coffee_mazboot")
	Reviews.add(5, L.t("review_5_2"), "foul_medames")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/75_hud_chip.png")
	var p: PanelBase = cafe.hud.open_panel("settings")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/77_settings_reviews.png")
	var p2: PanelBase = cafe.hud.open_panel("reviews")
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/76_reviews.png")
	print("SHOT reviews avg=%s count=%d" % [Reviews.average_text(), Reviews.count()])
	get_tree().quit(0)
