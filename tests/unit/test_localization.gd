extends TestCase
## تدقيق اللغة: مفيش أي رقم لاتيني في أي نص عربي بيظهر للاعب.
## Localisation audit: numbers are Arabic-Indic in Arabic UI (قرار ١٩/١٢), Latin in English.

const AR_DIGITS := "٠١٢٣٤٥٦٧٨٩"
const LATIN := "0123456789"  # ممنوع أي رقم لاتيني جوه نص عربي بيظهر للاعب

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

func _has_ar_digit(value: String) -> bool:
	for i in value.length():
		if AR_DIGITS.find(value.substr(i, 1)) >= 0:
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
	check("no latin digit inside arabic UI strings", latin_in_ar.is_empty(), str(latin_in_ar))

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
	check("no latin digit inside arabic data strings", data_violations.is_empty(), str(data_violations))

	L.set_locale("ar")
	# قاعدة العدد العربي: ١ مفرد · ٢ مثنى · ٣–١٠ جمع · ١١+ مفرد
	eq("dual dish has no numeral", L.count_noun(2, "dish"), "طبقين")
	eq("dual second has no numeral", L.count_noun(2, "second"), "ثانيتين")
	eq("three dishes plural", L.count_noun(3, "dish"), "٣ أطباق")
	eq("eleven dishes singular", L.count_noun(11, "dish"), "١١ طبق")
	eq("one worker", L.count_noun(1, "worker"), "عامل واحد")
	eq("two workers", L.count_noun(2, "worker"), "عاملين")
	# المدة: ثواني تحت الدقيقة، دقايق بعدها، ساعات بعد الساعة
	eq("duration under a minute", L.duration(45), "٤٥ ثانية")
	eq("duration in minutes", L.duration(300), "٥ دقايق")
	eq("duration two minutes", L.duration(120), "دقيقتين")
	eq("duration in hours", L.duration(7200), "ساعتين")
	# قرار صاحب المشروع ١٨/١٢ ١٢:٠٣ ص: أرقام لاتينية 0-9 في الواجهة، النص العربي يفضل عربي
	eq("num(1500) is arabic-indic", L.num(1500), "١٥٠٠")
	eq("num(0) is the arabic-indic zero", L.num(0), "٠")
	eq("num(7) single digit", L.num(7), "٧")
	eq("money uses arabic-indic digits", L.money(240), "٢٤٠ ج.م")
	eq("level label uses arabic-indic digits", L.level_label(12), L.t("level_short", {"value": "١٢"}))
	eq("count 1 is singular", L.count(1, "طبق واحد", "طبقين", "أطباق", "طبق"), "طبق واحد")
	eq("count 2 is dual", L.count(2, "طبق واحد", "طبقين", "أطباق", "طبق"), "طبقين")
	eq("count 7 is plural", L.count(7, "طبق واحد", "طبقين", "أطباق", "طبق"), "أطباق")
	eq("count 50 is singular again", L.count(50, "طبق واحد", "طبقين", "أطباق", "طبق"), "طبق")
	eq("count_noun 50 xp", L.count_noun(50, "xp"), "٥٠ نقطة خبرة")
	eq("count_noun 5 xp", L.count_noun(5, "xp"), "٥ نقاط خبرة")
	eq("percent uses arabic-indic digits", L.pct(45).replace("\u2066", "").replace("\u2069", ""), "٤٥٪")
	L.set_locale("en")
	eq("english locale keeps latin digits", L.num(1500), "1500")
	L.set_locale("ar")
	eq("missing key returns the key", L.t("__missing_key__"), "__missing_key__")
	L.missing_keys.clear()
	return results
