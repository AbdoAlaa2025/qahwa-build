class_name InventoryPanel
extends PanelBase
## المخزون: كل مكوّن وكميته ووحدته.
## Inventory: every ingredient with its quantity and unit.

func build_content() -> void:
	var any := false
	for iid in Data.ingredient_ids:
		var qty := GameState.ingredient_count(iid)
		if qty <= 0:
			continue
		any = true
		var ing := Data.ingredient(iid)
		var card := PanelContainer.new()
		var row := UITheme.hbox(10)
		card.add_child(row)
		var name_label := UITheme.label(L.name_of(ing), 21, UITheme.COL_CREAM)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var qty_label := UITheme.label(L.unit_count(qty, ing), 20, UITheme.COL_TEXT_ACCENT)
		qty_label.custom_minimum_size = Vector2(150, 0)
		qty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(qty_label)
		content.add_child(card)

	if not any:
		content.add_child(UITheme.label(L.t("inventory_empty"), 20, UITheme.COL_MUTED))

	# counter_section: كاونترات العرض المتاحة وأنواعها
	content.add_child(UITheme.spacer(10))
	content.add_child(UITheme.label(L.t("counters_title"), 20, UITheme.COL_TEXT_ACCENT))
	var summary := Kitchen.display_summary()
	if summary.is_empty():
		content.add_child(UITheme.label(L.t("counters_none"), 18, UITheme.COL_TEXT_DANGER, true))
	for entry in summary:
		var row_c := UITheme.hbox(10)
		var cat_label := UITheme.label(L.t("category_" + String(entry["category"])), 19, UITheme.COL_CREAM)
		cat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_c.add_child(cat_label)
		var slots_label := UITheme.label("%s / %s" % [L.num(int(entry["used"])), L.num(int(entry["slots"]))], 19, UITheme.COL_TEXT_ACCENT)
		slots_label.custom_minimum_size = Vector2(150, 0)
		slots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_c.add_child(slots_label)
		content.add_child(row_c)

	content.add_child(UITheme.spacer(10))
	content.add_child(UITheme.label(L.t("ready_meals_title"), 20, UITheme.COL_TEXT_ACCENT))
	var ready_any := false
	for rid in GameState.ready_meals.keys():
		var qty := GameState.ready_count(String(rid))
		if qty <= 0:
			continue
		ready_any = true
		var recipe := Data.recipe(String(rid))
		var card2 := PanelContainer.new()
		var row2 := UITheme.hbox(10)
		card2.add_child(row2)
		var n2 := UITheme.label(L.name_of(recipe), 20, UITheme.COL_CREAM)
		n2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(n2)
		var qty2 := UITheme.label("%s" % L.num(qty), 20, UITheme.COL_TEXT_ACCENT)
		qty2.custom_minimum_size = Vector2(150, 0)
		qty2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row2.add_child(qty2)
		content.add_child(card2)
	if not ready_any:
		content.add_child(UITheme.label(L.t("nothing_ready"), 18, UITheme.COL_MUTED))
