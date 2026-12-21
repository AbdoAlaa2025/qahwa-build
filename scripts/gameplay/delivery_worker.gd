class_name DeliveryWorker
extends Node2D
## عامل التوصيل: بياخد الطلب من الكاشير، يمشي بيه على الباب، ويخرج.
## Delivery worker: takes the order from the cashier, walks it to the door and leaves.

signal gone

var sprite: Sprite2D = null
var bag_sprite: Sprite2D = null
var shadow: Polygon2D = null
var speed: float = 240.0
var waypoints: Array = []
var index: int = 0
var body_h: float = 96.0
var walking: bool = true
## تيك أواي: الزبون بيوصل الكاشير ويستنى هناك بدل ما يمشي
var stay_on_arrival: bool = false

func setup(tex_path: String, points: Array, sp: float = 115.0) -> void:
	speed = sp
	waypoints = points
	shadow = Polygon2D.new()
	shadow.name = "Shadow"
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(Vector2(cos(a) * 13.0, sin(a) * 4.5))
	shadow.polygon = pts
	shadow.color = Color(0.0, 0.0, 0.0, 0.30)
	shadow.position = Vector2(0, -2)
	shadow.z_index = -1
	add_child(shadow)

	sprite = Sprite2D.new()
	sprite.name = "Body"
	if ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path)
	sprite.centered = false
	sprite.offset = ArtCatalog.base_offset(tex_path)
	if sprite.texture != null:
		var _img := sprite.texture.get_image()
		var _h := float(sprite.texture.get_height())
		if _img != null:
			var _ur := _img.get_used_rect()
			if _ur.size.y > 0:
				_h = float(_ur.size.y)
		var _k := FurnitureItem.PERSON_H / _h
		sprite.scale = Vector2(_k, _k)
	add_child(sprite)

	# شنطة الطلب في إيده: رسمة صغيرة بنفس ألوان اللعبة
	bag_sprite = Sprite2D.new()
	bag_sprite.name = "Bag"
	bag_sprite.texture = load("res://assets/art/people/bag_order.png")
	bag_sprite.centered = false
	bag_sprite.position = Vector2(10, -74)
	bag_sprite.z_index = 2
	add_child(bag_sprite)

func _process(delta: float) -> void:
	if not walking or waypoints.is_empty():
		return
	var dest: Vector2 = waypoints[mini(index, waypoints.size() - 1)]
	var dir := dest - position
	if dir.length() <= 3.0:
		position = dest
		index += 1
		if index >= waypoints.size():
			_finish()
		return
	var step := dir.normalized() * speed * delta
	if step.length() > dir.length():
		step = dir
	position += step
	if sprite != null and absf(dir.x) > 1.0:
		sprite.flip_h = dir.x < 0.0
		if bag_sprite != null:
			bag_sprite.position.x = -30.0 if dir.x < 0.0 else 10.0

func _finish() -> void:
	walking = false
	if stay_on_arrival:
		return                      # مستني عند الكاشير لحد ما الطلب يتسلّم
	gone.emit()
	queue_free()

## يمشي مسار جديد (خروج الزبون بعد ما ياخد الطلب).
func leave(points: Array, sp: float = 115.0) -> void:
	stay_on_arrival = false
	waypoints = points
	index = 0
	speed = sp
	walking = true
