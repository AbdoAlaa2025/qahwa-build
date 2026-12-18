class_name PlacementController
extends Node2D
## وضع/تحريك/تدوير/شيل الأثاث على الشبكة، مع منع التداخل وحفظ المكان.
## Placement mode: place, move, rotate, remove furniture with overlap checks.

enum Mode { NONE, PLACE, MOVE }

var cafe: Node = null
var mode: int = Mode.NONE
var item_id: String = ""
var moving_uid: int = -1
var ghost: Sprite2D = null
var ghost_rot: int = 0
var preview_tile: Vector2i = Vector2i(-1, -1)
var preview_valid: bool = false

func setup(cafe_ref: Node) -> void:
	cafe = cafe_ref

func is_active() -> bool:
	return mode != Mode.NONE

func begin_place(new_item_id: String, charge: bool = true) -> bool:
	var data := Data.furniture_item(new_item_id)
	if data.is_empty():
		return false
	if not GameState.is_furniture_unlocked(new_item_id):
		EventBus.notify.emit(L.t("toast_recipe_locked"), "error")
		return false
	if charge and not Economy.can_afford(int(data.get("price", 0))):
		EventBus.notify.emit(L.t("not_enough_gold"), "error")
		return false
	_clear_ghost()
	free_placement = not charge
	item_id = new_item_id
	moving_uid = -1
	mode = Mode.PLACE
	ghost_rot = 0
	_make_ghost(String(data.get("sprite", "")))
	EventBus.placement_mode_changed.emit(mode, item_id)
	return true

func begin_move(uid: int) -> bool:
	var placed := GameState.find_placed(uid)
	if placed.is_empty():
		return false
	var data := Data.furniture_item(String(placed.get("item_id", "")))
	if data.is_empty():
		return false
	_clear_ghost()
	item_id = String(placed.get("item_id", ""))
	moving_uid = uid
	mode = Mode.MOVE
	ghost_rot = int(placed.get("rot", 0))
	_make_ghost(String(data.get("sprite", "")))
	EventBus.placement_mode_changed.emit(mode, item_id)
	return true

func rotate_ghost() -> void:
	if not is_active():
		return
	ghost_rot = (ghost_rot + 1) % 2
	if ghost != null:
		ghost.scale.x = -1.0 if ghost_rot % 2 == 1 else 1.0

func cancel() -> void:
	mode = Mode.NONE
	item_id = ""
	moving_uid = -1
	preview_tile = Vector2i(-1, -1)
	_clear_ghost()
	EventBus.placement_mode_changed.emit(mode, "")

func _make_ghost(sprite_path: String) -> void:
	ghost = Sprite2D.new()
	ghost.name = "Ghost"
	if ResourceLoader.exists(sprite_path):
		ghost.texture = load(sprite_path)
	ghost.centered = false
	ghost.offset = ArtCatalog.base_offset(sprite_path)
	ghost.modulate = Color(1, 1, 1, 0.6)
	ghost.z_index = 100
	add_child(ghost)

func _clear_ghost() -> void:
	if ghost != null:
		ghost.queue_free()
		ghost = null

func set_preview(tile: Vector2i) -> void:
	if not is_active():
		return
	preview_tile = tile
	preview_valid = can_place(item_id, tile, ghost_rot, moving_uid)
	if ghost != null:
		ghost.position = IsoGrid.tile_to_world(tile)
		ghost.modulate = Color(0.6, 1.0, 0.6, 0.65) if preview_valid else Color(1.0, 0.45, 0.4, 0.65)

func can_place(for_item_id: String, tile: Vector2i, rotation: int, ignore_uid: int = -1) -> bool:
	var data := Data.furniture_item(for_item_id)
	if data.is_empty():
		return false
	var fp: Array = data.get("footprint", [1, 1])
	var w: int = int(fp[0]) if fp.size() > 0 else 1
	var h: int = int(fp[1]) if fp.size() > 1 else 1
	if rotation % 2 == 1:
		var tmp := w
		w = h
		h = tmp
	var grid_w := GameState.grid_w
	var grid_h := GameState.grid_h
	var door: Array = Data.layout.get("door", {}).get("tile", [5, 9])
	var door_tile := Vector2i(int(door[0]), int(door[1]))
	for dx in w:
		for dy in h:
			var cell := tile + Vector2i(dx, dy)
			if not IsoGrid.in_bounds(cell, grid_w, grid_h):
				return false
			if cell == door_tile:
				return false
			for other in cafe.items:
				var item: FurnitureItem = other
				if item.uid == ignore_uid:
					continue
				if item.cells().has(cell):
					return false
	return true

func handle_tap(world_pos: Vector2) -> bool:
	if not is_active():
		return false
	var tile := IsoGrid.world_to_tile(world_pos)
	set_preview(tile)
	if not preview_valid:
		Audio.play_sfx("error")
		return true
	if mode == Mode.PLACE:
		return _commit_place(tile)
	if mode == Mode.MOVE:
		return _commit_move(tile)
	return false

var free_placement: bool = false

func _commit_place(tile: Vector2i) -> bool:
	var data := Data.furniture_item(item_id)
	var price := int(data.get("price", 0))
	if not free_placement and not Economy.spend_gold(price, "buy:" + item_id):
		EventBus.notify.emit(L.t("not_enough_gold"), "error")
		Audio.play_sfx("error")
		return true
	GameState.add_placed_item(item_id, tile, ghost_rot)
	GameState.add_stat("furniture_bought", 1)
	cafe.refresh_items()
	EventBus.notify.emit(L.t("furniture_placed", {"name": L.name_of(data)}), "success")
	Audio.play_sfx("coin")
	cancel()
	return true

func _commit_move(tile: Vector2i) -> bool:
	var placed := GameState.find_placed(moving_uid)
	if placed.is_empty():
		cancel()
		return true
	GameState.update_placed(moving_uid, tile, ghost_rot)
	cafe.refresh_items()
	var data := Data.furniture_item(item_id)
	EventBus.notify.emit(L.t("furniture_placed", {"name": L.name_of(data)}), "success")
	cancel()
	return true

func remove_item(uid: int) -> bool:
	var placed := GameState.find_placed(uid)
	if placed.is_empty():
		return false
	var data := Data.furniture_item(String(placed.get("item_id", "")))
	var refund := int(roundf(float(data.get("price", 0)) * float(data.get("refund_ratio", 0.5))))
	var removed := GameState.remove_placed_item(uid)
	if removed.is_empty():
		return false
	if refund > 0:
		Economy.add_gold(refund, "refund:" + String(removed.get("item_id", "")))
	cafe.refresh_items()
	EventBus.notify.emit(L.t("furniture_removed", {"name": L.name_of(data)}), "info")
	return true
