extends Node2D
## فحص تخطيط الواجهة: كل أزرار الرايل جوه الشاشة، وسطر التلميح مش بيتقاطع مع الرايل.
## UI layout check: every side-rail button fits inside the viewport and the hint
## line never intersects the rail. Run at 1280x720 and at 1024x600.

const SHOTS := "user://shots"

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
	await get_tree().create_timer(1.2).timeout
	if cafe.get("spawner") != null:
		cafe.spawner.running = false

	var hud: Node = cafe.get("hud")
	if hud == null:
		print("FAIL مفيش HUD")
		get_tree().quit(1)
		return
	await get_tree().process_frame

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var fails := 0
	var rail: Control = hud.rail_panel
	var rr: Rect2 = rail.get_global_rect()
	print("VIEW ", vp, " RAIL ", rr)
	if rr.position.y < 0.0 or rr.end.y > vp.y + 0.5:
		fails += 1
		print("FAIL الرايل طالع بره الشاشة")

	var buttons: Array = hud.rail_buttons
	print("BUTTONS ", buttons.size())
	for b in buttons:
		var br: Rect2 = (b as Control).get_global_rect()
		if br.position.y < 0.0 or br.end.y > vp.y + 0.5 or br.end.x > vp.x + 0.5 or br.position.x < 0.0:
			fails += 1
			print("FAIL زرار طالع بره الشاشة ", br)

	EventBus.notify.emit(L.t("tap_station_hint"), "info")
	await get_tree().create_timer(0.7).timeout
	var toast: Control = hud.toast_label
	var tr: Rect2 = toast.get_global_rect()
	print("TOAST ", tr)
	if tr.intersects(rr):
		fails += 1
		print("FAIL سطر التلميح بيتقاطع مع الرايل")
	if tr.position.x < 0.0 or tr.end.x > vp.x + 0.5:
		fails += 1
		print("FAIL سطر التلميح طالع بره الشاشة")

	print("RESULT fails=", fails)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOTS + "/21_ui_layout.png")
	print("SHOT ", ProjectSettings.globalize_path(SHOTS + "/21_ui_layout.png"), " ", img.get_size())
	get_tree().quit(0 if fails == 0 else 1)
