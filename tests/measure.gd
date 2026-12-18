extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	var cc: Array = cafe._plate_corners()
	print("M plate top=%s right=%s bottom=%s sw=%s" % [str(cc[0]), str(cc[1]), str(cc[2]), str(cc[3])])
	var b = IsoGrid.grid_bounds(GameState.grid_w, GameState.grid_h)
	print("M bounds pos=%s size=%s" % [str(b.position), str(b.size)])
	print("M seam_y=%.1f  plate_bottom=%.1f  delta=%.1f" % [b.position.y + b.size.y * 0.55, cc[2].y, cc[2].y - (b.position.y + b.size.y * 0.55)])
	var cam: Camera2D = cafe.camera
	print("M camera pos=%s zoom=%s viewport=%s" % [str(cam.position), str(cam.zoom), str(get_viewport().get_visible_rect().size)])
	get_tree().quit(0)
