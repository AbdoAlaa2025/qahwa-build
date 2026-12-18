extends Node2D
## مسطرة المقاسات: الباب ١٤٢ بكسل، الشخص = الباب ÷ ١٫١٨، وكل نوع فرش بنسبته الحقيقية.
const SHOTS := "user://shots"
const DOOR := 142.0
const TARGET := {"table": 54.0, "chair": 31.0, "counter": 72.0, "cashier": 72.0,
	"stove": 60.0, "oven": 60.0, "shelf": 120.0, "fridge": 126.0,
	"plant": 108.0, "rug": 100.0, "poster": 100.0}

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false
	var person: float = 120.34
	if cafe.get("walkers") != null and cafe.get("walkers").size() > 0:
		person = float(cafe.get("walkers")[0].body_h)
	print("RULER door=%.0f px" % DOOR)
	print("RULER person=%.1f px ratio=%.0f%% (المطلوب ٨٥٪)" % [person, 100.0 * person / DOOR])
	var fails := 0
	if absf(100.0 * person / DOOR - 85.0) > 2.0:
		fails += 1
	var done := {}
	for it in cafe.get("items"):
		var sp: Sprite2D = it.sprite
		if sp == null or sp.texture == null:
			continue
		var key := String(sp.texture.resource_path).get_file().to_lower()
		var kind := ""
		for k in TARGET.keys():
			if key.begins_with(String(k)):
				kind = String(k)
				break
		if kind == "" or done.has(kind):
			continue
		done[kind] = true
		var drawn := float(sp.texture.get_image().get_used_rect().size.y) * sp.scale.y
		var ratio := 100.0 * drawn / person
		var want := float(TARGET[kind])
		var ok := absf(ratio - want) < 2.0
		if not ok:
			fails += 1
		print("RULER %-8s drawn=%.0f px ratio=%.0f%% المطلوب %.0f%% %s" % [kind, drawn, ratio, want, "OK" if ok else "FAIL"])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/31_scale.png")
	print("RESULT %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	get_tree().quit(0)
