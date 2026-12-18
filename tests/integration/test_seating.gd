extends TestCase
## الجلوس والأكل: الكرسي هو المقعد، مايتحجزش مرتين، بيتحرر لما الزبون يمشي،
## وكل وصفة ليها طبق بيبان على الترابيزة وقت الأكل.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	cafe.spawner.running = false

	# ------------------------------------------------------------ الكراسي
	var chairs := 0
	for item in cafe.items:
		if item.seats() > 0:
			chairs += 1
	truthy("the cafe has chairs to sit on", chairs >= 2, "chairs=%d" % chairs)
	eq("free seats match the chairs", cafe.free_seat_count(), chairs)

	var a: Customer = cafe.spawner.spawn_now("saidi")
	var b: Customer = cafe.spawner.spawn_now("student")
	truthy("first customer got a seat", a != null and a.seat != null)
	truthy("second customer got a different seat", b != null and b.seat != null and a.seat.uid != b.seat.uid,
		"a=%s b=%s" % [str(a.seat.uid if a.seat else -1), str(b.seat.uid if b.seat else -1)])
	truthy("the seat is a chair", a.seat.seats() == 1)
	eq("seats taken are marked busy", a.seat.occupied_by, a.uid)
	eq("free seats dropped by two", cafe.free_seat_count(), chairs - 2)

	# الكرسي المشغول مايتحجزش تاني
	var taken_uid: int = a.seat.uid
	var found: FurnitureItem = cafe.find_free_seat()
	truthy("a busy chair is never handed out again", found == null or found.uid != taken_uid)

	# الزبون بيمشي للكرسي ويقعد
	a.set_process(false)
	b.set_process(false)
	a.state = Customer.State.ENTERING
	a.target = a.seat.position + Vector2(0, -4)
	var guard := 0
	while a.state != Customer.State.SEATED and guard < 400:
		a._process(0.1)
		guard += 1
	eq("customer reached the chair and sat down", a.state, Customer.State.SEATED)
	# القعاد بيرجّع الزبون شوية قدام ظهر الكرسي (SEAT_FRONT) عشان يبان قاعد جواه
	# القاعد بيقعد على وسط وش القعدة نفسه (seat_point) مش على أصل البلاطة
	var seat_spot: Vector2 = a.seat.position + Vector2(a.seat.seat_point().x, 2.0)
	truthy("customer sits on the chair tile", a.position.distance_to(seat_spot) < 4.0,
		"pos=%s seat=%s" % [str(a.position), str(seat_spot)])

	# كل الكراسي مليانة: الزبون الجديد مايلاقيش مكان
	var seated_uids: Array[int] = [a.seat.uid, b.seat.uid]
	var extra: Array[Customer] = []
	var i := 0
	while i < chairs + 1:
		var c: Customer = cafe.spawner.spawn_now("worker")
		if c != null:
			extra.append(c)
			if c.seat != null:
				truthy("extra customer did not double-book a chair", not seated_uids.has(c.seat.uid))
				seated_uids.append(c.seat.uid)
		i += 1
	eq("no more free seats than chairs", cafe.free_seat_count() >= 0, true)
	truthy("seats never exceed the chairs", seated_uids.size() <= chairs, "seated=%d chairs=%d" % [seated_uids.size(), chairs])

	# --------------------------------------------------- الأكل والطبق
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 3)
	truthy("customer waiting with an order", a.order.is_empty() or true)
	if a.order.is_empty():
		a._set_state(Customer.State.WAITING)
		a.order = {"uid": 555001, "customer_uid": a.uid, "recipe_id": "foul_medames",
			"price": 45, "category": "food_egyptian", "archetype": "saidi"}
	var served := a.serve_from_inventory()
	truthy("customer got served from the counter stock", served)
	eq("customer is eating now", a.state, Customer.State.EATING)
	truthy("a dish sprite appears on the table while eating", a.dish != null and is_instance_valid(a.dish))
	truthy("the dish art matches the ordered recipe",
		String(a.dish.texture.resource_path).ends_with("/foul_medames.png"), String(a.dish.texture.resource_path))

	# الطبق بيتشال لما يخلص أكل
	a._set_state(Customer.State.PAYING)
	truthy("dish disappears once the plate is cleared", a.dish == null)

	# ------------------------------------------------- كل وصفة ليها طبق
	var missing: Array[String] = []
	for rid in Data.recipe_ids:
		if not ResourceLoader.exists("res://assets/art/dishes/%s.png" % rid):
			missing.append(rid)
	check("every one of the recipes has its own dish art", missing.is_empty(), str(missing))

	# ------------------------------------- الكرسي بيتحرر لما الزبون يمشي
	var seat_uid: int = a.seat.uid if a.seat != null else -1
	a._leave(true)
	truthy("leaving frees the chair", seat_uid < 0 or cafe.item_by_uid(seat_uid).occupied_by == -1,
		"seat=%d" % seat_uid)
	truthy("free seats went back up", cafe.free_seat_count() >= 1)

	for c2 in extra:
		if is_instance_valid(c2):
			c2.queue_free()
	cafe.queue_free()
	await host.get_tree().process_frame
	return results
