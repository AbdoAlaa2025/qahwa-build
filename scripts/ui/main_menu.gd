extends Control
## الشاشة الرئيسية: اسم اللعبة، الشعار، وبداية اللعب أو الاستمرار.
## Main menu: title, slogan, continue / new game, settings.

var status_label: Label = null
var settings_panel: SettingsPanel = null
var update_panel: UpdatePanel = null
var profile_name_edit: LineEdit = null
var profile_status: Label = null
var profile_buttons: Array = []
var _footer_offline: String = ""
var _footer_version: String = ""

func _ready() -> void:
	# مرة واحدة عند فتح اللعبة: نظبّط فحص التحديث في الخلفية (أندرويد بس)
	AndroidBridge.schedule_update_check()
	AndroidBridge.ensure_notification_permission(self)
	Audio.play_music("cafe")
	theme = UITheme.build()
	layout_direction = L.layout_direction()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# خلفية ثيم ٢٠٢٧ — نفس كريمي شاشة الدخول، فالانتقال من اللودينج للقائمة مش بيقفز لون
	var bg := ColorRect.new()
	bg.color = UITheme.C27_BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var col := UITheme.vbox(8)
	margin.add_child(col)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/art/ui/logo.png")
	logo.custom_minimum_size = Vector2(0, 96)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(logo)

	var title := UITheme.label(L.t("app_title"), 44, UITheme.C27_INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", load("res://assets/fonts/Lalezar-Regular.ttf"))
	col.add_child(title)

	var slogan := UITheme.label(L.t("slogan"), 20, UITheme.C27_MUTED)
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(slogan)

	_build_profile(col)

	col.add_child(UITheme.spacer(4))

	if SaveManager.has_save():
		var cont := UITheme.primary_2027(UITheme.button(L.t("continue_game"), 60, 23))
		cont.pressed.connect(_on_continue)
		col.add_child(cont)

	var new_btn := UITheme.button(L.t("new_game"), 60, 23)
	if SaveManager.has_save():
		UITheme.ghost_2027(new_btn)
	else:
		UITheme.primary_2027(new_btn)
	new_btn.pressed.connect(_on_new_game)
	col.add_child(new_btn)

	var settings_btn := UITheme.ghost_2027(UITheme.button(L.t("settings"), 52, 20))
	settings_btn.pressed.connect(_on_settings)
	col.add_child(settings_btn)

	col.add_child(UITheme.spacer(2))
	# سطر واحد تحت: حالة الحفظ + «أوفلاين» + رقم الإصدار — بدل تلات سطور
	status_label = UITheme.label("", 16, UITheme.C27_MUTED)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(status_label)
	_footer_offline = L.t("offline_note")
	_footer_version = str(ProjectSettings.get_setting("application/config/version", "0.1.0"))

	_refresh_status()

	# فحص تحديث صامت: لو مفيش نت أو مفيش مانيفست، مفيش أي حاجة بتظهر
	Updater.update_found.connect(_on_update_found)
	Updater.check_for_update()
	_maybe_selftest()

func _refresh_status() -> void:
	if SaveManager.has_save():
		status_label.text = "%s، %s · %s · %s" % [L.level_label(GameState.level), L.money(GameState.gold),
			_footer_offline, L.t("version_label", {"value": L.num(_footer_version)})]
	else:
		status_label.text = "%s · %s" % [_footer_offline, L.t("version_label", {"value": L.num(_footer_version)})]

## كارت البروفايل: اسم + شكل كراكتر في سطر واحد. أوفلاين بالكامل — مفيش حساب ولا سيرفر.
func _build_profile(col: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.box(UITheme.C27_PANEL, 16, 2, UITheme.C27_BORDER))
	col.add_child(card)
	var inner := UITheme.vbox(6)
	card.add_child(inner)

	var ttl := UITheme.label(L.t("profile_title"), 18, UITheme.C27_INK)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(ttl)

	var row := UITheme.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(row)

	profile_name_edit = LineEdit.new()
	profile_name_edit.placeholder_text = L.t("profile_name_hint")
	profile_name_edit.text = Profile.player_name
	profile_name_edit.custom_minimum_size = Vector2(330, 74)
	profile_name_edit.add_theme_font_size_override("font_size", 20)
	profile_name_edit.add_theme_color_override("font_color", UITheme.C27_INK)
	profile_name_edit.add_theme_color_override("font_placeholder_color", UITheme.C27_MUTED)
	profile_name_edit.add_theme_stylebox_override("normal", UITheme.box(UITheme.C27_BG, 12, 2, UITheme.C27_BORDER))
	profile_name_edit.add_theme_stylebox_override("focus", UITheme.box(UITheme.C27_BG, 12, 2, UITheme.C27_BROWN))
	row.add_child(profile_name_edit)

	profile_buttons.clear()
	# مفيش شخصية مختارة؟ بنبدأ بأول واحدة محدّدة — الكارت مايبدأش من غير اختيار خالص،
	# واللاعب يشوف على طول مين هيلعب بدل ما يحتاج يدوس الأول.
	if Profile.character_id.is_empty() and not Profile.CHARACTERS.is_empty():
		Profile.character_id = String(Profile.CHARACTERS[0]["id"])
	for c in Profile.CHARACTERS:
		var b := UITheme.button("", 56, 18)
		b.custom_minimum_size = Vector2(88, 74)
		if ResourceLoader.exists(String(c["sprite"])):
			b.icon = load(String(c["sprite"]))
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 56)
		b.tooltip_text = L.t(String(c["name_key"]))
		b.pressed.connect(_on_pick_character.bind(String(c["id"])))
		row.add_child(b)
		profile_buttons.append(b)

	var save := UITheme.primary_2027(UITheme.button(L.t("profile_save"), 74, 19))
	save.custom_minimum_size = Vector2(120, 74)
	save.pressed.connect(_on_save_profile)
	row.add_child(save)

	profile_status = UITheme.label("", 16, UITheme.C27_MUTED)
	profile_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(profile_status)
	_paint_profile_selection()

func _on_pick_character(id: String) -> void:
	Audio.play_sfx("click")
	Profile.character_id = id
	_paint_profile_selection()

## المختار بياخد ستايل الزرار الأساسي، والباقي بيفضل عادي.
func _paint_profile_selection() -> void:
	for i in profile_buttons.size():
		var b: Button = profile_buttons[i]
		var cid := String(Profile.CHARACTERS[i]["id"])
		if cid == Profile.character_id:
			UITheme.primary_2027(b)
		else:
			b.add_theme_stylebox_override("normal", UITheme.box(UITheme.C27_PANEL, 12, 2, UITheme.C27_BORDER))
			b.add_theme_stylebox_override("hover", UITheme.box(Color("f6e7d3"), 12, 2, UITheme.C27_BROWN))
			b.add_theme_stylebox_override("pressed", UITheme.box(Color("efdcc4"), 12, 2, UITheme.C27_BROWN))

func _on_save_profile() -> void:
	Audio.play_sfx("click")
	if Profile.save_profile(profile_name_edit.text, Profile.character_id):
		if profile_status != null:
			profile_status.add_theme_color_override("font_color", UITheme.COL_GREEN)
			profile_status.text = L.t("profile_saved", {"name": Profile.display_name()})
	else:
		if profile_status != null:
			profile_status.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)
			profile_status.text = L.t("profile_need")

func _on_continue() -> void:
	Audio.play_sfx("click")
	if SaveManager.load_game():
		if SaveManager.last_load_note == "backup":
			EventBus.notify.emit(L.t("corrupt_save_recovered"), "error")
		Router.goto_cafe_loading()
	else:
		SaveManager.new_game()
		Router.goto_cafe_loading()

func _on_new_game() -> void:
	Audio.play_sfx("click")
	if not Profile.has_profile():
		if profile_status != null:
			profile_status.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)
			profile_status.text = L.t("profile_need")
		if profile_name_edit != null:
			profile_name_edit.grab_focus()
		return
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
			Router.goto_cafe_loading())
		add_child(dialog)
		dialog.popup_centered()
		return
	SaveManager.new_game()
	Router.goto_cafe_loading()

const SELFTEST_PATHS := [
	"/storage/emulated/0/Android/data/com.aladdinadv.qahwetmasryeen/files/qahwa-selftest.txt",
	"/sdcard/Android/data/com.aladdinadv.qahwetmasryeen/files/qahwa-selftest.txt",
	"user://qahwa-selftest.txt",
]

## علم تشخيصي بالملف (جودوت مش بتستقبل --es): <external files>/qahwa-selftest.txt
## سطر ١ اللينك · سطر ٢ sha256 · سطر ٣ الحجم بالبايت.
## لو الملف موجود: بنعرض الكارت، وبعد ثانيتين بننادي نفس دالة زر «حدّث الآن».
func _maybe_selftest() -> void:
	if OS.get_name() != "Android":
		return
	# مسارات مرشحة: مجلد التطبيق الخارجي (بيتحط فيه بـadb push من غير صلاحيات)
	# وبعده user:// كاحتياط. مفيش OS.get_external_data_dir في جودوت 4.
	var path := ""
	for cand in SELFTEST_PATHS:
		if FileAccess.file_exists(cand):
			path = cand
			break
	if path.is_empty():
		return
	var lines := FileAccess.get_file_as_string(path).split("\n")
	var url := lines[0].strip_edges() if lines.size() > 0 else ""
	var sha := lines[1].strip_edges() if lines.size() > 1 else ""
	var size := int(lines[2].strip_edges()) if lines.size() > 2 else 0
	if url.is_empty():
		print("selftest: FAILED empty-url file=", path)
		return
	print("selftest: armed url=", url, " size=", size)
	# نفس الشكل اللي بيجي من الفيد — عشان download_update() وinstall_downloaded()
	# يمشوا في نفس المسار بالحرف
	# size=0 عشان مسار الزر يعدّي سؤال «واي فاي ولا بيانات» (بيتفتح فوق ٢٠ ميجا)
	# والبصمة بتتحقق من sha في الفيد — فالتنزيل لسه حقيقي
	var fake := {"version_name": "selftest", "version_code": 999999, "size": 0,
		"sha256": sha, "apk_url": url, "notes_ar": "اختبار تثبيت"}
	Updater.manifest = fake
	_on_update_found(fake)
	await get_tree().create_timer(2.0).timeout
	if update_panel != null:
		update_panel._on_action()

func _on_update_found(info: Dictionary) -> void:
	print("UPDATE_FOUND ver=", info.get("version_name", ""), " code=", info.get("version_code", ""))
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
