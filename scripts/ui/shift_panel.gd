class_name ShiftPanel
extends PanelBase
## شاشة آخر اليوم: الدخل والمصروف والصافي، والزباين اللي مشيوا من غير خدمة.
## End-of-day screen: income, spending, net, and customers who left unserved.

var summary: Dictionary = {}

func _init() -> void:
	fit_content = true

func show_summary(data: Dictionary) -> void:
	summary = data
	_refresh()

func build_content() -> void:
	var earned := int(summary.get("earned", 0))
	var spent := int(summary.get("spent", 0))
	var net := int(summary.get("net", earned - spent))
	var lost := int(summary.get("lost", 0))

	# سطور من غير لف: اللوحة بتاخد عرض أطول سطر
	content.add_child(UITheme.label(L.t("shift_hint"), 18, UITheme.COL_MUTED))
	content.add_child(UITheme.label(L.t("shift_income", {"value": L.money(earned)}), 24, UITheme.COL_CREAM))
	content.add_child(UITheme.label(L.t("shift_expense", {"value": L.money(spent)}), 24, UITheme.COL_CREAM))
	# الصافي: أخضر لما يبقى موجب، أحمر لما يبقى بالسالب
	var net_color := UITheme.COL_TEXT_ACCENT if net >= 0 else UITheme.COL_TEXT_DANGER
	content.add_child(UITheme.label(L.t("shift_net", {"value": L.money(net)}), 26, net_color))
	# صفر مش رقم مفيد: بنقوله بالكلام
	if lost == 0:
		content.add_child(UITheme.label(L.t("shift_lost_zero"), 22, UITheme.COL_TEAL))
	else:
		content.add_child(UITheme.label(L.t("shift_lost", {"value": L.num(lost)}), 22, UITheme.COL_TEXT_DANGER))

	var orders_failed := int(summary.get("orders_failed", 0))
	if orders_failed > 0:
		content.add_child(UITheme.label(L.t("shift_orders_failed", {"value": L.num(orders_failed)}), 22, UITheme.COL_TEXT_DANGER))

	var rating := String(summary.get("rating", ""))
	if not rating.is_empty():
		content.add_child(UITheme.label(L.t("reviews_average", {"value": rating}), 22, UITheme.COL_TEXT_ACCENT))

	content.add_child(UITheme.spacer(2))
	var btn := UITheme.button(L.t("shift_next"), 60, 22)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.primary(btn)
	btn.pressed.connect(_on_next)
	content.add_child(btn)

func _on_next() -> void:
	Audio.play_sfx("click")
	GameState.day_number += 1
	close()
	DayClock.start_shift()
