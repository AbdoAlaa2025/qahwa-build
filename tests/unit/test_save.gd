extends TestCase
## الحفظ: كتابة، تحميل، نسخة احتياطية، وملف تالف.
## Save/load: round trip, backup restore, and a corrupted file.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	GameState.gold = 777
	GameState.gems = 9
	GameState.level = 2
	GameState.xp = 75
	GameState.inventory["sugar"] = 42
	GameState.add_ready_meal("tea_plain", 2)
	GameState.placed.clear()
	GameState.add_placed_item("table_baladi", Vector2i(2, 3), 0)
	GameState.add_stat("customers_served", 4)
	var expected_gold := GameState.gold
	var expected_gems := GameState.gems
	truthy("save writes a file", SaveManager.save_game())
	truthy("save file exists", FileAccess.file_exists(SaveManager.SAVE_PATH))

	SaveManager.new_game()
	eq("fresh game gold is the starting value", GameState.gold, int(Data.config.get("starting_gold", 300)))
	truthy("load returns true", SaveManager.load_game())
	eq("load note is ok", SaveManager.last_load_note, "ok")
	eq("gold restored", GameState.gold, expected_gold)
	eq("gems restored", GameState.gems, expected_gems)
	eq("level restored", GameState.level, 2)
	eq("inventory restored", GameState.ingredient_count("sugar"), 42)
	eq("ready meals restored", GameState.ready_count("tea_plain"), 2)
	eq("placed items restored", GameState.placed.size(), 1)
	eq("stats restored", GameState.get_stat("customers_served"), 4)
	var placed: Dictionary = GameState.placed[0]
	eq("placed tile x restored", int(placed.get("tile_x", -1)), 2)
	eq("placed item id restored", String(placed.get("item_id", "")), "table_baladi")

	truthy("second save ok", SaveManager.save_game())
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{ this is not json ")
	f.close()
	truthy("load falls back to backup", SaveManager.load_game())
	eq("load note is backup", SaveManager.last_load_note, "backup")
	eq("gold restored from backup", GameState.gold, expected_gold)

	var f2 := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f2.store_string("broken")
	f2.close()
	var f3 := FileAccess.open(SaveManager.BACKUP_PATH, FileAccess.WRITE)
	f3.store_string("broken too")
	f3.close()
	truthy("corrupt save is refused", not SaveManager.load_game())
	eq("load note is corrupt", SaveManager.last_load_note, "corrupt")

	SaveManager.delete_save()
	truthy("delete removes the save", not FileAccess.file_exists(SaveManager.SAVE_PATH))
	truthy("no save after delete", not SaveManager.has_save())

	var save_src := FileAccess.get_file_as_string("res://scripts/core/save_manager.gd")
	truthy("save manager never touches the network",
		not save_src.contains("HTTPRequest") and not save_src.contains("http"))
	SaveManager.new_game()
	return results
