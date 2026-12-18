extends TestCase
## التفاعل باللمس: بنبعت لمسة حقيقية (InputEventScreenTouch) على الجهاز ونتأكد إن نافذة الطبخ فتحت.
## Touch input: pushes a real screen-touch event at a station and expects its panel.

func run() -> Array:
	SaveManager.new_game()
	Missions.update_all()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	host.add_child(cafe)
	await host.get_tree().process_frame
	await host.get_tree().process_frame

	var station_item: FurnitureItem = null
	for item in cafe.items:
		if item.station != null and item.station.station_type == "drinks_machine":
			station_item = item
			break
	truthy("drinks machine exists in the cafe", station_item != null)
	if station_item == null:
		cafe.queue_free()
		return results

	var canvas: Transform2D = host.get_viewport().get_canvas_transform()
	var world_point := station_item.position + Vector2(0, -30)
	var screen_point: Vector2 = canvas * world_point

	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = screen_point
	host.get_viewport().push_input(press, true)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = screen_point
	host.get_viewport().push_input(release, true)
	await host.get_tree().process_frame
	await host.get_tree().process_frame

	var hud: HUD = cafe.hud
	truthy("tapping a station opens a panel", hud.active_panel != null)
	truthy("the panel is the cooking panel", hud.active_panel is CookingPanel,
		str(hud.active_panel.get_script()) if hud.active_panel != null else "null")

	# نلمس زر الطبخ جوه النافذة عبر نفس مسار الإدخال
	if hud.active_panel is CookingPanel:
		var panel: CookingPanel = hud.active_panel
		var cook_button: Button = null
		for row in panel.rows:
			var r: Dictionary = row
			var btn: Button = r["button"]
			if not btn.disabled:
				cook_button = btn
				break
		truthy("a cook button is enabled", cook_button != null)
		if cook_button != null:
			var rect := cook_button.get_global_rect()
			var at := rect.position + rect.size * 0.5
			var tap := InputEventScreenTouch.new()
			tap.index = 0
			tap.pressed = true
			tap.position = at
			host.get_viewport().push_input(tap, true)
			var up := InputEventScreenTouch.new()
			up.index = 0
			up.pressed = false
			up.position = at
			host.get_viewport().push_input(up, true)
			await host.get_tree().process_frame
			truthy("tapping cook started a dish", not panel.station.active_recipe.is_empty(),
				"active=%s" % panel.station.active_recipe)

	hud.active_panel.close()
	cafe.queue_free()
	await host.get_tree().process_frame
	return results
