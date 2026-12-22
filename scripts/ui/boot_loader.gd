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

## ثيم ٢٠٢٧ (معتمد من الوالد ١:٥٢م): خلفية #FDF2E2 · أساسي #63371F · لودر #6B3E26
const THEME_BG := Color("fdf2e2")
const THEME_PRIMARY := Color("63371f")
const THEME_PRIMARY_SOFT := Color("6b3e26")
const THEME_LOADER := Color("6b3e26")
## ألوان نصوص الموك — مقروءة من صورة الموك المعتمدة نفسها (مش من لون نظري)
const THEME_TEXT_NAME := Color("442616")
const THEME_TEXT_YEAR := Color("6b3e26")
const THEME_ON_DARK := Color("ddcbb4")
const FONT_PATH := "res://assets/fonts/Lalezar-Regular.ttf"
const BG_PATH := "res://assets/art/ui/boot_2027_bg.jpg"
## أقل مدة تفضل فيها شاشة التحميل ظاهرة — شاشة بتلمع وتختفي مش بتقرا كتحميل
const MIN_VISIBLE_SEC := 1.6

## مسرح التصميم: طبق ثيم ٢٠٢٧ المعتمد ٢٤٠٠×١٠٨٠، والنص في مستطيلاته بالبكسل من الركن الأعلى-شمال.
## المسرح بيتغطّى (cover) على أي شاشة: أضيق من ٢٠:٩ بيتقص من الجنبين والنص بيفضل في مكانه.
const STAGE := Vector2(2400, 1080)
const RECT_TITLE := Rect2(905, 181, 587, 101)
const RECT_YEAR := Rect2(804, 564, 792, 232)
const RECT_GREET := Rect2(834, 863, 732, 98)
const RECT_BAR := Rect2(1008, 988, 384, 6)
const RECT_STEP := Rect2(880, 1016, 640, 34)
## تصحيحات بالميلليمتر بعد قياس الرندر — بتتحرك بالبكسل على المسرح عشان الحبر يقع في مستطيله
const NUDGE := {
	"title": Vector2(-1.0, -0.5),
	"year": Vector2(-5.5, 33.5),
	"greet": Vector2(2.0, 2.0),
	"step": Vector2(0, 0),
}
## تصحيح المقياس: الحبر بيطلع أضيق شوية من عرض التقدّم (side bearings)،
## فبنكبّر المقياس بنسبة مقاسة من الرندر عشان **عرض الحبر** = عرض المستطيل ±٢ بكسل
const SCALE_FIX := {
	"title": 1.01382,
	"year": 1.01669,
	"greet": 1.00274,
	"step": 1.0,
}

## الطبقة اللي بترسم النص والشريط على المسرح.
## بنرسم بـ draw_string مش بـ Label: الإحداثيات هنا مطلقة بالبكسل،
## والـLabel في مشروع عربي (RTL) بيتعكس مكانه لوحده، وده مش إحنا عايزينه.
class StagePaint extends Control:
	var font: Font = null
	var items: Array = []
	var bar_rect := Rect2()
	var bar_ratio := 0.0
	var bar_color := Color.WHITE

	func _draw() -> void:
		for it in items:
			var text: String = String(it["text"])
			if text == "":
				continue
			var fs := int(it["fsize"])
			var rect: Rect2 = it["rect"]
			var col: Color = it["color"]
			col.a *= float(it["alpha"])
			var f: Font = font
			if f == null:
				continue
			var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TextServer.DIRECTION_RTL).x
			var s := float(it["scale"])
			var nudge: Vector2 = it["nudge"]
			var center := rect.get_center() + nudge
			var baseline := (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
			draw_set_transform(center, 0.0, Vector2(s, s))
			draw_string(f, Vector2(-w * 0.5, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col,
				TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_RTL)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# شريط التحميل: خط رفيع في مستطيله بالظبط
		draw_rect(bar_rect, Color(bar_color.r, bar_color.g, bar_color.b, 0.20))
		draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * bar_ratio, bar_rect.size.y)),
			Color(bar_color.r, bar_color.g, bar_color.b, 0.95))

var _paint: StagePaint = null
var _items := {}
var _bar_ratio := 0.0
var _t0 := 0

var _done_weight := 0.0
var _total_weight := 0.0
var _update_panel: UpdatePanel = null
var _update_arrived := false

## عرض النص بخط معيّن وحجم معيّن — بنقيس بيه عشان نطابق عرض المستطيل بالظبط
func _text_w(font: Font, text: String, fsize: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, TextServer.DIRECTION_RTL).x

## حجم خط + مقياس **موحّد** (مش مط) يخلّي عرض النص = عرض المستطيل
func _fit(font: Font, text: String, target_w: float) -> Vector2:
	var fsize := 64
	for i in range(10):
		var w := _text_w(font, text, fsize)
		if w <= 0.0:
			break
		var ns := int(round(float(fsize) * target_w / w))
		ns = maxi(ns, 6)
		if ns == fsize:
			break
		fsize = ns
	var w2 := _text_w(font, text, fsize)
	var sc := 1.0 if w2 <= 0.0 else target_w / w2
	return Vector2(float(fsize), sc)

func _make_item(font: Font, tag: String, text: String, rect: Rect2, color: Color) -> Dictionary:
	var fit := _fit(font, text, rect.size.x)
	var fsize := int(fit.x)
	var sc := fit.y * float(SCALE_FIX.get(tag, 1.0))
	var it := {
		"tag": tag,
		"text": text,
		"rect": rect,
		"color": color,
		"fsize": fsize,
		"scale": sc,
		"alpha": 1.0,
		"nudge": NUDGE.get(tag, Vector2.ZERO),
	}
	print("FIT %s fsize=%d scale=%.4f w=%.1f (target %.1f)" % [
		tag, fsize, sc, _text_w(font, text, fsize) * sc, rect.size.x])
	return it

## حركة شاشة الدخول (ثيم ٢٠٢٧): الاسم ٣٠٠ms · ٢٠٢٧ fade+scale ٥٠٠ms بعد ١٢٠ms · التحية ٣٠٠ms بعد ١٥٠ms
func _animate_in() -> void:
	if _paint == null:
		return
	# وضع القياس على المحاكي: بنصوّر الشاشة على حالتها النهائية من غير حركة
	if OS.get_environment("BOOT_STILL") == "1":
		return
	_set_alpha("title", 0.0)
	_set_alpha("year", 0.0)
	_set_scale("year", 0.96)
	_set_alpha("greet", 0.0)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _set_alpha("title", v), 0.0, 1.0, 0.30)
	t.tween_interval(0.12)
	t.tween_method(func(v: float) -> void: _set_alpha("year", v), 0.0, 1.0, 0.50)
	t.parallel().tween_method(func(v: float) -> void: _set_scale("year", v), 0.96, 1.0, 0.50)
	t.tween_interval(0.15)
	t.tween_method(func(v: float) -> void: _set_alpha("greet", v), 0.0, 1.0, 0.30)

func _set_alpha(tag: String, a: float) -> void:
	if not _items.has(tag):
		return
	_items[tag]["alpha"] = a
	_paint.queue_redraw()

func _set_scale(tag: String, s: float) -> void:
	if not _items.has(tag):
		return
	var base := float(_items[tag]["base_scale"])
	_items[tag]["scale"] = base * s
	_paint.queue_redraw()

func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	for s in STEPS:
		_total_weight += float(s["weight"])
	_build_ui()
	await get_tree().process_frame
	await _run()

func _build_ui() -> void:
	# بناخد مقاس الشاشة بنفسنا: الكنترول ممكن يتبنى قبل ما الـanchors تتحسب (زي مشاهد الاختبار)
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	theme = UITheme.build()
	# الشاشة دي كلها إحداثيات مطلقة على المسرح — فالرسم بـ draw_string مش بالـLabel
	layout_direction = Control.LAYOUT_DIRECTION_LTR

	# المسرح ٢٤٠٠×١٠٨٠ بيتغطّى (cover) على الشاشة — أضيق من ٢٠:٩ بيتقص من الجنبين
	var stage := Control.new()
	stage.position = Vector2.ZERO
	stage.size = STAGE
	stage.pivot_offset = Vector2.ZERO
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.layout_direction = Control.LAYOUT_DIRECTION_LTR
	add_child(stage)
	var sc := maxf(vp.x / STAGE.x, vp.y / STAGE.y)
	stage.scale = Vector2(sc, sc)
	stage.position = (vp - STAGE * sc) * 0.5

	# الخلفية: طبق ثيم ٢٠٢٧ المعتمد — بيتغطّى بالظبط على المسرح (مفيش نص ولا لوجو فيه)
	var nobg := OS.get_environment("BOOT_NOBG") == "1"
	if nobg or not ResourceLoader.exists(BG_PATH):
		var flat := ColorRect.new()
		flat.color = Color.BLACK if nobg else THEME_BG
		flat.position = Vector2.ZERO
		flat.size = STAGE
		flat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(flat)
	else:
		var bg := TextureRect.new()
		bg.texture = load(BG_PATH)
		bg.position = Vector2.ZERO
		bg.size = STAGE
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(bg)

	var font := load(FONT_PATH) as Font

	_paint = StagePaint.new()
	_paint.font = font
	_paint.position = Vector2.ZERO
	_paint.size = STAGE
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.bar_rect = RECT_BAR
	_paint.bar_color = THEME_ON_DARK
	stage.add_child(_paint)

	# الاسم و«2027» على الكريمي ببني القهوة، والتحية على الطبق الغامق بالكريمي
	_items["title"] = _make_item(font, "title", L.t("app_title"), RECT_TITLE, THEME_TEXT_NAME)
	_items["year"] = _make_item(font, "year", "2027", RECT_YEAR, THEME_TEXT_YEAR)
	_items["greet"] = _make_item(font, "greet", "سنة جديدة سعيدة", RECT_GREET, THEME_ON_DARK)
	_items["step"] = _make_item(font, "step", "", RECT_STEP, Color(THEME_ON_DARK.r, THEME_ON_DARK.g, THEME_ON_DARK.b, 0.85))
	# سطر الخطوة نص وظيفي صغير — مش من نصوص الموك، فمش بيتطابق على مستطيل
	_items["step"]["fsize"] = 34
	_items["step"]["base_scale"] = 1.0
	_items["step"]["scale"] = 1.0
	for k in _items.keys():
		_items[k]["base_scale"] = float(_items[k]["scale"])
	_paint.items = [
		_items["title"], _items["year"], _items["greet"], _items["step"],
	]
	_paint.queue_redraw()

	_animate_in()

## نسبة حقيقية: مجموع أوزان الخطوات اللي خلصت ÷ مجموع الأوزان
func _ratio() -> float:
	return clampf(_done_weight / maxf(_total_weight, 1.0), 0.0, 1.0)

func _set_ratio(r: float) -> void:
	_bar_ratio = clampf(r, 0.0, 1.0)
	if _paint != null:
		_paint.bar_ratio = _bar_ratio
		_paint.queue_redraw()

func _set_step_text(t: String) -> void:
	if _items.has("step"):
		_items["step"]["text"] = t
	if _paint != null:
		_paint.queue_redraw()

func _start_step(id: String) -> void:
	for s in STEPS:
		if String(s["id"]) == id:
			_set_step_text(String(s["text"]))
			return

func _finish_step(id: String) -> void:
	for s in STEPS:
		if String(s["id"]) == id:
			_done_weight += float(s["weight"])
			_set_ratio(_ratio())
			return

func _run() -> void:
	# ١) البيانات: أثقل خطوة، وبترجّع نجاحها بنفسها
	_start_step("data")
	await get_tree().process_frame
	var data_ok := Data.load_all()
	_finish_step("data")
	if not data_ok:
		_set_step_text("البيانات مش راضية تتقرا — جرّب تفتح اللعبة تاني")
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
	_set_step_text("فيه تحديث جديد — التفاصيل تحت")
	_update_panel = UpdatePanel.new()
	_update_panel.layout_direction = L.layout_direction()
	_update_panel.setup_update(info)
	add_child(_update_panel)
	_update_panel.open()
