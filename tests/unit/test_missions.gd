extends TestCase
## المهام: بتتحدث لوحدها من الإحصاءات، والمكافأة بتتصرف مرة واحدة بس.
## Missions: progress follows stats automatically, reward pays exactly once.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	Missions.update_all()
	eq("first tea mission starts at 0", Missions.progress_of("m_first_tea"), 0)
	eq("first tea mission active", Missions.status_of("m_first_tea"), "active")

	var gold_before := GameState.gold
	GameState.note_recipe_cooked("tea_plain")
	eq("progress follows the stat", Missions.progress_of("m_first_tea"), 1)
	eq("mission completed", Missions.status_of("m_first_tea"), "completed")
	var reward := int((Data.missions[0] as Dictionary).get("reward", {}).get("gold", 0))
	truthy("reward paid", GameState.gold >= gold_before + reward, "gold=%d" % GameState.gold)

	var gold_after := GameState.gold
	Missions.update_all()
	Missions.update_all()
	eq("no double reward on repeated updates", GameState.gold, gold_after)

	# مهمة الزبون
	GameState.add_stat("customers_served", 1)
	eq("customer mission completed", Missions.status_of("m_first_customer"), "completed")

	# الإنجازات
	eq("achievement progress tracks sales", Missions.progress_of("a_first_sale"), 0)
	GameState.add_stat("meals_sold", 1)
	eq("achievement completed on first sale", Missions.status_of("a_first_sale"), "completed")

	var daily := Missions.list("daily")
	truthy("daily missions listed", daily.size() == 4, "count=%d" % daily.size())
	var all_rows := Missions.list("main")
	truthy("main missions listed with progress fields", all_rows.size() == 5 and (all_rows[0] as Dictionary).has("target"))
	return results
