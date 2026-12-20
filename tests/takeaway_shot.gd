extends Node2D
func _shot(n: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/%s.png" % n)
	print("SHOT ", n)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 1350
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.6).timeout
	DayClock.running = true
	Orders.pending = []
	Orders.active = []
	var o: Dictionary = Orders.offer()
	o["kind"] = "takeaway"
	o["kind_id"] = "order_takeaway"
	o["dishes"] = ["tea_mint", "soubia"]
	o["pay"] = 28
	o["deadline_left"] = 120.0
	o["deadline_total"] = 140.0
	Orders.pending = [o]
	GameState.add_ready_meal("tea_mint", 2)
	GameState.add_ready_meal("soubia", 2)
	Orders.accept(int(o.get("uid", 0)))
	print("WAITING ", cafe.waiting_takeaway.size())
	await get_tree().create_timer(6.0).timeout
	await _shot("108_takeaway_waiting")
	print("SHOT takeaway done")
	get_tree().quit(0)
