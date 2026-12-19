class_name OrderManager
extends Node
## الطلبات الخارجية: طلب بييجي بالتليفون، تقبله، تجهّز الأطباق، تسلّمه، وتاخد الفلوس.
## External orders: a phone order arrives, you accept it, the dishes must be ready
## before the deadline, then delivery pays out (with a tip if you were quick).
##
## الخطوة ١ من ٣: النموذج والمنطق + اختبارات. اللي جاي: لوحة في الـHUD، وعامل التوصيل
## اللي بيمشي بالطلب على الشارع.

const CONFIG_PATH := "res://data/orders/orders.json"

var pending: Array = []
var active: Array = []
var next_uid: int = 1
var rng := RandomNumberGenerator.new()
var _cfg: Dictionary = {}
var _kinds: Array = []

func _ready() -> void:
	rng.randomize()
	load_config()

func load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(CONFIG_PATH)) == OK and j.data is Dictionary:
		var items: Array = (j.data as Dictionary).get("items", [])
		if not items.is_empty():
			_kinds = items
			_cfg = items[0]

func config() -> Dictionary:
	if _cfg.is_empty():
		load_config()
	return _cfg

## المدة لحد ما طلب جديد ييجي (ثواني) — من الإعدادات.
func next_arrival_seconds() -> float:
	var cfg := config()
	return rng.randf_range(float(cfg.get("arrive_min_sec", 55)), float(cfg.get("arrive_max_sec", 120)))

func is_open() -> bool:
	return not _cfg.is_empty()

## بيختار نوع الطلب بالأوزان من بين الأنواع اللي مستوى اللاعب يسمح بيها.
func pick_kind() -> Dictionary:
	var pool: Array = []
	var total := 0.0
	for k in _kinds:
		var d: Dictionary = k
		if int(d.get("min_level", 1)) > GameState.level:
			continue
		pool.append(d)
		total += float(d.get("weight", 1))
	if pool.is_empty():
		return config()
	var roll := rng.randf() * total
	for k in pool:
		var d2: Dictionary = k
		roll -= float(d2.get("weight", 1))
		if roll <= 0.0:
			return d2
	return pool[pool.size() - 1]

## بيولّد طلب جديد من الأطباق المفتوحة عند اللاعب.
func offer() -> Dictionary:
	var cfg: Dictionary = pick_kind()
	if cfg.is_empty():
		return {}
	var pool: Array = Data.recipes_unlocked(GameState.level)
	if pool.is_empty():
		return {}
	var count: int = rng.randi_range(int(cfg.get("min_dishes", 1)), int(cfg.get("max_dishes", 3)))
	var dishes: Array = []
	for i in count:
		dishes.append(String(pool[rng.randi_range(0, pool.size() - 1)]))
	var order := {
		"uid": next_uid,
		"kind": String(cfg.get("kind", "delivery")),
		"kind_id": String(cfg.get("id", "")),
		"dishes": dishes,
		"pay": int(cfg.get("pay_per_dish", 16)) * count,
		"deadline_total": float(cfg.get("deadline_sec", 200)),
		"deadline_left": float(cfg.get("deadline_sec", 200)),
		"status": "pending",
	}
	next_uid += 1
	pending.append(order)
	return order

func find_order(uid: int) -> Dictionary:
	for o in pending + active:
		var d: Dictionary = o
		if int(d.get("uid", -1)) == uid:
			return d
	return {}

func accept(uid: int) -> bool:
	for i in pending.size():
		var d: Dictionary = pending[i]
		if int(d.get("uid", -1)) == uid:
			d["status"] = "active"
			pending.remove_at(i)
			active.append(d)
			EventBus.notify.emit(L.t("order_accepted", {}), "info")
			EventBus.order_accepted.emit(d)
			return true
	return false

func decline(uid: int) -> bool:
	for i in pending.size():
		var d: Dictionary = pending[i]
		if int(d.get("uid", -1)) == uid:
			pending.remove_at(i)
			return true
	return false

## هل كل أطباق الطلب موجودة جاهزة في المخزون؟
func can_deliver(uid: int) -> bool:
	var o := find_order(uid)
	if o.is_empty() or String(o.get("status", "")) != "active":
		return false
	for rid in (o.get("dishes", []) as Array):
		if GameState.ready_count(String(rid)) <= 0:
			return false
	return true

## تسليم: بيسحب الأطباق من الجاهز، بيدفع، وبيرجّع تفاصيل الدفع.
func deliver(uid: int) -> Dictionary:
	var o := find_order(uid)
	if o.is_empty():
		return {"ok": false, "reason": "no_order"}
	if String(o.get("status", "")) != "active":
		return {"ok": false, "reason": "not_active"}
	if not can_deliver(uid):
		return {"ok": false, "reason": "not_ready"}
	var dishes: Array = o.get("dishes", [])
	for rid in dishes:
		GameState.take_ready_meal(String(rid))
	var cfg := config()
	var base := int(o.get("pay", 0))
	var late: bool = float(o.get("deadline_left", 0.0)) <= 0.0
	var pay := base
	var tip := 0
	if late:
		pay = int(round(float(base) * (1.0 - float(cfg.get("late_penalty_ratio", 0.5)))))
	else:
		tip = int(round(float(base) * float(cfg.get("tip_ratio", 0.18))))
	pay += tip
	GameState.gold += pay
	GameState.add_stat("deliveries_done", 1)
	active.erase(o)
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(pay)}), "success")
	EventBus.order_delivered.emit(o)
	return {"ok": true, "pay": pay, "tip": tip, "late": late, "dishes": dishes}

## عقارب الوقت: الطلبات اللي بتخلص مدتها بتتشال والعقوبة بتبان.
func tick(delta: float) -> void:
	var i := pending.size() - 1
	while i >= 0:
		var d: Dictionary = pending[i]
		d["deadline_left"] = float(d.get("deadline_left", 0.0)) - delta
		if float(d["deadline_left"]) <= 0.0:
			pending.remove_at(i)
		i -= 1
	i = active.size() - 1
	while i >= 0:
		var a: Dictionary = active[i]
		a["deadline_left"] = float(a.get("deadline_left", 0.0)) - delta
		if float(a["deadline_left"]) <= 0.0:
			# الطلب ضاع: الزبون مشي، وده بيتحسب في ملخص الشيفت
			a["status"] = "failed"
			active.remove_at(i)
			GameState.session_orders_failed += 1
			GameState.add_stat("orders_failed", 1)
			EventBus.notify.emit(L.t("order_failed"), "error")
			# الطلب الضايع بيسيب أثر: تقييم نجمة واحدة بيتسجل في صفحة التقييمات
			Reviews.add(1, L.t("review_order_failed"))
			EventBus.order_failed.emit(a)
		i -= 1
