extends Node
## Expand — توسعة القهوة، الأرضيات والحوائط، ومخزن الأثاث.
## كل الأرقام من data/expansions/expansions.json ومن أسعار الأثاث.

func expansions() -> Array:
	return Data.expansion_list

func floors() -> Array:
	return Data.floor_list

func current_floor() -> String:
	return GameState.floor_style

func owns_floor(id: String) -> bool:
	return GameState.floors_owned.has(id)

func expansion_bought(id: String) -> bool:
	return GameState.expansions.has(id)

# ------------------------------------------------------------ توسعة المكان
func expansion_cost(id: String) -> int:
	return int(Data.expansion_def(id).get("price", 0))

func can_buy(id: String) -> bool:
	var def := Data.expansion_def(id)
	if def.is_empty() or expansion_bought(id):
		return false
	if GameState.level < int(def.get("unlock_level", 1)):
		return false
	return Economy.can_afford(expansion_cost(id))

func buy(id: String) -> bool:
	var def := Data.expansion_def(id)
	if def.is_empty() or expansion_bought(id):
		return false
	if GameState.level < int(def.get("unlock_level", 1)):
		EventBus.notify.emit(L.t("staff_locked_level", {"value": L.num(int(def.get("unlock_level", 1)))}), "error")
		return false
	if not Economy.spend_gold(expansion_cost(id), "expand:" + id):
		EventBus.notify.emit(L.t("staff_no_gold"), "error")
		return false
	var size: Array = def.get("size", [GameState.grid_w, GameState.grid_h])
	GameState.grid_w = maxi(GameState.grid_w, int(size[0]) if size.size() > 0 else GameState.grid_w)
	GameState.grid_h = maxi(GameState.grid_h, int(size[1]) if size.size() > 1 else GameState.grid_h)
	GameState.expansions.append(id)
	GameState.add_stat("expansions", 1)
	EventBus.cafe_expanded.emit(GameState.grid_w, GameState.grid_h)
	return true

# --------------------------------------------------------------- الأرضيات
func floor_cost(id: String) -> int:
	if owns_floor(id):
		return 0
	return int(Data.floor_def(id).get("price", 0))

func can_set_floor(id: String) -> bool:
	var def := Data.floor_def(id)
	if def.is_empty():
		return false
	if GameState.level < int(def.get("unlock_level", 1)):
		return false
	if id == GameState.floor_style:
		return false
	return Economy.can_afford(floor_cost(id))

func set_floor(id: String) -> bool:
	var def := Data.floor_def(id)
	if def.is_empty() or id == GameState.floor_style:
		return false
	if GameState.level < int(def.get("unlock_level", 1)):
		EventBus.notify.emit(L.t("staff_locked_level", {"value": L.num(int(def.get("unlock_level", 1)))}), "error")
		return false
	var cost := floor_cost(id)
	if cost > 0 and not Economy.spend_gold(cost, "floor:" + id):
		EventBus.notify.emit(L.t("staff_no_gold"), "error")
		return false
	if not owns_floor(id):
		GameState.floors_owned.append(id)
	GameState.floor_style = id
	EventBus.notify.emit(L.t("floor_changed_toast", {"name": L.name_of(def)}), "success")
	EventBus.floor_changed.emit(id)
	return true

# ---------------------------------------------------------- مخزن الأثاث
func stored_items() -> Array:
	return GameState.storage

func store_item(uid: int) -> bool:
	var placed := GameState.find_placed(uid)
	if placed.is_empty():
		return false
	var item_id := String(placed.get("item_id", ""))
	var rot := int(placed.get("rot", 0))
	GameState.remove_placed_item(uid)
	GameState.storage.append({"item_id": item_id, "rot": rot})
	EventBus.furniture_stored.emit(item_id)
	EventBus.notify.emit(L.t("furniture_stored", {"name": L.name_of(Data.furniture_item(item_id))}), "info")
	return true

## أول بلاطة فاضية تناسب العنصر (نفس قواعد الوضع: حدود، باب، تداخل).
func find_free_tile(item_id: String, rot: int = 0) -> Vector2i:
	var data := Data.furniture_item(item_id)
	if data.is_empty():
		return Vector2i(-1, -1)
	var fp: Array = data.get("footprint", [1, 1])
	var w: int = int(fp[0]) if fp.size() > 0 else 1
	var h: int = int(fp[1]) if fp.size() > 1 else 1
	if rot % 2 == 1:
		var tmp := w
		w = h
		h = tmp
	var door: Array = Data.layout.get("door", {}).get("tile", [5, 9])
	var door_tile := Vector2i(int(door[0]), int(door[1]))
	for gy in GameState.grid_h:
		for gx in GameState.grid_w:
			var ok := true
			for dx in w:
				for dy in h:
					var cell := Vector2i(gx + dx, gy + dy)
					if not IsoGrid.in_bounds(cell, GameState.grid_w, GameState.grid_h) or cell == door_tile:
						ok = false
						break
					for entry in GameState.placed:
						var p: Dictionary = entry
						var other := Data.furniture_item(String(p.get("item_id", "")))
						if other.is_empty():
							continue
						var ofp: Array = other.get("footprint", [1, 1])
						var ow: int = int(ofp[0]) if ofp.size() > 0 else 1
						var oh: int = int(ofp[1]) if ofp.size() > 1 else 1
						if int(p.get("rot", 0)) % 2 == 1:
							var t2 := ow
							ow = oh
							oh = t2
						var opos := Vector2i(int(p.get("tile_x", 0)), int(p.get("tile_y", 0)))
						if cell.x >= opos.x and cell.x < opos.x + ow and cell.y >= opos.y and cell.y < opos.y + oh:
							ok = false
							break
					if not ok:
						break
				if not ok:
					break
			if ok:
				return Vector2i(gx, gy)
	return Vector2i(-1, -1)

func place_from_storage(index: int) -> bool:
	if index < 0 or index >= GameState.storage.size():
		return false
	var entry: Dictionary = GameState.storage[index]
	var item_id := String(entry.get("item_id", ""))
	var rot := int(entry.get("rot", 0))
	var tile := find_free_tile(item_id, rot)
	if tile.x < 0:
		EventBus.notify.emit(L.t("storage_no_space"), "error")
		return false
	GameState.storage.remove_at(index)
	GameState.add_placed_item(item_id, tile, rot)
	return true

# --------------------------------------------------------------- التقييم
func rating() -> Dictionary:
	return Decor.summary()
