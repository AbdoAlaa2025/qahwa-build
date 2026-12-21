extends Control
## نجوم تقييم الزباين (٥ نجوم) — بتترسم بالكود، مفيش صور.
## المتوسط جاي من Reviews.average() وبيتحدّث مع كل تقييم جديد (EventBus.review_added).

const STAR_COUNT := 5
const STAR_STEP := 30.0
const STAR_RADIUS := 12.5
const COL_STAR := Color(0.949, 0.769, 0.290, 1.0)
const COL_STAR_EMPTY := Color(0.835, 0.800, 0.741, 1.0)

var _average: float = 0.0


func _ready() -> void:
	name = "StarRating"
	custom_minimum_size = Vector2(STAR_STEP * STAR_COUNT, 40)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if EventBus.has_signal("review_added"):
		EventBus.review_added.connect(_on_review_added)
	refresh()


func _on_review_added(_entry: Dictionary) -> void:
	refresh()


## بيقرا المتوسط من التقييمات وبيعيد الرسم.
func refresh() -> void:
	_average = Reviews.average()
	queue_redraw()


## عدد النجوم الملوّنة (٠–٥) — مقرّب لأقرب نجمة.
func filled_stars() -> int:
	return clampi(int(round(_average)), 0, STAR_COUNT)


func _draw() -> void:
	var filled := filled_stars()
	var cy := size.y * 0.5
	for i in STAR_COUNT:
		var center := Vector2(STAR_STEP * 0.5 + STAR_STEP * float(i), cy)
		var col := COL_STAR if i < filled else COL_STAR_EMPTY
		draw_colored_polygon(_star_points(center, STAR_RADIUS, STAR_RADIUS * 0.44), col)


## رؤوس نجمة خماسية: ١٠ نقط بين نصف قطر خارجي وداخلي.
func _star_points(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in STAR_COUNT * 2:
		var r := outer if i % 2 == 0 else inner
		var a := -PI * 0.5 + PI * float(i) / float(STAR_COUNT)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
