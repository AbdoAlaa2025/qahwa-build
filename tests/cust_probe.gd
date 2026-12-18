extends Node2D
const SHOTS := "user://shots"
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	for i in 9:
		await get_tree().create_timer(1.5).timeout
		var line := ""
		for c in cafe.customers:
			line += "%s@%s " % [c.state_name(), str(c.position.round())]
		print("T=%.1f customers=%d %s" % [(i + 1) * 1.5, cafe.customers.size(), line])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/42_cust_seated.png")
	print("SHOT seated ok")
	get_tree().quit(0)
