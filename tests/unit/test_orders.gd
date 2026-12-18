extends TestCase
## الطلبات الخارجية: عرض → قبول → تجهيز → تسليم ودفع، والتأخير بينقص الدفع.
func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	var om := OrderManager.new()
	om.load_config()
	truthy("order config loads from json", om.is_open(), str(om.config().keys()))

	var o := om.offer()
	truthy("offer created", not o.is_empty())
	truthy("offer has at least one dish", (o.get("dishes", []) as Array).size() >= 1)
	eq("offer sits in pending", om.pending.size(), 1)
	var uid := int(o.get("uid", 0))

	truthy("accept moves it to active", om.accept(uid))
	eq("pending empty after accept", om.pending.size(), 0)
	eq("active has it", om.active.size(), 1)

	var early := om.deliver(uid)
	truthy("cannot deliver without the dishes ready", not bool(early.get("ok", true)), str(early))
	eq("nothing consumed on a failed deliver", om.active.size(), 1)

	for rid in (o.get("dishes", []) as Array):
		GameState.add_ready_meal(String(rid), 1)
	truthy("can_deliver true when every dish is ready", om.can_deliver(uid))

	var gold_before: int = GameState.gold
	var res := om.deliver(uid)
	truthy("deliver ok", bool(res.get("ok", false)))
	truthy("on time pays base + tip", int(res.get("pay", 0)) > int(o.get("pay", 0)), "pay=%d base=%d" % [int(res.get("pay", 0)), int(o.get("pay", 0))])
	eq("gold grew by exactly the payout", GameState.gold, gold_before + int(res.get("pay", 0)))
	eq("delivered order leaves active", om.active.size(), 0)
	eq("delivery counted in stats", int(GameState.stats.get("deliveries_done", 0)), 1)
	# فحص واحد لكل الطلب: عدد الأطباق عشوائي، فلو عملنا فحص لكل طبق عدد الفحوصات
	# بيتغير من تشغيلة لتشغيلة ورقم «كام فحص ناجح» في تقرير الإصدار يبقى غلط.
	var not_consumed: Array = []
	for rid in (o.get("dishes", []) as Array):
		if GameState.ready_count(String(rid)) != 0:
			not_consumed.append(String(rid))
	truthy("every dish on the ticket was consumed", not_consumed.is_empty(), str(not_consumed))

	# طلب بيخلص وقته وهو لسه معروض → بيتشال لوحده
	om.offer()
	om.tick(10000.0)
	eq("expired offer is dropped", om.pending.size(), 0)

	# تسليم متأخر → بيدفع أقل من الأساسي
	var o3 := om.offer()
	var u3 := int(o3.get("uid", 0))
	om.accept(u3)
	for rid in (o3.get("dishes", []) as Array):
		GameState.add_ready_meal(String(rid), 1)
	om.tick(float(o3.get("deadline_total", 200.0)) + 5.0)
	var r3 := om.deliver(u3)
	truthy("late delivery still delivers", bool(r3.get("ok", false)))
	truthy("late pays less than base", int(r3.get("pay", 0)) < int(o3.get("pay", 0)), "pay=%d base=%d" % [int(r3.get("pay", 0)), int(o3.get("pay", 0))])

	# طلب مش موجود
	truthy("unknown order is refused", not bool(om.deliver(9999).get("ok", true)))
	return results
