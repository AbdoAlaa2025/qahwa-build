class_name CustomerSpawner
extends Node2D
## مولّد الزباين: بيفتح كل شوية لو في طاولة فاضية.
## Spawns customers on a timer while seats are free.

var cafe: Node = null
var running: bool = true
var timer: float = 5.0
var next_uid: int = 1
var rng := RandomNumberGenerator.new()

func setup(cafe_ref: Node) -> void:
	cafe = cafe_ref
	rng.randomize()
	timer = 4.0

func _process(delta: float) -> void:
	if not running or cafe == null:
		return
	var cfg: Dictionary = Data.config
	# سقف الزباين مربوط بعدد الكراسي اللي على تربيزة — مش رقم ثابت في الإعدادات.
	if cafe.customer_count() >= cafe.seat_capacity() + Decor.max_customers_bonus():
		return
	if cafe.find_free_seat() == null:
		return
	timer -= delta
	if timer <= 0.0:
		spawn_now()
		# ساعات الزحمة: نفس المعامل بيرجّع ١ في الأوقات العادية
		timer = rng.randf_range(float(cfg.get("spawn_min_sec", 9.0)), float(cfg.get("spawn_max_sec", 16.0))) * Decor.spawn_interval_multiplier() * DayClock.spawn_factor()

func spawn_now(type_id: String = "") -> Customer:
	if cafe == null:
		return null
	# مفيش مكان يقعد فيه؟ مايتولّدش أصلًا — الزبون اللي بيقف في النص بيخنق الصالة.
	if cafe.find_free_seat() == null:
		return null
	var type_data: Dictionary = Data.customer_type(type_id) if not type_id.is_empty() else _pick_archetype()
	if type_data.is_empty():
		return null
	var c := Customer.new()
	c.setup(type_data, next_uid, cafe)
	next_uid += 1
	cafe.add_customer(c)
	Audio.play_sfx("customer_arrive")
	c.seat = cafe.find_free_seat()
	if c.seat != null:
		c.seat.occupied_by = c.uid
	if cafe.has_method("street_spawn_point"):
		var sp: Vector2 = cafe.street_spawn_point()
		sp += Vector2(rng.randf_range(-26.0, 26.0), rng.randf_range(-8.0, 8.0))
		c.start_at(sp)
		c.state = Customer.State.APPROACH
		c.target = cafe.street_door_point()
		c.z_index = 5
	else:
		c.start_at(cafe.get_door_position())
		if c.seat != null:
			c.target = c.seat.position + Vector2(0, -4)
		else:
			c.state = Customer.State.SEARCHING
			c.timer = 3.0
	return c

func _pick_archetype() -> Dictionary:
	var total := 0.0
	for t in Data.customer_types:
		total += float((t as Dictionary).get("weight", 1.0))
	if total <= 0.0:
		return {}
	var roll := rng.randf() * total
	var acc := 0.0
	for t in Data.customer_types:
		var d: Dictionary = t
		acc += float(d.get("weight", 1.0))
		if roll <= acc:
			return d
	return Data.customer_types[0] if not Data.customer_types.is_empty() else {}
