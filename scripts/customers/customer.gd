class_name Customer
extends Node2D
## الزبون: حالة واضحة لكل خطوة من الدخول للخروج، وصبر بيروح لو الطلب اتأخر.
## Customer state machine: ENTERING -> SEARCHING -> SEATED -> ORDERING ->
## WAITING -> EATING -> PAYING -> LEAVING. Patience drains while waiting.

enum State { ENTERING, SEARCHING, SEATED, ORDERING, WAITING, EATING, PAYING, LEAVING, GONE, APPROACH }

const STATE_NAMES := ["ENTERING", "SEARCHING", "SEATED", "ORDERING", "WAITING", "EATING", "PAYING", "LEAVING", "GONE", "APPROACH"]

var uid: int = 0
var archetype: Dictionary = {}
var state: int = State.ENTERING
var speed: float = 90.0
var target: Vector2 = Vector2.ZERO
var seat: FurnitureItem = null
var order: Dictionary = {}
var patience_left: float = 40.0
var patience_total: float = 40.0
var satisfaction: float = 100.0
var eat_left: float = 0.0
var wait_elapsed: float = 0.0
var claimed_by: int = -1
var timer: float = 0.0
var cafe: Node = null
var sprite: Sprite2D = null
var dish: Sprite2D = null
var bubble: Label = null
var bubble_text: String = ""
var rng := RandomNumberGenerator.new()
## الزبون جاي من الشارع: بيمشي للباب الأول، وبعدين يعدّي الفتحة للترابيزة
var through_door: bool = false
## القعاد: بنقص الجزء اللي فيه الرجلين من الصورة، والكرسي بيغطي القص
var base_off: Vector2 = Vector2.ZERO
var tex_size: Vector2 = Vector2.ZERO
## مقاس الشخص: الصورة بتتصغّر لطول الشخص المرجعي (نفس مقاس الباب والفرش).
var person_k: float = 1.0
var hip_y: float = 0.0
var legs: Sprite2D = null
## صورة القعاد الحقيقية (فخذ أفقي وساق نازلة وجزمة على الأرض) — مولّدة في tools/gen_seated.py
var sit_sprite: Sprite2D = null
var sit_off: Vector2 = Vector2.ZERO
## سطح القعدة بيترسم فوق حوض الزبون عشان يبان قاعد جوه الكرسي مش واقف قدامه
var seat_overlay: Sprite2D = null
var seated: bool = false
## قد إيه الزبون بيتقدم قدام ظهر الكرسي عشان يبان قاعد جواه مش واقف وراه
const SEAT_FRONT := 10.0
## الزبون القاعد بيتصغّر بنفس مقاس الواقف بالظبط: طول رجليه في الصورة = ارتفاع القعدة.
## القاعد طوله ٨٠٪ من طول الواقف — من غير كده صورة القعاد بتطلع أطول من الواقف
## والزبون يبان أكبر من الكرسي.
const SEATED_HEIGHT := 0.80
## القاعد بيترسم بعد الكرسي شوية عشان يبان قاعد جواه مش وراه.
const SEAT_DRAW_BIAS := 2.0

func setup(type_data: Dictionary, customer_uid: int, cafe_ref: Node) -> void:
	archetype = type_data
	uid = customer_uid
	cafe = cafe_ref
	name = "Customer_%d" % uid
	rng.seed = 1000 + uid
	speed = float(type_data.get("walk_speed", 90.0))
	patience_total = float(type_data.get("patience_sec", 40.0))
	patience_left = patience_total
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	var path := String(type_data.get("sprite", ""))
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	sprite.centered = false
	sprite.offset = ArtCatalog.base_offset(path)
	base_off = sprite.offset
	if sprite.texture != null:
		tex_size = Vector2(sprite.texture.get_width(), sprite.texture.get_height())
		# الشخص بيتقاس بنفس مسطرة الباب والفرش: طوله = PERSON_H بالبكسل
		var img := sprite.texture.get_image()
		var used_h := tex_size.y
		if img != null:
			var ur := img.get_used_rect()
			if ur.size.y > 0:
				used_h = float(ur.size.y)
		person_k = FurnitureItem.PERSON_H / used_h
		sprite.scale = Vector2(person_k, person_k)
		# نصف الجسم العلوي للقعدة: القص عند الوسط، والرجلين بتروح لصورة تانية
		hip_y = round(used_h * 0.69)
		legs = Sprite2D.new()
		legs.name = "Legs"
		legs.texture = sprite.texture
		legs.centered = false
		legs.region_enabled = true
		legs.region_rect = Rect2(0.0, hip_y, tex_size.x, maxf(1.0, tex_size.y * 0.95 - hip_y))
		legs.visible = false
		add_child(legs)
		# صورة القعاد: 4 وضعيات لكل زبون، بتتبني من نفس رسمته الواقفة
		var arch_id := String(type_data.get("id", ""))
		if not arch_id.is_empty():
			var sit_path := "res://assets/art/customers/seated/%s_sit%d.png" % [arch_id, uid % 4]
			if ResourceLoader.exists(sit_path):
				sit_sprite = Sprite2D.new()
				sit_sprite.name = "Sit"
				sit_sprite.texture = load(sit_path)
				sit_sprite.centered = false
				sit_sprite.offset = ArtCatalog.base_offset(sit_path)
				sit_off = sit_sprite.offset
				sit_sprite.scale = Vector2(person_k, person_k)
				sit_sprite.visible = false
				sit_sprite.z_index = 1
				add_child(sit_sprite)
	add_child(sprite)
	bubble_text = ""

func start_at(pos: Vector2) -> void:
	position = pos
	target = pos

func state_name() -> String:
	return STATE_NAMES[clampi(state, 0, STATE_NAMES.size() - 1)]

func _process(delta: float) -> void:
	if cafe == null:
		return
	match state:
		State.APPROACH:
			if _move_towards(target, delta):
				if cafe != null and cafe.has_method("enter_from_street"):
					cafe.enter_from_street(self)
				else:
					_set_state(State.ENTERING)
		State.ENTERING:
			if _move_towards(target, delta):
				# وصل ومفيش كرسي محجوز له: يمشي على طول بدل ما يقف في النص.
				if seat == null:
					_leave(false)
					return
				if through_door:
					through_door = false
					z_index = 0
					target = (seat.position + Vector2(0, -4)) if seat != null else position
				else:
					_set_state(State.SEATED)
					timer = 0.7
		State.SEARCHING:
			timer -= delta
			if timer <= 0.0:
				_leave(false)
		State.SEATED:
			timer -= delta
			if timer <= 0.0:
				_set_state(State.ORDERING)
				timer = 0.5
		State.ORDERING:
			timer -= delta
			if timer <= 0.0:
				if order.is_empty():
					_leave(false)
				else:
					_set_state(State.WAITING)
		State.WAITING:
			_tick_waiting(delta)
		State.EATING:
			eat_left -= delta
			if eat_left <= 0.0:
				_set_state(State.PAYING)
				target = cafe.get_cashier_position()
		State.PAYING:
			if _move_towards(target, delta):
				_pay()
				_set_state(State.LEAVING)
				target = cafe.get_door_position()
		State.LEAVING:
			if _move_towards(target, delta):
				_finish()

func _move_towards(dest: Vector2, delta: float) -> bool:
	if position.distance_to(dest) <= 3.0:
		position = dest
		return true
	position = position.move_toward(dest, speed * delta)
	return false

func _set_state(new_state: int) -> void:
	state = new_state
	if sprite != null:
		# قاعد على الكرسي: بناخد النص العلوي بس، والوسط بينزل على سطح الكرسي
		# والرجلين تنطبق لتحت والكرسي بيتـرسموا فوقهم فيبقى قاعد مش واقف.
		var sitting := state in [State.SEATED, State.ORDERING, State.WAITING, State.EATING, State.PAYING]
		_apply_pose(sitting)
	if state == State.PAYING or state == State.LEAVING:
		_hide_dish()
	match state:
		State.ENTERING, State.SEARCHING, State.APPROACH:
			# ماشي في الشارع أو بيدوّر على كرسي: مفيش فقاعة معلّقة على الحيطة
			bubble_text = ""
		State.SEATED:
			bubble_text = ""
		State.ORDERING:
			bubble_text = L.t("customer_ordering")
			_place_order()
		State.WAITING:
			_refresh_wait_bubble()
		State.EATING:
			# بلا فقاعة وقت الأكل: الطبق على الترابيزة هو اللي بيقول إنه بياكل.
			bubble_text = "" 
		State.PAYING:
			bubble_text = ""
		State.LEAVING:
			bubble_text = ""

## وضع القعاد: النص العلوي على سطح الكرسي، والرجلين منطبقين لتحت، والكرسي بيترسم فوقهم.
## Seated pose: upper body sits on the seat surface, legs folded under, chair drawn in front.
func _apply_pose(sitting: bool) -> void:
	seated = sitting
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2(person_k, person_k)
	if not sitting:
		sprite.visible = true
		sprite.region_enabled = false
		sprite.offset = base_off
		if legs != null:
			legs.visible = false
		if sit_sprite != null:
			sit_sprite.visible = false
		if seat_overlay != null:
			seat_overlay.visible = false
		return
	# القعاد الحقيقي: الحوض بيتحط على سطح القعدة بالظبط، والرجلين في الصورة نفسها
	if sit_sprite != null:
		sprite.visible = false
		if legs != null:
			legs.visible = false
		var sit_h := float(sit_sprite.texture.get_height()) if sit_sprite.texture != null else 180.0
		var sk := (FurnitureItem.PERSON_H * SEATED_HEIGHT) / maxf(sit_h, 1.0)
		sit_sprite.scale = Vector2(sk, sk)
		# الحوض (base_y) بيتحط على وسط وش القعدة نفسه، مش على أصل البلاطة
		var hip := Vector2(position.x, position.y)
		if seat != null:
			var sp := seat.seat_point()
			hip = seat.position + sp
			# نسيب القاعد يتـرسم بعد الكرسي (قدامه) عشان يبان قاعد جواه
			position = Vector2(hip.x, maxf(seat.position.y + SEAT_DRAW_BIAS, hip.y))
		var local := hip - position
		sit_sprite.visible = true
		sit_sprite.offset = Vector2(sit_off.x + local.x / sk, sit_off.y + local.y / sk)
		return
	var seat_h := 26.0
	if seat != null:
		seat_h = seat.seat_height()
		# الزبون بيقعد قدام ظهر الكرسي شوية، فالكرسي يترسم وراه والوسط على سطح القعدة
		position.y = seat.position.y + SEAT_FRONT
	# الوسط بينزل على سطح القعدة (سطح القعدة فوق أرضية الكرسي بـ seat_h)
	var hip_target := -(seat_h + SEAT_FRONT)
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0.0, 0.0, tex_size.x, hip_y)
	sprite.offset = Vector2(-tex_size.x * 0.5 - 3.0, hip_target / person_k - hip_y)
	if legs != null:
		# الرجلين منطبقين لتحت وبترسموا فوق الكرسي عشان يبانوا رجلين قاعد مش قص
		legs.visible = true
		legs.z_index = 2
		legs.scale = Vector2(person_k * 1.12, person_k * 0.30)
		legs.offset = Vector2(-tex_size.x * 0.5 - 4.0, (hip_target - 1.0) / (person_k * 0.30))

## قعدة الكرسي نفسها (الوش المنسوج) بتترسم فوق حوض الزبون، فيبان قاعد جواه.
func _show_seat_overlay() -> void:
	if seat == null or seat.sprite == null or seat.sprite.texture == null:
		return
	if seat_overlay == null:
		seat_overlay = Sprite2D.new()
		seat_overlay.name = "SeatOverlay"
		seat_overlay.centered = false
		seat_overlay.region_enabled = true
		seat_overlay.z_index = 2
		add_child(seat_overlay)
	# وش القعدة من رسمة الكرسي (نص الصورة اللي فيه القعدة المنسوجة)
	var th := float(seat.sprite.texture.get_height())
	var tw := float(seat.sprite.texture.get_width())
	seat_overlay.texture = seat.sprite.texture
	var rx := tw * 0.10
	var ry := th * 0.44
	seat_overlay.region_rect = Rect2(rx, ry, tw * 0.80, th * 0.24)
	# الـoffset بيخص أعلى يسار المنطقة، فبنزوده بموضع المنطقة جوه الصورة الأصلية
	seat_overlay.offset = seat.sprite.offset + Vector2(rx, ry)
	seat_overlay.scale = seat.sprite.scale
	seat_overlay.position = seat.position - position
	seat_overlay.visible = true

## الطلب: صنف واحد أو أكتر حسب النمط (`max_dishes`). الفاتورة واحدة، والأطباق بتتقدم واحد ورا التاني.
## `recipe_id` بيفضل «الطبق اللي مستني دوره» عشان الخدمة والجرسون يشتغلوا زي ما هما.
func _place_order() -> void:
	# طلب واحد للزبون الواحد: الحالة بتتنادي أكتر من مرة في مسار الدخول،
	# وكانت بتعمل طلب تاني ويتبعت حدث الطلب مرتين.
	if not order.is_empty():
		return
	var dishes := _choose_dishes()
	if dishes.is_empty():
		_leave(false)
		return
	var total := 0
	for rid in dishes:
		total += int(Data.recipe(rid).get("sell_price", 0))
	var first := String(dishes[0])
	order = {
		"uid": uid * 1000 + int(Time.get_ticks_msec() % 1000),
		"customer_uid": uid,
		"recipe_id": first,
		"dishes": dishes,
		"served": 0,
		"price": total,
		"category": String(Data.recipe(first).get("category", "")),
		"archetype": String(archetype.get("id", "")),
	}
	EventBus.order_placed.emit(order)
	# تشخيص: الطلب المزدوج بيتثبت من لوج الجهاز، مش من العين
	print("QA_ORDER uid=", order["uid"], " dishes=", dishes.size(), " ids=", ",".join(dishes))

## كام طبق في الطلب الواحد: من النمط، والافتراضي صنف واحد زي الأول.
func max_dishes() -> int:
	return clampi(int(archetype.get("max_dishes", 1)), 1, 3)

## بنختار أطباق مختلفة لنفس الطلب. لو مفيش غير طبق واحد متاح، الطلب بيرجع بصنف واحد.
func _choose_dishes() -> Array[String]:
	var out: Array[String] = []
	var want := max_dishes()
	var guard := 0
	while out.size() < want and guard < 12:
		guard += 1
		var pick := _choose_recipe()
		if pick.is_empty():
			break
		if out.has(pick):
			continue
		out.append(pick)
	return out

func _choose_recipe() -> String:
	var budget := int(archetype.get("budget", 50))
	var prefer: Array = archetype.get("prefer", [])
	var candidates: Array[String] = []
	for rid in Data.recipes_unlocked(GameState.level):
		var recipe := Data.recipe(rid)
		if int(recipe.get("sell_price", 0)) > budget:
			continue
		if cafe != null and not cafe.has_station_for(String(recipe.get("station", ""))):
			continue
		candidates.append(rid)
	if candidates.is_empty():
		return ""
	# الأكل الجاهز على الكاونتر بيتباع الأول — زي ما الزبون بيختار من المعروض.
	var in_stock: Array[String] = []
	for rid in candidates:
		if GameState.ready_count(rid) > 0:
			in_stock.append(rid)
	if not in_stock.is_empty() and rng.randf() < 0.85:
		return in_stock[rng.randi_range(0, in_stock.size() - 1)]
	var preferred: Array[String] = []
	for rid in candidates:
		if prefer.has(String(Data.recipe(rid).get("category", ""))):
			preferred.append(rid)
	var pool: Array[String] = preferred if not preferred.is_empty() and rng.randf() < 0.75 else candidates
	return pool[rng.randi_range(0, pool.size() - 1)]

func _tick_waiting(delta: float) -> void:
	wait_elapsed += delta
	if wait_elapsed >= Staff.service_delay() and serve_from_inventory():
		return
	patience_left -= delta
	if patience_left <= 0.0:
		GameState.add_stat("customers_angry", 1)
		GameState.session_lost += 1
		EventBus.notify.emit(L.t("customer_angry"), "error")
		_leave(false)

## يخدم الزبون من الأكل الجاهز (الزبون نفسه أو الجرسون). بيرجع true لو اتخدم.
func serve_from_inventory() -> bool:
	var recipe_id := String(order.get("recipe_id", ""))
	if recipe_id.is_empty():
		return false
	if not GameState.take_ready_meal(recipe_id):
		return false
	var served := int(order.get("served", 0)) + 1
	order["served"] = served
	EventBus.order_served.emit(order)
	var dishes: Array = order.get("dishes", [recipe_id])
	if served < dishes.size():
		# لسه فاضل أطباق: بنقدّم الطبق اللي بعده والزبون يفضل مستني بدل ما ياكل
		var next_id := String(dishes[served])
		order["recipe_id"] = next_id
		order["category"] = String(Data.recipe(next_id).get("category", ""))
		claimed_by = -1
		wait_elapsed = 0.0
		# الصبر بيرجع جزء منه مع كل طبق بيتقدم — الطلب الكبير مش عقوبة
		patience_left = maxf(patience_left, patience_total * 0.35)
		_refresh_wait_bubble()
		return true
	eat_left = float(Data.recipe(recipe_id).get("eat_time", 8.0))
	var ratio := clampf(patience_left / maxf(patience_total, 0.1), 0.0, 1.0)
	satisfaction = roundf(100.0 * ratio * Staff.cleanliness_factor())
	GameState.add_stat("satisfaction_sum", int(satisfaction))
	Reviews.add_from_satisfaction(satisfaction, recipe_id)
	claimed_by = -1
	wait_elapsed = 0.0
	_set_state(State.EATING)
	_show_dish(recipe_id)
	return true

## نص الفقاعة وقت الانتظار: الطلب اللي فيه أكتر من صنف بيقول فاضل منه كام.
func _refresh_wait_bubble() -> void:
	var dishes: Array = order.get("dishes", [])
	var total := dishes.size()
	if total > 1:
		bubble_text = L.t("customer_waiting_more", {
			"served": L.num(int(order.get("served", 0))),
			"total": L.num(total)})
	else:
		bubble_text = L.t("customer_waiting")

## الجرسون بيحجز الزبون قبل ما يمشي ناحيته (زبون واحد لجرسون واحد).
func claim_staff(staff_uid: int) -> bool:
	if claimed_by != -1 and claimed_by != staff_uid:
		return false
	claimed_by = staff_uid
	return true

func release_claim(staff_uid: int) -> void:
	if claimed_by == staff_uid:
		claimed_by = -1

func _pay() -> void:
	if order.is_empty():
		return
	var price := int(order.get("price", 0))
	var tip := 0
	var tip_chance := clampf(float(archetype.get("tip_chance", 0.0)) + Staff.tip_chance_bonus(), 0.0, 0.95)
	if rng.randf() < tip_chance:
		tip = maxi(1, int(roundf(float(price) * 0.1 * Staff.tip_multiplier())))
	var tx := "order:%d" % int(order.get("uid", 0))
	Economy.award_once(tx, price + tip, 0, tx)
	GameState.add_stat("customers_served", 1)
	Staff.note_service_dirt()
	# كل طبق في الطلب بيتحسب لوحده (مشروبات/أكل + مبيعات + خبرة)، والفلوس مرة واحدة للفاتورة
	var paid_dishes: Array = order.get("dishes", [])
	if paid_dishes.is_empty() and not String(order.get("recipe_id", "")).is_empty():
		paid_dishes = [order.get("recipe_id")]
	for rid in paid_dishes:
		var sold := Data.recipe(String(rid))
		var category := String(sold.get("category", ""))
		if category.begins_with("drinks"):
			GameState.add_stat("drinks_sold", 1)
		else:
			GameState.add_stat("meals_sold", 1)
		GameState.add_stat("recipe_sold:" + String(rid), 1)
		Progression.add_xp(int(sold.get("xp", 1)), "order")
	EventBus.order_paid.emit(order)
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(price + tip)}), "success")
	Audio.play_sfx("coin")

func _leave(happy: bool) -> void:
	_free_seat()
	EventBus.customer_left.emit(uid, happy)
	state = State.LEAVING
	target = cafe.get_door_position() if cafe != null else position
	if not happy:
		state = State.GONE
		queue_free()

func _finish() -> void:
	_free_seat()
	EventBus.customer_left.emit(uid, true)
	state = State.GONE
	queue_free()

func _free_seat() -> void:
	if seat != null:
		if seat.occupied_by == uid:
			seat.occupied_by = -1
		seat = null

## الطبق بيبان على الترابيزة وقت الأكل، وبيتشال لما يمشي.
func _show_dish(recipe_id: String) -> void:
	_hide_dish()
	var path := "res://assets/art/dishes/%s.png" % recipe_id
	if not ResourceLoader.exists(path):
		return
	dish = Sprite2D.new()
	dish.name = "Dish"
	dish.texture = load(path)
	dish.centered = true
	dish.position = Vector2(26, -46)
	dish.z_index = 1
	add_child(dish)

func _hide_dish() -> void:
	if dish != null and is_instance_valid(dish):
		dish.queue_free()
	dish = null
