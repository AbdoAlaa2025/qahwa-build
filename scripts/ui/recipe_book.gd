class_name RecipeBookPanel
extends PanelBase
## كتاب الوصفات: كل وصفة بمكوناتها وسعرها ومدتها، والمقفول بيبان مقفول.
## Recipe book: every implemented recipe with price, prep time and ingredients.

func build_content() -> void:
	for rid in Data.recipe_ids:
		content.add_child(_recipe_card(Data.recipe(rid)))

	content.add_child(UITheme.spacer(14))
	content.add_child(UITheme.label(L.t("planned_badge"), 20, UITheme.COL_TEXT_ACCENT))
	var planned_names: Array[String] = []
	for entry in Data.catalog.get("items", []):
		var e: Dictionary = entry
		if String(e.get("status", "")) == "planned":
			planned_names.append(String(e.get("name_ar", "")))
	content.add_child(UITheme.label("، ".join(planned_names), 17, UITheme.COL_MUTED, true))

func _recipe_card(recipe: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var row := UITheme.hbox(12)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var icon_path := String(recipe.get("icon", ""))
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	row.add_child(icon)

	var col := UITheme.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)

	var unlocked := GameState.is_recipe_unlocked(String(recipe.get("id", "")))
	var title := UITheme.label(L.name_of(recipe), 22, UITheme.COL_CREAM if unlocked else UITheme.COL_MUTED)
	col.add_child(title)

	var details := "%s: %s، %s: %s" % [L.t("price_label"), L.money(int(recipe.get("sell_price", 0))),
		L.t("prep_time_label"), L.seconds(int(recipe.get("prep_time", 0)))]
	col.add_child(UITheme.label(details, 18, UITheme.COL_TEXT_ACCENT))

	var ing_parts: Array[String] = []
	var ings: Dictionary = recipe.get("ingredients", {})
	for key in ings:
		var ing := Data.ingredient(String(key))
		ing_parts.append("%s %s" % [L.name_of(ing), "\u2066×" + L.num(int(ings[key])) + "\u2069"])
	col.add_child(UITheme.label(L.t("ingredients_label") + ": " + "، ".join(ing_parts), 17, UITheme.COL_MUTED))

	if not unlocked:
		var lock_text := L.t("unlock_level_label", {"value": L.num(int(recipe.get("unlock_level", 1)))})
		col.add_child(UITheme.label(lock_text, 17, UITheme.COL_TEXT_DANGER))
	return card
