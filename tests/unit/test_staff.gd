extends TestCase
## العمال: تعيين، ترقية، رواتب يومية، وتأثير حقيقي على الطبخ والخدمة والسعة والنضافة.
## Staff: hiring, upgrades, daily wages, and effects that really change gameplay.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	GameState.level = 6
	GameState.gold = 5000

	# ---------------------------------------------------------- تعيين
	var before := GameState.staff.size()
	var waiter := Staff.hire("waiter")
	truthy("waiter hired", not waiter.is_empty())
	eq("team grew by one", GameState.staff.size(), before + 1)
	truthy("hire cost was charged", GameState.gold < 5000, "gold=%d" % GameState.gold)
	eq("new hire starts at level 1", int(waiter.get("level", 0)), 1)
	truthy("hire recorded in stats", GameState.get_stat("staff_hired") >= 1)

	# مستوى الفتح
	GameState.level = 1
	truthy("locked job cannot be hired", Staff.hire("cashier").is_empty())
	eq("locked hire did not join", GameState.staff.size(), before + 1)
	GameState.level = 6

	# مفيش فلوس
	var gold_saved := GameState.gold
	GameState.gold = 0
	truthy("no gold means no hire", Staff.hire("chef").is_empty())
	GameState.gold = gold_saved

	# ------------------------------------------------------- التأثيرات
	truthy("waiter cuts service time", Staff.service_delay() < Staff.SELF_SERVE_BASE,
		"delay=%f base=%f" % [Staff.service_delay(), Staff.SELF_SERVE_BASE])
	var chef := Staff.hire("chef")
	truthy("chef cuts prep time", Staff.prep_multiplier() < 1.0, "mult=%f" % Staff.prep_multiplier())
	Staff.hire("helper")
	eq("helper adds one station slot", Staff.station_capacity_bonus(), 1)
	Staff.hire("cashier")
	truthy("cashier raises tips", Staff.tip_multiplier() > 1.0, "mult=%f" % Staff.tip_multiplier())
	truthy("cashier raises tip chance", Staff.tip_chance_bonus() > 0.0)
	Staff.hire("cleaner")
	truthy("cleaner restores cleanliness", Staff.cleanliness_restore_per_sec() > 0.0)

	# --------------------------------------------------------- الترقية
	var chef_uid := int(chef.get("uid", 0))
	var mult_before := Staff.prep_multiplier()
	var cost := Staff.upgrade_cost(chef_uid)
	truthy("upgrade has a price", cost > 0)
	truthy("upgrade succeeded", Staff.upgrade(chef_uid))
	eq("level went up", int(Staff.find(chef_uid).get("level", 0)), 2)
	truthy("upgrade improved the effect", Staff.prep_multiplier() < mult_before,
		"before=%f after=%f" % [mult_before, Staff.prep_multiplier()])

	var chef_def := Staff.type_def("chef")
	for i in 10:
		GameState.gold = 5000
		Staff.upgrade(chef_uid)
	eq("level stops at max", int(Staff.find(chef_uid).get("level", 0)), int(chef_def.get("max_level", 5)))

	# --------------------------------------------------- الراتب اليومي
	GameState.wage_date = ""
	GameState.gold = 5000
	var wages := Staff.daily_wages()
	truthy("daily wages above zero", wages > 0, "wages=%d" % wages)
	var res := Staff.charge_daily_wages()
	eq("wages paid in full", int(res.get("paid", 0)), wages)
	var gold_after := GameState.gold
	var res2 := Staff.charge_daily_wages()
	truthy("second charge on the same day is skipped", not bool(res2.get("charged", true)))
	eq("gold untouched by the second charge", GameState.gold, gold_after)

	# الراتب اللي مش بيتدفع = العامل بيمشي
	GameState.wage_date = ""
	GameState.gold = 0
	var team_before := GameState.staff.size()
	var res3 := Staff.charge_daily_wages()
	eq("every unpaid worker quits", int(res3.get("quit", 0)), team_before)
	eq("team is empty after an unpaid day", GameState.staff.size(), 0)
	eq("wages reset to zero", Staff.daily_wages(), 0)

	# ------------------------------------- تأثير حقيقي على محطة الطبخ
	GameState.staff = []
	var recipe_id := ""
	for rid in Data.recipe_ids:
		if String(Data.recipe(rid).get("station", "")) == "stove":
			recipe_id = rid
			break
	truthy("found a stove recipe", not recipe_id.is_empty())
	GameState.unlock_recipe(recipe_id)
	for k in Data.recipe(recipe_id).get("ingredients", {}):
		GameState.add_ingredient(String(k), 60)

	var plain := Station.new()
	plain.setup("stove", 1)
	truthy("station starts the recipe", plain.start(recipe_id))
	var base_total := plain.active_total

	GameState.gold = 5000
	Staff.hire("chef")
	var with_chef := Station.new()
	with_chef.setup("stove", 2)
	truthy("second station starts the recipe", with_chef.start(recipe_id))
	truthy("chef really shortens the cook", with_chef.active_total < base_total,
		"base=%f chef=%f" % [base_total, with_chef.active_total])

	# سعة الطابور: المحطة مليانة، والمساعد بيفتح مكان
	var capacity: int = plain.capacity
	var started := 0
	while plain.busy_slots() < capacity and started < capacity + 2:
		if plain.start(recipe_id):
			started += 1
		else:
			break
	truthy("station is full", plain.busy_slots() >= capacity)
	truthy("full station refuses a new dish", not plain.can_start(recipe_id))
	GameState.gold = 5000
	Staff.hire("helper")
	truthy("helper opens a queue slot", plain.can_start(recipe_id))
	plain.free()
	with_chef.free()

	# ----------------------------------------- النضافة ورضا الزبون
	GameState.staff = []
	GameState.cleanliness = 100.0
	near("full cleanliness keeps satisfaction whole", Staff.cleanliness_factor(), 1.0, 0.01)
	GameState.cleanliness = 0.0
	near("no cleanliness caps satisfaction at 60%", Staff.cleanliness_factor(), 0.6, 0.01)
	GameState.cleanliness = 50.0
	Staff.note_service_dirt()
	truthy("serving a customer makes the floor dirtier", GameState.cleanliness < 50.0)
	GameState.gold = 5000
	Staff.hire("cleaner")
	var dirty := GameState.cleanliness
	Staff._process(3.0)
	truthy("cleaner restores cleanliness", GameState.cleanliness > dirty,
		"before=%f after=%f" % [dirty, GameState.cleanliness])

	# ------------------------------------------------ الحفظ والاستعادة
	GameState.gold = 5000
	GameState.staff = []
	Staff.hire("waiter")
	GameState.cleanliness = 72.0
	truthy("save wrote", SaveManager.save_game())
	truthy("load read", SaveManager.load_game())
	eq("team survives save/load", GameState.staff.size(), 1)
	eq("saved job type kept", String((GameState.staff[0] as Dictionary).get("type", "")), "waiter")
	near("cleanliness survives save/load", GameState.cleanliness, 72.0, 0.5)
	eq("wage date survives save/load", GameState.wage_date, GameState.today_string())
	return results
