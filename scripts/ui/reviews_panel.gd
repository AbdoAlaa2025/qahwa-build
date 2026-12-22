class_name ReviewsPanel
extends PanelBase
## تقييمات الزباين: المتوسط فوق، وآخر التقييمات بالنجوم والتعليق.
## Customer reviews: the average on top, then the latest reviews with stars and comment.

func build_content() -> void:
	var n := Reviews.count()
	# لو مفيش تقييمات: كلام بدل «★ —» — الشرطة مش قيمة
	var head_text := L.t("reviews_average_none") if n == 0 else L.t("reviews_average", {"value": Reviews.average_text()})
	var head := UITheme.label(head_text, 26, UITheme.COL_TEXT_ACCENT)
	content.add_child(head)
	# صفر مش معلومة: السطر بيتشال خالص بدل «آخر ٠ تقييم»
	if n > 0:
		var word := L.plural_ar(n, L.t("reviews_count_one"), L.t("reviews_count_two"),
			L.t("reviews_count_few"), L.t("reviews_count_many"))
		content.add_child(UITheme.label(L.t("reviews_count_line", {"value": word}), 18, UITheme.COL_MUTED))
	content.add_child(UITheme.spacer(10))
	var items: Array = Reviews.list()
	if items.is_empty():
		content.add_child(UITheme.label(L.t("reviews_empty"), 19, UITheme.COL_CREAM, true))
		return
	for e in items:
		var r: Dictionary = e
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UITheme.box(UITheme.COL_PANEL_LIGHT, 14))
		var col := UITheme.vbox(4)
		card.add_child(col)
		var stars := ""
		var star_count := int(r.get("stars", 3))
		for i in 5:
			stars += "★" if i < star_count else "☆"
		# عزل اتجاهي: النجوم تتقري من اليمين للشمال بنفس الترتيب
		col.add_child(UITheme.label(stars, 20, UITheme.COL_TEXT_ACCENT))
		var text := UITheme.label(String(r.get("text", "")), 19, UITheme.COL_CREAM, true)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(text)
		content.add_child(card)
