extends Node2D
## إثبات بصري لعدّاد الطلب المزدوج: بنجبر «راجل شغل» (max_dishes=2) يدخل ويطلب،
## وبنصوّر الفقاعة قبل التقديم وبعد أول طبق. الرندر المحلي ده للفحص قبل أي بناء.
## Visual proof for the multi-dish badge: force a two-dish customer and shoot the bubble.

const SHOTS := "user://shots"

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, nm])
	print("SHOT %s" % nm)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.level = 6
	GameState.gold = 5000
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.5).timeout
	var c: Customer = cafe.spawner.spawn_now("businessman")
	if c == null:
		print("BADGE FAILED: spawn")
		get_tree().quit(1)
		return
	print("QA_SPAWN OK type=businessman max_dishes=", c.max_dishes(), " uid=", c.uid)
	# بنستنى لحد ما يقعد ويطلب فعلًا
	var waited := 0.0
	while c.order.is_empty() and waited < 25.0:
		await get_tree().create_timer(0.25).timeout
		waited += 0.25
	if c.order.is_empty():
		print("BADGE FAILED: no order after ", waited, "s state=", c.state)
		get_tree().quit(1)
		return
	var dishes: Array = c.order.get("dishes", [])
	print("QA_ORDER uid=", c.order.get("uid", 0), " dishes=", dishes.size(), " ids=", ",".join(dishes))
	await get_tree().create_timer(1.0).timeout
	await _shot("badge_a_start")
	print("BADGE before served=", int(c.order.get("served", 0)), " badge=", _badge(c))
	# أول طبق جاهز → الزبون يفضل مستني والعدّاد يتحرك
	GameState.add_ready_meal(String(dishes[0]), 1)
	var served_ok: bool = c.serve_from_inventory()
	print("BADGE served_first=", served_ok, " state=", c.state)
	await get_tree().create_timer(1.0).timeout
	await _shot("badge_b_after_one")
	print("BADGE after served=", int(c.order.get("served", 0)), " badge=", _badge(c))
	get_tree().quit(0)

func _badge(c: Customer) -> String:
	var cv: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	return cv.multi_dish_badge(c.order)
