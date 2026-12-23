extends Control
## شاشة التحميل التانية: بعد ما اللاعب يختار «العب» بنحمّل الجرافيك قبل ما ندخل الكافيه.
## الشريط من شغل حقيقي: بنعدّ الصور اللي اتحمّلت فعلًا، ومش بنقفل قبل ما المشهد نفسه يبقى جاهز.

const CAFE_SCENE := "res://scenes/cafe/cafe.tscn"
const ART_ROOT := "res://assets/art"
## ليستة الصور وقت البناء (tools/gen_art_manifest.py). على الجهاز DirAccess مش بيلاقي
## الصور المضغوطة جوه الحزمة، فالليستة دي هي اللي بتخلّي الشريط يقيس شغل حقيقي.
const ART_MANIFEST := "res://assets/art/load_list.json"
const BATCH := 8            # كام صورة في الفريم — كفاية تخلّي الشريط يتحرك بسلاسة
const MIN_SHOW_SEC := 0.55  # أقل مدة عشان الشاشة ما ترمش وتختفي في نفس الفريم

var bar: ProgressBar = null
var step_label: Label = null
var pct_label: Label = null
var hint_label: Label = null

var _paths: Array = []
var _index := 0
var _elapsed := 0.0
var _scene_ready := false
var _started := false

func _ready() -> void:
	_build_ui()
	await get_tree().process_frame
	_run()

func _build_ui() -> void:
	var vp := get_viewport_rect().size
	position = Vector2.ZERO
	size = vp
	theme = UITheme.build()
	layout_direction = L.layout_direction()

	# نفس خلفية شاشة الدخول (ثيم ٢٠٢٧) — الشاشتين بيتقروا كأنهم شاشة واحدة،
	# مش لودينج بني ورا لودينج كريمي.
	var poster := "res://assets/art/ui/boot_2027_bg.jpg"
	if ResourceLoader.exists(poster):
		var bg := TextureRect.new()
		bg.texture = load(poster)
		bg.position = Vector2.ZERO
		bg.size = vp
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	else:
		var flat := ColorRect.new()
		flat.color = Color("fdf2e2")
		flat.position = Vector2.ZERO
		flat.size = vp
		add_child(flat)

	var center := CenterContainer.new()
	center.position = Vector2.ZERO
	center.size = vp
	add_child(center)

	var col := UITheme.vbox(12)
	col.custom_minimum_size = Vector2(620, 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(col)

	var font: Font = load("res://assets/fonts/Lalezar-Regular.ttf") if ResourceLoader.exists("res://assets/fonts/Lalezar-Regular.ttf") else null

	if ResourceLoader.exists("res://assets/art/ui/logo.png"):
		var logo := TextureRect.new()
		logo.texture = load("res://assets/art/ui/logo.png")
		logo.custom_minimum_size = Vector2(0, 104)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		col.add_child(logo)

	var title := UITheme.label(L.t("app_title"), 40, Color("442616"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font != null:
		title.add_theme_font_override("font", font)
	col.add_child(title)

	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 12)
	bar.max_value = 100.0
	bar.value = 0.0
	bar.show_percentage = false
	# شريط رفيع بلون القهوة على الكريمي — زي شريط شاشة الدخول
	bar.add_theme_stylebox_override("background", UITheme.box(Color(0.42, 0.23, 0.13, 0.18), 6, 0, Color(0, 0, 0, 0)))
	bar.add_theme_stylebox_override("fill", UITheme.box(Color("6b3e26"), 6, 0, Color("6b3e26")))
	col.add_child(bar)

	pct_label = UITheme.label("٠٪", 22, Color("442616"))
	pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if font != null:
		pct_label.add_theme_font_override("font", font)
	col.add_child(pct_label)

	step_label = UITheme.label("بنجهّز الصور", 26, Color("442616"))
	step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(step_label)

	hint_label = UITheme.label("", 18, Color("7a5a45"))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hint_label)

## كل صور الفن في المشروع — من الليستة المولّدة وقت البناء.
## لو الليستة مش موجودة (محرر)، بنرجع للمسح المباشر على المجلدات.
func _collect_art() -> void:
	var from_manifest := _art_from_manifest()
	if not from_manifest.is_empty():
		_paths = from_manifest
		return
	var stack: Array = [ART_ROOT]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var name := d.get_next()
		while name != "":
			var full := dir_path.path_join(name)
			if d.current_is_dir():
				if not name.begins_with("."):
					stack.append(full)
			elif name.ends_with(".png") or name.ends_with(".ctex"):
				_paths.append(full)
			name = d.get_next()
		d.list_dir_end()

## بيقرا assets/art/manifest.json ويرجّع المسارات اللي موجودة فعلًا في الحزمة.
func _art_from_manifest() -> Array:
	if not FileAccess.file_exists(ART_MANIFEST):
		return []
	var f := FileAccess.open(ART_MANIFEST, FileAccess.READ)
	if f == null:
		return []
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return []
	var out: Array = []
	for p in (parsed.get("paths", []) as Array):
		var path := String(p)
		if ResourceLoader.exists(path):
			out.append(path)
	return out

func _run() -> void:
	_started = true
	_collect_art()
	ResourceLoader.load_threaded_request(CAFE_SCENE, "PackedScene")
	var total: int = maxi(_paths.size(), 1)
	while true:
		await get_tree().process_frame
		_elapsed += get_process_delta_time()
		# دفعة صور كل فريم — تحميل حقيقي مش مؤقّت
		var end: int = mini(_index + BATCH, _paths.size())
		while _index < end:
			var p: String = String(_paths[_index])
			if ResourceLoader.exists(p):
				ResourceLoader.load(p)
			_index += 1
		# المشهد نفسه
		if not _scene_ready:
			var st := ResourceLoader.load_threaded_get_status(CAFE_SCENE)
			if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_FAILED:
				_scene_ready = true
		var ratio: float = float(_index) / float(total)
		# الصور خلصت بس المشهد لسه بيتحمّل: منسيبش الشريط على ١٠٠٪ وهو لسه شغال
		if ratio >= 1.0 and not _scene_ready:
			ratio = 0.98
		if _scene_ready:
			ratio = maxf(ratio, 1.0)
		bar.value = clampf(ratio, 0.0, 1.0) * 100.0
		if pct_label != null:
			pct_label.text = "%s٪" % L.num(int(bar.value))
		# سطر الخطوة بيقول اللي بيحصل فعلًا — مفيش كلام مبهم على شاشة البداية
		if _index >= _paths.size() and not _scene_ready:
			step_label.text = "بنجهّز الكافيه"
		if ratio >= 1.0 and _elapsed >= MIN_SHOW_SEC:
			# دليل من الجهاز إن الشريط وصل ١٠٠ فعلًا قبل ما الشاشة تقفل
			print("LOADER_DONE pct=", int(bar.value), " images=", _paths.size(), " sec=", "%.2f" % _elapsed)
			break
	step_label.text = "يلا ندخل"
	# نقف لحظة على ١٠٠٪ — اللاعب لازم يشوف الشريط كمل قبل ما الشاشة تقفل
	if pct_label != null:
		pct_label.text = "%s٪" % L.num(100)
	await get_tree().create_timer(0.35).timeout
	Router.goto_cafe()
