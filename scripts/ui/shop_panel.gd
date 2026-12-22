class_name ShopPanel
extends PanelBase
## السوق: أثاث، ديكور، ومكونات. الشراء بيمر على Economy وبعدها وضع العنصر.
## Shop: furniture, decor and ingredients. Purchases go through Economy.
## فيه بحث بالاسم وفلترة (الكل · في متناولي · مفتوح) — الفلتر بيفضل معاك وانت بتغيّر التاب.

var hud: HUD = null
var current_tab: String = "furnishing"
var tab_row: HBoxContainer = null

var _query: String = ""
var _filter: String = "all"
var _search: LineEdit = null
var _filter_row: HBoxContainer = null
var _list: VBoxContainer = null

func build_content() -> void:
	tab_row = UITheme.hbox(8)
	content.add_child(tab_row)
	_add_tab("furnishing", "shop_furniture")
	_add_tab("decor", "shop_decor")
	_add_tab("ingredients", "shop_ingredients")

	# البحث: بيفلتر وانت بتكتب، من غير ما اللوحة تقفل وتفتح
	_search = LineEdit.new()
	_search.placeholder_text = L.t("shop_search_hint")
	_search.text = _query
	_search.custom_minimum_size = Vector2(0, 64)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_size_override("font_size", 20)
	_search.add_theme_color_override("font_color", UITheme.COL_CREAM)
	_search.add_theme_color_override("font_placeholder_color", Color(0.47, 0.44, 0.40, 1.0))
	_search.add_theme_stylebox_override("normal", UITheme.box(UITheme.COL_PANEL_LIGHT, 12, 2, UITheme.COL_MUTED))
	_search.add_theme_stylebox_override("focus", UITheme.box(UITheme.COL_PANEL_LIGHT, 12, 2, UITheme.COL_GOLD))
	_search.text_changed.connect(_on_search_changed)
	content.add_child(_search)

	_filter_row = UITheme.hbox(8)
	content.add_child(_filter_row)

	_list = UITheme.vbox(10)
	content.add_child(_list)

	_rebuild_filters()
	_rebuild_list()

func _on_search_changed(t: String) -> void:
	_query = t
	_rebuild_list()

func _add_tab(key: String, label_key: String) -> void:
	var b := UITheme.button(L.t(label_key), 56, 20)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if key == current_tab:
		b.modulate = UITheme.COL_GOLD
	b.pressed.connect(func() -> void:
		current_tab = key
		Audio.play_sfx("click")
		_refresh())
	tab_row.add_child(b)

## الفلاتر المتاحة بتتغيّر حسب التاب: المكونات مالهاش «مفتوح» لأنها مش مقفولة بمستوى
func _filter_keys() -> Array:
	if current_tab == "ingredients":
		return ["all", "affordable"]
	return ["all", "affordable", "unlocked"]

func _filter_label(key: String) -> String:
	match key:
		"affordable": return L.t("filter_affordable")
		"unlocked": return L.t("filter_unlocked")
		_: return L.t("filter_all")

func _rebuild_filters() -> void:
	var keys := _filter_keys()
	# فلتر مش موجود في التاب الحالي (زي «مفتوح» جوه المكونات) بيرجع للكل
	if not keys.has(_filter):
		_filter = "all"
	if _filter_row == null:
		return
	for c in _filter_row.get_children():
		c.queue_free()
	for k in keys:
		var key := String(k)
		var b := UITheme.button(_filter_label(key), 50, 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if key == _filter:
			UITheme.primary(b)
		b.pressed.connect(func() -> void:
			_filter = key
			Audio.play_sfx("click")
			_rebuild_filters()
			_rebuild_list())
		_filter_row.add_child(b)

## مطابقة الاسم: بنشيل التشكيل والمسافات الزيادة، والعربي مالوش حالة أحرف
func _norm(s: String) -> String:
	var out := s.strip_edges()
	for d in ["\u064B", "\u064C", "\u064D", "\u064E", "\u064F", "\u0650", "\u0651", "\u0652", "\u0640"]:
		out = out.replace(d, "")
	out = out.replace("أ", "ا").replace("إ", "ا").replace("آ", "ا").replace("ى", "ي").replace("ة", "ه")
	return out.to_lower().replace(" ", "")

func _matches_query(name: String, extra: String) -> bool:
	var q := _norm(_query)
	if q == "":
		return true
	return _norm(name).find(q) >= 0 or _norm(extra).find(q) >= 0

func _passes_filter(price: int, unlock_level: int) -> bool:
	match _filter:
		"affordable": return Economy.can_afford(price)
		"unlocked": return unlock_level <= GameState.level
		_: return true

func _rebuild_list() -> void:
	if _list == null:
		return
	for c in _list.get_children():
		c.queue_free()
	var shown := 0
	if current_tab == "ingredients":
		shown = _build_ingredients()
	else:
		shown = _build_furniture(current_tab)
	if shown == 0:
		var empty := UITheme.label(L.t("shop_no_results"), 20, UITheme.COL_MUTED, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	if fade != null:
		await get_tree().process_frame
		_sync_fade()

func _build_furniture(category: String) -> int:
	var shown := 0
	for fid in Data.furniture_of_category(category):
		var item := Data.furniture_item(fid)
		if not _matches_query(L.name_of(item), "%s %s" % [String(item.get("style", "")), String(fid)]):
			continue
		if not _passes_filter(int(item.get("price", 0)), int(item.get("unlock_level", 1))):
			continue
		_list.add_child(_furniture_card(item))
		shown += 1
	return shown

func _furniture_card(item: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var row := UITheme.hbox(12)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var path := String(item.get("icon", ""))
	if ResourceLoader.exists(path):
		icon.texture = load(path)
	row.add_child(icon)

	var col := UITheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UITheme.label(L.name_of(item), 21, UITheme.COL_CREAM))
	col.add_child(UITheme.label("%s: %s، %s: %s" % [L.t("price_label"), L.money(int(item.get("price", 0))),
		L.t("shop_style"), String(item.get("style", ""))], 17, UITheme.COL_TEXT_ACCENT))
	if int(item.get("unlock_level", 1)) > GameState.level:
		col.add_child(UITheme.label(L.t("unlock_level_label", {"value": L.num(int(item.get("unlock_level", 1)))}), 16, UITheme.COL_TEXT_DANGER))

	var buy := UITheme.button(L.t("buy"), 58, 20)
	buy.custom_minimum_size = Vector2(130, 58)
	var item_id := String(item.get("id", ""))
	var locked := int(item.get("unlock_level", 1)) > GameState.level
	buy.disabled = locked or not Economy.can_afford(int(item.get("price", 0)))
	buy.pressed.connect(func() -> void: _buy_furniture(item_id))
	row.add_child(buy)
	return card

func _buy_furniture(item_id: String) -> void:
	Audio.play_sfx("click")
	var cafe := hud.cafe if hud != null else null
	if cafe == null or cafe.placement == null:
		return
	if cafe.placement.begin_place(item_id):
		close()

func _build_ingredients() -> int:
	var shown := 0
	for iid in Data.ingredient_ids:
		var ing := Data.ingredient(iid)
		var pack := int(ing.get("pack_size", 1))
		var price := int(ing.get("buy_price", 1)) * pack
		if not _matches_query(L.name_of(ing), "%s %s" % [String(ing.get("unit_ar", "")), String(iid)]):
			continue
		if not _passes_filter(price, 1):
			continue
		var card := PanelContainer.new()
		var row := UITheme.hbox(12)
		card.add_child(row)

		var col := UITheme.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UITheme.label(L.name_of(ing), 21, UITheme.COL_CREAM))
		col.add_child(UITheme.label("%s: %s، %s: %s %s" % [L.t("qty_col"),
			L.num(GameState.ingredient_count(iid)), L.t("price_label"), L.money(price),
			String(ing.get("unit_ar", ""))], 17, UITheme.COL_MUTED))

		var buy := UITheme.button(L.t("buy_pack", {"value": L.num(pack)}), 58, 18)
		buy.custom_minimum_size = Vector2(150, 58)
		buy.disabled = not Economy.can_afford(price)
		var pack_price := price
		var pack_size := pack
		buy.pressed.connect(func() -> void: _buy_ingredient(iid, pack_size, pack_price))
		row.add_child(buy)
		_list.add_child(card)
		shown += 1
	return shown

func _buy_ingredient(iid: String, pack_size: int, price: int) -> void:
	if not Economy.spend_gold(price, "ingredient:" + iid):
		EventBus.notify.emit(L.t("not_enough_gold"), "error")
		Audio.play_sfx("error")
		return
	GameState.add_ingredient(iid, pack_size)
	Audio.play_sfx("coin")
	EventBus.notify.emit(L.t("bought_item", {"name": L.name_of(Data.ingredient(iid))}), "success")
	_refresh()
