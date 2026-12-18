extends Node2D
## معاينة الأصول التجريبية داخل مشهد القهوة الحقيقي (مش موك-أب).
## Preview the three generated test assets inside the real cafe scene.

const SHOTS := "user://shots"
const ART := "res://assets/art/_test/"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		print("WATCHDOG: quitting")
		get_tree().quit(2))

	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false

	# نحط القطع التلاتة في نص القهوة على بلاطات حقيقية
	var view: Node = cafe.get("view") if cafe.get("view") != null else cafe
	var placements := [
		{"file": "espresso.png", "cell": Vector2i(2, 2)},
		{"file": "table_chairs.png", "cell": Vector2i(8, 2)},
		{"file": "cashier.png", "cell": Vector2i(3, 7)},
		{"file": "cabinet.png", "cell": Vector2i(8, 7)},
		{"file": "entrance.png", "cell": Vector2i(5, 8)},
		{"file": "stove.png", "cell": Vector2i(4, 4)},
	]
	for p in placements:
		var tex: Texture2D = load(ART + String(p["file"]))
		if tex == null:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.centered = false
		var pos: Vector2 = IsoGrid.tile_to_world(p["cell"])
		# قاعدة الصورة في نص البلاطة
		spr.position = pos + Vector2(-tex.get_width() / 2.0, -tex.get_height() + IsoGrid.TILE_H / 2.0)
		spr.z_index = 400
		view.add_child(spr)

	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOTS + "/20_test_assets_in_cafe.png")
	print("SHOT ", ProjectSettings.globalize_path(SHOTS + "/20_test_assets_in_cafe.png"), " ", img.get_size())
	get_tree().quit(0)
