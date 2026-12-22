class_name MissionsPanel
extends PanelBase
## المهام: رئيسية، يومية، وإنجازات — بنسبة تقدم ومكافأة.
## Missions: main, daily and achievements with progress and rewards.

func build_content() -> void:
	_daily_card()
	_section("missions_main", Missions.list("main"))
	content.add_child(UITheme.spacer(10))
	_section("missions_daily", Missions.list("daily"))
	content.add_child(UITheme.spacer(10))
	_section("missions_achievements", Missions.list("achievements"))

## مكافأة اليوم: كارت فوق المهام، بيستلم مرة كل يوم بسلسلة 7 أيام.
func _daily_card() -> void:
	if not Daily.is_open():
		return
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UITheme.vbox(8)
	card.add_child(col)

	var head := UITheme.hbox(8)
	col.add_child(head)
	var title := UITheme.label(L.t("daily_title"), 21, UITheme.COL_TEXT_ACCENT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UITheme.label(L.t("daily_day_line", {"n": L.num(Daily.next_day())}), 18, UITheme.COL_MUTED))

	var reward := Daily.today_reward()
	var parts: Array = []
	if int(reward.get("gold", 0)) > 0:
		parts.append(L.money(int(reward.get("gold", 0))))
	if int(reward.get("gems", 0)) > 0:
		parts.append("%s ◆" % L.num(int(reward.get("gems", 0))))
	col.add_child(UITheme.label(" و".join(parts), 19, UITheme.COL_CREAM))

	if Daily.can_claim():
		var b := UITheme.primary(UITheme.button(L.t("daily_claim"), 56, 21))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_daily_claim)
		col.add_child(b)
	else:
		col.add_child(UITheme.label(L.t("daily_claimed_today"), 18, UITheme.COL_GREEN))

	content.add_child(card)
	content.add_child(UITheme.spacer(8))

func _on_daily_claim() -> void:
	Audio.play_sfx("coin")
	Daily.claim()
	_refresh()

func _section(title_key: String, rows: Array) -> void:
	content.add_child(UITheme.label(L.t(title_key), 24, UITheme.COL_TEXT_ACCENT))
	for row in rows:
		content.add_child(_mission_card(row))

func _mission_card(row: Dictionary) -> PanelContainer:
	var def: Dictionary = row.get("def", {})
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UITheme.vbox(6)
	card.add_child(col)

	var head := UITheme.hbox(8)
	col.add_child(head)

	var status := String(row.get("status", "active"))
	var color := UITheme.COL_CREAM
	if status == "completed":
		color = UITheme.COL_GREEN
	elif not bool(row.get("unlocked", true)):
		color = UITheme.COL_MUTED
	var title := UITheme.label(L.name_of(def, "title"), 21, color, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)

	if status == "completed":
		head.add_child(UITheme.label(L.t("done_label"), 18, UITheme.COL_GREEN))
	elif not bool(row.get("unlocked", true)):
		head.add_child(UITheme.label(L.t("unlock_level_label", {"value": L.num(int(def.get("unlock_level", 1)))}), 16, UITheme.COL_MUTED))

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = float(row.get("target", 1))
	bar.value = float(row.get("progress", 0))
	bar.show_percentage = false
	# التقدم أهم رقم في الكارت: جنب الشريط مش في الطرف التاني
	var bar_row := UITheme.hbox(10)
	col.add_child(bar_row)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(bar)

	var prog := UITheme.label(L.progress_text(int(row.get("progress", 0)), int(row.get("target", 1))), 19, UITheme.COL_CREAM)
	prog.custom_minimum_size = Vector2(90, 0)
	bar_row.add_child(prog)
	var foot := UITheme.hbox(10)
	col.add_child(foot)
	var reward: Dictionary = def.get("reward", {})
	var parts: Array[String] = []
	if int(reward.get("gold", 0)) > 0:
		parts.append(L.money(int(reward["gold"])))
	if int(reward.get("gems", 0)) > 0:
		parts.append("◆ " + L.num(int(reward["gems"])))
	if int(reward.get("xp", 0)) > 0:
		parts.append(L.count_noun(int(reward["xp"]), "xp"))
	if not parts.is_empty():
		var reward_label := UITheme.label(L.t("reward_label") + ": " + " و".join(parts), 17, UITheme.COL_TEXT_ACCENT, true)
		reward_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reward_label.size_flags_stretch_ratio = 1.0
		reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		foot.add_child(reward_label)
	return card
