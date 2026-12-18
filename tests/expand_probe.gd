extends Node2D
func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	print("LEVEL=", GameState.level)
	for e in Expand.expansions():
		var d: Dictionary = e
		var id := String(d.get("id", ""))
		print("ID=", id, " bought=", Expand.expansion_bought(id), " cost=", Expand.expansion_cost(id), " can=", Expand.can_buy(id), " unlock=", int(d.get("unlock_level", 1)))
	print("LOCKED_TXT=[", L.t("staff_locked_level", {"value": L.num(2)}), "]")
	print("PRICE_TXT=[", L.t("expansion_price_line", {"value": L.money(900)}), "]")
	print("OWNED_TXT=[", L.t("expansion_owned"), "]")
	print("BUY_TXT=[", L.t("buy_btn", {"value": L.money(900)}), "]")
	get_tree().quit(0)
