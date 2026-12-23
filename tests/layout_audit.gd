extends Node2D
## فحص شامل: كل مفتاح في data/cafe_layout.json — هل التطبيق شايفه فعلاً؟
## بيقارن الملف باللي في GameState.placed وباللي في data/furniture/furniture.json.
const PATH := "res://data/cafe_layout.json"

func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	var raw := FileAccess.get_file_as_string(PATH)
	var j := JSON.new()
	if j.parse(raw) != OK:
		print("AUDIT RESULT: FAIL (parse)")
		get_tree().quit(1)
		return
	var d: Dictionary = j.data
	var fails := 0

	# ١) المفاتيح العليا
	var top_owner := {
		"note": "documentation only (مش بيتقرأ في الكود)",
		"door": "cafe_view.gd / placement_controller.gd / expansion_manager.gd",
		"items": "game_state.gd reset() -> GameState.placed",
		"table_slots": "cafe_view.gd _build_table_slots() / expansion_manager.gd",
	}
	for k in d.keys():
		var owner: String = String(top_owner.get(String(k), "NOBODY"))
		print("TOPKEY %-6s owner=%s" % [k, owner])
		if owner == "NOBODY":
			fails += 1

	# ٢) الباب
	var door_tile: Array = d.get("door", {}).get("tile", [])
	var dvec := Vector2i(int(door_tile[0]), int(door_tile[1]))
	var door_ok: bool = IsoGrid.in_bounds(dvec, GameState.grid_w, GameState.grid_h)
	print("DOOR tile=%s in_grid=%s" % [str(door_tile), str(door_ok)])
	if not door_ok:
		fails += 1

	# ٣) العناصر: مطابقة (النوع + البلاطة) عنصر بعنصر — في عناصر متكررة بنفس الـid
	var pool: Array = []
	for p in GameState.placed:
		pool.append(p)
	var items: Array = d.get("items", [])
	var key_use := {}
	for e in items:
		var it: Dictionary = e
		var id := String(it.get("item_id", ""))
		var tile: Array = it.get("tile", [0, 0])
		var found: Dictionary = {}
		for i in pool.size():
			var pl: Dictionary = pool[i]
			if String(pl.get("item_id", "")) != id:
				continue
			if int(pl.get("tile_x", -99)) == int(tile[0]) and int(pl.get("tile_y", -99)) == int(tile[1]):
				found = pl
				pool.remove_at(i)
				break
		if found.is_empty():
			print("ITEM_MISSING %s @ %s" % [id, str(tile)])
			fails += 1
			continue
		var ok_rot: bool = int(found.get("rot", -1)) == int(it.get("rot", 0))
		var lost: Array = []
		for k in it.keys():
			key_use[k] = int(key_use.get(k, 0)) + 1
			if k in ["item_id", "tile", "rot"]:
				continue
			if not found.has(k):
				lost.append(k)
			elif str(found.get(k)) != str(it.get(k)):
				lost.append(k + "(diff)")
		var data := Data.furniture_item(id)
		if not (ok_rot and lost.is_empty() and not data.is_empty()):
			print("ITEM_BAD %-22s @ %s rot_ok=%s lost_keys=%s furniture_data=%s" % [id, str(tile), str(ok_rot), str(lost), str(not data.is_empty())])
			fails += 1
	for pl in pool:
		print("PLACED_EXTRA %s @ (%s,%s)" % [String(pl.get("item_id", "")), str(pl.get("tile_x")), str(pl.get("tile_y"))])
		fails += 1

	print("ITEMKEYS %s" % str(key_use))
	print("COUNTS items_in_file=%d placed=%d" % [items.size(), GameState.placed.size()])
	if items.size() != GameState.placed.size():
		print("COUNT_MISMATCH")
		fails += 1

	# ٥) الرسم نفسه: البوسترات بتتعلّق على الحيطة بالقيم اللي في الملف؟
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	var file_by_id := {}
	for e in items:
		var it2: Dictionary = e
		file_by_id[String(it2.get("item_id", ""))] = it2
	var mounted := 0
	for c in cafe.get_children():
		if not String(c.name).begins_with("WallPoster"):
			continue
		var grp := c as Node2D
		var sp: Sprite2D = null
		for k in grp.get_children():
			if k is Sprite2D:
				sp = k as Sprite2D
		if sp == null:
			continue
		var tex_h: float = float(sp.texture.get_height())
		var h_used: float = sp.scale.y * tex_h
		var hang_used: float = -sp.position.y - h_used * 0.5
		var scale_used: float = h_used / 86.0
		var dx_used: float = sp.position.x
		var nm := String(grp.name).replace("WallPoster_", "")
		var f: Dictionary = file_by_id.get("poster_nubi" if nm == "0_7" else "poster_iskandarani", {})
		var want_hang: float = float(f.get("hang", 61.0))
		var want_scale: float = float(f.get("wall_scale", 1.0))
		var want_dx: float = float(f.get("dx", 0.0))
		var ok := absf(hang_used - want_hang) < 0.5 and absf(scale_used - want_scale) < 0.01 and absf(dx_used - want_dx) < 0.5
		print("POSTER %-10s tile=%s hang file=%.0f used=%.0f | scale file=%.2f used=%.2f | dx file=%.0f used=%.0f -> %s" % [nm, nm, want_hang, hang_used, want_scale, scale_used, want_dx, dx_used, "OK" if ok else "BAD"])
		mounted += 1
		if not ok:
			fails += 1
	if mounted != 2:
		print("POSTER_COUNT %d" % mounted)
		fails += 1

	if fails == 0:
		print("AUDIT RESULT: OK — كل مفتاح في الملف بيتقرأ وكل عنصر متطبّق زي ما هو")
	else:
		print("AUDIT RESULT: FAIL %d" % fails)
	get_tree().quit(0 if fails == 0 else 1)
