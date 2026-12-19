class_name SettingsPanel
extends PanelBase
## الإعدادات: اللغة، الصوت، الحفظ، ومسح التقدم.
## Settings: language, audio, save now, delete progress.

func build_content() -> void:
	var n := Reviews.count()
	var word := L.plural_ar(n, L.t("reviews_count_one"), L.t("reviews_count_two"),
		L.t("reviews_count_few"), L.t("reviews_count_many"))
	content.add_child(UITheme.label(L.t("reviews_average", {"value": Reviews.average_text()}), 21, UITheme.COL_GOLD))
	content.add_child(UITheme.label(L.t("reviews_count_line", {"value": word}), 18, UITheme.COL_MUTED))
	var rev := UITheme.button(L.t("settings_reviews_btn"), 56, 20)
	rev.pressed.connect(func() -> void: _open_reviews())
	content.add_child(rev)
	content.add_child(UITheme.spacer(8))

	content.add_child(UITheme.label(L.t("language"), 21, UITheme.COL_GOLD))
	var lang_row := UITheme.hbox(10)
	content.add_child(lang_row)
	var ar_btn := UITheme.button("العربية", 58, 21)
	ar_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ar_btn.pressed.connect(_set_locale.bind("ar"))
	lang_row.add_child(ar_btn)
	var en_btn := UITheme.button("English", 58, 21)
	en_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en_btn.pressed.connect(_set_locale.bind("en"))
	lang_row.add_child(en_btn)

	content.add_child(UITheme.label(L.t("music"), 21, UITheme.COL_GOLD))
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.step = 0.05
	music.value = float(GameState.settings.get("music", 0.7))
	music.custom_minimum_size = Vector2(0, 44)
	music.value_changed.connect(_on_music)
	content.add_child(music)

	content.add_child(UITheme.label(L.t("sfx"), 21, UITheme.COL_GOLD))
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.step = 0.05
	sfx.value = float(GameState.settings.get("sfx", 0.9))
	sfx.custom_minimum_size = Vector2(0, 44)
	sfx.value_changed.connect(_on_sfx)
	content.add_child(sfx)

	content.add_child(UITheme.spacer(10))
	var save_btn := UITheme.button(L.t("save_now"), 60, 21)
	save_btn.pressed.connect(_on_save)
	content.add_child(save_btn)

	var delete_btn := UITheme.button(L.t("delete_save"), 60, 21)
	delete_btn.pressed.connect(_on_delete)
	content.add_child(delete_btn)

	content.add_child(UITheme.spacer(10))
	content.add_child(UITheme.label(L.t("about_text"), 18, UITheme.COL_MUTED))
	content.add_child(UITheme.label(L.t("offline_note"), 18, UITheme.COL_GREEN))
	var version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	content.add_child(UITheme.label(L.t("version_label", {"value": L.num(version)}), 17, UITheme.COL_MUTED))

func _set_locale(code: String) -> void:
	L.set_locale(code)
	GameState.settings["locale"] = code
	SaveManager.save_game()
	EventBus.notify.emit(L.t("settings_saved"), "success")
	_refresh()
	# إعادة تحميل المشهد: الهيدر والرايل بيتبنوا مرة واحدة، فلازم يتبنوا باللغة الجديدة.
	get_tree().call_deferred("reload_current_scene")

func _on_music(value: float) -> void:
	GameState.settings["music"] = value
	Audio.set_music_volume(value)

func _on_sfx(value: float) -> void:
	GameState.settings["sfx"] = value
	Audio.set_sfx_volume(value)

func _on_save() -> void:
	if SaveManager.save_game():
		EventBus.notify.emit(L.t("saved_ok"), "success")
	else:
		EventBus.notify.emit(L.t("save_failed"), "error")

func _on_delete() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = L.t("delete_save_confirm")
	dialog.title = L.t("delete_save")
	# الترتيب: «إلغاء» الذهبي على اليمين، و«امسح» الأحمر على الشمال — أخطر زرار مايكونش تحت الإيد.
	dialog.ok_button_text = L.t("delete_confirm_yes")
	dialog.cancel_button_text = L.t("cancel")
	dialog.add_theme_stylebox_override("panel", UITheme.box(Color(0.12, 0.09, 0.06, 1.0), 18, 2, UITheme.COL_GOLD))
	dialog.get_label().add_theme_color_override("font_color", UITheme.COL_CREAM)
	dialog.get_label().add_theme_font_size_override("font_size", 20)
	dialog.add_theme_stylebox_override("embedded_border", UITheme.box(Color(0.12, 0.09, 0.06, 1.0), 18, 2, UITheme.COL_GOLD))
	dialog.add_theme_color_override("title_color", UITheme.COL_GOLD)
	dialog.add_theme_font_size_override("title_font_size", 20)
	dialog.min_size = Vector2i(560, 0)
	dialog.borderless = true
	var ok := dialog.get_ok_button()
	ok.add_theme_stylebox_override("normal", UITheme.box(Color(0.20, 0.08, 0.08, 1.0), 12, 2, UITheme.COL_RED))
	ok.add_theme_stylebox_override("hover", UITheme.box(Color(0.28, 0.10, 0.10, 1.0), 12, 2, UITheme.COL_RED))
	ok.add_theme_color_override("font_color", UITheme.COL_RED)
	ok.add_theme_color_override("font_hover_color", UITheme.COL_RED)
	UITheme.primary(dialog.get_cancel_button())
	# «إلغاء» أول عنصر = أقصى اليمين في واجهة عربية
	var bar := ok.get_parent()
	if bar:
		bar.move_child(dialog.get_cancel_button(), 0)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dialog.close_requested.connect(func() -> void: dim.queue_free())
	dialog.confirmed.connect(func() -> void: dim.queue_free())
	dialog.canceled.connect(func() -> void: dim.queue_free())
	dialog.confirmed.connect(func() -> void:
		SaveManager.delete_save()
		SaveManager.new_game()
		Router.goto_main_menu())
	add_child(dialog)
	dialog.popup_centered()


func _open_reviews() -> void:
	var hud := get_parent()
	while hud != null and not hud.has_method("open_panel"):
		hud = hud.get_parent()
	if hud != null:
		hud.open_panel("reviews")
