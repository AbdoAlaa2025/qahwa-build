extends Node2D
## قياس مقاسات: الكرسي مقابل الزبون القاعد
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	for item in cafe.items:
		if item.seats() > 0:
			var sp: Sprite2D = item.sprite
			print("CHAIR tex=", sp.texture.get_size(), " scale=", sp.scale,
				" seat_pad_w=", 0.578 * sp.texture.get_width() * sp.scale.x,
				" seat_point=", item.seat_point())
			break
	var c = cafe.spawner.spawn_now()
	await get_tree().create_timer(2.5).timeout
	if c != null:
		print("CUSTOMER state=", c.state, " person_k=", c.person_k,
			" sprite_scale=", c.sprite.scale, " tex=", c.sprite.texture.get_size())
		if c.sit_sprite != null:
			print("SIT sprite scale=", c.sit_sprite.scale, " tex=", c.sit_sprite.texture.get_size(),
				" w_px=", c.sit_sprite.texture.get_width() * c.sit_sprite.scale.x,
				" h_px=", c.sit_sprite.texture.get_height() * c.sit_sprite.scale.y)
		else:
			print("SIT sprite = null")
		print("SEAT=", c.seat)
	get_tree().quit(0)
