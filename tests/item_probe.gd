extends Node2D
func _ready() -> void:
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		print("WATCHDOG quit")
		get_tree().quit(2))
	await get_tree().process_frame
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(0.5).timeout
	var view: Node = cafe
	if cafe.get("view") != null:
		view = cafe.get("view")
	var dm: FurnitureItem = null
	for it in cafe.items:
		if it.station != null and it.station.station_type == "drinks_machine":
			dm = it
			break
	if dm == null:
		print("NO DM")
		get_tree().quit(0)
		return
	print("DM pos=", dm.position, " off=", dm.sprite.offset, " scale=", dm.sprite.scale, " tex=", dm.sprite.texture.get_size())
	var p: Vector2 = dm.position + Vector2(0, -30)
	for it in cafe.items:
		if it.contains_point(p):
			print("HIT ", it.data.get("id"), " tile=", it.tile, " y=", it.position.y)
	var got = view.item_at(p)
	print("item_at -> ", (got.data.get("id") if got != null else "null"))
	get_tree().quit(0)
