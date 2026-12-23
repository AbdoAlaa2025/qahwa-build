extends TestCase
## دورة الزبون: الطلب، تقديم الأطباق واحد ورا التاني، والفاتورة.
## Customer flow: order shape, serving dish by dish, and one bill for the whole order.

class FakeCafe:
	extends Node
	func has_station_for(_station: String) -> bool:
		return true
	func get_cashier_position() -> Vector2:
		return Vector2(100, 100)
	func get_door_position() -> Vector2:
		return Vector2.ZERO

var cafe: FakeCafe = null

func _make_customer(type_id: String, uid: int) -> Customer:
	var c := Customer.new()
	c.setup(Data.customer_type(type_id), uid, cafe)
	return c

func _free(c: Customer) -> void:
	if is_instance_valid(c):
		c.free()

func run() -> Array:
	await host.get_tree().process_frame
	Data.load_all()
	SaveManager.new_game()
	GameState.level = 6
	GameState.gold = 0
	cafe = FakeCafe.new()
	host.add_child(cafe)

	# ١) النمط اللي مالوش `max_dishes` بيفضل صنف واحد — سلوك اللعبة القديم زي ما هو
	var single := _make_customer("saidi", 1)
	eq("default archetype orders one dish", single.max_dishes(), 1)
	single._place_order()
	var one_dishes: Array = single.order.get("dishes", [])
	eq("single order has one dish", one_dishes.size(), 1)
	eq("single order price is that dish", int(single.order.get("price", 0)),
		int(Data.recipe(String(one_dishes[0])).get("sell_price", 0)))
	_free(single)

	# ٢) نمط بطلب صنفين: طبقين مختلفين، والفاتورة مجموع الاتنين
	var c := _make_customer("businessman", 2)
	eq("businessman orders two dishes", c.max_dishes(), 2)
	c._place_order()
	var dishes: Array = c.order.get("dishes", [])
	eq("multi order has two dishes", dishes.size(), 2)
	truthy("multi order dishes are different", dishes[0] != dishes[1], "dishes=%s" % str(dishes))
	var want := int(Data.recipe(String(dishes[0])).get("sell_price", 0)) \
		+ int(Data.recipe(String(dishes[1])).get("sell_price", 0))
	eq("bill is the sum of both dishes", int(c.order.get("price", 0)), want)
	eq("first dish is the one being waited for", String(c.order.get("recipe_id", "")), String(dishes[0]))
	eq("nothing served yet", int(c.order.get("served", 0)), 0)

	# ٣) تقديم الطبق الأول: الزبون يفضل مستني، والطلب يتقدم للطبق التاني
	GameState.add_ready_meal(String(dishes[0]), 1)
	c._set_state(Customer.State.WAITING)
	truthy("first dish served", c.serve_from_inventory())
	eq("still waiting after the first dish", c.state, Customer.State.WAITING)
	eq("served count moved", int(c.order.get("served", 0)), 1)
	eq("next dish is now requested", String(c.order.get("recipe_id", "")), String(dishes[1]))

	# ٤) مفيش طبق تاني جاهز: الخدمة بترجع false والطلب زي ما هو
	truthy("cannot serve without a ready dish", not c.serve_from_inventory())
	eq("nothing extra served", int(c.order.get("served", 0)), 1)

	# ٥) تقديم الطبق الأخير: الزبون ياكل، والفاتورة بتتحسب مرة واحدة
	GameState.add_ready_meal(String(dishes[1]), 1)
	truthy("last dish served", c.serve_from_inventory())
	eq("eating after the last dish", c.state, Customer.State.EATING)
	eq("all dishes served", int(c.order.get("served", 0)), 2)

	c.archetype["tip_chance"] = 0.0
	# مكافأة المستوى بتزود ذهب كمان، فبنقيس الفاتورة من دفتر الاقتصاد نفسه مش من الرصيد
	var tx := "order:%d" % int(c.order.get("uid", 0))
	c._pay()
	var paid := 0
	for entry in Economy.ledger:
		if String((entry as Dictionary).get("reason", "")) == tx:
			paid += int((entry as Dictionary).get("amount", 0))
	eq("bill paid once, full amount", paid, want)
	truthy("order transaction recorded once", Economy.has_awarded(tx))
	eq("served counted once", GameState.get_stat("customers_served"), 1)
	eq("first dish counted in sales", GameState.get_stat("recipe_sold:" + String(dishes[0])), 1)
	eq("second dish counted in sales", GameState.get_stat("recipe_sold:" + String(dishes[1])), 1)

	# ٦) عدّاد الطلب المتعدد اللي بيظهر جنب صورة الطبق — لازم يتغيّر مع كل طبق
	var cv: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	eq("single order has no badge", cv.multi_dish_badge({"dishes": ["a"], "served": 0}), "")
	eq("badge starts at zero of two", cv.multi_dish_badge({"dishes": ["a", "b"], "served": 0}), "٠/٢")
	eq("badge moves after the first dish", cv.multi_dish_badge({"dishes": ["a", "b"], "served": 1}), "١/٢")
	eq("badge on a full order", cv.multi_dish_badge({"dishes": ["a", "b"], "served": 2}), "٢/٢")
	eq("empty order has no badge", cv.multi_dish_badge({}), "")

	_free(c)
	return results
