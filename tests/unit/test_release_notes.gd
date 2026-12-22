extends TestCase
## ملاحظات التحديث العربية: ديالوج التحديث بيعرضها زي ما هي للمستخدم.
## فاضي · JSON · مفتاح إنجليزي · مفيش عربي = فشل.

const NOTES := "res://release_notes_ar.txt"
const BAD_KEYS := ["version_code", "app_name", "sha256", "apk_url", "versionname", "versioncode", "notes_en"]


func run() -> Array:
	truthy("notes file exists", FileAccess.file_exists(NOTES), NOTES)
	if not FileAccess.file_exists(NOTES):
		return results

	var text := FileAccess.get_file_as_string(NOTES).strip_edges()
	truthy("notes are not empty", not text.is_empty(), text)
	truthy("notes are not raw json", not text.begins_with("{") and not text.begins_with("["), text.substr(0, 40))
	eq("no braces", text.contains("{") or text.contains("}"), false)
	eq("no double quotes", text.contains("\""), false)

	var low := text.to_lower()
	var leaked := ""
	for k in BAD_KEYS:
		if low.contains(k):
			leaked = k
	eq("no english keys leaked", leaked, "")

	# لازم حرف عربي واحد على الأقل
	var arabic := 0
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= 0x0600 and c <= 0x06FF:
			arabic += 1
	truthy("has arabic letters", arabic > 0, str(arabic))

	var lines := 0
	for l in text.split("\n"):
		if not l.strip_edges().is_empty():
			lines += 1
	truthy("at most 8 lines", lines <= 8, str(lines))
	return results
