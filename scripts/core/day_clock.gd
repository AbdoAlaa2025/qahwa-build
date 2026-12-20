extends Node
## DayClock — ساعة اللعبة والشيفت وساعات الزحمة.
## اليوم في القهوة بيبدأ ٨ الصبح والشيفت ٤ ساعات. الوقت بيمشي بسرعة معدّلة من الإعدادات،
## وساعات الزحمة الزباين بتيجي أسرع. كل حاجة من data/game_config.json، مفيش أرقام في الكود.

signal minute_changed(total_minute: int)
signal shift_started(day_number: int)
signal shift_ended(summary: Dictionary)

const DEFAULT_OPEN_MIN := 8 * 60
const DEFAULT_SHIFT_MINUTES := 240
const DEFAULT_SEC_PER_GAME_MIN := 0.5

var running: bool = false
var minute_of_day: int = DEFAULT_OPEN_MIN
var open_minute: int = DEFAULT_OPEN_MIN
var shift_minutes: int = DEFAULT_SHIFT_MINUTES
var sec_per_game_min: float = DEFAULT_SEC_PER_GAME_MIN
## [{"start": 720, "end": 840, "spawn_factor": 0.6}, ...]
var rush_windows: Array = []

var _acc: float = 0.0

func _ready() -> void:
	load_config(Data.config)
	set_process(false)

func load_config(cfg: Dictionary) -> void:
	open_minute = int(cfg.get("open_minute", DEFAULT_OPEN_MIN))
	shift_minutes = int(cfg.get("shift_minutes", DEFAULT_SHIFT_MINUTES))
	sec_per_game_min = maxf(0.05, float(cfg.get("sec_per_game_min", DEFAULT_SEC_PER_GAME_MIN)))
	rush_windows = []
	for w in (cfg.get("rush_windows", []) as Array):
		var d: Dictionary = w
		rush_windows.append({
			"start": _hhmm_to_min(String(d.get("start", "12:00"))),
			"end": _hhmm_to_min(String(d.get("end", "14:00"))),
			"spawn_factor": clampf(float(d.get("spawn_factor", 0.6)), 0.2, 1.0),
		})
	minute_of_day = open_minute

## بيبدأ شيفت جديد من أول اليوم.
func start_shift() -> void:
	GameState.reset_session()
	minute_of_day = open_minute
	_acc = 0.0
	running = true
	set_process(true)
	shift_started.emit(GameState.day_number)

func stop() -> void:
	running = false
	set_process(false)

func _process(delta: float) -> void:
	if not running:
		return
	_acc += delta
	while _acc >= sec_per_game_min:
		_acc -= sec_per_game_min
		advance(1)

## بيقدّم الوقت دقيقة دقيقة. لما الشيفت يخلص بيقف ويبعت الملخص.
func advance(minutes: int = 1) -> void:
	if not running:
		return
	for i in maxi(1, minutes):
		minute_of_day += 1
		minute_changed.emit(minute_of_day)
		if minute_of_day >= open_minute + shift_minutes:
			running = false
			set_process(false)
			shift_ended.emit(build_summary())
			return

func minutes_left() -> int:
	return maxi(0, open_minute + shift_minutes - minute_of_day)

## معامل سرعة الزباين دلوقتي: أقل من ١ يعني الزباين بتيجي أسرع.
func spawn_factor() -> float:
	var m := minute_of_day % (24 * 60)
	for w in rush_windows:
		var d: Dictionary = w
		var s := int(d["start"])
		var e := int(d["end"])
		var inside := (m >= s and m < e) if s <= e else (m >= s or m < e)
		if inside:
			return float(d["spawn_factor"])
	return 1.0

func is_rush() -> bool:
	return spawn_factor() < 1.0

## ملخص آخر الشيفت — بيتعرض في شاشة آخر اليوم.
func build_summary() -> Dictionary:
	var earned := int(GameState.session_earned)
	var spent := int(GameState.session_spent)
	return {
		"day": GameState.day_number,
		"earned": earned,
		"spent": spent,
		"net": earned - spent,
		"lost": int(GameState.session_lost),
		"orders_failed": int(GameState.session_orders_failed),
		"reviews": Reviews.count(),
		"rating": Reviews.average_text() if Reviews.count() > 0 else "",
	}

## «٨:٣٠ ص» — الأرقام عربية-هندية والاتجاه من التخطيط.
## الأرقام لوحدها: «٨:٠٥»
func clock_digits() -> String:
	var m := minute_of_day % (24 * 60)
	var h24 := m / 60
	var mm := m % 60
	var h12 := h24 % 12
	if h12 == 0:
		h12 = 12
	# الصفر اللي قبل الدقيقة عربي-هندي كمان: «٨:٠٥» مش «٨:0٥»
	var mm_text := ("٠" + L.num(mm)) if mm < 10 else L.num(mm)
	return L.num(h12) + ":" + mm_text

## «ص» أو «م» لوحدها — بتتحط في لافتة أصغر جنب الأرقام
func clock_suffix() -> String:
	var h24 := (minute_of_day % (24 * 60)) / 60
	return L.t("clock_am") if h24 < 12 else L.t("clock_pm")

func clock_text() -> String:
	return clock_digits() + " " + clock_suffix()

func _hhmm_to_min(s: String) -> int:
	var parts := s.split(":")
	if parts.size() < 2:
		return 0
	return int(parts[0]) * 60 + int(parts[1])
