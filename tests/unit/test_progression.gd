extends TestCase
## المستويات: الخبرة بتفتح وصفات وأثاث، والمكافأة بتتصرف مرة واحدة.
## Progression: xp unlocks recipes and furniture, and rewards pay once.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	Missions.update_all()
	eq("starts at level 1", GameState.level, 1)
	truthy("koshary locked at level 1", not GameState.is_recipe_unlocked("koshary"))

	var gold_before := GameState.gold
	var need := Data.xp_total_for_level(2)
	Progression.add_xp(need, "test:xp")
	eq("level up to 2 at threshold", GameState.level, 2)
	truthy("koshary unlocked at level 2", GameState.is_recipe_unlocked("koshary"))
	truthy("wooden table unlocked at level 2", GameState.is_furniture_unlocked("table_wood"))
	var reward := int(Data.level_def(2).get("reward_gold", 0))
	var after_level_up := GameState.gold
	truthy("level 2 reward paid", after_level_up >= gold_before + reward,
		"gold=%d expected>=%d" % [after_level_up, gold_before + reward])

	Progression.add_xp(1, "test:xp")
	eq("no double reward on extra xp", GameState.gold, after_level_up)
	truthy("xp ratio between 0 and 1", Progression.ratio() >= 0.0 and Progression.ratio() <= 1.0)

	var gold_before_2 := GameState.gold
	Progression.add_xp(Data.xp_total_for_level(3), "test:xp")
	eq("level 3 reached", GameState.level, 3)
	truthy("level 3 reward paid", GameState.gold >= gold_before_2 + int(Data.level_def(3).get("reward_gold", 0)),
		"gold=%d" % GameState.gold)
	return results
