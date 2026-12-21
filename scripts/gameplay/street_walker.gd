extends Node2D
## واحد ماشي في الشارع: ظل على الأرض، جسم بيتمايل خفيف، ومسار رايح جاي.

var sprite: Sprite2D = null
var shadow: Polygon2D = null
var speed: float = 26.0
var dir: float = 1.0
var min_x: float = 0.0
var max_x: float = 0.0
var phase: float = 0.0
var body_h: float = 120.34
var slope: float = 0.5
var y_anchor: float = 0.0
var x_anchor: float = 0.0

func setup(tex: Texture2D, x0: float, x1: float, y: float, sp: float, start_phase: float) -> void:
	min_x = minf(x0, x1)
	max_x = maxf(x0, x1)
	speed = sp
	phase = start_phase
	x_anchor = min_x
	y_anchor = y
	position = Vector2(lerpf(min_x, max_x, fmod(start_phase, 1.0)),
		y + slope * (lerpf(min_x, max_x, fmod(start_phase, 1.0)) - x_anchor))
	# الظل: بيضاوي مفلطح تحت الرجلين
	shadow = Polygon2D.new()
	shadow.name = "Shadow"
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * float(i) / 14.0
		pts.append(Vector2(cos(a) * 15.0, sin(a) * 5.5))
	shadow.polygon = pts
	shadow.color = Color(0.0, 0.0, 0.0, 0.30)
	shadow.position = Vector2(0, -2)
	shadow.z_index = -1
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.name = "Body"
	sprite.texture = tex
	var sc := body_h / float(tex.get_height())
	sprite.scale = Vector2(sc, sc)
	sprite.position = Vector2(0, -body_h * 0.5)
	add_child(sprite)

func _process(delta: float) -> void:
	if sprite == null:
		return
	phase += delta * speed / 26.0
	position.x += speed * dir * delta
	if position.x > max_x:
		position.x = max_x
		dir = -1.0
	elif position.x < min_x:
		position.x = min_x
		dir = 1.0
	sprite.flip_h = dir < 0.0
	# الرصيف بيمشي بميل ٠٫٥ زي حرف البلاطة، فالماشي بيمشي على خط موازي للحرف
	var lim := _screen_limit_y()
	var y_now: float = y_anchor + slope * (position.x - x_anchor)
	# مفيش ماشي يتقطع تحت الكادر: لو المسار هيطلّعه بره الشاشة، بنثبّت ارتفاعه
	# على الحد ونقلبه يمشي في الاتجاه التاني — من غير ما نلزق مكانه (كان بيجمّده في الشارع)
	if y_now > lim:
		# المسار طلع تحت الكادر: بيرجع من نفس النقطة بدل ما يتجمّد في الشارع.
		# المسارات اللي بتطلع بره الكادر أصلًا بتتخطى عند التوليد (cafe_view).
		position.x = x_anchor + (lim - y_anchor) / slope
		dir = -1.0
		y_now = lim
	position.y = y_now
	# تمايل بسيط: الجسم بيطلع وينزل ١٫٥ بكسل مع كل خطوة
	var bob := absf(sin(phase * 6.0)) * 1.5
	sprite.position.y = -body_h * 0.5 - bob
	if shadow != null:
		shadow.scale = Vector2(1.0 - bob * 0.08, 1.0)


## آخر ارتفاع مسموح على الشاشة (بالفضاء المحلي) — بيتحسب كل فريم عشان أي مقاس نافذة
func _screen_limit_y() -> float:
	var vh: float = get_viewport().get_visible_rect().size.y
	var xf := get_global_transform_with_canvas()
	var ys := xf.get_scale().y
	if absf(ys) < 0.001:
		return 1e9
	return (vh - 26.0 - xf.origin.y) / ys
