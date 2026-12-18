class_name StaffMember
extends Node2D
## عامل بيمشي في القهوة فعلًا. الجرسون بيروح للطاولة ويخدم الزبون بنفسه،
## والباقي بيلف في شغله. الحركة بسيطة (خط مباشر) والبيانات كلها من staff.json.

enum Mode { IDLE, WALK, SERVE }

var member: Dictionary = {}
var type_data: Dictionary = {}
var job: String = ""
var cafe: Node = null
var sprite: Sprite2D = null
var mode: int = Mode.IDLE
var target: Vector2 = Vector2.ZERO
var speed: float = 95.0
var wait_left: float = 0.0
var serve_customer: Customer = null
var rng := RandomNumberGenerator.new()

func setup(staff_member: Dictionary, def: Dictionary, cafe_ref: Node) -> void:
	member = staff_member
	type_data = def
	job = String(def.get("job", ""))
	cafe = cafe_ref
	name = "Staff_%d" % int(staff_member.get("uid", 0))
	rng.seed = 3000 + int(staff_member.get("uid", 0))
	speed = float(def.get("walk_speed", 95.0))
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	var path := String(def.get("sprite", ""))
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	sprite.centered = false
	sprite.offset = ArtCatalog.base_offset(path)
	# نفس مسطرة الشخص: طول العامل = PERSON_H بالبكسل، زي الزباين والفرش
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
	position = _home_spot()
	target = position
	wait_left = rng.randf_range(0.4, 1.6)

func _home_spot() -> Vector2:
	if cafe != null and cafe.has_method("random_floor_position"):
		return cafe.random_floor_position()
	return Vector2.ZERO

func _process(delta: float) -> void:
	if cafe == null:
		return
	if job == "waiter" and mode != Mode.SERVE:
		if _try_claim_customer():
			return
	match mode:
		Mode.IDLE:
			wait_left -= delta
			if wait_left <= 0.0:
				target = _home_spot()
				mode = Mode.WALK
		Mode.WALK:
			if _step_towards(target, delta):
				mode = Mode.IDLE
				wait_left = rng.randf_range(1.2, 3.4)
		Mode.SERVE:
			if serve_customer == null or not is_instance_valid(serve_customer) \
					or serve_customer.state != Customer.State.WAITING:
				_release()
				return
			if _step_towards(serve_customer.position, delta, 16.0):
				if serve_customer.serve_from_inventory():
					Audio.play_sfx("click")
				_release()

func _step_towards(dest: Vector2, delta: float, stop_distance: float = 3.0) -> bool:
	if position.distance_to(dest) <= stop_distance:
		return true
	position = position.move_toward(dest, speed * delta)
	return false

## الجرسون بيدور على زبون مستني ومعاه أكل جاهز، ويحجزله الطاولة قبل ما يمشي.
func _try_claim_customer() -> bool:
	if GameState.ready_meals.is_empty():
		return false
	if cafe == null or not ("customers" in cafe):
		return false
	for c in cafe.customers:
		var customer: Customer = c
		if not is_instance_valid(customer):
			continue
		if customer.state != Customer.State.WAITING:
			continue
		var recipe_id := String(customer.order.get("recipe_id", ""))
		if recipe_id.is_empty() or GameState.ready_count(recipe_id) <= 0:
			continue
		if not customer.claim_staff(int(member.get("uid", 0))):
			continue
		serve_customer = customer
		mode = Mode.SERVE
		target = customer.position
		return true
	return false

func _release() -> void:
	if serve_customer != null and is_instance_valid(serve_customer):
		serve_customer.release_claim(int(member.get("uid", 0)))
	serve_customer = null
	mode = Mode.IDLE
	wait_left = rng.randf_range(0.6, 1.8)
