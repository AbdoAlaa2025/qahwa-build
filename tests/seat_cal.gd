extends Node2D
## معايرة القعدة: كرسي لوحده + زبون قاعد + علامات على النقط المحسوبة.
## Calibration: one chair, one seated customer, cross markers at the computed points.

const SHOTS := "user://shots"

func _cross(parent: Node2D, at: Vector2, col: Color, size: float) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([at + Vector2(-size, 0), at + Vector2(size, 0)])
	l.width = 1.0
	l.default_color = col
	parent.add_child(l)
	var v := Line2D.new()
	v.points = PackedVector2Array([at + Vector2(0, -size), at + Vector2(0, size)])
	v.width = 1.0
	v.default_color = col
	parent.add_child(v)

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	var bg := ColorRect.new()
	bg.color = Color(0.86, 0.80, 0.66)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var cam := Camera2D.new()
	add_child(cam)
	var chair := FurnitureItem.new()
	var cdata := {"id": "chair", "sprite": "res://assets/art/furniture/chair.png", "footprint": [1, 1], "seats": 1}
	chair.setup(cdata, 1, Vector2i(0, 0))
	add_child(chair)
	var type_data := Data.customer_type("student")
	var c := Customer.new()
	c.setup(type_data, 900, null)
	add_child(c)
	c.position = Vector2(chair.position.x, chair.position.y)
	c.seat = chair
	c._set_state(Customer.State.SEATED)
	var sp: Vector2 = chair.position + chair.seat_point()
	print("CAL chair.pos=", chair.position, " art_k=", chair.art_k, " off=", chair.sprite.offset)
	print("CAL seat_point=", chair.seat_point(), " world=", sp, " seat_h=", chair.seat_height())
	print("CAL cust.pos=", c.position, " person_k=", c.person_k, " sit_off=", c.sit_sprite.offset, " sk=", c.sit_sprite.scale)
	_cross(self, chair.position, Color(1, 0, 0), 9.0)
	_cross(self, sp, Color(0, 0.8, 0), 6.0)
	_cross(self, sp + Vector2(0, 0.0), Color(0, 0.2, 1), 3.0)
	cam.position = Vector2(chair.position.x, chair.position.y - 34)
	cam.zoom = Vector2(5, 5)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/cal_seat.png")
	print("SHOT cal_seat")
	get_tree().quit(0)
