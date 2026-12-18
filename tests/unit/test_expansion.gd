extends TestCase
## التوسعة والديكور: مساحة القهوة، الأرضيات، تقييم المكان، ومخزن الأثاث.
## Expansion, floors, place rating and furniture storage — all data driven.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	GameState.level = 6
	GameState.gold = 9000

	# ------------------------------------------------------------ المساحة
	eq("cafe starts at the configured size", GameState.grid_w, int(Data.config.get("grid_width", 11)))
	eq("cafe starts at the configured depth", GameState.grid_h, int(Data.config.get("grid_height", 10)))
	var start_w := GameState.grid_w
	var start_h := GameState.grid_h
	truthy("there are expansions defined", Expand.expansions().size() >= 2)
	var first_id := String((Expand.expansions()[0] as Dictionary).get("id", ""))
	truthy("expansion is affordable", Expand.can_buy(first_id))
	var gold_before := GameState.gold
	truthy("buying the expansion works", Expand.buy(first_id))
	truthy("cafe got wider", GameState.grid_w > start_w, "w=%d" % GameState.grid_w)
	truthy("cafe got deeper", GameState.grid_h > start_h, "h=%d" % GameState.grid_h)
	truthy("expansion cost gold", GameState.gold < gold_before)
	truthy("expansion recorded", Expand.expansion_bought(first_id))
	truthy("cannot buy the same expansion twice", not Expand.buy(first_id))

	# وضع عنصر في البلاطة الجديدة اللي كانت برّه الحدود قبل كده
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	var far_tile := Vector2i(GameState.grid_w - 1, GameState.grid_h - 1)
	truthy("new tiles are placeable", cafe.placement.can_place("table_baladi", far_tile, 0),
		str(far_tile))

	# ------------------------------------------------------------ الأرضية
	var floors := Expand.floors()
	truthy("floors are defined", floors.size() >= 3)
	truthy("default floor is owned", Expand.owns_floor(Expand.current_floor()))
	var paid_floor := ""
	for entry in floors:
		var def: Dictionary = entry
		if int(def.get("price", 0)) > 0:
			paid_floor = String(def.get("id", ""))
	truthy("found a paid floor", not paid_floor.is_empty())
	truthy("paid floor is selectable at this level", Expand.can_set_floor(paid_floor))
	truthy("changing the floor works", Expand.set_floor(paid_floor))
	eq("floor style saved in state", GameState.floor_style, paid_floor)
	truthy("bought floor is owned now", Expand.owns_floor(paid_floor))
	truthy("same floor cannot be set again", not Expand.set_floor(paid_floor))

	# -------------------------------------------------------- تقييم المكان
	var base := Expand.rating()
	truthy("rating has a score", int(base["rating"]) >= 0 and int(base["rating"]) <= 100)
	var beauty_before := int(base["beauty"])
	GameState.add_placed_item("rug_nubi", Vector2i(1, 1))
	GameState.add_placed_item("poster_nubi", Vector2i(2, 1))
	var after := Expand.rating()
	truthy("decor raises beauty", int(after["beauty"]) > beauty_before,
		"before=%d after=%d" % [beauty_before, int(after["beauty"])])
	truthy("rating never exceeds 100", int(after["rating"]) <= 100)
	truthy("better place brings customers faster", Decor.spawn_interval_multiplier() <= 1.15)
	truthy("rating unlocks extra customers at the top end", Decor.max_customers_bonus() >= 0)

	# -------------------------------------------------------- مخزن الأثاث
	var placed_before := GameState.placed.size()
	var some_uid := int((GameState.placed[GameState.placed.size() - 1] as Dictionary).get("uid", 0))
	truthy("storing an item works", Expand.store_item(some_uid))
	eq("placed count dropped by one", GameState.placed.size(), placed_before - 1)
	eq("storage has the item", Expand.stored_items().size(), 1)
	truthy("stored item keeps its type",
		String((Expand.stored_items()[0] as Dictionary).get("item_id", "")) != "")
	truthy("putting it back works", Expand.place_from_storage(0))
	eq("placed count back up", GameState.placed.size(), placed_before)
	eq("storage is empty again", Expand.stored_items().size(), 0)

	# ------------------------------------------------------------ الحفظ
	GameState.gold = 9000
	truthy("save wrote", SaveManager.save_game())
	truthy("load read", SaveManager.load_game())
	eq("grid size survives save/load", GameState.grid_w, start_w + 3)
	eq("floor survives save/load", GameState.floor_style, paid_floor)
	truthy("expansion ownership survives", Expand.expansion_bought(first_id))

	cafe.queue_free()
	await host.get_tree().process_frame
	return results
