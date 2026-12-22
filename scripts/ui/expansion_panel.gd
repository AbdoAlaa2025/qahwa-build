class_name ExpansionPanel
extends PanelBase
## لوحة التوسعة: تقييم المكان، توسعة القهوة، الأرضيات، ومخزن الأثاث.

func build_content() -> void:
	var r := Expand.rating()
	content.add_child(UITheme.label(L.t("rating_line", {
		"value": L.num(int(r["rating"])),
		"beauty": L.pct(int(round(clampf(float(r["beauty"]) / 120.0, 0.0, 1.0) * 100.0))),
		"comfort": L.pct(int(round(clampf(float(r["comfort"]) / 20.0, 0.0, 1.0) * 100.0))),
		"capacity": L.pct(int(round(clampf(float(r["capacity"]) / 8.0, 0.0, 1.0) * 100.0))),
	}), 30, UITheme.COL_TEAL, true))
	content.add_child(UITheme.label(L.t("size_line", {
		"w": L.num(GameState.grid_w), "h": L.num(GameState.grid_h)}), 21, UITheme.COL_MUTED))
	content.add_child(UITheme.label(L.t("rating_note"), 17, UITheme.COL_MUTED, true))

	# ------------------------------------------------------ التوسعات
	content.add_child(UITheme.label(L.t("expansions_title"), 24, UITheme.COL_TEXT_ACCENT))
	# مقاس الأساس اللي بنحسب منه الزيادة: شبكة اللعب قبل أي توسعة
	var prev_w := int(Data.config.get("grid_width", 11))
	var prev_h := int(Data.config.get("grid_height", 10))
	for entry in Expand.expansions():
		var def: Dictionary = entry
		var id := String(def.get("id", ""))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_box())
		var row := UITheme.hbox(12)
		card.add_child(row)
		var col := UITheme.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UITheme.spacer(2))
		col.add_child(UITheme.label(L.name_of(def), 21, UITheme.COL_CREAM))
		col.add_child(UITheme.label(L.t("expansion_desc_" + id), 18, UITheme.COL_MUTED, true))
		var size: Array = def.get("size", [0, 0])
		col.add_child(UITheme.label(L.t("expansion_size_line", {
			"w": L.num(int(size[0])), "h": L.num(int(size[1]))}), 18, UITheme.COL_MUTED))
		var gain_w := int(size[0]) - prev_w if size.size() > 0 else 0
		var gain_h := int(size[1]) - prev_h if size.size() > 1 else 0
		col.add_child(UITheme.label(L.t("expansion_gain_line", {
			"w": L.num(gain_w), "h": L.num(gain_h)}), 18, UITheme.COL_GREEN))
		prev_w = int(size[0]) if size.size() > 0 else prev_w
		prev_h = int(size[1]) if size.size() > 1 else prev_h

		# السعر والحالة تحت النص جوه الكارت، مش في صف جانبي — الصف الجانبي كان بيختفي.
		col.add_child(UITheme.label(L.t("expansion_price_line", {"value": L.money(int(def.get("price", 0)))}), 19, UITheme.COL_TEXT_ACCENT))
		if Expand.expansion_bought(id):
			col.add_child(UITheme.label(L.t("expansion_owned"), 19, UITheme.COL_GREEN))
		elif GameState.level < int(def.get("unlock_level", 1)):
			col.add_child(UITheme.label(L.t("staff_locked_level", {
				"value": L.num(int(def.get("unlock_level", 1)))}), 19, UITheme.COL_TEXT_ACCENT))
		else:
			var buy := UITheme.button(L.t("buy_btn", {"value": L.money(Expand.expansion_cost(id))}), 56, 19)
			buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			buy.disabled = not Expand.can_buy(id)
			if not buy.disabled:
				UITheme.primary(buy)
			buy.pressed.connect(func() -> void:
				Audio.play_sfx("click")
				if Expand.buy(id):
					_refresh())
			col.add_child(buy)
		content.add_child(card)

	# ------------------------------------------------------ الأرضيات
	content.add_child(UITheme.label(L.t("floors_title"), 24, UITheme.COL_TEXT_ACCENT))
	for entry in Expand.floors():
		var fdef: Dictionary = entry
		var fid := String(fdef.get("id", ""))
		var card_f := PanelContainer.new()
		card_f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var frow := UITheme.hbox(12)
		card_f.add_child(frow)
		var fcol := UITheme.vbox(6)
		fcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frow.add_child(fcol)
		fcol.add_child(UITheme.label(L.name_of(fdef), 20, UITheme.COL_CREAM))
		var fcost := Expand.floor_cost(fid)
		fcol.add_child(UITheme.label(
			L.t("floor_price_line", {"value": L.money(fcost)}) if fcost > 0 else L.t("floor_free_line"),
			18, UITheme.COL_TEXT_ACCENT))
		if fid == Expand.current_floor():
			fcol.add_child(UITheme.label(L.t("floor_current"), 18, UITheme.COL_GREEN))
		elif GameState.level < int(fdef.get("unlock_level", 1)):
			fcol.add_child(UITheme.label(L.t("staff_locked_level", {
				"value": L.num(int(fdef.get("unlock_level", 1)))}), 18, UITheme.COL_TEXT_ACCENT))
		else:
			var text := L.t("floor_apply_free") if fcost <= 0 else L.t("buy_btn", {"value": L.money(fcost)})
			var fbtn := UITheme.button(text, 50, 18)
			fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fbtn.disabled = not Expand.can_set_floor(fid)
			if not fbtn.disabled:
				UITheme.primary(fbtn)
			fbtn.pressed.connect(func() -> void:
				Audio.play_sfx("click")
				if Expand.set_floor(fid):
					_refresh())
			fcol.add_child(fbtn)
		var tex := String(fdef.get("texture", ""))
		if not tex.is_empty() and ResourceLoader.exists(tex):
			var prev := TextureRect.new()
			prev.texture = load(tex)
			prev.custom_minimum_size = Vector2(84, 84)
			prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var holder := PanelContainer.new()
			holder.add_theme_stylebox_override("panel", UITheme.box(Color(0.10, 0.08, 0.06, 1.0), 8, 2, UITheme.COL_GOLD_DARK))
			holder.add_child(prev)
			frow.add_child(holder)
		content.add_child(card_f)

	# -------------------------------------------------- مخزن الأثاث
	content.add_child(UITheme.label(L.t("storage_title"), 24, UITheme.COL_TEXT_ACCENT))
	var stored := Expand.stored_items()
	if stored.is_empty():
		content.add_child(UITheme.label(L.t("storage_empty"), 18, UITheme.COL_MUTED, true))
	else:
		for i in stored.size():
			var entry: Dictionary = stored[i]
			var srow := UITheme.hbox(12)
			var name_label := UITheme.label(L.name_of(Data.furniture_item(String(entry.get("item_id", "")))), 20, UITheme.COL_CREAM)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			srow.add_child(name_label)
			var idx := i
			var place := UITheme.button(L.t("storage_place"), 50, 18)
			place.pressed.connect(func() -> void:
				Audio.play_sfx("click")
				if Expand.place_from_storage(idx):
					_refresh())
			srow.add_child(place)
			content.add_child(srow)

## ستايل كارت التوسعة: هامش داخلي كامل من فوق عشان عنوان الكارت ما يتقصّش.
func _card_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.COL_PANEL_LIGHT
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = UITheme.COL_GOLD_DARK
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb
