extends Node2D
## عينة الستايل: ترابيزة وتلاجة بالستايل الجديد جنب القديمين، بنفس الكادر.
const SHOTS := "user://shots"
const PERSON := 120.34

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
	# نلاقي ترابيزة وتلاجة قديمة ونحط الجداد جنبهم
	var old_table := Vector2i(-99, -99)
	var old_fridge := Vector2i(-99, -99)
	for it in cafe.get("items"):
		var nm := String(it.sprite.texture.resource_path).get_file().to_lower()
		if old_table.x < 0 and nm.begins_with("table"):
			old_table = it.tile
		if old_fridge.x < 0 and nm.begins_with("fridge"):
			old_fridge = it.tile
	print("SAMPLE old_table=%s old_fridge=%s" % [str(old_table), str(old_fridge)])
	var ysort: Node = cafe.get("ysort")
	_place(ysort, "res://assets/art/furniture/style_table.png", old_table + Vector2i(2, 0), 0.45)
	_place(ysort, "res://assets/art/furniture/style_fridge.png", old_fridge + Vector2i(0, 1), 1.05)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/33_style.png")
	print("SHOT ok")
	get_tree().quit(0)

func _place(parent: Node, path: String, tile: Vector2i, ratio: float) -> void:
	var tex: Texture2D = load(path)
	var ur := tex.get_image().get_used_rect()
	var k: float = (PERSON * ratio) / float(ur.size.y)
	var base_center := Vector2((float(ur.position.x) + float(ur.end.x)) * 0.5, float(ur.end.y))
	var wrap := Node2D.new()
	wrap.name = "Sample_" + path.get_file().get_basename()
	wrap.position = IsoGrid.tile_to_world(tile)
	wrap.z_index = 12
	parent.add_child(wrap)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.scale = Vector2(k, k)
	sp.position = -base_center * k
	wrap.add_child(sp)
	print("SAMPLE %s drawn=%.0f px (المطلوب %.0f%%)" % [path.get_file(), float(ur.size.y) * k, ratio * 100.0])
