extends Node2D
## فيديو عامل التوصيل: طلب بيتسلّم → العامل بياخده من الكاشير ويمشي على الباب.
const SHOTS := "user://shots"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	DirAccess.make_dir_recursive_absolute(SHOTS + "/courier")
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(90.0).timeout.connect(func() -> void: print("WATCHDOG"); get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	cafe.spawner.running = false
	await get_tree().create_timer(0.4).timeout

	var cash: Vector2 = cafe.get_cashier_position()
	var door: Vector2 = cafe.get_door_position()
	print("CASHIER %s DOOR %s" % [str(cash.round()), str(door.round())])

	# طلب جاهز بالكامل وبعدين تسليم → المفروض يطلع العامل
	Orders.pending.clear()
	Orders.active.clear()
	var o: Dictionary = Orders.offer()
	Orders.accept(int(o.get("uid", 0)))
	for rid in (o.get("dishes", []) as Array):
		GameState.add_ready_meal(String(rid), 2)
	var res: Dictionary = Orders.deliver(int(o.get("uid", 0)))
	print("DELIVER ok=%s pay=%d" % [str(res.get("ok", false)), int(res.get("pay", 0))])

	# تصوير: 90 لقطة كل فريمين → حوالي ٣ ثواني على ١٥ فريم/ثانية
	var shots := 0
	var after := 0
	while shots < 240:
		await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png("%s/courier/f%03d.png" % [SHOTS, shots])
		if shots % 10 == 0:
			var c: Node = cafe.couriers[0] if not cafe.couriers.is_empty() else null
			print("F%03d couriers=%d pos=%s" % [shots, cafe.couriers.size(), str((c.position.round() if c else Vector2.ZERO))])
		shots += 1
		if cafe.couriers.is_empty():
			after += 1
			if after > 12:
				break
	print("FRAMES %d couriers_left=%d" % [shots, cafe.couriers.size()])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/70_courier_last.png")
	get_tree().quit(0)
