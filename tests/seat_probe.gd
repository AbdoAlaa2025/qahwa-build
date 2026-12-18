extends Node2D
## لقطات المقاس والقعدة وخانات التربيزات المقفولة.
const SHOTS := "user://shots"

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/" + name + ".png")
	print("SHOT ", name)

func _seat_one(cafe: Node, archetype_id: String, chair_index: int) -> Customer:
	var chair: FurnitureItem = null
	var n := 0
	for it in cafe.items:
		if it.seats() > 0:
			if n == chair_index:
				chair = it
				break
			n += 1
	var type_data := Data.customer_type(archetype_id)
	if type_data.is_empty():
		type_data = {"id": archetype_id, "sprite": "res://assets/art/customers/customer_%s.png" % archetype_id, "walk_speed": 90.0, "patience_sec": 40.0}
	var c := Customer.new()
	c.setup(type_data, 900 + chair_index, cafe)
	cafe.ysort.add_child(c)
	c.position = chair.position + Vector2(0, -4)
	c.seat = chair
	chair.occupied_by = c.uid
	c.speed = 0.0
	c._set_state(Customer.State.SEATED)
	c.timer = 99999.0
	cafe.customers.append(c)
	print("SEATPOS cust=", c.position, " chair=", chair.position, " sit_vis=", c.sit_sprite.visible if c.sit_sprite != null else false, " sit_rect=", c.sit_sprite.get_rect() if c.sit_sprite != null else "none")
	return c

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	# خانات التربيزات المقفولة عن قرب
	var slots: Array = Data.layout.get("table_slots", [])
	if slots.size() > 0:
		var st: Array = slots[0].get("tile", [0, 0])
		var stile := Vector2i(int(st[0]), int(st[1]))
		cafe.camera.position = IsoGrid.tile_to_world(stile) + Vector2(0, 40)
		cafe.camera.zoom = Vector2(1.7, 1.7)
		await get_tree().create_timer(0.3).timeout
		await _shot("89_slot_zoom")
		cafe._frame_camera()
		await get_tree().create_timer(0.3).timeout
	await _shot("90_hall_start")
	# زوم قريب على كرسي فيه زبون — الكرسي كامل في الكادر
	var c := _seat_one(cafe, "student", 0)
	await get_tree().create_timer(0.4).timeout
	var target: Vector2 = c.position + Vector2(0, -30)
	cafe.camera.position = target
	cafe.camera.zoom = Vector2(3.0, 3.0)
	await get_tree().create_timer(0.3).timeout
	await _shot("91_seat_close")
	cafe.camera.zoom = Vector2(2.0, 2.0)
	cafe.camera.position = target + Vector2(-20, -10)
	await get_tree().create_timer(0.2).timeout
	await _shot("92_seat_close2")
	var c2 := _seat_one(cafe, "sitta", 1)
	await get_tree().create_timer(0.3).timeout
	cafe.camera.position = (c.position + c2.position) * 0.5 + Vector2(0, -26)
	cafe.camera.zoom = Vector2(2.2, 2.2)
	await get_tree().create_timer(0.2).timeout
	await _shot("93_seat_pair")
	cafe.camera.position = c.position + Vector2(0, -40)
	cafe.camera.zoom = Vector2(1.9, 1.9)
	c2._set_state(Customer.State.LEAVING)
	c2.position = c.position + Vector2(96, 24)
	await get_tree().create_timer(0.2).timeout
	await _shot("94_stand_vs_sit")
	# زوم اللعب الحقيقي: القعدة في سياق الصالة
	cafe.camera.zoom = Vector2(1.0, 1.0)
	cafe.camera.position = c.position + Vector2(-40, -60)
	await get_tree().create_timer(0.3).timeout
	await _shot("95_seat_play_zoom")
	get_tree().quit(0)
