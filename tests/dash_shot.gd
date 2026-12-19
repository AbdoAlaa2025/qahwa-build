extends Node2D
func _shot(name: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % name)
	print("SHOT ", name)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1350
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.6).timeout
	# تقييمات فاضية: لازم يبان «لسه متقيّمتش» مش «★ —»
	GameState.reviews = []
	var p: PanelBase = cafe.hud.open_panel("reviews")
	await get_tree().create_timer(0.7).timeout
	await _shot("90_reviews_empty")
	p.close()
	# السوق
	var s: PanelBase = cafe.hud.open_panel("shop")
	await get_tree().create_timer(0.7).timeout
	await _shot("91_shop")
	s.close()
	# كتاب الوصفات
	var r: PanelBase = cafe.hud.open_panel("recipes")
	await get_tree().create_timer(0.7).timeout
	await _shot("92_recipes")
	r.close()
	# العمال
	var st: PanelBase = cafe.hud.open_panel("staff")
	await get_tree().create_timer(0.7).timeout
	await _shot("93_staff")
	st.close()
	# التوسعة (rating_line)
	var e: PanelBase = cafe.hud.open_panel("expansion")
	await get_tree().create_timer(0.7).timeout
	await _shot("94_expansion")
	e.close()
	# الطلبات
	var o: PanelBase = cafe.hud.open_panel("orders")
	await get_tree().create_timer(0.7).timeout
	await _shot("95_orders")
	o.close()
	print("SHOT dash sweep done")
	get_tree().quit(0)
