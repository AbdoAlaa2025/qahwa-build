extends TestCase
## تدقيق الواجهة الحقيقية: بنفتح كل نافذة ونقرأ كل النصوص الظاهرة ونتأكد إن مفيش رقم لاتيني (0-9).
## Runtime UI audit: open every panel and scan every visible label/button text.

# قرار ١٩/١٢: كل الأرقام في الواجهة العربية عربية-هندية — التدقيق بيدوّر على أي رقم لاتيني
const LATIN := "0123456789"

func _collect_texts(node: Node, out: Array[String]) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).text)
	for child in node.get_children():
		_collect_texts(child, out)

## رقم النسخة لاتيني بقرار صاحب المشروع (زي التليفون واللينك) — مش مخالفة
func _is_version_line(text: String) -> bool:
	return text.begins_with("نسخة ") or text.begins_with("Version ")

func _latin_hits(texts: Array[String]) -> Array[String]:
	var hits: Array[String] = []
	for text in texts:
		if _is_version_line(text):
			continue
		for i in text.length():
			if LATIN.find(text.substr(i, 1)) >= 0:
				hits.append(text)
				break
	return hits

## «٥ نقاط» صح و«١٥ نقطة» صح — بنقرا النص الظاهر ونتأكد إن الاسم المعدود مطابق للرقم
func _agreement_hits(texts: Array[String]) -> Array[String]:
	var hits: Array[String] = []
	var re := RegEx.new()
	re.compile("([٠-٩]+)\\s*(نقاط|نقطة|أطباق|طبق|أيام|يوم|عمال|عامل|وصفات|وصفة|زباين|زبون)")
	for text in texts:
		for m in re.search_all(text):
			var digits := m.get_string(1)
			var word := m.get_string(2)
			var n := 0
			for i in digits.length():
				n = n * 10 + "٠١٢٣٤٥٦٧٨٩".find(digits.substr(i, 1))
			var plural_words := ["نقاط", "أطباق", "أيام", "عمال", "وصفات", "زباين"]
			var is_plural := plural_words.has(word)
			if n >= 3 and n <= 10 and not is_plural:
				hits.append(text)
			elif (n == 1 or n == 2 or n >= 11) and is_plural:
				hits.append(text)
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
	check("latin digits in the HUD", _latin_hits(texts).is_empty(), str(_latin_hits(texts)))

	for key in ["recipes", "missions", "shop", "inventory", "staff", "settings"]:
		var panel: PanelBase = hud.open_panel(key)
		await host.get_tree().process_frame
		var panel_texts: Array[String] = []
		_collect_texts(panel, panel_texts)
		truthy("panel %s has content" % key, panel_texts.size() > 3, "count=%d" % panel_texts.size())
		check("latin digits in panel %s" % key, _latin_hits(panel_texts).is_empty(), str(_latin_hits(panel_texts)))
		check("counted nouns agree in panel %s" % key, _agreement_hits(panel_texts).is_empty(), str(_agreement_hits(panel_texts)))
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
		check("latin digits in the cooking panel", _latin_hits(cook_texts).is_empty(), str(_latin_hits(cook_texts)))
		hud.active_panel.close()

	cafe.queue_free()
	await host.get_tree().process_frame
	return results
