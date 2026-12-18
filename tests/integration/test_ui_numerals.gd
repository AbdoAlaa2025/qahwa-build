extends TestCase
## تدقيق الواجهة الحقيقية: بنفتح كل نافذة ونقرأ كل النصوص الظاهرة ونتأكد إن مفيش رقم عربي-هندي (٠-٩).
## Runtime UI audit: open every panel and scan every visible label/button text.

# قرار ١٨/١٢: أرقام لاتينية في الواجهة — التدقيق بقى بيدوّر على الأرقام العربية-الهندية
const LATIN := "٠١٢٣٤٥٦٧٨٩"

func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).text)
	for child in node.get_children():
		_collect_texts(child, out)

func _latin_hits(texts: Array[String]) -> Array[String]:
	var hits: Array[String] = []
	for text in texts:
		for i in text.length():
			if LATIN.find(text.substr(i, 1)) >= 0:
				hits.append(text)
				break
	return hits

func run() -> Array:
	await host.get_tree().process_frame
	L.set_locale("ar")
	SaveManager.new_game()
	Missions.update_all()
	GameState.gold = 1234
	GameState.gems = 7
	GameState.add_stat("customers_served", 3)

	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	await host.get_tree().process_frame

	var hud: HUD = cafe.hud
	truthy("hud built", hud != null)
	var texts: Array[String] = []
	_collect_texts(hud.root, texts)
	truthy("hud has text", texts.size() > 5, "count=%d" % texts.size())
	check("no arabic-indic digits in the HUD", _latin_hits(texts).is_empty(), str(_latin_hits(texts)))

	for key in ["recipes", "missions", "shop", "inventory", "staff", "settings"]:
		var panel: PanelBase = hud.open_panel(key)
		await host.get_tree().process_frame
		var panel_texts: Array[String] = []
		_collect_texts(panel, panel_texts)
		truthy("panel %s has content" % key, panel_texts.size() > 3, "count=%d" % panel_texts.size())
		check("no arabic-indic digits in panel %s" % key, _latin_hits(panel_texts).is_empty(), str(_latin_hits(panel_texts)))
		panel.close()
		await host.get_tree().process_frame

	# نافذة الطبخ
	var station: Station = null
	for item in cafe.items:
		if item.station != null and station == null:
			station = item.station
	if station != null:
		hud.open_cooking(station)
		await host.get_tree().process_frame
		var cook_texts: Array[String] = []
		_collect_texts(hud.active_panel, cook_texts)
		check("no arabic-indic digits in the cooking panel", _latin_hits(cook_texts).is_empty(), str(_latin_hits(cook_texts)))
		hud.active_panel.close()

	cafe.queue_free()
	await host.get_tree().process_frame
	return results
