class_name OrdersPanel
extends PanelBase
## لوحة الطلبات الخارجية: الطلبات المعروضة (اقبل/ارفض) والطلبات الشغالة
## (الأطباق، الوقت الباقي، الدفع، وزرار التسليم).
## External orders panel: offered orders (accept/decline) and running orders
## (dishes, time left, pay, and the deliver button).

func _ready() -> void:
	super._ready()
	EventBus.notify.connect(_on_any_change)
	EventBus.order_placed.connect(_on_order_signal)
	EventBus.order_paid.connect(_on_order_signal)

func _on_any_change(_message: String, _kind: String) -> void:
	_soft_refresh()

func _on_order_signal(_order: Dictionary) -> void:
	_soft_refresh()

func _soft_refresh() -> void:
	if visible:
		_refresh()

func build_content() -> void:
	content.add_child(UITheme.label(L.t("orders_offered"), 24, UITheme.COL_GOLD))
	var pending: Array = Orders.pending
	if pending.is_empty():
		content.add_child(UITheme.label(L.t("orders_empty_offered"), 19, UITheme.COL_MUTED))
	for o in pending:
		content.add_child(_offered_card(o))

	content.add_child(UITheme.spacer(12))
	content.add_child(UITheme.label(L.t("orders_active"), 24, UITheme.COL_GOLD))
	var active: Array = Orders.active
	if active.is_empty():
		content.add_child(UITheme.label(L.t("orders_empty_active"), 19, UITheme.COL_MUTED))
	for a in active:
		content.add_child(_active_card(a))

func _card_head(order: Dictionary) -> HBoxContainer:
	var head := UITheme.hbox(8)
	var dishes: Array = order.get("dishes", [])
	var title := UITheme.label(L.t("order_card_head", {
		"num": L.num(int(order.get("uid", 0))),
		"dishes": L.count_noun(dishes.size(), "dish"),
	}), 21, UITheme.COL_CREAM, true)
	# نوع الطلب الأول في الصف (يمين في العربي): تيك أواي / توصيل / كاترينج
	var kind := String(order.get("kind", "delivery"))
	var kind_label := UITheme.label(L.t("order_kind_" + kind), 17, UITheme.COL_TEAL)
	kind_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kind_label.custom_minimum_size = Vector2(76, 0)
	head.add_child(kind_label)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	return head

func _card_meta(order: Dictionary) -> Label:
	var left: float = maxf(0.0, float(order.get("deadline_left", 0.0)))
	var late := left <= 0.0
	var meta := UITheme.label(L.t("order_card_meta", {
		"pay": L.money(int(order.get("pay", 0))),
		"sec": L.duration(int(ceil(left))),
	}), 19, UITheme.COL_RED if late else UITheme.COL_MUTED)
	return meta

func _offered_card(order: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UITheme.vbox(8)
	card.add_child(col)
	col.add_child(_card_head(order))
	col.add_child(_card_meta(order))
	col.add_child(_dish_line(order))

	var row := UITheme.hbox(8)
	col.add_child(row)
	var uid: int = int(order.get("uid", 0))
	# الإجراء الأساسي (اقبل) على اليمين وبستايل بارز عشان الإيد تروحله على طول
	var accept := UITheme.button(L.t("order_accept"), 52, 20)
	accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.primary(accept)
	accept.pressed.connect(_on_accept.bind(uid))
	row.add_child(accept)
	var decline := UITheme.button(L.t("order_decline"), 52, 20)
	decline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decline.pressed.connect(_on_decline.bind(uid))
	row.add_child(decline)
	return card

func _active_card(order: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UITheme.vbox(8)
	card.add_child(col)
	col.add_child(_card_head(order))
	col.add_child(_card_meta(order))
	col.add_child(_dish_line(order))

	var uid: int = int(order.get("uid", 0))
	var ready: bool = Orders.can_deliver(uid)
	var deliver := UITheme.button(L.t("order_deliver"), 52, 20)
	deliver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deliver.disabled = not ready
	deliver.pressed.connect(_on_deliver.bind(uid))
	col.add_child(deliver)
	if not ready:
		col.add_child(UITheme.label(L.t("order_not_ready"), 18, UITheme.COL_GOLD))
	return card

## سطر الأطباق: كل طبق واسمه وعدده بلون عادي، والناقص في سطر لوحده.
## الأحمر معناه «فيه مشكلة» — فلازم جنبه كلمة تقول إيه المشكلة.
func _dish_line(order: Dictionary) -> VBoxContainer:
	var col := UITheme.vbox(4)
	# الأطباق بتلفّ على أكتر من سطر لما تكون كتير (الكاترينج ٤–٦ أطباق)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 6)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dishes: Array = order.get("dishes", [])
	var seen := {}
	for rid in dishes:
		var key := String(rid)
		seen[key] = int(seen.get(key, 0)) + 1
	var missing: Array = []
	for key in seen.keys():
		var need: int = int(seen[key])
		var have: int = GameState.ready_count(String(key))
		var recipe := Data.recipe(String(key))
		var name := L.name_of(recipe)
		# عزل الرقم (LRI…PDI) عشان «اسم × عدد» تفضل بنفس الترتيب جوه السطر العربي
		var txt := "%s × %s" % [name, "\u2066" + L.num(need) + "\u2069"]
		if have < need:
			missing.append(name)
		var pill := UITheme.label(txt, 18, UITheme.COL_CREAM)
		# لازم نص صريح للعرض: OVERRUN_TRIM بيخلّي أقل عرض = ١ بكسل فالكلمة تختفي جوه HBox
		pill.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		# الواجهة RTL، فـ LEFT هنا معناه آخر السطر ناحية اليمين على الشاشة
		pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(pill)
	col.add_child(row)
	if not missing.is_empty():
		col.add_child(UITheme.label(L.t("order_short", {"items": "، ".join(missing)}), 18, UITheme.COL_RED))
	return col

func _on_accept(uid: int) -> void:
	Audio.play_sfx("click")
	Orders.accept(uid)
	_refresh()

func _on_decline(uid: int) -> void:
	Audio.play_sfx("click")
	Orders.decline(uid)
	_refresh()

func _on_deliver(uid: int) -> void:
	Audio.play_sfx("coin")
	var res: Dictionary = Orders.deliver(uid)
	if not bool(res.get("ok", false)):
		EventBus.notify.emit(L.t("order_not_ready"), "warn")
	_refresh()
