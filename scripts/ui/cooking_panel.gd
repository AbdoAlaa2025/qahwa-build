class_name CookingPanel
extends PanelBase
## نافذة الطبخ: بتفتح لما تدوس على موقد أو آلة مشروبات.
## Cooking panel for one station: pick a recipe, watch the timer, collect.

var station: Station = null
var status_label: Label = null
var progress: ProgressBar = null
var progress_label: Label = null
var collect_button: Button = null
var rows: Array = []

func build_content() -> void:
	if station == null:
		return
	var eq := Data.equipment_def(station.station_type)
	if title_label != null and not eq.is_empty():
		title_label.text = L.name_of(eq)
	content.add_child(UITheme.label(station.status_text(), 19, UITheme.COL_TEXT_ACCENT))
	progress_label = UITheme.label(L.t("progress_label", {"value": L.num(0)}), 17, UITheme.COL_MUTED)
	content.add_child(progress_label)
	progress = ProgressBar.new()
	progress.custom_minimum_size = Vector2(0, 18)
	progress.max_value = 100.0
	progress.show_percentage = false
	content.add_child(progress)

	collect_button = UITheme.button(L.t("collect_all"), 62, 21)
	collect_button.pressed.connect(_on_collect)
	content.add_child(collect_button)

	# تطوير المعدات: مستوى المحطة، السرعة، وزر التطوير
	var lvl := Kitchen.station_level(station.station_type)
	content.add_child(UITheme.label(L.t("kitchen_level_line", {
		"value": L.num(lvl), "max": L.num(Kitchen.max_level(station.station_type))}), 19, UITheme.COL_TEAL))
	content.add_child(UITheme.label(L.t("kitchen_speed_line", {
		"value": L.num(snappedf(Kitchen.speed_multiplier(station.station_type), 0.01))}), 18, UITheme.COL_MUTED))
	var up := UITheme.button(L.t("kitchen_upgrade_btn", {
		"value": L.money(Kitchen.upgrade_cost(station.station_type))}), 56, 19)
	up.disabled = not Kitchen.can_upgrade(station.station_type)
	up.pressed.connect(func() -> void:
		Audio.play_sfx("click")
		if Kitchen.upgrade(station.station_type):
			_refresh())
	content.add_child(up)

	content.add_child(UITheme.label(L.t("select_recipe"), 22, UITheme.COL_TEXT_ACCENT))
	rows.clear()
	for rid in Data.recipes_for_station(station.station_type):
		content.add_child(_recipe_row(rid))

func _recipe_row(recipe_id: String) -> PanelContainer:
	var recipe := Data.recipe(recipe_id)
	var card := PanelContainer.new()
	var row := UITheme.hbox(12)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(60, 60)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var icon_path := String(recipe.get("icon", ""))
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	row.add_child(icon)

	var col := UITheme.vbox(3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var unlocked := GameState.is_recipe_unlocked(recipe_id)
	col.add_child(UITheme.label(L.name_of(recipe), 21, UITheme.COL_CREAM if unlocked else UITheme.COL_MUTED))
	col.add_child(UITheme.label("%s: %s، %s: %s" % [L.t("price_label"), L.money(int(recipe.get("sell_price", 0))),
		L.t("prep_time_label"), L.seconds(int(recipe.get("prep_time", 0)))], 17, UITheme.COL_TEXT_ACCENT, true))

	var missing := GameState.missing_ingredients(recipe)
	if not unlocked:
		col.add_child(UITheme.label(L.t("unlock_level_label", {"value": L.num(int(recipe.get("unlock_level", 1)))}), 16, UITheme.COL_TEXT_DANGER))
	elif not missing.is_empty():
		var names: Array[String] = []
		for mid in missing:
			names.append(L.name_of(Data.ingredient(mid)))
		col.add_child(UITheme.label(L.t("missing_ingredients") + ": " + "، ".join(names), 16, UITheme.COL_TEXT_DANGER, true))

	var cook := UITheme.button(L.t("cook"), 58, 20)
	cook.custom_minimum_size = Vector2(120, 58)
	cook.disabled = not station.can_start(recipe_id)
	cook.pressed.connect(_on_cook.bind(recipe_id))
	row.add_child(cook)
	rows.append({"card": card, "button": cook, "recipe_id": recipe_id})
	return card

func _on_cook(recipe_id: String) -> void:
	if station.start(recipe_id):
		Audio.play_sfx("click")
	else:
		Audio.play_sfx("error")
		EventBus.notify.emit(L.t("toast_not_enough_ingredients"), "error")
	_refresh()

func _on_collect() -> void:
	var n := station.collect_all()
	if n > 0:
		Audio.play_sfx("coin")
		EventBus.notify.emit(L.t("ready_count", {"value": L.num(n)}), "success")
	_refresh()

func _process(_delta: float) -> void:
	if not visible or station == null or progress == null:
		return
	progress.value = station.progress_ratio() * 100.0
	if progress_label != null:
		progress_label.text = L.t("progress_label", {"value": L.num(int(round(progress.value)))})
	if collect_button != null:
		collect_button.disabled = station.ready_meals.is_empty()
		collect_button.text = L.t("collect_all") + "  (" + L.num(station.ready_meals.size()) + ")"
	for row in rows:
		var r: Dictionary = row
		var btn: Button = r["button"]
		btn.disabled = not station.can_start(String(r["recipe_id"]))
