extends TestCase
## الطلب اللي مدته بتخلص قبل التسليم بيضيع وبيتحسب في ملخص الشيفت،
## والطلب اللي لسه معروض ومحدش قبله بيتشال من غير ما يتحسب فشل.

func run() -> Array:
	# ١) طلب مقبول ومدته خلصت
	SaveManager.new_game()
	Orders.active = []
	Orders.pending = []
	var o: Dictionary = Orders.offer()
	var uid := int(o.get("uid", 0))
	Orders.accept(uid)
	eq("accepted order is active", Orders.active.size(), 1)
	Orders.tick(float(o.get("deadline_total", 200.0)) + 1.0)
	eq("expired order leaves the active list", Orders.active.size(), 0)
	eq("failed order counted in the shift", GameState.session_orders_failed, 1)
	eq("failed order is gone", Orders.find_order(uid).size(), 0)
	truthy("failed order cannot be delivered", not bool(Orders.deliver(uid).get("ok", true)))
	eq("failed order leaves one bad review", Reviews.count(), 1)
	eq("the review is one star", int((GameState.reviews as Array)[0].get("stars", 0)), 1)

	# ٢) طلب معروض محدش قبله — بيتشال من غير ما يتحسب فشل
	SaveManager.new_game()
	Orders.active = []
	Orders.pending = []
	var o2: Dictionary = Orders.offer()
	Orders.tick(float(o2.get("deadline_total", 200.0)) + 1.0)
	eq("pending order dropped", Orders.pending.size(), 0)
	eq("pending expiry is not a failure", GameState.session_orders_failed, 0)
	eq("pending expiry leaves no review", Reviews.count(), 0)

	# ٣) الطلب اللي بيتسلّم في وقته مايتحسبش فشل
	SaveManager.new_game()
	Orders.active = []
	Orders.pending = []
	var o3: Dictionary = Orders.offer()
	var u3 := int(o3.get("uid", 0))
	Orders.accept(u3)
	for rid in (o3.get("dishes", []) as Array):
		GameState.add_ready_meal(String(rid), 1)
	var r: Dictionary = Orders.deliver(u3)
	truthy("on-time delivery pays", bool(r.get("ok", false)))
	eq("on-time delivery is not a failure", GameState.session_orders_failed, 0)
	return results
