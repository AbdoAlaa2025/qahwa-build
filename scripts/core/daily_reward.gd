extends Node
## مكافأة اليوم: مبلغ بيتكبر على 7 أيام، والسلسلة بتتصفّر لو اللاعب فوّت يوم.
## Daily reward: a 7-day cycle that grows, and the streak resets if a day is missed.

const CONFIG_PATH := "res://data/daily_rewards.json"

var _items: Array = []

func _ready() -> void:
	load_config()

func load_config() -> void:
	_items = []
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		_items = (parsed as Dictionary).get("items", [])

func items() -> Array:
	if _items.is_empty():
		load_config()
	return _items

func is_open() -> bool:
	return not items().is_empty()

## هل النهاردة لسه مافيش استلام؟
func can_claim() -> bool:
	return is_open() and GameState.daily_claim_date != GameState.today_string()

## رقم اليوم في السلسلة لو استلمت دلوقتي (1..7).
func next_day() -> int:
	var n: int = items().size()
	if n <= 0:
		return 1
	var streak: int = GameState.daily_streak
	if GameState.daily_claim_date != _yesterday_string():
		streak = 0
	return (streak % n) + 1

## المكافأة اللي هتتاخد لو استلمت دلوقتي.
func today_reward() -> Dictionary:
	var list: Array = items()
	if list.is_empty():
		return {}
	var want: int = next_day()
	for e in list:
		var d: Dictionary = e
		if int(d.get("day", 0)) == want:
			return d
	return list[0]

## استلام: بيحوّل المكافأة للاعب، بيحدّث السلسلة والتاريخ، وبيرجّع تفاصيلها.
func claim() -> Dictionary:
	if not can_claim():
		return {"ok": false, "reason": "already_claimed"}
	var reward := today_reward()
	if reward.is_empty():
		return {"ok": false, "reason": "no_config"}
	var streak: int = GameState.daily_streak
	if GameState.daily_claim_date != _yesterday_string():
		streak = 0
	streak += 1
	GameState.daily_streak = streak
	GameState.daily_claim_date = GameState.today_string()
	var gold: int = int(reward.get("gold", 0))
	var gems: int = int(reward.get("gems", 0))
	if gold > 0:
		GameState.gold += gold
	if gems > 0:
		GameState.gems += gems
	GameState.add_stat("daily_rewards_claimed", 1)
	EventBus.notify.emit(L.t("daily_claimed", {"value": L.money(gold)}), "success")
	return {"ok": true, "day": int(reward.get("day", 1)), "gold": gold, "gems": gems, "streak": streak}

func _yesterday_string() -> String:
	var t: Dictionary = Time.get_datetime_dict_from_system()
	var unix := Time.get_unix_time_from_datetime_dict(t) - 86400.0
	var y: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix))
	return "%04d-%02d-%02d" % [int(y["year"]), int(y["month"]), int(y["day"])]
