class_name PanelBase
extends Control
## أساس كل النوافذ المنبثقة: خلفية معتمة، عنوان، زر قفل، ومحتوى بيسكرول.
## Base for every popup panel: dim overlay, header, close button, scrolling body.

var title_key: String = ""
var title_label: Label = null
var content: VBoxContainer = null
var scroll: ScrollContainer = null
## تحت السكرول: أزرار اللوحة. بتفضل باينة دايمًا مهما طال المحتوى
var footer: VBoxContainer = null
var panel: PanelContainer = null
var scroll_bar: VScrollBar = null
## تلاشي آخر منطقة السكرول: بيقول «في كلام تحت» بدل ما كارت يتقص نصّه عند الحد.
var fade: TextureRect = null
## لوحة بارتفاع محتواها وبتتوسّط الشاشة (زي شاشة آخر اليوم) بدل ما تاخد الشاشة كلها
var fit_content: bool = false
## لوحة في نص الشاشة بعرض ثابت (مش على جنب) — للمحتوى الطويل اللي محتاج يتقرا
var center_sheet: bool = false
## تعتيم الخلفية: النوافذ المودالية بتحجب اللي وراها بدل ما يبان نصّه
var overlay_alpha: float = 0.64
var _scroll_hide: Timer = null

func setup_panel(new_title_key: String) -> void:
	title_key = new_title_key

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = L.layout_direction()
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UITheme.build()

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, overlay_alpha)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	if fit_content:
		# لوحة قد محتواها وبتتوسّط: مفيش سكرول ومفيش فراغ تحت الزرار
		var center := CenterContainer.new()
		center.name = "Sheet"
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.offset_top = 84.0
		center.offset_bottom = -18.0
		center.offset_left = 18.0
		center.offset_right = -18.0
		add_child(center)
		panel = PanelContainer.new()
		# العرض من المحتوى نفسه، وبحد أقصى ٨٠٪ من الشاشة
		panel.custom_minimum_size = Vector2(0, 0)
		panel.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.COL_PANEL.r, UITheme.COL_PANEL.g, UITheme.COL_PANEL.b, 1.0), 20, 1, UITheme.COL_GOLD_DARK))
		center.add_child(panel)
		var fbody := UITheme.vbox(12)
		panel.add_child(fbody)
		var fheader := UITheme.hbox(10)
		fbody.add_child(fheader)
		title_label = UITheme.label(L.t(title_key), 28, UITheme.COL_TEXT_ACCENT)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fheader.add_child(title_label)
		var fclose := UITheme.icon_button("res://assets/art/ui/icon_close.png", L.t("close"), 54)
		fclose.custom_minimum_size = Vector2(120, 54)
		fclose.pressed.connect(close)
		fheader.add_child(fclose)
		fbody.add_child(HSeparator.new())
		content = UITheme.vbox(10)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbody.add_child(content)
		visible = false
		return

	# لوحة في النص: عرض ثابت وهوامش متساوية يمين وشمال، وارتفاع ما بين الشريط وآخر الشاشة
	if center_sheet:
		# توسيط مضمون: CenterContainer بيحط اللوحة في نص الشاشة بالظبط
		var view_w0: float = get_viewport_rect().size.x
		var sheet_w0: float = clampf(view_w0 * 0.72, 760.0, 1000.0)
		var center := CenterContainer.new()
		center.name = "Sheet"
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.offset_top = 84.0
		center.offset_bottom = -18.0
		add_child(center)
		panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(sheet_w0, 0)
		center.add_child(panel)
		_build_body()
		visible = false
		return

	# في وضع العرض النوافذ بتبقى لوحة جانبية على اليمين (جهة البداية في RTL)
	var margin := MarginContainer.new()
	margin.name = "Sheet"
	margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
	margin.anchor_bottom = 1.0
	var view_w: float = get_viewport_rect().size.x
	var sheet_w: float = clampf(view_w * 0.56, 560.0, 760.0)
	margin.offset_left = 18.0
	margin.offset_right = 18.0 + sheet_w
	# اللوحة تبدأ تحت الشريط العلوي: عداد الفلوس مايتغطّاش أبدًا
	margin.offset_top = 84.0
	margin.offset_bottom = -14.0
	add_child(margin)

	panel = PanelContainer.new()
	margin.add_child(panel)
	_build_body()
	visible = false

func _build_body() -> void:
	var body := UITheme.vbox(12)
	panel.add_child(body)

	var header := UITheme.hbox(10)
	body.add_child(header)

	title_label = UITheme.label(L.t(title_key), 28, UITheme.COL_TEXT_ACCENT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	var close_btn := UITheme.icon_button("res://assets/art/ui/icon_close.png", L.t("close"), 54)
	close_btn.custom_minimum_size = Vector2(120, 54)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)

	var sep := HSeparator.new()
	body.add_child(sep)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	if center_sheet:
		# ارتفاع ثابت للمحتوى: النص الطويل بيتسكرول جوه، واللوحة ما بتكبرش لحد ما الأزرار تخرج
		scroll.custom_minimum_size = Vector2(0, 300)
	body.add_child(scroll)

	content = UITheme.vbox(10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	# الأزرار بره السكرول: مهما طال النص، «حدّث الآن» و«بعدين» بيفضلوا في الكادر
	footer = UITheme.vbox(8)
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(footer)

	# الشريط مش ثابت: بيبان وقت التمرير بس، وبعد ثانية سكون بيرجع مخفي.
	# بنخفيه بـmodulate مش بـvisible عشان مساحة الليّاوت ما تتغيّرش والكتابة العربية تفضل في مكانها.
	scroll_bar = scroll.get_v_scroll_bar()
	scroll_bar.modulate.a = 0.0
	if scroll_bar.has_signal("scrolling"):
		scroll_bar.scrolling.connect(show_scroll_bar)
	_make_fade()
	scroll.resized.connect(_sync_fade)
	scroll_bar.changed.connect(_sync_fade)

	_scroll_hide = Timer.new()
	_scroll_hide.one_shot = true
	_scroll_hide.wait_time = 1.0
	_scroll_hide.timeout.connect(hide_scroll_bar)
	add_child(_scroll_hide)

## تلاشي بلون اللوحة نفسه: شفاف من فوق ومعتم تحت، بارتفاع ٤٠ بكسل آخر السكرول.
func _make_fade() -> void:
	var g := Gradient.new()
	var base := Color(UITheme.COL_PANEL.r, UITheme.COL_PANEL.g, UITheme.COL_PANEL.b, 0.0)
	var solid := Color(UITheme.COL_PANEL.r, UITheme.COL_PANEL.g, UITheme.COL_PANEL.b, 1.0)
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([base, Color(solid.r, solid.g, solid.b, 0.8), solid])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 4
	tex.height = 96
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	fade = TextureRect.new()
	fade.texture = tex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.visible = false
	add_child(fade)

## يظهر بس لما يكون في محتوى تحت لسه ما اتشافش.
func _sync_fade() -> void:
	if fade == null or scroll == null or content == null:
		return
	var bar := scroll.get_v_scroll_bar()
	var more := content.size.y > scroll.size.y + 1.0 and bar.value < bar.max_value - bar.page - 1.0
	var r := scroll.get_global_rect()
	var origin := get_global_rect().position
	fade.position = Vector2(r.position.x - origin.x, r.end.y - origin.y - 48.0)
	fade.size = Vector2(r.size.x, 48.0)
	fade.visible = more

## بيتنادى مع أي حركة تمرير: يورّي الشريط ويبدأ عدّ السكون من الأول.
func show_scroll_bar() -> void:
	if scroll_bar == null:
		return
	scroll_bar.modulate.a = 1.0
	if _scroll_hide != null:
		_scroll_hide.start()

func hide_scroll_bar() -> void:
	if scroll_bar != null:
		scroll_bar.modulate.a = 0.0

func open() -> void:
	visible = true
	_refresh()

func close() -> void:
	visible = false

func _refresh() -> void:
	if content == null:
		return
	for child in content.get_children():
		child.queue_free()
	if title_label != null:
		title_label.text = L.t(title_key)
	build_content()
	_fit_width()
	if fade != null:
		await get_tree().process_frame
		_sync_fade()

## كل نافذة بتعيد تعريف الدالة دي.
func build_content() -> void:
	pass

## عرض لوحة fit_content = عرض أطول سطر فيها (بالخط الحقيقي)، بحد أقصى ٨٠٪ من الشاشة.
func _fit_width() -> void:
	if not fit_content or panel == null or content == null:
		return
	var widest := 0.0
	for c in content.get_children():
		if c is Label:
			var l := c as Label
			widest = maxf(widest, _text_width(l, l.text))
	var header := 0.0
	if title_label != null:
		header = _text_width(title_label, title_label.text) + 130.0
	var need := maxf(widest, header) + 52.0
	panel.custom_minimum_size.x = clampf(need, 320.0, get_viewport_rect().size.x * 0.8)

func _text_width(node: Label, text: String) -> float:
	var f := node.get_theme_font("font")
	var fs := node.get_theme_font_size("font_size")
	if f == null:
		return 0.0
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
