extends Node2D
## ميول حرف البلاطة محسوبة من ثوابت IsoGrid نفسها، مش من ماسك لوني على اللقطة.

func _ready() -> void:
	await get_tree().process_frame
	var gw := 10
	var gh := 10
	# الأركان الأربعة من نفس معادلة البلاط
	var top := IsoGrid.tile_to_world(Vector2i(0, 0))
	var right := IsoGrid.tile_to_world(Vector2i(gw - 1, 0))
	var bottom := IsoGrid.tile_to_world(Vector2i(gw - 1, gh - 1))
	var left := IsoGrid.tile_to_world(Vector2i(0, gh - 1))
	print("CORNERS NW=%s NE=%s SE=%s SW=%s" % [str(top), str(right), str(bottom), str(left)])
	var pairs := [["NW-NE", top, right], ["NE-SE", right, bottom],
		["SE-SW", bottom, left], ["SW-NW", left, top]]
	var fails := 0
	for p in pairs:
		var a: Vector2 = p[1]
		var b: Vector2 = p[2]
		var slope: float = absf((b.y - a.y) / (b.x - a.x))
		var ok := absf(slope - 0.5) <= 0.005
		if not ok:
			fails += 1
		print("EDGE %-6s slope=%.4f (المطلوب 0.5000 ±0.005) %s" % [p[0], slope, "OK" if ok else "FAIL"])
	print("RESULT %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	get_tree().quit(0)
