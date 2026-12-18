extends Node2D
## فحص الخط العربي الآلي: بيتأكد إن النقط ما بتختفيش في أي حجم من أحجام الواجهة.
## Arabic font check: for every dotted letter and a set of real game words, it renders a
## large reference, finds the small isolated blobs in it (the dots), and fails when a dot
## has no trace at all in the render at a UI size. Names the word and the size.
##
## Run: xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --resolution 1280x720 tests/font_check.tscn

const SIZES := [16, 17, 18, 19, 20, 21, 22, 24]
const REF_SIZE := 96
const CELL := Vector2i(800, 300)
const DOT_MAX_SHARE := 0.06   # أصغر من ٦٪ من حبر الكلمة = نقطة مش حرف
const DOT_MIN_PIXELS := 2

const WORDS := [
	"ب", "ت", "ث", "ن", "ي", "ج", "خ", "ذ", "ز", "ش", "ض", "ظ", "غ", "ف", "ق",
	"مطبخ", "خبز", "طبق", "بيت", "شمس", "ضبط", "غريب", "ظرف", "فنجان", "قطن",
	"ثوم", "نعناع", "تمر", "جبنة", "ذرة", "زيت", "شاي", "بن محوج", "توسعة المطبخ",
]

var _vp: SubViewport
var _label: Label
var _failures: Array[String] = []
var _checked := 0
var _dots := 0
var _peaks: Array = []

func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = CELL
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.size = Vector2(CELL)
	_vp.add_child(bg)
	_label = Label.new()
	_label.position = Vector2.ZERO
	_label.size = Vector2(CELL)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UITheme.font())
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_vp.add_child(_label)

	# حرس وقت: لو حصل خطأ غير متوقع، اخرج بدل ما تعلّق
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		print("WATCHDOG: quitting")
		get_tree().quit(2))

	for w in WORDS:
		var ref := await _render(String(w), REF_SIZE)
		for s in SIZES:
			var img := await _render(String(w), int(s))
			_checked += 1
			var k := float(s) / float(REF_SIZE)
			var scaled := ref.duplicate() as Image
			scaled.resize(maxi(1, int(round(CELL.x * k))), maxi(1, int(round(CELL.y * k))), Image.INTERPOLATE_LANCZOS)
			var ox := int(round((CELL.x - scaled.get_width()) / 2.0))
			var oy := int(round((CELL.y - scaled.get_height()) / 2.0))
			var blobs := _blobs(scaled)
			var total := 0
			for b in blobs:
				total += b.size()
			if total < 20:
				continue
			for b in blobs:
				var area: int = b.size()
				if area < DOT_MIN_PIXELS or float(area) / float(total) > DOT_MAX_SHARE:
					continue
				_dots += 1
				var peak := _peak_alpha(img, b, ox, oy)
				_peaks.append({"w": w, "s": s, "p": peak})
				if peak < 0.35:
					_failures.append("%s @ %dpx: نقطة ضايعة أو باهتة (أقصى تغطية %.2f)" % [w, s, peak])

	print("FONT CHECK: %d حالة، %d نقطة مفحوصة، %d فشل" % [_checked, _dots, _failures.size()])
	for f in _failures:
		print("  FAIL ", f)
	_peaks.sort_custom(func(a, b): return a["p"] < b["p"])
	for i in mini(6, _peaks.size()):
		print("  WEAKEST ", _peaks[i]["w"], " @", _peaks[i]["s"], "px peak=", "%.2f" % _peaks[i]["p"])
	if _failures.is_empty():
		print("RESULT: PASS")
		get_tree().quit(0)
	else:
		print("RESULT: FAIL")
		get_tree().quit(1)

func _peak_alpha(img: Image, blob: Array, ox: int, oy: int) -> float:
	var peak := 0.0
	for p in blob:
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				var x: int = p.x + ox + dx
				var y: int = p.y + oy + dy
				if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
					continue
				peak = maxf(peak, img.get_pixel(x, y).r)
	return peak

func _blobs(img: Image) -> Array:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	seen.fill(0)
	var out: Array = []
	for y in h:
		for x in w:
			var i := y * w + x
			if seen[i] == 1 or img.get_pixel(x, y).r <= 0.5:
				continue
			var blob: Array[Vector2i] = [Vector2i(x, y)]
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[i] = 1
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = p + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
						continue
					var j := q.y * w + q.x
					if seen[j] == 1 or img.get_pixel(q.x, q.y).r <= 0.5:
						continue
					seen[j] = 1
					stack.append(q)
					blob.append(q)
			out.append(blob)
	return out

func _render(text: String, size: int) -> Image:
	_label.text = text
	_label.add_theme_font_size_override("font_size", size)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()
