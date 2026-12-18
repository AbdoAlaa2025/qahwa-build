extends Node2D
const SHOTS := "user://shots"
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	var hud: Node = cafe.get("hud")
	if hud == null:
		for c in cafe.get_children():
			if String(c.name).to_lower().contains("hud"):
				hud = c
	print("PROBE hud=", hud)
	if hud != null:
		print("PROBE level=[%s] gold=[%s] gems=[%s]" % [hud.level_label.text, hud.gold_label.text, hud.gems_label.text])
		for b in hud.rail_buttons:
			print("PROBE rail=[%s]" % b.text)
	for n in hud.root.get_children():
		var c := n as Control
		if c != null:
			print("PROBE node %s pos=%s size=%s vis=%s" % [c.name, str(c.position), str(c.size), str(c.visible)])
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "/34_probe.png")
	print("SHOT ok")
	get_tree().quit(0)
