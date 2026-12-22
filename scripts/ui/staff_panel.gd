class_name StaffPanel
extends PanelBase
## لوحة العمال: الفريق الحالي بالرواتب والمستويات، تعيين وترقية واستغناء.
## كل رقم معروض بيعدي على L.num عشان يطلع ٠١٢٣.

func build_content() -> void:
	var team := Staff.hired()
	var wages := Staff.daily_wages()
	content.add_child(UITheme.label(L.t("cleanliness_line", {"value": L.num(int(round(GameState.cleanliness)))}), 30, UITheme.COL_TEAL, true))
	content.add_child(UITheme.label(L.t("staff_clean_note"), 18, UITheme.COL_MUTED, true))

	if team.is_empty():
		# مفيش فريق: سطر الرواتب بـ٠ مش بيضيف حاجة، بنقوله بالكلام بدله
		content.add_child(UITheme.label(L.t("staff_empty"), 20, UITheme.COL_MUTED, true))
	else:
		# سطر لكل رقم: «٠ ج.م، عدد الفريق ٠» كانت بتتلخبط في العرض
		content.add_child(UITheme.label(L.t("staff_wages_line", {"value": L.money(wages)}), 22, UITheme.COL_MUTED, true))
		content.add_child(UITheme.label(L.t("staff_team_line", {"count": L.count_noun(team.size(), "worker")}), 22, UITheme.COL_MUTED, true))
		content.add_child(UITheme.label(L.t("staff_current"), 24, UITheme.COL_TEXT_ACCENT))
		for m in team:
			content.add_child(_hired_card(m))

	content.add_child(UITheme.label(L.t("staff_hire"), 24, UITheme.COL_TEXT_ACCENT))
	for d in Staff.types():
		content.add_child(_type_card(d))

func _portrait(path: String) -> TextureRect:
	var t := TextureRect.new()
	if ResourceLoader.exists(path):
		t.texture = load(path)
	t.custom_minimum_size = Vector2(58, 96)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _hired_card(member: Dictionary) -> Control:
	var def := Staff.type_def(String(member.get("type", "")))
	var card := PanelContainer.new()
	var row := UITheme.hbox(12)
	card.add_child(row)
	row.add_child(_portrait(String(def.get("sprite", ""))))

	var col := UITheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)

	var name_line := "%s، %s" % [String(member.get("name", "")), L.name_of(def)]
	col.add_child(UITheme.label(name_line, 21, UITheme.COL_CREAM))
	col.add_child(UITheme.label(L.t("staff_level_line", {"value": L.num(int(member.get("level", 1)))}) + " / " + L.num(int(def.get("max_level", 5))), 18, UITheme.COL_MUTED))
	col.add_child(UITheme.label(L.t("staff_wage_line", {"value": L.money(int(def.get("wage_per_day", 0)))}), 21, UITheme.COL_MUTED))
	col.add_child(UITheme.label(_effect_text(def), 18, UITheme.COL_TEAL))

	var buttons := UITheme.vbox(6)
	buttons.custom_minimum_size = Vector2(190, 0)
	row.add_child(buttons)

	var uid := int(member.get("uid", 0))
	var level := int(member.get("level", 1))
	var max_level := int(def.get("max_level", 5))
	var up := UITheme.button(L.t("staff_upgrade_btn", {"value": L.money(Staff.upgrade_cost(uid))}), 52, 18)
	up.disabled = level >= max_level
	up.pressed.connect(func() -> void:
		Audio.play_sfx("click")
		if Staff.upgrade(uid):
			_refresh())
	buttons.add_child(up)

	var out := UITheme.button(L.t("staff_fire_btn"), 52, 18)
	out.pressed.connect(func() -> void:
		Audio.play_sfx("click")
		if Staff.fire(uid):
			_refresh())
	buttons.add_child(out)
	return card

func _type_card(def: Dictionary) -> Control:
	var card := PanelContainer.new()
	var row := UITheme.hbox(12)
	card.add_child(row)
	row.add_child(_portrait(String(def.get("sprite", ""))))

	var col := UITheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UITheme.label(L.name_of(def), 21, UITheme.COL_CREAM))
	col.add_child(UITheme.label(L.t("staff_desc_" + String(def.get("id", "")), {}), 18, UITheme.COL_MUTED, true))
	col.add_child(UITheme.label(L.t("staff_wage_line", {"value": L.money(int(def.get("wage_per_day", 0)))}), 21, UITheme.COL_MUTED))
	col.add_child(UITheme.label(_effect_text(def), 18, UITheme.COL_TEAL))

	var col2 := UITheme.vbox(6)
	col2.custom_minimum_size = Vector2(190, 0)
	row.add_child(col2)

	var type_id := String(def.get("id", ""))
	var unlock := int(def.get("unlock_level", 1))
	if GameState.level < unlock:
		col2.add_child(UITheme.label(L.t("staff_locked_level", {"value": L.num(unlock)}), 18, UITheme.COL_TEXT_DANGER))
	else:
		var hire := UITheme.button(L.t("staff_hire_btn", {"value": L.money(int(def.get("hire_cost", 0)))}), 56, 19)
		hire.disabled = not Economy.can_afford(int(def.get("hire_cost", 0)))
		hire.pressed.connect(func() -> void:
			Audio.play_sfx("click")
			if not Staff.hire(type_id).is_empty():
				_refresh())
		col2.add_child(hire)
	return card

## نص التأثير الحالي بكل الأرقام من النظام نفسه (مش نص ثابت).
func _effect_text(def: Dictionary) -> String:
	var job := String(def.get("job", ""))
	match job:
		"chef":
			return L.t("staff_effect_chef", {"value": L.num(snappedf(Staff.prep_multiplier(), 0.01))})
		"waiter":
			return L.t("staff_effect_waiter", {"value": L.num(snappedf(Staff.service_delay(), 0.01))})
		"cashier":
			return L.t("staff_effect_cashier", {"value": L.num(int(roundf((Staff.tip_multiplier() - 1.0) * 100.0)))})
		"cleaner":
			return L.t("staff_effect_cleaner", {"value": L.num(snappedf(Staff.cleanliness_restore_per_sec(), 0.1))})
		"helper":
			return L.t("staff_effect_helper", {"value": L.num(Staff.station_capacity_bonus())})
	return L.t("staff_effect_none")
