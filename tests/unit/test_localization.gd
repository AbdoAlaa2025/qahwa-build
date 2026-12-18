extends TestCase
## تدقيق اللغة: مفيش أي رقم لاتيني في أي نص عربي بيظهر للاعب.
## Localisation audit: numbers are Latin 0-9 (قرار ١٨/١٢), Arabic text stays Arabic.

const LATIN := "٠١٢٣٤٥٦٧٨٩"  # قرار ١٨/١٢: ممنوع أرقام عربية-هندية في نص الواجهة

func _load_locale(code: String) -> Dictionary:
	var raw := FileAccess.get_file_as_string("res://localization/%s/strings.json" % code)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return (parsed as Dictionary).get("strings", {})

func _has_latin_digit(value: String) -> bool:
	for i in value.length():
		if LATIN.find(value.substr(i, 1)) >= 0:
			return true
	return false

func run() -> Array:
	await host.get_tree().process_frame
	var ar := _load_locale("ar")
	var en := _load_locale("en")
	truthy("arabic strings loaded", ar.size() > 100, "count=%d" % ar.size())
	eq("ar and en key counts match", ar.size(), en.size())

	var missing: Array[String] = []
	for key in ar:
		if not en.has(key):
			missing.append(String(key))
	check("every arabic key exists in english", missing.is_empty(), str(missing))

	var latin_in_ar: Array[String] = []
	for key in ar:
		if _has_latin_digit(String(ar[key])):
			latin_in_ar.append(String(key))
	check("no arabic-indic digit inside arabic UI strings", latin_in_ar.is_empty(), str(latin_in_ar))

	var data_violations: Array[String] = []
	for rid in Data.recipe_ids:
		if _has_latin_digit(String(Data.recipe(rid).get("name_ar", ""))):
			data_violations.append("recipe:" + rid)
	for fid in Data.furniture_ids:
		if _has_latin_digit(String(Data.furniture_item(fid).get("name_ar", ""))):
			data_violations.append("furniture:" + fid)
	for iid in Data.ingredient_ids:
		if _has_latin_digit(String(Data.ingredient(iid).get("name_ar", ""))):
			data_violations.append("ingredient:" + iid)
	for m in Data.missions:
		var md: Dictionary = m
		if _has_latin_digit(String(md.get("title_ar", ""))):
			data_violations.append("mission:" + String(md.get("id", "")))
	for c in Data.customer_types:
		if _has_latin_digit(String((c as Dictionary).get("name_ar", ""))):
			data_violations.append("customer:" + String((c as Dictionary).get("id", "")))
	check("no arabic-indic digit inside arabic data strings", data_violations.is_empty(), str(data_violations))

	L.set_locale("ar")
	# قرار صاحب المشروع ١٨/١٢ ١٢:٠٣ ص: أرقام لاتينية 0-9 في الواجهة، النص العربي يفضل عربي
	eq("num(1500) is latin", L.num(1500), "1500")
	eq("num(0)", L.num(0), "0")
	eq("num(7) single digit", L.num(7), "7")
	check("money format has no arabic-indic digits", not _has_latin_digit(L.money(240)), L.money(240))
	L.set_locale("en")
	eq("english locale keeps latin digits", L.num(1500), "1500")
	L.set_locale("ar")
	eq("missing key returns the key", L.t("__missing_key__"), "__missing_key__")
	L.missing_keys.clear()
	return results
