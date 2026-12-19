extends Node
## L — الترجمة وتنسيق الأرقام العربية (٠١٢٣).
## كل رقم بيظهر للاعب لازم يعدي من هنا: num(), money(), وقوالب t().
## Every player-facing number must pass through num()/money() so no Latin digit
## ever reaches the screen.

const AR_DIGITS: Array[String] = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"]
const LATIN_DIGITS := "0123456789"
const LOCALES: Array[String] = ["ar", "en"]

var locale: String = "ar"
var strings: Dictionary = {}
var missing_keys: Array[String] = []

func _ready() -> void:
	set_locale("ar")

func set_locale(code: String) -> bool:
	if not LOCALES.has(code):
		push_warning("L: unsupported locale '%s', falling back to ar" % code)
		code = "ar"
	var path := "res://localization/%s/strings.json" % code
	var raw := FileAccess.get_file_as_string(path)
	if raw.is_empty():
		push_error("L: cannot read %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("L: bad JSON in %s" % path)
		return false
	locale = code
	strings = (parsed as Dictionary).get("strings", {})
	return true

func is_rtl() -> bool:
	return locale == "ar"

func layout_direction() -> int:
	return Control.LAYOUT_DIRECTION_RTL if is_rtl() else Control.LAYOUT_DIRECTION_LTR

func t(key: String, args: Dictionary = {}) -> String:
	var s: String = String(strings.get(key, key))
	if s == key and not strings.has(key):
		if not missing_keys.has(key):
			missing_keys.append(key)
	if args.is_empty():
		return s
	return s.format(args)

func has(key: String) -> bool:
	return strings.has(key)

## يحوّل أي رقم لأرقام عربية-هندية (٠١٢٣) في الواجهة العربية.
func num(value: Variant) -> String:
	var s := ""
	match typeof(value):
		TYPE_INT:
			s = str(int(value))
		TYPE_FLOAT:
			var f: float = float(value)
			if is_equal_approx(f, roundf(f)):
				s = str(int(roundf(f)))
			else:
				s = String.num(f, 1)
		_:
			s = str(value)
	# قرار صاحب المشروع ١٩/١٢ ١٠:٤٣ م: كل الأرقام في الواجهة العربية عربية-هندية
	# (٠١٢٣٤٥٦٧٨٩) — المستوى والفلوس والنسبة واليوم وكل عدّاد. الإنجليزي بيفضل لاتيني.
	# قبل كده كانت لاتينية، والخط كان بيحوّلها لوحده لما الرقم ييجي بعد حرف عربي،
	# فكانت بتطلع مخلوطة في نفس السطر.
	if locale != "ar":
		return s
	var out := ""
	for ch in s:
		var idx := LATIN_DIGITS.find(ch)
		out += AR_DIGITS[idx] if idx >= 0 else ch
	return out

func money(value: Variant) -> String:
	return t("money_format", {"value": num(value)})

func seconds(value: Variant) -> String:
	return count_noun(int(value), "second")

## مدة مقروءة: أقل من دقيقة بالثواني، وبعدها بالدقايق، وبعد ساعة بالساعات.
## محدش بيعد ٣٠٠ ثانية في دماغه — بيقراها «٥ دقايق».
func duration(value: Variant) -> String:
	var s := maxi(0, int(value))
	if s < 60:
		return count_noun(s, "second")
	if s < 3600:
		return count_noun(int(ceil(s / 60.0)), "minute")
	return count_noun(int(ceil(s / 3600.0)), "hour")

## عدد + وحدة من البيانات (unit_ar / unit_dual_ar / unit_plural_ar) بقاعدة 1 · 2 · 3–10 · 11+.
func unit_count(value: int, ingredient: Dictionary) -> String:
	var one := String(ingredient.get("unit_ar", ""))
	var two := String(ingredient.get("unit_dual_ar", one))
	var few := String(ingredient.get("unit_plural_ar", one))
	var word := one
	if value == 2:
		word = two
	elif value >= 3 and value <= 10:
		word = few
	return "%s %s" % [num(value), word]

## اسم عنصر من البيانات حسب اللغة الحالية (name_ar / name_en).
func name_of(entry: Dictionary, field: String = "name") -> String:
	var localized: String = String(entry.get(field + "_" + locale, ""))
	if not localized.is_empty():
		return localized
	return String(entry.get(field + "_ar", entry.get("id", "")))

func level_label(value: int) -> String:
	return t("level_short", {"value": num(value)})

## عدّ + اسم بالقاعدة العربية: 1 مفرد، 2 مثنى، 3–10 جمع، 11+ مفرد.
## الكلمات نفسها في localization (dish_one/dish_two/dish_few/dish_many) مش في الكود.
func count_noun(value: int, base: String) -> String:
	return count(value, t(base + "_one"), t(base + "_two"), t(base + "_few"), t(base + "_many"))

## القاعدة العربية الواحدة: 1 مفرد · 2 مثنى · 3–10 جمع · 11+ مفرد.
## كل اسم معدود لازم يعدي من هنا — الرقم لوحده مش كفاية.
func count(n: int, one: String, two: String, few: String, many: String) -> String:
	var phrase := many
	if n == 1:
		phrase = one
	elif n == 2:
		phrase = two
	elif n >= 3 and n <= 10:
		phrase = few
	return phrase.replace("{n}", num(n))

## النسبة: الرقم الأول وبعده علامة النسبة (٪ في العربي) — العلامة مايجيش قبل الرقم.
## جمع عربي: ١ مفرد، ٢ مثنى، ٣–١٠ جمع، ١١+ مفرد.
func plural_ar(n: int, one: String, two: String, few: String, many: String) -> String:
	var k := absi(n)
	if k == 1:
		return one
	if k == 2:
		return two
	if k >= 3 and k <= 10:
		return few.replace("{value}", num(k))
	return many.replace("{value}", num(k))

## علامة النسبة: نسختين للتجربة (A = معزولة بالرقم، B = العلامة قبل الرقم)
var pct_style: String = "A"

func set_pct_style(style: String) -> void:
	pct_style = style

func pct(value: int) -> String:
	if pct_style == "B":
		# B: علامة النسبة قبل الرقم — عُرف عربي، ومفيش رمز بيلزق في آخر بلوك RTL
		return "\u2066" + "٪" + num(value) + "\u2069"
	# A: الرقم وعلامة النسبة في بلوك واحد معزول LTR
	return "\u2066" + num(value) + "٪" + "\u2069"

func progress_text(current: int, target: int) -> String:
	return t("progress_format", {"current": num(current), "target": num(target)})
