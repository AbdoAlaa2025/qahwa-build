extends Node
## مشغّل الاختبارات: بيشغل كل الملفات ويطبع تقرير، وكود الخروج بيقول نجح ولا لأ.
## Test runner: runs every test file headlessly and exits non-zero on failure.

const TEST_SCRIPTS: Array[String] = [
	"res://tests/unit/test_data.gd",
	"res://tests/unit/test_reviews.gd",
	"res://tests/unit/test_stars.gd",
	"res://tests/unit/test_save_io.gd",
	"res://tests/unit/test_day_clock.gd",
	"res://tests/unit/test_orders_kinds.gd",
	"res://tests/unit/test_orders_fail.gd",
	"res://tests/unit/test_localization.gd",
	"res://tests/unit/test_shop_filter.gd",
	"res://tests/unit/test_customer_flow.gd",
	"res://tests/unit/test_contrast.gd",
	"res://tests/unit/test_economy.gd",
	"res://tests/unit/test_progression.gd",
	"res://tests/unit/test_cooking.gd",
	"res://tests/unit/test_missions.gd",
	"res://tests/unit/test_orders.gd",
	"res://tests/unit/test_orders_panel.gd",
	"res://tests/unit/test_staff.gd",
	"res://tests/unit/test_menu.gd",
	"res://tests/unit/test_kitchen.gd",
	"res://tests/unit/test_counters.gd",
	"res://tests/unit/test_expansion.gd",
	"res://tests/unit/test_save.gd",
	"res://tests/unit/test_placement.gd",
	"res://tests/unit/test_offline.gd",
	"res://tests/unit/test_updater.gd",
	"res://tests/unit/test_audio.gd",
	"res://tests/unit/test_art_manifest.gd",
	"res://tests/unit/test_release_notes.gd",
	"res://tests/unit/test_scripts_parse.gd",
	"res://tests/integration/test_ui_numerals.gd",
	"res://tests/integration/test_touch.gd",
	"res://tests/integration/test_customers.gd",
	"res://tests/integration/test_seating.gd",
	"res://tests/integration/test_table_slots.gd",
]

var total := 0
var passed := 0
var failed := 0
var failures: Array = []

func _ready() -> void:
	print("=== QAHWET EL MASRYEEN :: TEST RUN ===")
	# حرس وقت: الاختبارات لازم تخلص، لو علقت نخرج بكود خطأ
	var watchdog := get_tree().create_timer(150.0)
	watchdog.timeout.connect(func() -> void:
		print("WATCHDOG: tests did not finish in time")
		get_tree().quit(3))
	for path in TEST_SCRIPTS:
		await _run_file(path)
	print("")
	print("=== SUMMARY: %d checks, %d passed, %d failed ===" % [total, passed, failed])
	for f in failures:
		print("FAIL: %s" % String(f))
	print("RESULT: %s" % ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)

func _run_file(path: String) -> void:
	if not ResourceLoader.exists(path):
		total += 1
		failed += 1
		failures.append("%s :: missing test file" % path)
		return
	var script: GDScript = load(path)
	var instance: Object = script.new()
	instance.host = self
	await instance.run()
	var rows: Array = instance.results
	var file_failed := 0
	for row in rows:
		var r: Dictionary = row
		total += 1
		if bool(r["ok"]):
			passed += 1
		else:
			failed += 1
			file_failed += 1
			failures.append("%s :: %s :: %s" % [path.get_file(), String(r["name"]), String(r["detail"])])
	print("%-42s %3d checks, %d failed" % [path.get_file(), rows.size(), file_failed])
