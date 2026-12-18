extends Node
## Decor — تقييم المكان: جمال، راحة، سعة تشغيلية، وتأثيرهم على الزباين.
## كل الأرقام من بيانات الأثاث والأشغال، مفيش أرقام مكتوبة هنا.

func _cafe() -> Node:
	var tree := get_tree()
	if tree == null:
		return null
	var root := tree.current_scene
	return root

func placed_items() -> Array:
	return GameState.placed

## الجمال: كل عنصر ديكور له قيمة حسب سعره وفئته.
func beauty() -> int:
	var total := 0
	for entry in GameState.placed:
		var p: Dictionary = entry
		var item := Data.furniture_item(String(p.get("item_id", "")))
		if item.is_empty():
			continue
		var category := String(item.get("category", ""))
		var price := int(item.get("price", 0))
		if category == "decor":
			total += maxi(1, price / 10)
		elif String(item.get("style", "")) != "":
			total += maxi(0, price / 25)
	return total

## الراحة: عدد الكراسي والأماكن اللي الزبون يقعد عليها.
func comfort() -> int:
	var seats := 0
	for entry in GameState.placed:
		var p: Dictionary = entry
		var item := Data.furniture_item(String(p.get("item_id", "")))
		seats += int(item.get("seats", 0))
	return seats

## السعة التشغيلية: عدد محطات الطبخ والكاونترات والكاشير الموجودين.
func capacity() -> int:
	var n := 0
	for entry in GameState.placed:
		var p: Dictionary = entry
		var item := Data.furniture_item(String(p.get("item_id", "")))
		if bool(item.get("is_station", false)):
			n += 1
	return n

## تقييم من ١٠٠: جمال + راحة + سعة، وكل جزء له وزن.
func rating() -> int:
	var b := clampf(float(beauty()) / 120.0, 0.0, 1.0)
	var c := clampf(float(comfort()) / 20.0, 0.0, 1.0)
	var k := clampf(float(capacity()) / 8.0, 0.0, 1.0)
	return int(round(100.0 * (0.4 * b + 0.3 * c + 0.3 * k)))

## المكان الأحلى بيجيب زباين أسرع وشوية زيادة في الحد الأقصى.
func spawn_interval_multiplier() -> float:
	return clampf(1.15 - 0.35 * (float(rating()) / 100.0), 0.65, 1.15)

func max_customers_bonus() -> int:
	if rating() >= 80:
		return 3
	if rating() >= 55:
		return 2
	if rating() >= 30:
		return 1
	return 0

func summary() -> Dictionary:
	return {
		"beauty": beauty(),
		"comfort": comfort(),
		"capacity": capacity(),
		"rating": rating(),
		"spawn_mult": spawn_interval_multiplier(),
		"max_bonus": max_customers_bonus(),
	}
