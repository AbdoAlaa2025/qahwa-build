extends TestCase
## خانات الترابيزات: الضغط على خانة بيخلي كارت «تربيزة جديدة» يعرضها هي،
## والشراء بيفتح الخانة اللي اتلمست مش اللي بعدها في الترتيب.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	cafe.spawner.running = false

	var slots: Array = Data.layout.get("table_slots", [])
	truthy("the layout has table slots", slots.size() >= 4, "n=%d" % slots.size())
	var first: Dictionary = cafe.next_table_slot()
	truthy("the first closed slot is offered", not first.is_empty())
	eq("with nothing selected the card shows the first slot", cafe.shown_table_slot().get("tile", []), first.get("tile", []))

	# اللاعب بيدوس على خانة بعيدة
	var far: Dictionary = slots[slots.size() - 1]
	cafe.select_table_slot(far)
	eq("tapping a slot makes the card show that slot", cafe.shown_table_slot().get("tile", []), far.get("tile", []))
	var hud: Node = cafe.hud
	truthy("the card names the tapped slot's price",
		String(hud.table_chip_title.text).contains(L.money(int(far.get("price", 0)))),
		"title=%s price=%d" % [hud.table_chip_title.text, int(far.get("price", 0))])

	# فلوس ومستوى يكفّوا، وبعدين الشراء من زرار الكارت
	GameState.gold = 999999
	GameState.level = 9
	hud.refresh()
	truthy("the buy button is enabled once affordable", not hud.table_chip_buy.disabled)
	hud._on_table_chip_buy()
	await host.get_tree().process_frame
	var tl: Array = far.get("tile", [0, 0])
	var target := Vector2i(int(tl[0]), int(tl[1]))
	truthy("buying from the card opened the tapped slot", cafe._table_on(target),
		"tile=%s" % str(target))
	var first_tl: Array = first.get("tile", [0, 0])
	truthy("it did not open the first slot instead",
		cafe._table_on(Vector2i(int(first_tl[0]), int(first_tl[1]))) == false)
	return []
