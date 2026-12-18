extends Node
## المرحلة التانية: عملية جديدة تمامًا، نحمّل الحفظ ونتأكد إن كل حاجة رجعت.
## Restart test, phase B: a fresh process loads the save and must match phase A.

func _ready() -> void:
	var raw := FileAccess.get_file_as_string("user://expect.json")
	var expected: Dictionary = JSON.parse_string(raw) if not raw.is_empty() else {}
	if expected.is_empty():
		print("PHASE_B: no expectations file")
		get_tree().quit(1)
		return
	var loaded := SaveManager.load_game()
	var checks := {
		"load_ok": loaded,
		"gold": GameState.gold == int(expected.get("gold", -1)),
		"xp": GameState.xp == int(expected.get("xp", -1)),
		"level": GameState.level == int(expected.get("level", -1)),
		"customers_served": GameState.get_stat("customers_served") == int(expected.get("customers_served", -1)),
		"dishes_cooked": GameState.get_stat("dishes_cooked") == int(expected.get("dishes_cooked", -1)),
		"placed": GameState.placed.size() == int(expected.get("placed", -1)),
		"tea_cooked": GameState.get_stat("recipe_cooked:tea_plain") == int(expected.get("tea_cooked", -1)),
		"locale": L.locale == "ar",
	}
	var all_ok := true
	for key in checks:
		print("PHASE_B: %s = %s" % [key, str(checks[key])])
		if not bool(checks[key]):
			all_ok = false
	print("PHASE_B RESULT: %s" % ("PASS" if all_ok else "FAIL"))
	get_tree().quit(0 if all_ok else 1)
