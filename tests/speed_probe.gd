extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	var cam: Camera2D = null
	for n in cafe.get_children():
		if n is Camera2D: cam = n
	var z: float = cam.zoom.x if cam else 0.0
	var view := get_viewport_rect().size
	print("ZOOM %.3f  VIEW %s" % [z, str(view)])
	for id in ["customer_regular", "customer_hurry", "customer_patient"]:
		var d: Dictionary = Data.customer_type(id)
		if d.is_empty(): continue
		var sp := float(d.get("walk_speed", 90.0))
		print("CUST %s speed=%.0f world screen=%.0f px/s =%.1f%% of width" % [id, sp, sp*z, 100.0*sp*z/view.x])
	var st: Dictionary = Data.staff_type("waiter")
	var staff: float = float(st.get("walk_speed", 95.0)) if not st.is_empty() else 95.0
	print("STAFF waiter speed=%.0f world screen=%.0f =%.1f%%" % [staff, staff*z, 100.0*staff*z/view.x])
	get_tree().quit(0)
