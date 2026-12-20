extends Node2D
## تشخيص: مكان كل لافتة في الشريط العلوي بالسنتيمتر بتاع الشاشة

func _walk(n: Node, depth: int) -> void:
	if n is Label:
		var l := n as Label
		var r := l.get_global_rect()
		print("LABEL %-18s text=«%s» rect=(%.0f,%.0f %.0fx%.0f)" % [String(l.name), l.text, r.position.x, r.position.y, r.size.x, r.size.y])
	for c in n.get_children():
		_walk(c, depth + 1)

func _ready() -> void:
	await get_tree().process_frame
	SaveManager.new_game()
	L.set_locale("ar")
	var cafe: Node = load("res://scenes/cafe/cafe.tscn").instantiate()
	add_child(cafe)
	await get_tree().create_timer(1.4).timeout
	DayClock.running = true
	for n in get_children():
		var hud := _find_hud(n)
		if hud != null:
			_walk(hud, 0)
			break
	get_tree().quit(0)

func _find_hud(n: Node) -> Node:
	if n.get_class() == "CanvasLayer" and String(n.name).to_lower().contains("hud"):
		return n
	for c in n.get_children():
		var r := _find_hud(c)
		if r != null:
			return r
	return null
