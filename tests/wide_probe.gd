extends Node2D
## لقطة واسعة للصالة والشارع كله.
const SHOTS := "user://shots"
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.5).timeout
	var c: Vector2 = cafe._plate_corners()[0].lerp(cafe._plate_corners()[2], 0.5)
	for z in [0.8, 0.55]:
		cafe.camera.zoom = Vector2(z, z)
		cafe.camera.position = c + Vector2(0, 40)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/wide_%d.png" % [SHOTS, int(z * 100)])
		print("SHOT wide_", int(z * 100))
	print("walkers=", cafe.walkers.size())
	get_tree().quit(0)
