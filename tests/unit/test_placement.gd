extends TestCase
## الشبكة والوضع: تحويل الإحداثيات، ومنع التداخل والخروج برّه القهوة.
## Grid and placement: coordinate round trip, overlap and bounds rejection.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	var ok := true
	for x in range(0, 11):
		for y in range(0, 10):
			var tile := Vector2i(x, y)
			var back := IsoGrid.world_to_tile(IsoGrid.tile_to_world(tile))
			if back != tile:
				ok = false
	truthy("tile<->world round trip for every tile", ok)

	near("tile (0,0) maps to origin", IsoGrid.tile_to_world(Vector2i(0, 0)).x, 0.0)
	eq("tile (1,0) x", IsoGrid.tile_to_world(Vector2i(1, 0)).x, 64.0)
	eq("tile (0,1) x", IsoGrid.tile_to_world(Vector2i(0, 1)).x, -64.0)

	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame

	var placement: PlacementController = cafe.placement
	truthy("placement exists", placement != null)
	truthy("cannot place outside the grid", not placement.can_place("table_baladi", Vector2i(99, 99), 0))
	truthy("cannot place on the door tile", not placement.can_place("table_baladi", cafe.door_tile, 0))
	var busy: Dictionary = GameState.placed[0]
	var busy_tile := Vector2i(int(busy.get("tile_x", 0)), int(busy.get("tile_y", 0)))
	truthy("cannot place on an occupied tile", not placement.can_place("table_baladi", busy_tile, 0))
	# نختار بلاطة فاضية فعلًا بدل ما نثبّت رقم في الاختبار
	var free_tile := Vector2i(-1, -1)
	for gx in 10:
		for gy in 9:
			var t := Vector2i(gx, gy)
			if placement.can_place("counter_display", t, 0):
				free_tile = t
				break
		if free_tile.x >= 0:
			break
	truthy("found a free tile for a wide item", free_tile.x >= 0, str(free_tile))
	truthy("can place a single tile on a free tile", placement.can_place("table_baladi", free_tile, 0))
	truthy("wide item fits horizontally", placement.can_place("counter_display", free_tile, 0))
	truthy("rotated wide item uses swapped footprint", placement.can_place("counter_display", free_tile, 1))

	var before := GameState.placed.size()
	placement.begin_place("plant_pot")
	placement.set_preview(free_tile)
	truthy("placement mode active", placement.is_active())
	placement.handle_tap(IsoGrid.tile_to_world(free_tile))
	eq("item added to state", GameState.placed.size(), before + 1)
	eq("furniture_bought stat incremented", GameState.get_stat("furniture_bought"), 1)
	truthy("placement mode closed after commit", not placement.is_active())

	var last: Dictionary = GameState.placed[GameState.placed.size() - 1]
	var uid := int(last.get("uid", -1))
	truthy("remove refunds and deletes", placement.remove_item(uid))
	eq("item removed", GameState.placed.size(), before)

	cafe.queue_free()
	await host.get_tree().process_frame
	return results
