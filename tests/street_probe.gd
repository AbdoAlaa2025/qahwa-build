extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	L.set_locale("ar")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(0.5).timeout
	var cc: Array = cafe._plate_corners()
	print("CORNERS t=", cc[0], " r=", cc[1], " b=", cc[2], " s=", cc[3])
	print("VIEW ", get_viewport().get_visible_rect())
	for w in cafe.walkers:
		var ys: float = w.y_anchor + w.slope * (w.max_x - w.x_anchor)
		print("WALKER ", w.name, " minx=", w.min_x, " maxx=", w.max_x, " yA=", w.y_anchor, " y_at_maxx=", ys, " body_h=", w.body_h, " pos=", w.position)
	get_tree().quit(0)
