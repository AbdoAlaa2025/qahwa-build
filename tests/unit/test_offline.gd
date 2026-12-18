extends TestCase
## أوفلاين: مفيش أي جزء من اللعب الأساسي بيعتمد على الشبكة.
## Offline guarantee: no core gameplay file uses the network at all.

const CORE_DIRS := [
	"res://scripts/core",
	"res://scripts/gameplay",
	"res://scripts/customers",
	"res://scripts/ui",
]
const ALLOWED := ["update_service.gd", "update_panel.gd", "android_bridge.gd"]

func run() -> Array:
	await host.get_tree().process_frame
	var offenders: Array[String] = []
	var scanned := 0
	for dir_path in CORE_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file := dir.get_next()
		while file != "":
			if file.ends_with(".gd") and not ALLOWED.has(file):
				scanned += 1
				var src := FileAccess.get_file_as_string(dir_path + "/" + file)
				if src.contains("HTTPRequest") or src.contains("HTTPClient") or src.contains("http://") or src.contains("https://"):
					offenders.append(file)
			file = dir.get_next()
	truthy("scanned core scripts", scanned > 10, "count=%d" % scanned)
	check("no network code in core gameplay", offenders.is_empty(), str(offenders))

	# التحديث لازم يكون مقفول لو مفيش رابط مانيفست مضبوط
	var cfg_raw := FileAccess.get_file_as_string("res://data/update_config.json")
	var cfg: Variant = JSON.parse_string(cfg_raw)
	truthy("update config exists", typeof(cfg) == TYPE_DICTIONARY)
	if typeof(cfg) == TYPE_DICTIONARY:
		var url := String((cfg as Dictionary).get("manifest_url", ""))
		# اللعبة بتشتغل كاملة بدون هذا الرابط؛ وجوده اختياري للتحديث فقط
		var url_ok := url.is_empty() or url.begins_with("https://")
		check("update manifest url is optional and https when set", url_ok, url)

	# اللعبة بتشتغل من غير نت: الحالة الابتدائية كاملة
	SaveManager.new_game()
	truthy("new game has recipes unlocked", GameState.unlocked_recipes.size() >= 5)
	truthy("new game has a starter layout", GameState.placed.size() >= 10)
	truthy("new game has ingredients", GameState.ingredient_count("tea_leaves") > 0)
	return results
