extends TestCase
## بحث وفلترة السوق: الاسم بيتطابق مع التشكيل والهمزات، والفلتر بيمشي على السعر والمستوى.
## Shop search + filters: name matching survives diacritics/hamza forms; filters honour price and level.

func run() -> Array:
	await host.get_tree().process_frame
	var shop := ShopPanel.new()

	# ١) تطبيع الاسم: التشكيل والمدّة والهمزات مايفرقوش
	eq("norm strips tashkeel", shop._norm("قَهْوَة"), shop._norm("قهوه"))
	eq("norm unifies hamza forms", shop._norm("أحمد"), shop._norm("احمد"))
	eq("norm unifies alef maqsura", shop._norm("كرسى"), shop._norm("كرسي"))
	eq("norm ignores spaces", shop._norm("كرسي  خشب"), shop._norm("كرسيخشب"))
	eq("norm lowercases latin", shop._norm("Table"), shop._norm("table"))

	# ٢) البحث: فاضي = كله، وكلمة من الاسم أو من النوع بتلاقي
	shop._query = ""
	truthy("empty query matches everything", shop._matches_query("أي حاجة", ""))
	shop._query = "كرسي"
	truthy("query matches name", shop._matches_query("كرسي خشب", "كلاسيك"))
	truthy("query matches style field", shop._matches_query("ترابيزة", "كرسي"))
	shop._query = "قهوه"
	truthy("query is diacritic-insensitive", shop._matches_query("قَهْوَة", ""))
	shop._query = "برجر"
	truthy("unrelated query does not match", not shop._matches_query("كرسي خشب", "كلاسيك"))

	# ٣) الفلتر: الكل / في متناولي / مفتوح
	shop._filter = "all"
	truthy("all passes expensive", shop._passes_filter(9999999, 99))
	shop._filter = "affordable"
	truthy("affordable passes cheap", shop._passes_filter(1, 1))
	truthy("affordable blocks too expensive", not shop._passes_filter(9999999, 1))
	shop._filter = "unlocked"
	truthy("unlocked passes current level", shop._passes_filter(0, maxi(GameState.level, 1)))
	truthy("unlocked blocks higher level", not shop._passes_filter(0, GameState.level + 5))

	# ٤) الفلاتر المتاحة بتتغيّر مع التاب
	shop.current_tab = "furnishing"
	eq("furniture offers three filters", shop._filter_keys().size(), 3)
	shop.current_tab = "ingredients"
	eq("ingredients offer two filters", shop._filter_keys().size(), 2)
	truthy("ingredients have no unlocked filter", not shop._filter_keys().has("unlocked"))

	# ٥) الفلتر الغلط بعد تغيير التاب بيرجع للكل بدل ما يسيب القايمة فاضية
	shop._filter = "unlocked"
	shop.current_tab = "ingredients"
	shop._filter_row = null
	shop._rebuild_filters()
	eq("stale filter falls back to all", shop._filter, "all")

	return results
