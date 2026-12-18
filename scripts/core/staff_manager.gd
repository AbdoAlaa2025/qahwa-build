extends Node
## Staff — العمال: تعيين، ترقية، رواتب يومية، وتأثير حقيقي على الطبخ والخدمة والنضافة.
## كل الأرقام من data/staff/staff.json. مفيش تأثير «شكلي»: كل وظيفة بتغيّر رقم
## اللعب فعلًا، وكل تأثير ليه اختبار في tests/unit/test_staff.gd.

const SELF_SERVE_BASE := 1.6     # ثواني الخدمة الذاتية من غير جرسون
const MAX_CAPACITY_BONUS := 2    # أقصى زيادة في طابور المحطة
const DIRT_PER_CUSTOMER := 1.2   # نضافة بتقل مع كل زبون بيتخدم
const MIN_CLEANLINESS := 0.0
const MAX_CLEANLINESS := 100.0

var _clean_accum := 0.0

func _ready() -> void:
	EventBus.day_started.connect(_on_day_started)

func _process(delta: float) -> void:
	var rate := cleanliness_restore_per_sec()
	if rate <= 0.0 or GameState.cleanliness >= MAX_CLEANLINESS:
		return
	_clean_accum += rate * delta
	if _clean_accum >= 1.0:
		var whole := int(floor(_clean_accum))
		_clean_accum -= float(whole)
		GameState.cleanliness = minf(MAX_CLEANLINESS, GameState.cleanliness + float(whole))

# ------------------------------------------------------------------ data
func types() -> Array:
	return Data.staff_types

func type_def(type_id: String) -> Dictionary:
	return Data.staff_type(type_id)

func hired() -> Array:
	return GameState.staff

func find(uid: int) -> Dictionary:
	for s in GameState.staff:
		if int((s as Dictionary).get("uid", -1)) == uid:
			return s
	return {}

func count_of(job: String) -> int:
	var n := 0
	for s in GameState.staff:
		if String(type_def(String((s as Dictionary).get("type", ""))).get("job", "")) == job:
			n += 1
	return n

## مجموع قوة الوظيفة = مجموع (قوة المستوى × مستوى كل عامل).
func bonus_of(job: String) -> float:
	var total := 0.0
	for s in GameState.staff:
		var member: Dictionary = s
		var def := type_def(String(member.get("type", "")))
		if def.is_empty() or String(def.get("job", "")) != job:
			continue
		total += float(def.get("bonus_per_level", 0.0)) * float(int(member.get("level", 1)))
	return total

# --------------------------------------------------------------- effects
func prep_multiplier() -> float:
	return 1.0 / (1.0 + bonus_of("chef"))

func service_delay() -> float:
	return SELF_SERVE_BASE / (1.0 + bonus_of("waiter"))

func tip_multiplier() -> float:
	return 1.0 + bonus_of("cashier")

func tip_chance_bonus() -> float:
	return bonus_of("cashier") * 0.5

func cleanliness_restore_per_sec() -> float:
	return bonus_of("cleaner")

func station_capacity_bonus() -> int:
	return clampi(int(floor(bonus_of("helper"))), 0, MAX_CAPACITY_BONUS)

## النضافة بتحكم رضا الزبون بين ٦٠٪ و١٠٠٪.
func cleanliness_factor() -> float:
	var c := clampf(GameState.cleanliness / MAX_CLEANLINESS, 0.0, 1.0)
	return 0.6 + 0.4 * c

func note_service_dirt() -> void:
	GameState.cleanliness = maxf(MIN_CLEANLINESS, GameState.cleanliness - DIRT_PER_CUSTOMER)

# ----------------------------------------------------------- hire / fire
func can_hire(type_id: String) -> bool:
	var def := type_def(type_id)
	if def.is_empty():
		return false
	if GameState.level < int(def.get("unlock_level", 1)):
		return false
	return Economy.can_afford(int(def.get("hire_cost", 0)))

func hire(type_id: String) -> Dictionary:
	var def := type_def(type_id)
	if def.is_empty():
		return {}
	if GameState.level < int(def.get("unlock_level", 1)):
		EventBus.notify.emit(L.t("staff_locked_level", {"value": L.num(int(def.get("unlock_level", 1)))}), "error")
		return {}
	if not Economy.spend_gold(int(def.get("hire_cost", 0)), "hire:" + type_id):
		EventBus.notify.emit(L.t("staff_no_gold"), "error")
		return {}
	var member := {
		"uid": GameState.staff_next_uid,
		"type": type_id,
		"level": 1,
		"name": _pick_name(type_id),
	}
	GameState.staff_next_uid += 1
	GameState.staff.append(member)
	GameState.add_stat("staff_hired", 1)
	EventBus.notify.emit(L.t("staff_hired", {"name": String(member["name"])}), "success")
	EventBus.staff_changed.emit()
	return member

func fire(uid: int) -> bool:
	for i in GameState.staff.size():
		var member: Dictionary = GameState.staff[i]
		if int(member.get("uid", -1)) == uid:
			GameState.staff.remove_at(i)
			EventBus.notify.emit(L.t("staff_fired", {"name": String(member.get("name", ""))}), "info")
			EventBus.staff_changed.emit()
			return true
	return false

func upgrade_cost(uid: int) -> int:
	var member := find(uid)
	if member.is_empty():
		return 0
	var def := type_def(String(member.get("type", "")))
	var level := int(member.get("level", 1))
	return int(def.get("upgrade_cost", 0)) * level

func upgrade(uid: int) -> bool:
	var member := find(uid)
	if member.is_empty():
		return false
	var def := type_def(String(member.get("type", "")))
	var level := int(member.get("level", 1))
	if level >= int(def.get("max_level", 5)):
		EventBus.notify.emit(L.t("staff_max_level"), "info")
		return false
	var cost := int(def.get("upgrade_cost", 0)) * level
	if not Economy.spend_gold(cost, "staff_upgrade:%d" % uid):
		EventBus.notify.emit(L.t("staff_no_gold"), "error")
		return false
	member["level"] = level + 1
	GameState.add_stat("staff_upgraded", 1)
	EventBus.notify.emit(L.t("staff_upgraded", {"name": String(member.get("name", "")), "value": L.num(level + 1)}), "success")
	EventBus.staff_changed.emit()
	return true

# ---------------------------------------------------------------- wages
func daily_wages() -> int:
	var total := 0
	for s in GameState.staff:
		var def := type_def(String((s as Dictionary).get("type", "")))
		total += int(def.get("wage_per_day", 0))
	return total

## بتتصرف مرة واحدة في اليوم: اللي مش هيعرف ياخد راتبه بيمشي.
func charge_daily_wages(force: bool = false) -> Dictionary:
	var today := GameState.today_string()
	if not force and GameState.wage_date == today:
		return {"charged": false, "paid": 0, "quit": 0}
	GameState.wage_date = today
	var paid := 0
	var quit := 0
	var kept: Array = []
	for s in GameState.staff:
		var member: Dictionary = s
		var def := type_def(String(member.get("type", "")))
		var wage := int(def.get("wage_per_day", 0))
		if Economy.spend_gold(wage, "wages:%d" % int(member.get("uid", 0))):
			paid += wage
			kept.append(member)
		else:
			quit += 1
			EventBus.notify.emit(L.t("staff_quit_unpaid", {"name": String(member.get("name", ""))}), "error")
	GameState.staff = kept
	if paid > 0:
		EventBus.notify.emit(L.t("staff_wages_paid", {"value": L.money(paid)}), "info")
	if quit > 0 or paid > 0:
		EventBus.staff_changed.emit()
	return {"charged": true, "paid": paid, "quit": quit}

func _on_day_started(_date: String) -> void:
	charge_daily_wages()

# ---------------------------------------------------------------- names
func _pick_name(type_id: String) -> String:
	var pool: Array = Data.staff_names_ar if L.locale == "ar" else Data.staff_names_en
	if pool.is_empty():
		pool = Data.staff_names_ar
	if pool.is_empty():
		return type_id
	var seed_value := GameState.staff_next_uid * 37 + type_id.length() * 11
	return String(pool[absi(seed_value) % pool.size()])
