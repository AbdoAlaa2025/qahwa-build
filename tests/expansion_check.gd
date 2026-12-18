extends Node2D
## يتأكد إن زرار «التوسعة» بيفتح شاشة فعلية فيها أزرار شراء شغالة، مش رسالة «قريبًا».
const SHOTS := "user://shots"

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SaveManager.new_game()
	L.set_locale("ar")
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(2))
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.2).timeout
	var hud: Node = cafe.get("hud")
	hud.open_panel("expansion")
	await get_tree().create_timer(0.9).timeout
	var panel: Node = hud.active_panel
	if panel == null:
		print("FAIL مفيش لوحة اتفتحت")
		get_tree().quit(1); return
	var buttons := []
	for n in panel.find_children("*", "Button", true, false):
		var b := n as Button
		buttons.append({"text": b.text, "disabled": b.disabled})
	print("PANEL ", panel.name, " visible=", panel.visible, " buttons=", buttons.size())
	for b in buttons:
		print("BTN ", b["text"], " disabled=", b["disabled"])
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOTS + "/22_expansion_panel.png")
	print("SHOT ", img.get_size())
	get_tree().quit(0)
