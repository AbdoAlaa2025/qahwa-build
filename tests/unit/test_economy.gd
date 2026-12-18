extends TestCase
## اختبار الاقتصاد: مفيش فلوس بالسالب، مفيش دفع مكرر، وكل حركة لها سبب.
## Economy: no negative balance, no double payout, every move has a reason.

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	Missions.update_all()
	var start := GameState.gold

	truthy("spend fails when not affordable", not Economy.spend_gold(start + 1000, "test:overspend"))
	eq("gold unchanged after failed spend", GameState.gold, start)

	truthy("spend succeeds within balance", Economy.spend_gold(50, "test:buy"))
	eq("gold decreased by 50", GameState.gold, start - 50)

	Economy.add_gold(80, "order:test-1")
	eq("gold increased after earning", GameState.gold, start + 30)
	eq("gold_earned stat counts only earnings", GameState.get_stat("gold_earned"), 80)

	var before := GameState.gold
	truthy("first award_once pays", Economy.award_once("tx:dup-test", 25, 1, "order:tx-dup"))
	var after_first := GameState.gold
	truthy("second award_once with same id is ignored", not Economy.award_once("tx:dup-test", 25, 1, "order:tx-dup"))
	eq("duplicate payout did not change gold", GameState.gold, after_first)
	eq("award_once moved exactly 25", after_first - before, 25)

	Economy.add_gold(-500, "test:negative")
	eq("negative amounts are ignored", GameState.gold, after_first)

	truthy("ledger has entries", Economy.ledger.size() > 0)
	truthy("ledger entries carry a reason", String((Economy.ledger[Economy.ledger.size() - 1] as Dictionary).get("reason", "")) != "")
	return results
