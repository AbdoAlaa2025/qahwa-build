class_name HUD
extends CanvasLayer
## الواجهة العلوية والسفلية داخل القهوة + إدارة كل النوافذ.
## In-game HUD: money, level, XP, mission ticker, action bar, toasts, panels.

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
var rail_panel: PanelContainer = null
var rail_buttons: Array[Button] = []

const RAIL_W := 156.0
const RAIL_TOP := 116.0
const RAIL_BOTTOM_MARGIN := 42.0
## أقل هامش بين آخر زرار وحافة الشاشة الآمنة (شريط الإيماءات/الزوايا المستديرة).
const RAIL_SAFE_PAD := 28.0
const RAIL_GAP := 8
const RAIL_PAD := 32.0
const RAIL_BTN_MIN := 44.0
const RAIL_BTN_MAX := 92.0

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

	level_label = UITheme.label("", 24, UITheme.COL_GOLD)
	level_label.custom_minimum_size = Vector2(150, 0)
	level_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(level_label)
	# النسبة عنصرين منفصلين جنب المستوى: الترتيب من التخطيط مش من bidi — «٠٪» مش «٪٠»
	pct_label = UITheme.label("", 24, UITheme.COL_MUTED)
	pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pct_label.custom_minimum_size = Vector2(64, 0)
	# اتجاه LTR صريح: الرقم وبعده النسبة زي ما هما مكتوبين — مفيش قلب bidi
	pct_label.text_direction = Control.TEXT_DIRECTION_LTR
	row.add_child(pct_label)

	gold_label = UITheme.label("", 24, UITheme.COL_CREAM)
	gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(gold_label)

	gems_label = UITheme.label("", 24, UITheme.COL_TEAL)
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



	xp_bar = ProgressBar.new()
	xp_bar.visible = false  # الشريط كان بيبان كإطار ذهبي مقطوع من حافة الشاشة — الخبرة بقت في لافتة المستوى
	xp_bar.custom_minimum_size = Vector2(0, 16)
	xp_bar.max_value = 100.0
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(xp_bar)

	mission_label = UITheme.label("", 18, UITheme.COL_MUTED, true)
	mission_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mission_label.offset_left = RAIL_W + 60.0
	mission_label.offset_right = -(RAIL_W + 40.0)
	mission_label.offset_top = 90
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mission_label.clip_text = true
	mission_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	mission_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mission_label)

func _build_bottom_bar() -> void:
	# شريط تنقل جانبي على اليمين: مش بياكل مساحة طولية في وضع العرض
	rail_panel = PanelContainer.new()
	rail_panel.name = "SideRail"
	rail_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.add_child(rail_panel)

	var col := UITheme.vbox(RAIL_GAP)
	rail_panel.add_child(col)

	var entries := [
		{"key": "recipes", "icon": "res://assets/art/ui/icon_recipes.png", "label": "btn_recipes"},
		{"key": "missions", "icon": "res://assets/art/ui/icon_missions.png", "label": "btn_missions"},
		{"key": "orders", "icon": "res://assets/art/ui/icon_orders.png", "label": "btn_orders"},
		{"key": "shop", "icon": "res://assets/art/ui/icon_shop.png", "label": "btn_shop"},
		{"key": "inventory", "icon": "res://assets/art/ui/icon_inventory.png", "label": "btn_inventory"},
		{"key": "staff", "icon": "res://assets/art/ui/icon_workers.png", "label": "btn_staff"},
		{"key": "expansion", "icon": "res://assets/art/ui/icon_decor.png", "label": "btn_expansion"},
		{"key": "settings", "icon": "res://assets/art/ui/icon_settings.png", "label": "btn_settings"},
	]
	for e in entries:
		var entry: Dictionary = e
		var b := UITheme.icon_button(String(entry["icon"]), L.t(String(entry["label"])), 92)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_constant_override("icon_max_width", 22)
		b.pressed.connect(_on_bar_button.bind(String(entry["key"])))
		col.add_child(b)
		rail_buttons.append(b)

	_layout_rail()
	get_viewport().size_changed.connect(_layout_rail)


## ارتفاع الرايل وزرايره بيتحسب من ارتفاع الشاشة، فكل الأزرار بتبان على ١٢٨٠×٧٢٠
## وعلى ١٠٢٤×٦٠٠ من غير ما حاجة تتقطع.
func _layout_rail() -> void:
	if rail_panel == null or rail_buttons.is_empty():
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var count: float = float(rail_buttons.size())
	var bottom_margin: float = maxf(RAIL_BOTTOM_MARGIN, _safe_bottom_inset() + RAIL_SAFE_PAD)
	var avail: float = maxf(0.0, view.y - RAIL_TOP - bottom_margin)
	var per: float = floorf((avail - float(RAIL_GAP) * (count - 1.0) - RAIL_PAD) / count)
	per = clampf(per, 40.0, RAIL_BTN_MAX)
	var total: float = per * count + float(RAIL_GAP) * (count - 1.0) + RAIL_PAD
	for b in rail_buttons:
		b.custom_minimum_size = Vector2(0, per)
	rail_panel.offset_left = 14.0
	rail_panel.offset_right = 14.0 + RAIL_W
	rail_panel.offset_top = RAIL_TOP
	rail_panel.offset_bottom = RAIL_TOP + total
	_sync_toast_margin.call_deferred()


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
	if toast_label == null or rail_panel == null:
		return
	var w: float = rail_panel.size.x
	if w <= 0.0:
		w = RAIL_W
	toast_label.offset_left = w + 48.0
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
	csb.border_color = Color(0.36, 0.72, 0.62, 1.0)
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
	# بيتوقف قبل الرايل الجانبي عشان ميتقاطعش معاه (الهامش بيتظبط في _sync_toast_margin)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	toast_label.offset_left = RAIL_W + 34.0
	toast_label.offset_right = -20.0
	toast_label.offset_top = -196
	toast_label.offset_bottom = -104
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
	table_chip = PanelContainer.new()
	table_chip.name = "TableChip"
	# الكارت بيتحط في الناحية التانية من الرايل: الرايل يمين في العربي وشمال في الإنجليزي،
	# ولو حطينا الكارت على نفس الناحية بيدخل تحته ويستخبى. مرساة يدوية مش preset عشان مايتقلبش.
	table_chip.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var rail_left := not L.is_rtl()
	# الكارت فوق تحت الشريط: الناحية دي فاضية ومفيش زباين ولا ترابيزات تحته.
	table_chip.anchor_top = 0.0
	table_chip.anchor_bottom = 0.0
	if rail_left:
		table_chip.anchor_left = 1.0
		table_chip.anchor_right = 1.0
		table_chip.offset_left = -18.0 - 292.0
		table_chip.offset_right = -18.0
	else:
		table_chip.anchor_left = 0.0
		table_chip.anchor_right = 0.0
		table_chip.offset_left = 18.0
		table_chip.offset_right = 18.0 + 292.0
	table_chip.offset_top = 100.0
	table_chip.offset_bottom = 262.0
	# ظل خفيف تحت الكارت عشان مايبانش ملزوق على الحيطة
	var chip_sb := UITheme.box(UITheme.COL_PANEL, 20, 1, UITheme.COL_GOLD_DARK)
	chip_sb.shadow_color = Color(0.16, 0.11, 0.07, 0.34)
	chip_sb.shadow_size = 12
	chip_sb.shadow_offset = Vector2(0, 5)
	table_chip.add_theme_stylebox_override("panel", chip_sb)
	root.add_child(table_chip)
	var col := UITheme.vbox(6)
	table_chip_col = col
	table_chip.add_child(col)
	table_chip_title = UITheme.label("", 17, UITheme.COL_CREAM, true)
	table_chip_title.layout_direction = L.layout_direction()
	col.add_child(table_chip_title)
	table_chip_req = UITheme.label("", 15, UITheme.COL_MUTED, true)
	table_chip_req.layout_direction = L.layout_direction()
	col.add_child(table_chip_req)
	table_chip_buy = UITheme.button(L.t("slot_buy"), 44, 18)
	table_chip_buy.layout_direction = L.layout_direction()
	# الزرار الفعّال لازم يبان فعّال: إطار دهبي زي باقي الأزرار، والمقفول بس هو اللي باهت
	UITheme.primary(table_chip_buy)
	table_chip_buy.pressed.connect(_on_table_chip_buy)
	col.add_child(table_chip_buy)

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
		table_chip_req.add_theme_color_override("font_color", UITheme.COL_RED)
		table_chip_buy.disabled = true
		table_chip_buy.modulate = Color(1, 1, 1, 0.60)
	elif not Economy.can_afford(price):
		table_chip_req.text = L.t("slot_need_gold", {"price": L.money(price)})
		table_chip_req.add_theme_color_override("font_color", UITheme.COL_RED)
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
	toast_card.offset_top = view.y - 182.0
	toast_card.offset_bottom = view.y - 110.0

func show_toast(message: String, kind: String = "info") -> void:
	if toast_label == null:
		return
	toast_label.text = message
	# النص غامق على كارت أبيض في كل الحالات — اللون في إطار الكارت مش في النص
	var accent := Color(0.36, 0.72, 0.62, 1.0)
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
	toast_tween.tween_interval(3.4)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.6)
	toast_tween.parallel().tween_property(toast_card, "modulate:a", 0.0, 0.6)

func _on_bar_button(key: String) -> void:
	Audio.play_sfx("click")
	open_panel(key)

func open_panel(key: String) -> PanelBase:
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
	var need := table_chip_title.size.y + table_chip_req.size.y + table_chip_buy.size.y + 12.0 + 20.0
	table_chip.offset_bottom = table_chip.offset_top + clampf(need, 120.0, 260.0)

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
