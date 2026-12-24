class_name HUD
extends CanvasLayer
## الواجهة العلوية والسفلية داخل القهوة + إدارة كل النوافذ.
## In-game HUD: money, level, XP, mission ticker, action bar, toasts, panels.

const StarRatingScene := preload("res://scripts/ui/star_rating.gd")

var cafe: Node = null
var root: Control = null
var gold_label: Label = null
var gems_label: Label = null
var level_label: Label = null
var pct_label: Label = null
var pct_sign: Label = null
var xp_bar: ProgressBar = null
var mission_label: Label = null
## كارت «التربيزة الجاية»: بيقول للاعب بالظبط محتاج إيه عشان يفتح تربيزة جديدة
var table_chip: PanelContainer = null
var table_chip_title: Label = null
var table_chip_req: Label = null
var clock_label: Label = null
var clock_suffix_label: Label = null
## نجوم التقييم في الشريط العلوي: ٥ نجوم + المتوسط — من Reviews
var stars: Control = null
var rating_label: Label = null
var table_chip_buy: Button = null
var table_chip_col: VBoxContainer = null
var toast_label: Label = null
var toast_tween: Tween = null
var toast_card: Panel = null
var placement_bar: HBoxContainer = null
var rotate_button: Button = null
var remove_button: Button = null
var store_button: Button = null
var cancel_button: Button = null
var panels: Dictionary = {}
var active_panel: PanelBase = null
var nav_root: Control = null
var nav_buttons: Array[TextureButton] = []
var nav_keys: Array[String] = []
var orders_badge: Label = null
var more_popup: PanelContainer = null
var more_open := false
## شريط كروت الأطباق الجاهزة تحت نص الشاشة: كارت يتلمس = الزبون المستني يتخدم
var dish_strip: HBoxContainer = null
var dish_scroll: ScrollContainer = null
var dish_bar_bg: Panel = null
## آخر مقاس اتظبط عليه الشريط — لو الشاشة اتغيّرت بعده بنعيد الليّاوت
var _nav_view := Vector2.ZERO

## شريط التنقل: ٤ أيقونات مرسومة تحت يمين، من غير أي كلام.
## الأرقام دي على أساس ١٢٨٠×٧٢٠ وبتكبر مع ارتفاع الشاشة.
const NAV_ICON := 90.0
const NAV_GAP := 14.0
const NAV_MARGIN := 22.0

func setup(cafe_ref: Node) -> void:
	cafe = cafe_ref
	# الكارت بيتبني في _ready قبل ما القهوة تتعرّف، فبنحدّثه هنا بعد الربط
	if gold_label != null:
		refresh()

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.name = "HUDRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.build()
	root.layout_direction = L.layout_direction()
	add_child(root)

	_build_top_bar()
	_build_bottom_bar()
	_build_toast()
	_build_placement_bar()
	_build_table_chip()
	_connect_signals()
	refresh()

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.name = "TopBar"
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 20
	panel.offset_right = -20
	panel.offset_top = 6
	panel.offset_bottom = 74
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)

	var box := UITheme.vbox(6)
	panel.add_child(box)

	var row := UITheme.hbox(14)
	box.add_child(row)

	level_label = UITheme.label("", 30, UITheme.COL_TEXT_ACCENT)
	level_label.custom_minimum_size = Vector2(150, 0)
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(level_label)
	# النسبة عنصرين منفصلين جنب المستوى: الترتيب من التخطيط مش من bidi — «٠٪» مش «٪٠»
	pct_label = UITheme.label("", 28, UITheme.COL_MUTED)
	pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct_label.custom_minimum_size = Vector2(64, 0)
	# اتجاه LTR صريح: الرقم وبعده النسبة زي ما هما مكتوبين — مفيش قلب bidi
	pct_label.text_direction = Control.TEXT_DIRECTION_LTR
	row.add_child(pct_label)

	gold_label = UITheme.label("", 34, UITheme.COL_CREAM)
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(gold_label)

	gems_label = UITheme.label("", 28, UITheme.COL_TEAL)
	gems_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gems_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gems_label.custom_minimum_size = Vector2(120, 0)
	row.add_child(gems_label)

	# مسافة بين عدّاد الجواهر والساعة — الشمال كان مزنوق
	var clock_gap := Control.new()
	clock_gap.custom_minimum_size = Vector2(14, 0)
	clock_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(clock_gap)

	# ساعة اللعبة: الأرقام لوحدها، و«ص/م» لافتة أصغر جنبها.
	# قبل كده كانوا نص واحد فذيل «ص» كان بيلزق في «٨» والاتنين يتقروا كرقم واحد.
	var clock_box := HBoxContainer.new()
	clock_box.name = "ClockBox"
	clock_box.add_theme_constant_override("separation", 7)
	clock_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	clock_box.custom_minimum_size = Vector2(104, 0)
	row.add_child(clock_box)

	clock_label = UITheme.label("", 24, UITheme.COL_CREAM)
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_label.text_direction = Control.TEXT_DIRECTION_LTR
	# من غير كده اللافتة بتطلب عرض ١ بكسل (سلوك الـellipsis) فتتقص وتختفي
	clock_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	clock_label.custom_minimum_size = Vector2(66, 0)
	clock_box.add_child(clock_label)

	clock_suffix_label = UITheme.label("", 17, UITheme.COL_MUTED)
	clock_suffix_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock_suffix_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	clock_suffix_label.custom_minimum_size = Vector2(18, 0)
	clock_box.add_child(clock_suffix_label)
	# النجوم آخر عنصر في الصف: في RTL بتبقى على أقصى شمال الشريط
	stars = StarRatingScene.new()
	row.add_child(stars)
	rating_label = UITheme.label(_rating_text(), 28, UITheme.COL_MUTED)
	rating_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rating_label.custom_minimum_size = Vector2(190, 0)
	rating_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	row.add_child(rating_label)



	xp_bar = ProgressBar.new()
	xp_bar.visible = false  # الشريط كان بيبان كإطار ذهبي مقطوع من حافة الشاشة — الخبرة بقت في لافتة المستوى
	xp_bar.custom_minimum_size = Vector2(0, 16)
	xp_bar.max_value = 100.0
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(xp_bar)

	mission_label = UITheme.label("", 18, UITheme.COL_MUTED, true)
	mission_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mission_label.offset_left = 60.0
	mission_label.offset_right = -40.0
	mission_label.offset_top = 90
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mission_label.clip_text = true
	mission_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mission_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mission_label)
	_log_money.call_deferred()
	_log_stars.call_deferred()

## تشخيص: النص الظاهر للفلوس بالحرف — بيتطبع مرة عند بناء الشريط (بيظهر في logcat على الجهاز)
func _log_money() -> void:
	if gold_label != null:
		print("HUD_MONEY ", gold_label.text, " raw=", GameState.gold)

## تشخيص التقييم: المتوسط اللي بيتكتب + عدد التقييمات + النجوم الملوّنة الفعلية.
## أي كلام عن النجوم بيتحسم من السطر ده، مش من العين.
func _log_stars() -> void:
	var filled := 0
	if stars != null and stars.has_method("filled_stars"):
		filled = int(stars.call("filled_stars"))
	print("HUD_STARS avg=", Reviews.average_text(), " n=", Reviews.count(), " filled=", filled)

func _build_bottom_bar() -> void:
	# شريط أيقونات تحت يمين: مفيش أزرار نص ولا رايل بياخد مساحة من الكافيه
	nav_root = Control.new()
	nav_root.name = "NavBar"
	nav_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(nav_root)

	var entries := [
		{"key": "orders", "icon": "res://assets/art/ui/nav_orders.png"},
		{"key": "recipes", "icon": "res://assets/art/ui/nav_recipes.png"},
		{"key": "shop", "icon": "res://assets/art/ui/nav_shop.png"},
		{"key": "more", "icon": "res://assets/art/ui/nav_more.png"},
	]
	for e in entries:
		var entry: Dictionary = e
		var b := TextureButton.new()
		b.name = "Nav_" + String(entry["key"])
		var path := String(entry["icon"])
		if ResourceLoader.exists(path):
			b.texture_normal = load(path)
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.pressed.connect(_on_nav_button.bind(String(entry["key"])))
		nav_root.add_child(b)
		nav_buttons.append(b)
		nav_keys.append(String(entry["key"]))

	# شارة العدد على الطلبات — فوق يمين الأيقونة (اتجاه عربي)
	orders_badge = Label.new()
	orders_badge.name = "OrdersBadge"
	orders_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orders_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	orders_badge.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.749, 0.29, 0.235, 1.0)
	bsb.border_color = Color(0.988, 0.965, 0.910, 1.0)
	bsb.set_border_width_all(3)
	bsb.set_corner_radius_all(18)
	bsb.content_margin_left = 0
	bsb.content_margin_right = 0
	bsb.content_margin_top = 0
	bsb.content_margin_bottom = 0
	orders_badge.add_theme_stylebox_override("normal", bsb)
	orders_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orders_badge.visible = false
	nav_root.add_child(orders_badge)

	_build_more_popup()
	_build_dish_strip()
	_layout_nav()
	get_viewport().size_changed.connect(_layout_nav)


## الشريط كله بيتقاس من ارتفاع الشاشة: ٩٠px على ٧٢٠، و١٢٠px على ١٠٨٠.
## الأيقونات بتترتب من اليمين للشمال: الطلبات · الوصفات · السوق · المزيد.
func _process(_delta: float) -> void:
	# مقاس الشاشة ممكن يستقر بعد أول ليّاوت (شريط النظام/دوران)، فبنراقبه كل فريم
	if nav_root == null or nav_buttons.is_empty():
		return
	if get_viewport().get_visible_rect().size != _nav_view:
		_layout_nav()
	if rating_label != null:
		rating_label.text = _rating_text()


## «٤.٣ · ١٢ تقييم» — المتوسط لوحده بيوهم إن فيه تقييمات كتير، فبنكتب العدد جنبه
func _rating_text() -> String:
	var n := Reviews.count()
	if n <= 0:
		return Reviews.average_text()
	return "%s · %s" % [Reviews.average_text(), L.t("reviews_count", {"value": L.num(n)})]

func _layout_nav() -> void:
	if nav_root == null or nav_buttons.is_empty():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var icon: float = clampf(roundf(view.y * (NAV_ICON / 720.0)), 64.0, 132.0)
	var gap: float = roundf(icon * (NAV_GAP / NAV_ICON))
	var margin: float = roundf(icon * (NAV_MARGIN / NAV_ICON))
	var count: float = float(nav_buttons.size())
	var total_w: float = icon * count + gap * (count - 1.0)
	var bottom: float = _safe_bottom_inset() + margin
	nav_root.position = Vector2(view.x - total_w - margin, view.y - icon - bottom)
	nav_root.size = Vector2(total_w, icon)
	_nav_view = view
	for i in range(nav_buttons.size()):
		var b: TextureButton = nav_buttons[i]
		b.position = Vector2(total_w - icon - float(i) * (icon + gap), 0.0)
		b.size = Vector2(icon, icon)
		b.custom_minimum_size = Vector2(icon, icon)
	if orders_badge != null:
		var badge_r: float = roundf(icon * 0.19)
		orders_badge.size = Vector2(badge_r * 2.0, badge_r * 2.0)
		orders_badge.position = Vector2(total_w - icon * 0.14 - badge_r, -badge_r * 0.55)
		orders_badge.add_theme_font_size_override("font_size", int(roundf(icon * 0.22)))
		orders_badge.add_theme_stylebox_override("normal", _badge_style(badge_r))
	# شريط وضع الأثاث مايدخلش تحت شريط الأيقونات
	if placement_bar != null:
		placement_bar.offset_right = -(total_w + margin * 2.0)
	if more_popup != null and more_open:
		_place_more_popup()


## كروت الأطباق الجاهزة: كل كارت فيه صورة الطبق وعدد اللي متاح منه.
func _build_dish_strip() -> void:
	# شريط ملزوق تحت الشاشة (مش كارت عايم في النص): سكرول أفقي لو الكروت كتير
	# خلفية مدوّرة تحت الكروت عشان الشريط يتقري كصينية أطباق مش كارت عايم
	dish_bar_bg = Panel.new()
	dish_bar_bg.name = "DishBarBg"
	dish_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb2 := UITheme.box(Color("fffaf2"), 20, 2, UITheme.COL_GOLD_DARK)
	bsb2.shadow_color = Color(0.16, 0.11, 0.07, 0.18)
	bsb2.shadow_size = 8
	dish_bar_bg.add_theme_stylebox_override("panel", bsb2)
	root.add_child(dish_bar_bg)
	dish_scroll = ScrollContainer.new()
	dish_scroll.name = "DishScroll"
	dish_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dish_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dish_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(dish_scroll)
	dish_strip = UITheme.hbox(10)
	dish_strip.name = "DishStrip"
	dish_strip.alignment = BoxContainer.ALIGNMENT_END
	dish_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dish_scroll.add_child(dish_strip)


func _refresh_dish_strip() -> void:
	if dish_strip == null:
		return
	for c in dish_strip.get_children():
		c.queue_free()
	var ids: Array = Data.recipes_unlocked(GameState.level)
	var shown := 0
	for rid in ids:
		if shown >= 5:
			break
		var n: int = GameState.ready_count(String(rid))
		if n <= 0:
			continue
		var path := "res://assets/art/dishes/%s.png" % String(rid)
		if not ResourceLoader.exists(path):
			continue
		var card := Button.new()
		# مساحة لمس ٩٦px (أكبر من ٤٨dp) — الكارت لازم يتلمس بإيد حقيقية
		card.custom_minimum_size = Vector2(96, 96)
		card.focus_mode = Control.FOCUS_NONE
		card.icon = load(path)
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 44)
		card.text = "×%d" % n
		card.add_theme_font_size_override("font_size", 15)
		var sb := UITheme.box(UITheme.COL_PANEL_LIGHT, 12, 2, UITheme.COL_GOLD_DARK)
		card.add_theme_stylebox_override("normal", sb)
		card.pressed.connect(_on_dish_card.bind(String(rid)))
		dish_strip.add_child(card)
		shown += 1
	# الشريط ملزوق تحت: من الحافة الشمال لحد شريط الأيقونات، وارتفاعه على قد الكارت
	var view: Vector2 = get_viewport().get_visible_rect().size
	var icon: float = clampf(roundf(view.y * (NAV_ICON / 720.0)), 64.0, 132.0)
	var margin: float = roundf(icon * (NAV_MARGIN / NAV_ICON))
	var bar_h: float = 96.0
	var bottom: float = _safe_bottom_inset() + margin + icon + 10.0
	var left_x: float = 16.0
	var right_x: float = view.x - (icon * 4.0 + margin * 3.0) - margin * 2.0
	if dish_scroll != null:
		# عرض على قد المحتوى: حد أدنى ٣ خانات، وحد أقصى لحد شريط الأيقونات
		var cards: int = maxi(shown, 3)
		var want_w: float = float(cards) * 96.0 + float(cards - 1) * 10.0 + 40.0
		var bar_w: float = clampf(want_w, 3.0 * 96.0 + 2.0 * 10.0 + 40.0, maxf(200.0, right_x - left_x))
		left_x = right_x - bar_w
		dish_scroll.position = Vector2(left_x + 10.0, view.y - bottom - bar_h + 8.0)
		dish_scroll.size = Vector2(bar_w - 20.0, bar_h - 16.0)
		dish_scroll.visible = shown > 0
		if dish_bar_bg != null:
			dish_bar_bg.position = Vector2(left_x, view.y - bottom - bar_h)
			dish_bar_bg.size = Vector2(bar_w, bar_h)
			dish_bar_bg.visible = shown > 0
	dish_strip.custom_minimum_size = Vector2(0, bar_h - 16.0)
	dish_strip.visible = shown > 0
	if shown > 0:
		# الكروت فوق أي طبقة تانية (التلميح/الفقاعات) عشان تتلمس دايمًا
		dish_strip.move_to_front()


func _on_dish_card(recipe_id: String) -> void:
	Audio.play_sfx("click")
	var cv: Node = cafe
	if cv != null and cv.has_method("serve_ready_dish"):
		cv.serve_ready_dish(recipe_id)
	refresh()


func _badge_style(radius: float) -> StyleBoxFlat:
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.749, 0.29, 0.235, 1.0)
	bsb.border_color = Color(0.988, 0.965, 0.910, 1.0)
	bsb.set_border_width_all(3)
	bsb.set_corner_radius_all(int(radius))
	bsb.content_margin_left = 0
	bsb.content_margin_right = 0
	bsb.content_margin_top = 0
	bsb.content_margin_bottom = 0
	return bsb


func _on_nav_button(key: String) -> void:
	Audio.play_sfx("click")
	if key == "more":
		_toggle_more()
		return
	_close_more()
	open_panel(key)


## بانل «المزيد»: المهام والمخزون والعمال والتوسعة والإعدادات
func _build_more_popup() -> void:
	more_popup = PanelContainer.new()
	more_popup.name = "MorePopup"
	var sb := UITheme.box(UITheme.COL_PANEL, 20, 1, UITheme.COL_GOLD_DARK)
	sb.shadow_color = Color(0.16, 0.11, 0.07, 0.34)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 5)
	more_popup.add_theme_stylebox_override("panel", sb)
	more_popup.visible = false
	more_popup.layout_direction = L.layout_direction()
	nav_root.add_child(more_popup)

	var col := UITheme.vbox(8)
	more_popup.add_child(col)

	var entries := [
		{"key": "missions", "icon": "res://assets/art/ui/icon_missions.png", "label": "btn_missions"},
		{"key": "inventory", "icon": "res://assets/art/ui/icon_inventory.png", "label": "btn_inventory"},
		{"key": "staff", "icon": "res://assets/art/ui/icon_workers.png", "label": "btn_staff"},
		{"key": "expansion", "icon": "res://assets/art/ui/icon_decor.png", "label": "btn_expansion"},
		{"key": "settings", "icon": "res://assets/art/ui/icon_settings.png", "label": "btn_settings"},
	]
	for e in entries:
		var entry: Dictionary = e
		var b := UITheme.icon_button(String(entry["icon"]), L.t(String(entry["label"])), 54)
		b.add_theme_font_size_override("font_size", 19)
		b.add_theme_constant_override("icon_max_width", 28)
		b.pressed.connect(_on_bar_button.bind(String(entry["key"])))
		col.add_child(b)


func _place_more_popup() -> void:
	if more_popup == null or nav_buttons.is_empty():
		return
	more_popup.reset_size()
	var w: float = maxf(250.0, more_popup.size.x)
	var h: float = more_popup.size.y + 30.0
	var more_btn: TextureButton = nav_buttons[nav_buttons.size() - 1]
	var view: Vector2 = get_viewport().get_visible_rect().size
	var gx: float = nav_root.position.x + more_btn.position.x + more_btn.size.x - w
	gx = clampf(gx, 12.0, maxf(12.0, view.x - w - 12.0))
	var gy: float = nav_root.position.y + more_btn.position.y - h - 12.0
	more_popup.size = Vector2(w, h)
	more_popup.position = Vector2(gx - nav_root.position.x, gy - nav_root.position.y)


func _toggle_more() -> void:
	if more_popup == null:
		return
	more_open = not more_popup.visible
	more_popup.visible = more_open
	if more_open:
		Audio.play_sfx("menu_open")
		_hide_toast()
		# الارتفاع الصح بيبان بعد أول فريم للّيَاوت
		await get_tree().process_frame
		_place_more_popup()


func _close_more() -> void:
	more_open = false
	if more_popup != null:
		more_popup.visible = false


## شارة عدد الطلبات المستنية
func _refresh_orders_badge() -> void:
	if orders_badge == null:
		return
	var n: int = 0
	if Orders != null:
		n = Orders.pending.size()
	orders_badge.visible = n > 0
	orders_badge.text = L.num(n) if n < 10 else "9+"


## الهامش السفلي الآمن: شريط الإيماءات أو الزوايا المستديرة بيتحوّل من بكسلات
## الشاشة لبكسلات الواجهة (اللعبة بتستخدم canvas_items + expand).
func _safe_bottom_inset() -> float:
	var win: Vector2i = DisplayServer.window_get_size()
	if win.y <= 0:
		return 0.0
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var px: float = maxf(0.0, float(win.y - safe.end.y))
	var view: Vector2 = get_viewport().get_visible_rect().size
	return px * (view.y / float(win.y))

## عرض الرايل الحقيقي مش ثابت (بيكبر مع نص الأزرار)، فهامش سطر التلميح
## بيتحسب من العرض الفعلي بعد ما التخطيط يستقر.
func _sync_toast_margin() -> void:
	if toast_label == null:
		return
	toast_label.offset_left = 24.0
	toast_label.clip_text = false
	toast_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	toast_label.offset_right = -20.0
	# الشريط بياخد نفس صندوق النص بالظبط (نفس الاتجاه RTL) فمستحيل يتعدّى الرايل
	_fit_toast_card.call_deferred()

func _build_toast() -> void:
	# كارت أبيض صغير على قد النص — مفيش شريط غامق بيقطع الكادر
	var card := Panel.new()
	toast_card = card
	card.name = "ToastCard"
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.999, 0.997, 0.992, 0.97)
	csb.border_color = Color("63371f")
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(14)
	csb.shadow_color = Color(0.0, 0.0, 0.0, 0.10)
	csb.shadow_size = 6
	card.add_theme_stylebox_override("panel", csb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate = Color(1, 1, 1, 0)
	root.add_child(card)
	toast_label = UITheme.label("", 22, UITheme.COL_CREAM, true)
	toast_label.name = "Toast"
	# مفيش رايل خلاص، فالتلميح بياخد العرض كله (الهامش بيتظبط في _sync_toast_margin)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_label.offset_left = 34.0
	toast_label.offset_right = -20.0
	toast_label.offset_top = -420
	toast_label.offset_bottom = -328
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.modulate = Color(1, 1, 1, 0)
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_label)

func _build_placement_bar() -> void:
	placement_bar = UITheme.hbox(10)
	placement_bar.name = "PlacementBar"
	placement_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	placement_bar.offset_left = 24
	placement_bar.offset_right = -196
	placement_bar.offset_top = -108
	placement_bar.offset_bottom = -28
	placement_bar.visible = false
	root.add_child(placement_bar)

	rotate_button = UITheme.button(L.t("rotate"), 70, 20)
	rotate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotate_button.pressed.connect(_on_rotate)
	placement_bar.add_child(rotate_button)

	store_button = UITheme.button(L.t("store_item"), 70, 20)
	store_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_button.pressed.connect(_on_store)
	placement_bar.add_child(store_button)

	remove_button = UITheme.button(L.t("remove"), 70, 20)
	remove_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remove_button.pressed.connect(_on_remove)
	placement_bar.add_child(remove_button)

	cancel_button = UITheme.button(L.t("cancel_placement"), 70, 20)
	cancel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_button.pressed.connect(_on_cancel_placement)
	placement_bar.add_child(cancel_button)

func _connect_signals() -> void:
	EventBus.gold_changed.connect(func(_t: int, _d: int, _r: String) -> void: refresh())
	EventBus.gems_changed.connect(func(_t: int, _d: int, _r: String) -> void: refresh())
	EventBus.xp_changed.connect(func(_c: int, _n: int) -> void: refresh())
	EventBus.level_changed.connect(func(_l: int) -> void: refresh())
	EventBus.stat_changed.connect(func(_k: String, _t: int, _d: int) -> void: refresh_missions())
	EventBus.mission_completed.connect(func(_id: String) -> void:
		refresh_missions()
		Audio.play_sfx("mission_complete"))
	EventBus.notify.connect(show_toast)
	EventBus.placement_mode_changed.connect(_on_placement_mode)
	EventBus.staff_changed.connect(func() -> void: refresh())
	DayClock.minute_changed.connect(_on_minute_changed)
	DayClock.shift_ended.connect(_on_shift_ended)

## كارت التربيزة الجاية: اسم الخانة، السعر، وشرط الفتح، وزرار «افتحها».
func _build_table_chip() -> void:
	# شريط رفيع تحت الشريط العلوي بدل الكارت الكبير: «تريزة جديدة بـ…» + الشرط + زرار الشراء
	table_chip = PanelContainer.new()
	table_chip.name = "TableChip"
	table_chip.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var rail_left := not L.is_rtl()
	table_chip.anchor_top = 0.0
	table_chip.anchor_bottom = 0.0
	table_chip.offset_top = 96.0
	table_chip.offset_bottom = 150.0
	if rail_left:
		table_chip.anchor_left = 1.0
		table_chip.anchor_right = 1.0
		table_chip.offset_left = -18.0 - 470.0
		table_chip.offset_right = -18.0
	else:
		table_chip.anchor_left = 0.0
		table_chip.anchor_right = 0.0
		table_chip.offset_left = 18.0
		table_chip.offset_right = 18.0 + 470.0
	var chip_sb := UITheme.box(UITheme.COL_PANEL, 20, 1, UITheme.COL_GOLD_DARK)
	chip_sb.shadow_color = Color(0.16, 0.11, 0.07, 0.34)
	chip_sb.shadow_size = 12
	chip_sb.shadow_offset = Vector2(0, 5)
	chip_sb.content_margin_left = 14
	chip_sb.content_margin_right = 14
	chip_sb.content_margin_top = 6
	chip_sb.content_margin_bottom = 6
	table_chip.add_theme_stylebox_override("panel", chip_sb)
	root.add_child(table_chip)

	var row := UITheme.hbox(10)
	table_chip.add_child(row)
	# السعر فوق وشرط الفتح تحته — الشرط لازم يبان، مش يتزق بره الكارت
	var texts := UITheme.vbox(0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	table_chip_title = UITheme.label("", 17, UITheme.COL_CREAM, false)
	table_chip_title.layout_direction = L.layout_direction()
	table_chip_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	table_chip_title.clip_text = true
	table_chip_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	table_chip_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_child(table_chip_title)
	table_chip_req = UITheme.label("", 15, UITheme.COL_MUTED, false)
	table_chip_req.layout_direction = L.layout_direction()
	table_chip_req.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	table_chip_req.autowrap_mode = TextServer.AUTOWRAP_OFF
	texts.add_child(table_chip_req)
	table_chip_buy = UITheme.button(L.t("slot_buy"), 40, 16)
	table_chip_buy.layout_direction = L.layout_direction()
	table_chip_buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.primary(table_chip_buy)
	table_chip_buy.pressed.connect(_on_table_chip_buy)
	row.add_child(table_chip_buy)

func _on_table_chip_buy() -> void:
	Audio.play_sfx("click")
	var cv: Node = cafe
	if cv == null:
		cv = get_parent()
	if cv != null and cv.has_method("buy_next_table_slot"):
		cv.buy_next_table_slot()
	refresh()

## بيحدّث كارت التربيزة: السعر، شرط المستوى، وزرار الشراء شغال ولا لأ.
func _refresh_table_chip() -> void:
	if table_chip == null or table_chip_title == null:
		return
	var cv: Node = cafe
	if cv == null:
		cv = get_parent()
	var slot: Dictionary = {}
	if cv != null and cv.has_method("shown_table_slot"):
		slot = cv.shown_table_slot()
	elif cv != null and cv.has_method("next_table_slot"):
		slot = cv.next_table_slot()
	if slot.is_empty():
		table_chip.visible = false
		return
	table_chip.visible = true
	var price := int(slot.get("price", 0))
	var need_level := int(slot.get("level", 1))
	table_chip_title.text = L.t("slot_chip_title", {"price": L.money(price)})
	if need_level > GameState.level:
		table_chip_req.text = L.t("slot_need_level", {"value": L.num(need_level)})
		table_chip_req.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)
		table_chip_buy.disabled = true
		table_chip_buy.modulate = Color(1, 1, 1, 0.60)
	elif not Economy.can_afford(price):
		table_chip_req.text = L.t("slot_need_gold", {"price": L.money(price)})
		table_chip_req.add_theme_color_override("font_color", UITheme.COL_TEXT_DANGER)
		table_chip_buy.disabled = true
		table_chip_buy.modulate = Color(1, 1, 1, 0.60)
	else:
		table_chip_req.text = L.t("slot_ready")
		table_chip_req.add_theme_color_override("font_color", UITheme.COL_GREEN)
		table_chip_buy.disabled = false
		# نص أبيض صريح على النعناعي — نفس قاعدة كل زرار أساسي في اللعبة
		table_chip_buy.modulate = Color(1, 1, 1, 1)
		table_chip_buy.add_theme_color_override("font_color", Color(1, 1, 1, 1))
		table_chip_buy.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
		table_chip_buy.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
	# الارتفاع بيتحسب من المحتوى الفعلي بعد الليّاوت (مش رقم ثابت) — العنوان بيلفّ
	# سطرين أحيانًا، والثابت كان بيقصّه من فوق
	_fit_table_chip()

func refresh() -> void:
	if gold_label == null:
		return
	var xp_pct: int = int(round(Progression.ratio() * 100.0))
	level_label.text = L.level_label(GameState.level)
	# النسبة بتظهر بس لما تبقى فوق الصفر — «٠٪» بتتقري علامة نسبة فاضية
	pct_label.text = (L.num(xp_pct) + "٪") if xp_pct > 0 else ""
	gold_label.text = L.money(GameState.gold)
	if clock_label != null:
		clock_label.text = DayClock.clock_digits()
	if clock_suffix_label != null:
		clock_suffix_label.text = DayClock.clock_suffix()
	gems_label.text = "◆ " + L.num(GameState.gems)
	xp_bar.value = Progression.ratio() * 100.0
	refresh_missions()
	_refresh_table_chip()
	_refresh_orders_badge()
	_refresh_dish_strip()

func refresh_missions() -> void:
	if mission_label == null:
		return
	var best := ""
	for m in Missions.list("main"):
		var row: Dictionary = m
		if String(row.get("status", "")) == "completed":
			continue
		if not bool(row.get("unlocked", true)):
			continue
		var def: Dictionary = row.get("def", {})
		best = "%s  (%s)" % [L.name_of(def, "title"), L.progress_text(int(row["progress"]), int(row["target"]))]
		break
	if best.is_empty():
		for m in Missions.list("daily"):
			var row2: Dictionary = m
			if String(row2.get("status", "")) == "completed":
				continue
			var def2: Dictionary = row2.get("def", {})
			best = "%s  (%s)" % [L.name_of(def2, "title"), L.progress_text(int(row2["progress"]), int(row2["target"]))]
			break
	mission_label.text = best

## الكارت بياخد عرض النص بالظبط وبيتوسّط في المساحة اللي قبل الرايل،
## عشان النص يبقى على خلفية بيضا واضحة بدل الشريط الغامق.
func _fit_toast_card() -> void:
	if toast_card == null or toast_label == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var left: float = toast_label.offset_left
	var right: float = view.x + toast_label.offset_right
	if right <= left:
		return
	var fs := 22
	var tw: float = UITheme.font().get_string_size(String(toast_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var card_w: float = clampf(tw + 52.0, 120.0, maxf(140.0, right - left))
	var cx: float = (left + right) * 0.5
	toast_card.offset_left = cx - card_w * 0.5
	toast_card.offset_right = cx + card_w * 0.5
	# الكارت فوق الصينية: الصينية بتبدأ عند view.y - 218
	toast_card.offset_top = view.y - 432.0
	toast_card.offset_bottom = view.y - 316.0

func show_toast(message: String, kind: String = "info") -> void:
	if toast_label == null:
		return
	toast_label.text = message
	# النص غامق على كارت أبيض في كل الحالات — اللون في إطار الكارت مش في النص
	var accent := Color("63371f")
	if kind == "error":
		accent = Color(0.85, 0.36, 0.32, 1.0)
	elif kind == "level":
		accent = Color(0.90, 0.72, 0.30, 1.0)
	var sb := toast_card.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent
	toast_label.add_theme_color_override("font_color", Color(0.13, 0.16, 0.15))
	toast_label.modulate = Color(1, 1, 1, 1)
	toast_card.modulate = Color(1, 1, 1, 1)
	_fit_toast_card()
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.9)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)
	toast_tween.parallel().tween_property(toast_card, "modulate:a", 0.0, 0.6)

## أي بانل بيفتح لازم يخبّي التلميح فعليًا، مش يسيبه باين وراه
func _hide_toast() -> void:
	if toast_card != null:
		toast_card.visible = false
	if toast_label != null:
		toast_label.modulate.a = 0.0
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()


func _on_bar_button(key: String) -> void:
	Audio.play_sfx("click")
	open_panel(key)

func open_panel(key: String) -> PanelBase:
	_close_more()
	_hide_toast()
	if active_panel != null and active_panel.visible:
		active_panel.close()
	var panel: PanelBase = panels.get(key, null)
	if panel == null:
		panel = _make_panel(key)
		if panel == null:
			return null
		panels[key] = panel
		root.add_child(panel)
	active_panel = panel
	panel.open()
	Audio.play_sfx("menu_open")
	return panel

func _make_panel(key: String) -> PanelBase:
	match key:
		"reviews":
			var rp := ReviewsPanel.new()
			rp.setup_panel("reviews_title")
			return rp
		"recipes":
			var p := RecipeBookPanel.new()
			p.setup_panel("recipe_book_title")
			return p
		"missions":
			var p2 := MissionsPanel.new()
			p2.setup_panel("missions_title")
			return p2
		"orders":
			var po := OrdersPanel.new()
			po.setup_panel("orders_title")
			return po
		"shop":
			var p3 := ShopPanel.new()
			p3.setup_panel("shop_title")
			p3.hud = self
			return p3
		"inventory":
			var p4 := InventoryPanel.new()
			p4.setup_panel("inventory_title")
			return p4
		"staff":
			var p6 := StaffPanel.new()
			p6.setup_panel("staff_title")
			return p6
		"expansion":
			var p7 := ExpansionPanel.new()
			p7.setup_panel("expansion_title")
			return p7
		"shift":
			var ps: PanelBase = load("res://scripts/ui/shift_panel.gd").new()
			ps.setup_panel("shift_title")
			return ps
		"settings":
			var p5 := SettingsPanel.new()
			p5.setup_panel("settings_title")
			return p5
	return null

func open_cooking(station: Station) -> void:
	if station == null:
		return
	var panel := CookingPanel.new()
	panel.station = station
	panel.setup_panel("station_title")
	root.add_child(panel)
	panel.open()
	active_panel = panel

func _on_placement_mode(mode: int, item_id: String) -> void:
	placement_bar.visible = mode != PlacementController.Mode.NONE
	remove_button.visible = mode == PlacementController.Mode.NONE
	if store_button != null:
		store_button.visible = mode == PlacementController.Mode.NONE
	if cafe != null and cafe.placement != null:
		pass
	if mode != PlacementController.Mode.NONE:
		show_toast(L.t("place_hint"), "info")

func _on_rotate() -> void:
	if cafe != null and cafe.placement != null:
		cafe.placement.rotate_ghost()
		Audio.play_sfx("click")

func _on_remove() -> void:
	if cafe == null:
		return
	var uid: int = int(cafe.get("selected_uid"))
	if uid > 0 and cafe.placement != null:
		cafe.placement.remove_item(uid)
		cafe.clear_selection()

func _on_store() -> void:
	if cafe == null:
		return
	var uid: int = int(cafe.get("selected_uid"))
	if uid > 0 and Expand.store_item(uid):
		Audio.play_sfx("click")
		cafe.clear_selection()

func _on_cancel_placement() -> void:
	if cafe != null and cafe.placement != null:
		cafe.placement.cancel()

## ارتفاع كارت التربيزة من محتواه الفعلي بعد الليّاوت.
func _fit_table_chip() -> void:
	if table_chip == null or table_chip_title == null or table_chip_req == null or table_chip_buy == null:
		return
	await get_tree().process_frame
	if table_chip == null or table_chip_title == null:
		return
	# الارتفاع من محتواه: سطر السعر + سطر الشرط + الزر — مش رقم ثابت بيقص السطر التاني
	table_chip.offset_bottom = table_chip.offset_top + maxf(54.0, table_chip.get_combined_minimum_size().y)

func _on_minute_changed(_minute: int) -> void:
	if clock_label != null:
		clock_label.text = DayClock.clock_digits()
	if clock_suffix_label != null:
		clock_suffix_label.text = DayClock.clock_suffix()

## آخر الشيفت: شاشة الدخل والمصروف والصافي والزباين اللي مشيوا
func _on_shift_ended(summary: Dictionary) -> void:
	var p: PanelBase = open_panel("shift")
	if p != null and p.has_method("show_summary"):
		p.show_summary(summary)
