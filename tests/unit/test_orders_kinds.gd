extends TestCase
## أنواع الطلبات الخارجية: توصيل / تيك أواي / كاترينج، والوزن ومستوى الفتح.

func run() -> Array:
	SaveManager.new_game()
	Orders.load_config()
	GameState.level = 1
	for i in 40:
		var k := Orders.pick_kind()
		var id := String(k.get("id", ""))
		truthy("level 1 never picks catering", id != "order_catering", id)
	GameState.level = 5
	var seen := {}
	for i in 200:
		seen[String(Orders.pick_kind().get("id", ""))] = true
	truthy("catering appears at level 5", seen.has("order_catering"), str(seen.keys()))
	truthy("takeaway appears too", seen.has("order_takeaway"), str(seen.keys()))
	var o := Orders.offer()
	truthy("offer has kind", o.has("kind"), str(o))
	truthy("offer has kind_id", not String(o.get("kind_id", "")).is_empty(), str(o))
	return []
