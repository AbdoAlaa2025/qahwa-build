extends TestCase
## دورة الزبون كاملة: دخول، قعدة، طلب، استلام، دفع، خروج — وبدون دفع مكرر.
## Full customer loop: enter, seat, order, get served, pay once, leave.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	cafe.spawner.running = false

	var c1: Customer = cafe.spawner.spawn_now("saidi")
	var c2: Customer = cafe.spawner.spawn_now("student")
	truthy("two customers spawned", c1 != null and c2 != null)
	truthy("customers got different seats", c1.seat != null and c2.seat != null and c1.seat.uid != c2.seat.uid,
		"seat1=%s seat2=%s" % [str(c1.seat.uid if c1.seat else -1), str(c2.seat.uid if c2.seat else -1)])
	eq("customer count is 2", cafe.customer_count(), 2)

	# نحضّر أكل جاهز من كل نوع عشان الزبون ياخده فورًا
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 5)

	var gold_before := GameState.gold
	var xp_before := GameState.xp
	var served_before := GameState.get_stat("customers_served")

	c1.set_process(false)
	c2.set_process(false)
	var steps := 0
	while steps < 600:
		var done := true
		if is_instance_valid(c1):
			c1._process(0.15)
			if c1.state != Customer.State.GONE:
				done = false
		if is_instance_valid(c2):
			c2._process(0.15)
			if c2.state != Customer.State.GONE:
				done = false
		steps += 1
		if done:
			break
	await host.get_tree().process_frame

	eq("customers served counted", GameState.get_stat("customers_served"), served_before + 2)
	truthy("gold increased by both orders", GameState.gold > gold_before, "gold=%d before=%d" % [GameState.gold, gold_before])
	truthy("xp increased from sales", GameState.xp > xp_before, "xp=%d before=%d" % [GameState.xp, xp_before])
	eq("meals and drinks counted", GameState.get_stat("meals_sold") + GameState.get_stat("drinks_sold"), 2)
	truthy("both customers finished and left", not is_instance_valid(c1) and not is_instance_valid(c2))

	# مفيش دفع مكرر: نستدعي الدفع تاني بنفس الطلب
	var gold_after := GameState.gold
	var fake_order := {"uid": 999001, "price": 40, "category": "food_egyptian", "recipe_id": "foul_medames"}
	Economy.award_once("order:999001", 40, 0, "order:999001")
	var gold_once := GameState.gold
	Economy.award_once("order:999001", 40, 0, "order:999001")
	eq("duplicate order id pays once", GameState.gold, gold_once)
	eq("single order moved exactly its price", gold_once - gold_after, 40)

	cafe.queue_free()
	await host.get_tree().process_frame
	return results
