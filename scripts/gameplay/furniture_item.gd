class_name FurnitureItem
extends Node2D
## عنصر أثاث/جهاز واحد على الشبكة: مساحته، دورانه، وصورته.
## One placed furniture item: footprint, rotation, sprite anchor, and (when it is
## a station) the Station child that runs its cooking queue.

var data: Dictionary = {}
var uid: int = 0
var tile: Vector2i = Vector2i.ZERO
var rot: int = 0
var sprite: Sprite2D = null
var shadow: Sprite2D = null
var station: Station = null
var occupied_by: int = -1
## مقاس الفرش نسبة لطول الشخص: الترابيزة ٤٥٪ والكرسي ٢٦٪ (الباقي ٤٥٪).
const DOOR_OPENING_H := 142.0
const PERSON_H := 120.34  # فتحة الباب ١٤٢ ÷ ١٫١٨ (باب ٢٠٠سم وشخص ١٧٠سم)
const TABLE_RATIO := 0.45
const CHAIR_RATIO := 0.26
## نسبة الطول الحقيقية لكل نوع، مقابل طول الشخص.
const RATIOS := {
	"table": 0.54, "chair": 0.60, "counter": 0.72, "cashier": 0.72,
	"stove": 0.60, "oven": 0.60, "shelf": 1.20, "fridge": 1.26,
	"plant": 1.08, "rug": 1.00, "poster": 1.00,
}
var art_k: float = 1.0

func setup(item_data: Dictionary, item_uid: int, at_tile: Vector2i, rotation: int = 0) -> void:
	data = item_data
	uid = item_uid
	name = "Item_%s_%d" % [String(data.get("id", "item")), uid]
	var path := String(data.get("sprite", ""))
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	if ResourceLoader.exists(path):
		sprite.texture = load(path)
	sprite.centered = false
	sprite.offset = ArtCatalog.base_offset(path)
	_scale_to_person(path)
	add_child(sprite)
	# ظل أرضي ناعم تحت كل قطعة — بيخليها واقفة على البلاط مش عايمة
	var spath := "res://assets/art/street/obj_shadow.png"
	if ResourceLoader.exists(spath):
		shadow = Sprite2D.new()
		shadow.name = "Shadow"
		shadow.texture = load(spath)
		shadow.centered = true
		shadow.position = Vector2(0, 2)
		shadow.z_index = -1
		add_child(shadow)
	if bool(data.get("is_station", false)):
		station = Station.new()
		station.name = "Station"
		station.position = Vector2(0, -74)
		add_child(station)
		station.setup(String(data.get("station", "")), uid)
	set_tile(at_tile, rotation)

func set_tile(at_tile: Vector2i, rotation: int = 0) -> void:
	tile = at_tile
	rot = rotation
	position = IsoGrid.tile_to_world(tile)
	if sprite != null:
		sprite.scale.x = -art_k if rot % 2 == 1 else art_k
		sprite.scale.y = art_k
	if shadow != null:
		var fp := footprint()
		shadow.scale = Vector2(0.86 * float(fp.x), 0.86 * float(fp.y))

func footprint() -> Vector2i:
	var fp: Array = data.get("footprint", [1, 1])
	var w: int = int(fp[0]) if fp.size() > 0 else 1
	var h: int = int(fp[1]) if fp.size() > 1 else 1
	if rot % 2 == 1:
		return Vector2i(h, w)
	return Vector2i(w, h)

func cells() -> Array[Vector2i]:
	var f := footprint()
	var out: Array[Vector2i] = []
	for dx in f.x:
		for dy in f.y:
			out.append(tile + Vector2i(dx, dy))
	return out

func is_station() -> bool:
	return station != null

func seats() -> int:
	return int(data.get("seats", 0))

## وسط وش القعدة المنسوج، مقاس من رسمة الكرسي نفسها بنسبة من مقاس الصورة.
## Measured on chair.png (514×512): the straw pad spans x 105..400, rows 185..310,
## so its centre sits at (0.4912, 0.4824) of the texture.
## The chair drawing is not centred in its own image, so the seat is NOT on the
## tile origin — always place customers on seat_point(), never on position.
const SEAT_PAD := Vector2(0.4912, 0.4824)
var _used_h: float = 0.0

## موضع سطح القعدة بالنسبة لمكان القطعة (بالبكسل العالمي، بيحسب الدوران كمان).
## Seat surface position relative to the item origin, in world pixels.
func seat_point() -> Vector2:
	if sprite == null or sprite.texture == null:
		return Vector2(0.0, -34.0)
	var tw := float(sprite.texture.get_width())
	var th := float(sprite.texture.get_height())
	return Vector2((sprite.offset.x + SEAT_PAD.x * tw) * sprite.scale.x,
		(sprite.offset.y + SEAT_PAD.y * th) * sprite.scale.y)

## ارتفاع سطح القعدة فوق قاعة القطعة بالبكسل.
func seat_height() -> float:
	return -seat_point().y

func contains_point(world_pos: Vector2) -> bool:
	if sprite == null or sprite.texture == null:
		return false
	var local := to_local(world_pos)
	var tex_size := sprite.texture.get_size()
	# المنطقة القابلة للمس هي الرسمة بعد التصغير، مش مقاس الصورة الخام
	# The tap area is the drawn (scaled) art, not the raw texture box.
	var p0 := Vector2(sprite.offset.x * sprite.scale.x, sprite.offset.y * sprite.scale.y)
	var p1 := Vector2((sprite.offset.x + tex_size.x) * sprite.scale.x, (sprite.offset.y + tex_size.y) * sprite.scale.y)
	var rect := Rect2(p0, p1 - p0).abs()
	return rect.has_point(local)

func display_name() -> String:
	return L.name_of(data)

## الفرش كان بمقاس الرسمة الأصلي فطلع أكبر من الشخص. هنا بنقيس حدود الرسم الفعلية
## (بكسل مش شفاف) ونصغّرها لنسبة من طول الشخص، والقاعدة بتفضل في نفس مكانها.
func _scale_to_person(path: String) -> void:
	if sprite == null or sprite.texture == null:
		return
	var lp := path.get_file().to_lower()
	var ratio := 1.0
	for key in RATIOS.keys():
		if lp.begins_with(String(key)):
			ratio = float(RATIOS[key])
			break
	var img := sprite.texture.get_image()
	if img == null:
		return
	var ur := img.get_used_rect()
	if ur.size.y <= 0:
		return
	art_k = (PERSON_H * ratio) / float(ur.size.y)
	# القاعدة والمركز يفضلوا مكانهم بعد التصغير
	var pbot := sprite.offset.y + float(ur.end.y)
	var pcx := sprite.offset.x + (float(ur.position.x) + float(ur.end.x)) * 0.5
	sprite.offset = Vector2(pcx / art_k - (float(ur.position.x) + float(ur.end.x)) * 0.5,
		pbot / art_k - float(ur.end.y))
	sprite.scale = Vector2(art_k, art_k)
