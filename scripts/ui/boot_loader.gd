extends Control
## شاشة التحميل الأولى: أول حاجة اللعبة بتفتح عليها.
## الشريط هنا **من شغل حقيقي** — كل خطوة بتتنفذ فعلًا، ووزنها من تكلفتها،
## والشريط بيقف على الرقم اللي خلص بجد. مفيش مؤقّت ثابت ولا نسبة مكتوبة في الكود.

## خطوات التحميل: الوزن تقريبي لتكلفة الخطوة الحقيقية، مش زينة.
const STEPS := [
	{"id": "data", "text": "تجهيز الوصفات والبيانات", "weight": 34.0},
	{"id": "theme", "text": "تجهيز الخط والواجهة", "weight": 8.0},
	{"id": "save", "text": "قراءة الحفظ", "weight": 10.0},
	{"id": "audio", "text": "تجهيز الصوت", "weight": 8.0},
	{"id": "update", "text": "التأكد من التحديث", "weight": 34.0},
	{"id": "menu", "text": "فتح القائمة الرئيسية", "weight": 6.0},
]

## أقصى وقت نستنى فيه رد فيد التحديثات قبل ما نكمّل — ده انتظار شبكة حقيقي، مش مؤقّت شاشة.
const UPDATE_WAIT_SEC := 6.0

var step_label: Label = null
var bar: ProgressBar = null
var hint_label: Label = null
var logo: TextureRect = null
var title_label: Label = null
## سطر التلميح بيتحرك: نقط بتزيد وتقل، عشان اللاعب يعرف إن التطبيق شغال مش واقف
var _hint_base := ""
var _dots := 0
var _dots_timer: Timer = null
## أقل مدة تفضل فيها شاشة التحميل ظاهرة — شاشة بتلمع وتختفي مش بتقرا كتحميل
const MIN_VISIBLE_SEC := 1.6
var _t0 := 0

var _done_weight := 0.0
var _total_weight := 0.0
var _update_panel: UpdatePanel = null
var _update_arrived := false

func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	for s in STEPS:
		_total_weight += float(s["weight"])
	_build_ui()
	await get_tree().process_frame
	await _run()

func _build_ui() -> void:
	# بناخد مقاس الشاشة بنفسنا: الكنترول ممكن يتبني قبل ما الـanchors تتحسب (زي مشاهد الاختبار)
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	theme = UITheme.build()
	layout_direction = L.layout_direction()

	var bg := ColorRect.new()
	bg.color = UITheme.COL_BG
	bg.position = Vector2.ZERO
	bg.size = vp
	add_child(bg)

	var center := CenterContainer.new()
	center.position = Vector2.ZERO
	center.size = vp
	add_child(center)

	var col := UITheme.vbox(14)
	col.custom_minimum_size = Vector2(620, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)

	logo = TextureRect.new()
	logo.texture = load("res://assets/art/ui/logo.png")
	logo.custom_minimum_size = Vector2(0, 150)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	col.add_child(logo)

	title_label = UITheme.label(L.t("app_title"), 34, UITheme.COL_GOLD)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title_label)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	# المسار أبيض بحدود نعناعي والحشو نعناعي — الشريط يبان على الخلفية الفاتحة
	bar.add_theme_stylebox_override("background", UITheme.box(UITheme.COL_PANEL, 9, 2, UITheme.COL_GOLD))
	bar.add_theme_stylebox_override("fill", UITheme.box(UITheme.COL_GOLD, 9, 0, UITheme.COL_GOLD))
	col.add_child(bar)

	step_label = UITheme.label("", 20, UITheme.COL_CREAM)
	step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(step_label)

	hint_label = UITheme.label("", 16, UITheme.COL_MUTED)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint_label)

	_dots_timer = Timer.new()
	_dots_timer.wait_time = 0.35
	_dots_timer.autostart = true
	_dots_timer.timeout.connect(_tick_dots)
	add_child(_dots_timer)

## نقط متحركة على سطر التلميح — حركة حقيقية، مش نسبة مكتوبة
func _tick_dots() -> void:
	if hint_label == null:
		return
	_dots = (_dots + 1) % 4
	hint_label.text = _hint_base + ".".repeat(_dots)

## نسبة حقيقية: مجموع أوزان الخطوات اللي خلصت ÷ مجموع الأوزان
func _ratio() -> float:
	return clampf(_done_weight / maxf(_total_weight, 1.0), 0.0, 1.0)

func _start_step(id: String) -> void:
	for s in STEPS:
		if String(s["id"]) == id:
			step_label.text = String(s["text"])
			_hint_base = "بنشوف لو فيه نسخة أحدث" if id == "update" else ""
			return

func _finish_step(id: String) -> void:
	for s in STEPS:
		if String(s["id"]) == id:
			_done_weight += float(s["weight"])
			bar.value = _ratio() * 100.0
			return

func _run() -> void:
	# ١) البيانات: أثقل خطوة، وبترجّع نجاحها بنفسها
	_start_step("data")
	await get_tree().process_frame
	var data_ok := Data.load_all()
	_finish_step("data")
	if not data_ok:
		step_label.text = "البيانات مش راضية تتقرا — جرّب تفتح اللعبة تاني"
		return

	# ٢) الخط والواجهة
	_start_step("theme")
	await get_tree().process_frame
	UITheme.build()
	_finish_step("theme")

	# ٣) الحفظ: بنقرا الملف فعلًا (لو موجود) عشان نعرف نعرض «استمرار»
	_start_step("save")
	await get_tree().process_frame
	if SaveManager.has_save():
		SaveManager.load_game()
	_finish_step("save")

	# ٤) الصوت
	_start_step("audio")
	await get_tree().process_frame
	Audio.play_music("cafe")
	_finish_step("audio")

	# ٥) التحديث: بنستنى رد الفيد الحقيقي — ولو فيه تحديث بيتعرض هنا، جوّه شاشة التحميل
	_start_step("update")
	await get_tree().process_frame
	await _check_update()
	_finish_step("update")

	# ٦) القائمة
	_start_step("menu")
	await get_tree().process_frame
	# شاشة التحميل تفضل ظاهرة مدة معقولة — مش لمعة وتختفي
	var shown := float(Time.get_ticks_msec() - _t0) / 1000.0
	if shown < MIN_VISIBLE_SEC:
		await get_tree().create_timer(MIN_VISIBLE_SEC - shown).timeout
	if _dots_timer != null:
		_dots_timer.stop()
	Router.goto_main_menu()

## ملف تشخيصي (user://force_update.json) بيعرض نافذة التحديث ببيانات جاهزة —
## للاختبار على المحاكي بس: مفيش لاعب عادي يقدر يكتب الملف ده.
func _forced_update() -> Dictionary:
	var path := "user://force_update.json"
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		print("FORCED_UPDATE %s" % str(parsed))
		return parsed
	return {}

## فحص التحديث: بنستنى الإشارة الحقيقية، وبعد مدة انتظار شبكة معقولة نكمّل.
func _check_update() -> void:
	var forced := _forced_update()
	if not forced.is_empty():
		_on_update_found(forced)
		while _update_panel != null and is_instance_valid(_update_panel) and _update_panel.visible:
			await get_tree().process_frame
		return
	Updater.update_found.connect(_on_update_found, CONNECT_ONE_SHOT)
	Updater.check_for_update()
	var waited := 0.0
	while not _update_arrived and waited < UPDATE_WAIT_SEC:
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	# لو فيه تحديث: بنعرضه هنا ونستنى اللاعب يخلص معاه
	while _update_panel != null and is_instance_valid(_update_panel) and _update_panel.visible:
		await get_tree().create_timer(0.2).timeout

func _on_update_found(info: Dictionary) -> void:
	print("UPDATE_FOUND ver=", info.get("version_name", ""), " code=", info.get("version_code", ""))
	_update_arrived = true
	step_label.text = "فيه تحديث جديد — التفاصيل تحت"
	_hint_base = "جاري تحميل التحديث"
	_update_panel = UpdatePanel.new()
	_update_panel.setup_update(info)
	add_child(_update_panel)
	_update_panel.open()
