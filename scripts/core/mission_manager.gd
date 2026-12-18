extends Node
## Missions — المهام بتتحدّث لوحدها من الإحصاءات. مفيش تحديث يدوي من الواجهة.
## Missions derive their progress from cumulative stats, so any gameplay event
## that bumps a stat updates every mission that watches it.

func _ready() -> void:
	EventBus.stat_changed.connect(_on_stat_changed)
	EventBus.level_changed.connect(_on_level_changed)

func reset_daily_if_needed() -> bool:
	var today := GameState.today_string()
	if GameState.daily_date == today:
		return false
	GameState.daily_date = today
	for m in Data.missions_of("daily"):
		var id := String((m as Dictionary).get("id", ""))
		var st: Dictionary = GameState.mission_state.get(id, {})
		st["status"] = "active"
		st["progress"] = 0
		st["baseline"] = GameState.get_stat(String((m as Dictionary).get("metric", "")))
		GameState.mission_state[id] = st
	update_all()
	EventBus.day_started.emit(today)
	return true

func _on_stat_changed(_key: String, _total: int, _delta: int) -> void:
	update_all()

func _on_level_changed(_level: int) -> void:
	update_all()

func update_all() -> void:
	for m in Data.missions:
		_refresh(m)

func _refresh(def: Dictionary) -> void:
	var id := String(def.get("id", ""))
	var st: Dictionary = GameState.mission_state.get(id, {})
	if st.is_empty():
		st = {"progress": 0, "baseline": 0, "status": "active"}
		GameState.mission_state[id] = st
	if String(st.get("status", "active")) == "completed":
		return
	if int(def.get("unlock_level", 1)) > GameState.level:
		return
	var metric := String(def.get("metric", ""))
	var total := GameState.level if metric == "level" else GameState.get_stat(metric)
	var baseline := int(st.get("baseline", 0))
	var target := int(def.get("target", 1))
	var progress := clampi(total - baseline, 0, target)
	if progress != int(st.get("progress", 0)):
		st["progress"] = progress
		EventBus.mission_progress.emit(id, progress, target)
	if progress >= target:
		_complete(id, def)

func _complete(id: String, def: Dictionary) -> void:
	var st: Dictionary = GameState.mission_state.get(id, {})
	if String(st.get("status", "")) == "completed":
		return
	st["status"] = "completed"
	st["progress"] = int(def.get("target", 1))
	GameState.mission_state[id] = st
	var reward: Dictionary = def.get("reward", {})
	var gold := int(reward.get("gold", 0))
	var gems := int(reward.get("gems", 0))
	var xp := int(reward.get("xp", 0))
	Economy.award_once("mission:" + id, gold, gems, "mission:" + id)
	if xp > 0:
		Progression.add_xp(xp, "mission:" + id)
	EventBus.mission_completed.emit(id)
	EventBus.notify.emit(L.t("mission_complete", {"name": L.name_of(def, "title")}), "success")

func progress_of(id: String) -> int:
	return int((GameState.mission_state.get(id, {}) as Dictionary).get("progress", 0))

func status_of(id: String) -> String:
	return String((GameState.mission_state.get(id, {}) as Dictionary).get("status", "active"))

func list(kind: String) -> Array:
	var out: Array = []
	for m in Data.missions_of(kind):
		var def: Dictionary = m
		var id := String(def.get("id", ""))
		var target := int(def.get("target", 1))
		out.append({
			"def": def,
			"id": id,
			"progress": progress_of(id),
			"target": target,
			"status": status_of(id),
			"unlocked": int(def.get("unlock_level", 1)) <= GameState.level,
		})
	return out

func active_count() -> int:
	var n := 0
	for m in Data.missions:
		var id := String((m as Dictionary).get("id", ""))
		if status_of(id) != "completed" and int((m as Dictionary).get("unlock_level", 1)) <= GameState.level:
			n += 1
	return n
