extends TestCase
## تصدير واستيراد الحفظ: فحص الملف، النسخة، ونسخة الأمان قبل الكتابة فوق الحفظ.

func run() -> Array:
	SaveManager.new_game()
	GameState.gold = 500
	GameState.level = 7
	GameState.day_number = 3
	SaveManager.save_game()

	# الملف اللي بيتصدّر لازم يكون حفظ سليم بنفس المفاتيح
	var payload := SaveManager.build_payload()
	eq("payload has game id", String(payload.get("game", "")), "qahwet_el_masryeen")
	eq("payload has save_version", int(payload.get("save_version", 0)), GameState.SAVE_VERSION)
	truthy("payload has gold", payload.has("gold"), "")
	var exported := JSON.stringify(payload, "\t")
	truthy("exported text is not empty", exported.length() > 100, str(exported.length()))

	# فحص الملف الجاي من برّه
	eq("own save is ok", SaveManager.validate_dict(payload), "ok")
	var older := payload.duplicate(true)
	older["save_version"] = GameState.SAVE_VERSION - 1
	if GameState.SAVE_VERSION > 1:
		eq("older save detected", SaveManager.validate_dict(older), "older")
	else:
		eq("version 0 is corrupt", SaveManager.validate_dict(older), "corrupt")
	var newer := payload.duplicate(true)
	newer["save_version"] = GameState.SAVE_VERSION + 5
	eq("newer save detected", SaveManager.validate_dict(newer), "newer")
	var broken := payload.duplicate(true)
	broken.erase("gold")
	eq("missing keys is corrupt", SaveManager.validate_dict(broken), "corrupt")
	eq("empty is corrupt", SaveManager.validate_dict({}), "corrupt")

	# نفس الفحص من النص زي ما البانل بيعمل
	eq("inspect ok", String(SaveIO.inspect(exported)["kind"]), "ok")
	eq("inspect garbage", String(SaveIO.inspect("مش جيسون خالص")["kind"]), "corrupt")
	eq("inspect empty", String(SaveIO.inspect("")["kind"]), "corrupt")
	eq("inspect not ours", String(SaveIO.inspect("{\"game\":\"حاجة تانية\"}")["kind"]), "not_qahwa")
	eq("inspect level", int(SaveIO.inspect(exported)["level"]), 7)

	# استيراد ملف سليم: بياخد نسخة أمان الأول ويكتب فوق
	GameState.gold = 999
	GameState.level = 2
	SaveManager.save_game()
	var err := SaveManager.import_from_text(exported)
	eq("import ok", err, "")
	truthy("gold came from the imported file", GameState.gold >= 500 and GameState.gold != 999, str(GameState.gold))
	eq("level restored", GameState.level, 7)
	truthy("safety copy exists", FileAccess.file_exists("user://savegame.before-import.json"), "")
	var safety: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://savegame.before-import.json"))
	eq("safety copy holds the pre-import save", int((safety as Dictionary).get("gold", 0)), 999)

	# ملف تالف أو من نسخة أحدث: مفيش كتابة فوق الحفظ الحالي
	var before_gold := GameState.gold
	eq("corrupt import refused", SaveManager.import_from_text("مش جيسون"), "corrupt")
	eq("gold untouched after corrupt", GameState.gold, before_gold)
	var fut := payload.duplicate(true)
	fut["save_version"] = GameState.SAVE_VERSION + 5
	fut["gold"] = 1
	eq("newer import refused", SaveManager.import_from_text(JSON.stringify(fut)), "newer")
	eq("gold untouched after newer", GameState.gold, before_gold)

	# بعد كل ده الحفظ على القرص لازم يفتح تاني
	GameState.reset_new_game()
	truthy("save still loads", SaveManager.load_game(), SaveManager.last_error)
	truthy("loaded gold is not the overwritten one", GameState.gold >= 500 and GameState.gold != 999, str(GameState.gold))
	# المسح بياخد نسخة أمان الأول
	GameState.gold = 777
	SaveManager.save_game()
	SaveManager.delete_save()
	truthy("delete keeps a safety copy", FileAccess.file_exists("user://savegame.before-delete.json"), "")
	truthy("save itself is gone", not FileAccess.file_exists("user://savegame.json"), "")
	var keep: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://savegame.before-delete.json"))
	eq("safety copy holds the deleted save", int((keep as Dictionary).get("gold", 0)), 777)

	return results
