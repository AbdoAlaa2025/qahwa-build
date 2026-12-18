extends Node
## Progression — الخبرة والمستويات. جدول المستويات كله من data/levels.json.
## XP, levels and their rewards; the table lives in data, not in code.

func add_xp(amount: int, reason: String = "") -> void:
	if amount <= 0:
		return
	GameState.xp += amount
	EventBus.xp_changed.emit(GameState.xp, xp_span_end())
	_check_level_up()

func xp_span_start() -> int:
	return Data.xp_total_for_level(GameState.level)

func xp_span_end() -> int:
	var next_level := GameState.level + 1
	if next_level > Data.max_level():
		return maxi(xp_span_start() + 1, GameState.xp)
	return Data.xp_total_for_level(next_level)

func xp_into_level() -> int:
	return maxi(0, GameState.xp - xp_span_start())

func level_span() -> int:
	return maxi(1, xp_span_end() - xp_span_start())

func ratio() -> float:
	return clampf(float(xp_into_level()) / float(level_span()), 0.0, 1.0)

func _check_level_up() -> void:
	var guard := 0
	while GameState.level < Data.max_level() and GameState.xp >= Data.xp_total_for_level(GameState.level + 1):
		GameState.level += 1
		_apply_level(GameState.level)
		guard += 1
		if guard > 64:
			break

func _apply_level(new_level: int) -> void:
	var def := Data.level_def(new_level)
	var reward_gold := int(def.get("reward_gold", 0))
	var reward_gems := int(def.get("reward_gems", 0))
	if reward_gold > 0:
		Economy.add_gold(reward_gold, "level_reward:%d" % new_level)
	if reward_gems > 0:
		Economy.add_gems(reward_gems, "level_reward:%d" % new_level)
	for rid in def.get("unlock_recipes", []):
		GameState.unlock_recipe(String(rid))
	for fid in def.get("unlock_furniture", []):
		GameState.unlock_furniture(String(fid))
	GameState.set_stat("level", new_level)
	EventBus.level_changed.emit(new_level)
	EventBus.xp_changed.emit(GameState.xp, xp_span_end())
	Audio.play_sfx("level_up")
	var title := String(def.get("title_ar", "")) if L.is_rtl() else String(def.get("title_ar", ""))
	EventBus.notify.emit(L.t("level_up_body", {"level": L.num(new_level), "title": title}), "level")
