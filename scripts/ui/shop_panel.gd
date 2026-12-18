class_name ShopPanel
extends PanelBase
## السوق: أثاث، ديكور، ومكونات. الشراء بيمر على Economy وبعدها وضع العنصر.
## Shop: furniture, decor and ingredients. Purchases go through Economy.

var hud: HUD = null
var current_tab: String = "furnishing"
var tab_row: HBoxContainer = null

func build_content() -> void:
	tab_row = UITheme.hbox(8)
	content.add_child(tab_row)
	_add_tab("furnishing", "shop_furniture")
	_add_tab("decor", "shop_decor")
	_add_tab("ingredients", "shop_ingredients")
	content.add_child(UITheme.spacer(8))
	if current_tab == "ingredients":
		_build_ingredients()
	else:
		_build_furniture(current_tab)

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

func _build_furniture(category: String) -> void:
	for fid in Data.furniture_of_category(category):
		content.add_child(_furniture_card(Data.furniture_item(fid)))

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
	col.add_child(UITheme.label("%s: %s   ·   %s: %s" % [L.t("price_label"), L.money(int(item.get("price", 0))),
		L.t("shop_style"), String(item.get("style", ""))], 17, UITheme.COL_GOLD))
	if int(item.get("unlock_level", 1)) > GameState.level:
		col.add_child(UITheme.label(L.t("unlock_level_label", {"value": L.num(int(item.get("unlock_level", 1)))}), 16, UITheme.COL_RED))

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

func _build_ingredients() -> void:
	for iid in Data.ingredient_ids:
		var ing := Data.ingredient(iid)
		var card := PanelContainer.new()
		var row := UITheme.hbox(12)
		card.add_child(row)

		var col := UITheme.vbox(4)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(UITheme.label(L.name_of(ing), 21, UITheme.COL_CREAM))
		var pack := int(ing.get("pack_size", 1))
		var price := int(ing.get("buy_price", 1)) * pack
		col.add_child(UITheme.label("%s: %s   ·   %s: %s %s" % [L.t("qty_col"),
			L.num(GameState.ingredient_count(iid)), L.t("price_label"), L.money(price),
			String(ing.get("unit_ar", ""))], 17, UITheme.COL_MUTED))

		var buy := UITheme.button(L.t("buy_pack", {"value": L.num(pack)}), 58, 18)
		buy.custom_minimum_size = Vector2(150, 58)
		buy.disabled = not Economy.can_afford(price)
		var pack_price := price
		var pack_size := pack
		buy.pressed.connect(func() -> void: _buy_ingredient(iid, pack_size, pack_price))
		row.add_child(buy)
		content.add_child(card)

func _buy_ingredient(iid: String, pack_size: int, price: int) -> void:
	if not Economy.spend_gold(price, "ingredient:" + iid):
		EventBus.notify.emit(L.t("not_enough_gold"), "error")
		Audio.play_sfx("error")
		return
	GameState.add_ingredient(iid, pack_size)
	Audio.play_sfx("coin")
	EventBus.notify.emit(L.t("bought_item", {"name": L.name_of(Data.ingredient(iid))}), "success")
	_refresh()
