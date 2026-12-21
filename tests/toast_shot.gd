extends Node2D
## لقطة كارت التنبيه: إشعارين ورا بعض زي زبونين دفعوا في نفس اللحظة
func _ready() -> void:
	await get_tree().process_frame
	var scr: GDScript = load("res://scripts/gameplay/cafe_view.gd")
	scr.zoom_override = 0.80
	DirAccess.make_dir_recursive_absolute("user://shots")
	SaveManager.new_game()
	L.set_locale("ar")
	GameState.gold = 5000
	GameState.level = 9
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.0).timeout
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(50)}), "success")
	await get_tree().create_timer(0.25).timeout
	EventBus.notify.emit(L.t("order_paid", {"value": L.money(40)}), "success")
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/302_toast.png")
	print("SHOT toast")
	get_tree().quit(0)
