extends Control
## الشاشة الرئيسية: اسم اللعبة، الشعار، وبداية اللعب أو الاستمرار.
## Main menu: title, slogan, continue / new game, settings.

var status_label: Label = null
var settings_panel: SettingsPanel = null
var update_panel: UpdatePanel = null

func _ready() -> void:
	# مرة واحدة عند فتح اللعبة: نظبّط فحص التحديث في الخلفية (أندرويد بس)
	AndroidBridge.schedule_update_check()
	AndroidBridge.ensure_notification_permission(self)
	Audio.play_music("cafe")
	theme = UITheme.build()
	layout_direction = L.layout_direction()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)

	var col := UITheme.vbox(18)
	margin.add_child(col)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/ui/logo.png")
	logo.custom_minimum_size = Vector2(0, 260)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(logo)

	var title := UITheme.label(L.t("app_title"), 52, UITheme.COL_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var slogan := UITheme.label(L.t("slogan"), 24, UITheme.COL_CREAM)
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(slogan)

	status_label = UITheme.label("", 20, UITheme.COL_MUTED)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(status_label)

	col.add_child(UITheme.spacer(20))

	if SaveManager.has_save():
		var cont := UITheme.button(L.t("continue_game"), 74, 26)
		cont.pressed.connect(_on_continue)
		col.add_child(cont)

	var new_btn := UITheme.button(L.t("new_game"), 74, 26)
	new_btn.pressed.connect(_on_new_game)
	col.add_child(new_btn)

	var settings_btn := UITheme.button(L.t("settings"), 66, 22)
	settings_btn.pressed.connect(_on_settings)
	col.add_child(settings_btn)

	col.add_child(UITheme.spacer(10))
	var offline := UITheme.label(L.t("offline_note"), 18, UITheme.COL_GREEN)
	offline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(offline)

	var version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	var ver := UITheme.label(L.t("version_label", {"value": L.num(version)}), 16, UITheme.COL_MUTED)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ver)

	_refresh_status()

	# فحص تحديث صامت: لو مفيش نت أو مفيش مانيفست، مفيش أي حاجة بتظهر
	Updater.update_found.connect(_on_update_found)
	Updater.check_for_update()

func _refresh_status() -> void:
	if SaveManager.has_save():
		status_label.text = "%s، %s" % [L.level_label(GameState.level), L.money(GameState.gold)]
	else:
		status_label.text = ""

func _on_continue() -> void:
	Audio.play_sfx("click")
	if SaveManager.load_game():
		if SaveManager.last_load_note == "backup":
			EventBus.notify.emit(L.t("corrupt_save_recovered"), "error")
		Router.goto_cafe()
	else:
		SaveManager.new_game()
		Router.goto_cafe()

func _on_new_game() -> void:
	Audio.play_sfx("click")
	if SaveManager.has_save():
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = L.t("delete_save_confirm", {
			"level": L.num(str(GameState.level)),
			"gold": L.num(str(GameState.gold)),
			"day": L.num(str(GameState.day_number)),
		})
		dialog.title = L.t("new_game")
		dialog.confirmed.connect(func() -> void:
			SaveManager.delete_save()
			SaveManager.new_game()
			Router.goto_cafe())
		add_child(dialog)
		dialog.popup_centered()
		return
	SaveManager.new_game()
	Router.goto_cafe()

func _on_update_found(info: Dictionary) -> void:
	if update_panel == null:
		update_panel = UpdatePanel.new()
		update_panel.setup_update(info)
		add_child(update_panel)
	update_panel.open()

func _on_settings() -> void:
	Audio.play_sfx("click")
	if settings_panel == null:
		settings_panel = SettingsPanel.new()
		settings_panel.setup_panel("settings_title")
		add_child(settings_panel)
	settings_panel.open()
