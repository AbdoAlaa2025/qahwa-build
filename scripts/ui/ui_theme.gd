class_name UITheme
extends RefCounted
## ثيم الواجهة: خط عربي (Almarai وCairo احتياطي)، ألوان القهوة، وأزرار كبيرة تتناسب مع اللمس.
## Shared theme: Arabic font, cafe palette, touch-sized controls.

const FONT_PATH := "res://assets/fonts/Almarai-Regular.ttf"
## Cairo احتياطي: بيتستخدم لأي حرف مش موجود في Almarai (فحص التغطية قال مفيش،
## بس بنسيبه شبكة أمان لأي نص جديد يدخل بعدين).
const FALLBACK_PATH := "res://assets/fonts/Cairo-Variable.ttf"
## وزن الخط: ٤٠٠ (الافتراضي) بيخلي نقط الحروف الصغيرة (ب/ج/خ) تتلاشى عند ١٦–٢٢px،
## فبنستخدم ٥٠٠ — واضح من غير ما يبقى تقيل.
const FONT_WEIGHT := 500
const WGHT_TAG := 0x77676874  # "wght"

# لوحة كافيه مشرقة: كروت بيضاء، نص غامق، ولمسة نعناعي.
const COL_BG := Color(0.980, 0.960, 0.930, 1.0)
const COL_PANEL := Color(1.0, 1.0, 1.0, 0.97)
const COL_PANEL_LIGHT := Color(0.949, 0.925, 0.882, 1.0)
const COL_GOLD := Color(0.361, 0.702, 0.620, 1.0)
const COL_GOLD_DARK := Color(0.243, 0.545, 0.482, 1.0)
const COL_CREAM := Color(0.216, 0.184, 0.157, 1.0)
const COL_MUTED := Color(0.451, 0.412, 0.373, 1.0)
const COL_GREEN := Color(0.451, 0.722, 0.420, 1.0)
const COL_RED := Color(0.859, 0.420, 0.361, 1.0)
const COL_TEAL := Color(0.176, 0.392, 0.373, 1.0)         # #2D6460 — عدّى 4.5 على أغمق سطح
## ألوان النص على الأسطح الفاتحة: كل واحد منها مقيس بتباين WCAG ≥ 4.5 على الأبيض
## (الوالد قاس اللقطة ورفض الأخضر/الأحمر الفاتحين: 2.5 و3.35). في تست بيحرس الأرقام دي.
const COL_TEXT_ACCENT := Color(0.102, 0.420, 0.341, 1.0)   # #1A6B57 — 6.39 على الأبيض و5.4 على أغمق سطح
const COL_TEXT_DANGER := Color(0.698, 0.227, 0.165, 1.0)   # #B23A2A — تباين 5.95

static var _font: Font = null
static var _theme: Theme = null

static func font() -> Font:
	if _font == null:
		if not ResourceLoader.exists(FONT_PATH):
			return null
		var base: FontFile = load(FONT_PATH)
		var fv := FontVariation.new()
		fv.base_font = base
		# Almarai خط ثابت الوزن (مش variable) فمفيش محور wght يتظبط، بنستخدم Regular
		if ResourceLoader.exists(FALLBACK_PATH):
			var cairo: FontFile = load(FALLBACK_PATH)
			var cf := FontVariation.new()
			cf.base_font = cairo
			cf.variation_opentype = {WGHT_TAG: FONT_WEIGHT}
			fv.fallbacks = [cf]
		_font = fv
	return _font

static func box(color: Color, radius: int = 16, border: int = 0, border_color: Color = COL_GOLD_DARK) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if border > 0:
		sb.border_width_left = border
		sb.border_width_right = border
		sb.border_width_top = border
		sb.border_width_bottom = border
		sb.border_color = border_color
	return sb

static func build() -> Theme:
	if _theme != null:
		return _theme
	var th := Theme.new()
	th.default_font = font()
	th.default_font_size = 22

	th.set_color("font_color", "Label", COL_CREAM)
	th.set_font_size("font_size", "Label", 22)

	th.set_stylebox("normal", "Button", box(COL_PANEL_LIGHT, 14, 1, COL_GOLD_DARK))
	th.set_stylebox("hover", "Button", box(COL_GOLD, 14))
	th.set_stylebox("pressed", "Button", box(COL_GOLD_DARK, 14))
	th.set_stylebox("disabled", "Button", box(Color(0.18, 0.15, 0.13, 0.8), 14))
	th.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 14, 2, COL_GOLD))
	th.set_color("font_color", "Button", COL_CREAM)
	th.set_color("font_hover_color", "Button", COL_BG)
	th.set_color("font_pressed_color", "Button", COL_CREAM)
	th.set_color("font_disabled_color", "Button", COL_MUTED)
	th.set_font_size("font_size", "Button", 22)

	th.set_stylebox("panel", "Panel", box(COL_PANEL, 20, 1, COL_GOLD_DARK))
	th.set_stylebox("panel", "PanelContainer", box(COL_PANEL, 20, 1, COL_GOLD_DARK))

	# مسار شريط الخبرة لازم يبان: الخلفية الغامقة كانت بتختفي في البانل فيبقى شكله إطار فاضي
	th.set_stylebox("background", "ProgressBar", box(Color(1.0, 0.95, 0.85, 0.16), 8))
	th.set_stylebox("fill", "ProgressBar", box(COL_GOLD, 8))
	th.set_color("font_color", "ProgressBar", COL_CREAM)

	# شريط تمرير مش باين: مفيش مسار خالص، والمقبض رفيع ٤px وشبه شفاف.
	# لييه مش بنستخدم box()؟ لأن box() بيحط هامش داخلي ١٤ من كل ناحية، وعرض
	# الـScrollBar في جودوت = أقصى (هامش المسار + هامش المقبض). فالشريط كان بيطلع
	# ٢٨px مهما صغّرنا نصف القطر. هنا بنسطّب الهوامش بنفسنا = ٢ + ٢ = ٤px.
	var bar_track := StyleBoxFlat.new()
	bar_track.bg_color = Color(0, 0, 0, 0.0)
	bar_track.content_margin_left = 2
	bar_track.content_margin_right = 2
	bar_track.content_margin_top = 0
	bar_track.content_margin_bottom = 0
	th.set_stylebox("scroll", "VScrollBar", bar_track)

	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(COL_GOLD_DARK.r, COL_GOLD_DARK.g, COL_GOLD_DARK.b, 0.55)
	grab.corner_radius_top_left = 2
	grab.corner_radius_top_right = 2
	grab.corner_radius_bottom_left = 2
	grab.corner_radius_bottom_right = 2
	grab.content_margin_left = 0
	grab.content_margin_right = 0
	grab.content_margin_top = 0
	grab.content_margin_bottom = 0
	th.set_stylebox("grabber", "VScrollBar", grab)
	th.set_stylebox("grabber_highlight", "VScrollBar", grab)
	th.set_stylebox("grabber_pressed", "VScrollBar", grab)

	# خط رفيع بدل الصندوق السميك: الصندوق كان بيتقري كأنه شريط تقدم مليان
	var sep := StyleBoxLine.new()
	sep.color = COL_GOLD_DARK
	sep.thickness = 2
	th.set_stylebox("separator", "HSeparator", sep)
	th.set_constant("separation", "HSeparator", 8)

	_theme = th
	return th

static func label(text: String, size: int = 22, color: Color = COL_CREAM, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if wrap else TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

static func button(text: String, min_height: int = 58, size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_height)
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	return b

## الزرار الأساسي: إطار ودهبي وده اللي اللاعب يدوس عليه في الشاشة.
## ثيم ٢٠٢٧ المعتمد (لوحات البداية): كريمي #FDF2E2 · بني القهوة #63371F · حبر #442616
const C27_BG := Color("fdf2e2")
const C27_INK := Color("442616")
const C27_BROWN := Color("63371f")
const C27_BROWN_DARK := Color("6b3e26")
const C27_ON_BROWN := Color("ddcbb4")
const C27_MUTED := Color("7a5a45")
const C27_PANEL := Color("fffaf2")
const C27_BORDER := Color("c9a887")

## زرار أساسي بثيم ٢٠٢٧: بني القهوة بنص كريمي
static func primary_2027(btn: Button) -> Button:
	btn.add_theme_stylebox_override("normal", box(C27_BROWN, 14, 2, C27_BROWN_DARK))
	btn.add_theme_stylebox_override("hover", box(Color("7a462a"), 14, 2, C27_BROWN_DARK))
	btn.add_theme_stylebox_override("pressed", box(Color("4f2b17"), 14, 2, C27_BROWN_DARK))
	btn.add_theme_stylebox_override("disabled", box(Color("c9b7a6"), 14, 2, C27_BORDER))
	btn.add_theme_color_override("font_color", C27_BG)
	btn.add_theme_color_override("font_hover_color", C27_BG)
	btn.add_theme_color_override("font_pressed_color", C27_BG)
	btn.add_theme_color_override("font_focus_color", C27_BG)
	return btn

## زرار ثانوي بثيم ٢٠٢٧: كريمي بحد بني ونص بني
static func ghost_2027(btn: Button) -> Button:
	btn.add_theme_stylebox_override("normal", box(C27_PANEL, 14, 2, C27_BORDER))
	btn.add_theme_stylebox_override("hover", box(Color("f6e7d3"), 14, 2, C27_BROWN))
	btn.add_theme_stylebox_override("pressed", box(Color("efdcc4"), 14, 2, C27_BROWN))
	btn.add_theme_color_override("font_color", C27_INK)
	btn.add_theme_color_override("font_hover_color", C27_INK)
	btn.add_theme_color_override("font_pressed_color", C27_INK)
	btn.add_theme_color_override("font_focus_color", C27_INK)
	return btn

static func primary(btn: Button) -> Button:
	# زرار أساسي نعناعي بنص أبيض — زي كروت الكافيه الفاتحة
	btn.add_theme_stylebox_override("normal", box(COL_GOLD, 12, 2, COL_GOLD_DARK))
	btn.add_theme_stylebox_override("hover", box(Color(0.30, 0.62, 0.55, 1.0), 12, 2, COL_GOLD_DARK))
	btn.add_theme_stylebox_override("pressed", box(COL_GOLD_DARK, 12, 2, COL_GOLD_DARK))
	btn.add_theme_stylebox_override("disabled", box(Color(0.78, 0.80, 0.78, 1.0), 12, 2, Color(0.70, 0.72, 0.70, 1.0)))
	# نص الزرار الأساسي أبيض صريح على النعناعي — مش دهبي ولا نعناعي فاتح
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.92))
	return btn

static func icon_button(icon_path: String, text: String, min_height: int = 62) -> Button:
	var b := button(text, min_height, 20)
	if ResourceLoader.exists(icon_path):
		b.icon = load(icon_path)
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		# الأيقونات الأصلية مرسومة كريمي فاتح على خلفية كريمي = مش بتتقري.
		# بنلوّنها تركوازي غامق زي باقي أيقونات اللعبة.
		b.add_theme_color_override("icon_normal_color", COL_TEAL)
		b.add_theme_color_override("icon_hover_color", COL_TEAL)
		b.add_theme_color_override("icon_pressed_color", COL_TEAL)
		b.add_theme_color_override("icon_focus_color", COL_TEAL)
		b.add_theme_color_override("icon_disabled_color", COL_MUTED)
	return b

static func spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c

static func hbox(separation: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h

static func vbox(separation: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v
