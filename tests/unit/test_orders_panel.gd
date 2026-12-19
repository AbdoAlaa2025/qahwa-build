extends TestCase
## لوحة الطلبات: قسمين (معروض/شغال)، أزرار قبول ورفض، وزرار التسليم بيتقفل
## لو الأطباق مش كلها جاهزة — والتسليم بيدفع وبيشيل الطلب من الشغال.
func _cards(panel: PanelBase) -> Array:
	var out: Array = []
	for c in panel.content.get_children():
		if c is PanelContainer:
			out.append(c)
	return out

func _buttons(node: Node) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c is Button:
			out.append(c)
		elif c is Container:
			out.append_array(_buttons(c))
	return out

func _labels(node: Node) -> Array:
	var out: Array = []
	for c in node.get_children():
		if c is Label:
			out.append(c)
		elif c is Container:
			out.append_array(_labels(c))
	return out

func run() -> Array:
	await host.get_tree().process_frame
	SaveManager.new_game()
	Orders.pending.clear()
	Orders.active.clear()

	var p := OrdersPanel.new()
	p.setup_panel("orders_title")
	host.add_child(p)
	await host.get_tree().process_frame
	p.open()
	await host.get_tree().process_frame

	truthy("panel opens", p.visible)
	eq("panel title comes from localization", p.title_label.text, L.t("orders_title"))
	eq("no cards while there are no orders", _cards(p).size(), 0)
	var empty_texts := ""
	for l in _labels(p):
		empty_texts += String(l.text) + "|"
	truthy("empty state says there is nothing offered", empty_texts.contains(L.t("orders_empty_offered")), empty_texts)
	truthy("empty state says there is nothing running", empty_texts.contains(L.t("orders_empty_active")), empty_texts)

	eq("one dish reads 1 طبق", L.count_noun(1, "dish"), "١ طبق")
	eq("two dishes reads the dual", L.count_noun(2, "dish"), "طبقين")
	eq("three dishes reads 3 أطباق", L.count_noun(3, "dish"), "٣ أطباق")
	eq("ten dishes reads 10 أطباق", L.count_noun(10, "dish"), "١٠ أطباق")
	eq("eleven dishes back to 11 طبق", L.count_noun(11, "dish"), "١١ طبق")

	var o := Orders.offer()
	var uid := int(o.get("uid", 0))
	p._refresh()
	await host.get_tree().process_frame
	var offered := _cards(p)
	eq("one offered card appears", offered.size(), 1)
	var ob := _buttons(offered[0])
	eq("offered card has accept + decline", ob.size(), 2)
	truthy("accept is enabled", not (ob[0] as Button).disabled)
	truthy("decline is enabled", not (ob[1] as Button).disabled)

	var dish_line := ""
	for l in _labels(offered[0]):
		dish_line += String(l.text) + "|"
	truthy("offered card lists its dishes", dish_line.contains(String(Data.recipe(String((o.get("dishes", []) as Array)[0])).get("name_ar", ""))), dish_line)

	p._on_accept(uid)
	await host.get_tree().process_frame
	eq("accept empties the offered list", Orders.pending.size(), 0)
	eq("accept moves the order to running", Orders.active.size(), 1)
	var active := _cards(p)
	eq("running card appears", active.size(), 1)
	var ab := _buttons(active[0])
	eq("running card has the deliver button", ab.size(), 1)
	truthy("deliver is disabled while dishes are missing", (ab[0] as Button).disabled)

	for rid in (o.get("dishes", []) as Array):
		GameState.add_ready_meal(String(rid), 1)
	p._refresh()
	await host.get_tree().process_frame
	ab = _buttons(_cards(p)[0])
	truthy("deliver unlocks when every dish is ready", not (ab[0] as Button).disabled)

	var gold_before: int = GameState.gold
	p._on_deliver(uid)
	await host.get_tree().process_frame
	eq("delivered order leaves the running list", Orders.active.size(), 0)
	truthy("delivery pays into gold", GameState.gold > gold_before, "gold %d -> %d" % [gold_before, GameState.gold])
	eq("no cards left after delivery", _cards(p).size(), 0)

	var o2 := Orders.offer()
	p._refresh()
	await host.get_tree().process_frame
	p._on_decline(int(o2.get("uid", 0)))
	await host.get_tree().process_frame
	eq("decline drops the offer", Orders.pending.size(), 0)
	eq("decline leaves nothing running", Orders.active.size(), 0)

	p.queue_free()
	await host.get_tree().process_frame
	return results
