extends Node
## مصوّر اللقطات: بيشغّل اللعبة الحقيقية، بيلعب فيها، وبيحفظ صور من الشاشة نفسها.
## Runs the real game, plays it, and saves screenshots of the running viewport.
## Not a mock: every image comes from get_viewport().get_texture().

const OUT_DIR := "user://shots"

var shots: Array[String] = []
var cafe: Node = null

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	SaveManager.new_game()
	L.set_locale("ar")
	# حرس وقت: لو حصل خطأ غير متوقع، اخرج بدل ما تعلّق
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("WATCHDOG: quitting")
		get_tree().quit(2))
	await _capture_menu()
	await _capture_cafe()
	await _capture_play()
	await _capture_staff()
	await _capture_stations()
	await _capture_expansion()
	print("SHOTS:", JSON.stringify(shots))
	get_tree().quit(0)

func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [OUT_DIR, shot_name]
	img.save_png(path)
	shots.append(path)
	print("SHOT ", path, " ", img.get_size())

func _capture_menu() -> void:
	var menu: Node = load("res://scenes/main/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().create_timer(0.6).timeout
	await _shot("01_main_menu")
	menu.queue_free()
	await get_tree().process_frame

func _capture_cafe() -> void:
	cafe = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(0.8).timeout
	await _shot("02_cafe_main")

func _capture_play() -> void:
	if cafe == null or cafe.spawner == null:
		return
	cafe.spawner.running = false
	# زبونين يدخلوا ويقعدوا
	cafe.spawner.spawn_now("saidi")
	cafe.spawner.spawn_now("student")
	cafe.spawner.spawn_now("sitta")
	await get_tree().create_timer(8.0).timeout
	await _shot("03_customers_seated")

	# نبدأ طبخ على آلة المشروبات وعلى الموقد
	var drinks: Station = null
	var stove: Station = null
	for item in cafe.items:
		if item.station != null:
			if item.station.station_type == "drinks_machine" and drinks == null:
				drinks = item.station
			elif item.station.station_type == "stove" and stove == null:
				stove = item.station
	if drinks != null:
		drinks.start("tea_plain")
	if stove != null:
		stove.start("foul_medames")
	await get_tree().create_timer(2.0).timeout
	if drinks != null:
		cafe.hud.open_cooking(drinks)
		await get_tree().create_timer(0.5).timeout
		await _shot("04_cooking")
		cafe.hud.active_panel.close()
		await get_tree().process_frame

	var recipes_panel: PanelBase = cafe.hud.open_panel("recipes")
	await get_tree().create_timer(0.4).timeout
	await _shot("05_recipe_book")
	if recipes_panel != null:
		recipes_panel.close()

	var missions_panel: PanelBase = cafe.hud.open_panel("missions")
	await get_tree().create_timer(0.4).timeout
	await _shot("06_missions")
	if missions_panel != null:
		missions_panel.close()

	var shop_panel: PanelBase = cafe.hud.open_panel("shop")
	await get_tree().create_timer(0.4).timeout
	await _shot("07_shop")
	if shop_panel != null:
		shop_panel.close()

	# نستلم الأكل الجاهز ونخلي الزباين ياكلوا ويدفعوا
	await get_tree().create_timer(6.0).timeout
	if drinks != null:
		drinks.collect_all()
	if stove != null:
		stove.collect_all()
	# نجهّز أكل جاهز من كل نوع عشان الزباين يتخدموا ويبان الطبق على الترابيزة
	for rid in Data.recipe_ids:
		GameState.add_ready_meal(rid, 2)
	await get_tree().create_timer(4.5).timeout
	await _shot("08_service_eating")

	# وضع الديكور: نبدأ وضع طاولة جديدة
	cafe.placement.begin_place("table_baladi")
	var tile := Vector2i(8, 6)
	cafe.placement.set_preview(tile)
	await get_tree().create_timer(0.4).timeout
	await _shot("09_placement")
	cafe.placement.cancel()

func _capture_staff() -> void:
	if cafe == null:
		return
	# مستوى وفلوس كفاية عشان العمال يتفتحوا ويتعيّنوا في اللقطة
	GameState.level = 6
	GameState.gold = 6000
	GameState.unlocked_recipes = Data.recipes_unlocked(6)
	Staff.hire("waiter")
	Staff.hire("chef")
	Staff.hire("cleaner")
	await get_tree().create_timer(2.5).timeout
	await _shot("10_staff_in_cafe")
	var staff_panel: PanelBase = cafe.hud.open_panel("staff")
	await get_tree().create_timer(0.5).timeout
	await _shot("11_staff_panel")
	if staff_panel != null:
		staff_panel.close()

func _capture_stations() -> void:
	if cafe == null:
		return
	# نحط المحطات الجديدة في القهوة عشان تبان في اللقطة
	GameState.add_placed_item("oven_baladi", Vector2i(2, 4))
	GameState.add_placed_item("fryer_baladi", Vector2i(3, 5))
	GameState.add_placed_item("grill_charcoal", Vector2i(4, 4))
	GameState.add_placed_item("juicer_machine", Vector2i(2, 6))
	cafe.refresh_items()
	await get_tree().create_timer(0.8).timeout
	await _shot("12_new_stations")
	var oven: Station = null
	for item in cafe.items:
		if item.station != null and item.station.station_type == "oven" and oven == null:
			oven = item.station
	if oven != null:
		cafe.hud.open_cooking(oven)
		await get_tree().create_timer(0.5).timeout
		await _shot("13_oven_panel")
		if cafe.hud.active_panel != null:
			cafe.hud.active_panel.close()


func _capture_expansion() -> void:
	if cafe == null:
		return
	GameState.level = 6
	GameState.gold = 9000
	GameState.unlocked_recipes = Data.recipes_unlocked(6)
	Expand.buy("expand_a")
	await get_tree().create_timer(1.4).timeout
	await _shot("14_expanded_cafe")
	var panel: PanelBase = cafe.hud.open_panel("expansion")
	await get_tree().create_timer(0.6).timeout
	await _shot("15_expansion_panel")
	if panel != null:
		panel.close()
	var inv: PanelBase = cafe.hud.open_panel("inventory")
	await get_tree().create_timer(0.5).timeout
	await _shot("16_counters_inventory")
	if inv != null:
		inv.close()
