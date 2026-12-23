extends Node2D
## مشهد القهوة الرئيسي: الأرضية الإيزومترك، الأثاث، الزباين، والواجهة.
## Main cafe scene: isometric floor, furniture, customers, HUD and input.

var ground: Node2D = null
var ysort: Node2D = null
var items: Array[FurnitureItem] = []
## خانات التربيزات المقفولة: اللاعب بيفتحها بفلوس ومستوى.
var slot_nodes: Array[Node2D] = []
## الصالة اللي لسه بتتجهّز: أرضية أسمنت ناشف وكراتين على خانات الترابيزات المقفولة
var prep_nodes: Array[Node2D] = []
## الخانة اللي اللاعب داس عليها: الكارت بيوريها وزراير الشراء بتشتريها هي
var selected_slot: Dictionary = {}
var customers: Array[Customer] = []
var spawner: CustomerSpawner = null
var placement: PlacementController = null
var hud: HUD = null
var camera: Camera2D = null
## كاميرا اللاعب: سحب وتزويم — المرجع بيسيب الكادر بإيد اللاعب، مش تلقائي
## تجاوز الزوم من بروب/اختبار — 0 = الزوم المحسوب
static var zoom_override := 0.0
const CAM_COVER := 1.20
const CAM_ZOOM_MIN := 0.55
const CAM_ZOOM_MAX := 1.9
var _cam_home := Vector2.ZERO
var _cam_zoom_home := 1.0
var _cam_dragging := false
var door_leaf: Sprite2D = null
var door_base_scale: Vector2 = Vector2.ONE
var door_shadow: Polygon2D = null
var shadow_tween: Tween = null
var door_tween: Tween = null
var door_tile: Vector2i = Vector2i(3, 9)
var selected_uid: int = -1
var bubble_layer: CanvasLayer = null
var bubbles: Dictionary = {}
var offer_timer: float = 16.0
var couriers: Array = []
## طلبات التيك أواي اللي زباينها واقفين عند الكاشير (uid → العقدة)
var waiting_takeaway: Dictionary = {}
var staff_nodes: Array = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	L.set_locale(String(GameState.settings.get("locale", "ar")))
	# ساعة اللعبة: شيفت جديد بيبدأ مع فتح الكافيه
	DayClock.load_config(Data.config)
	DayClock.start_shift()
	_read_door()
	_build_background()
	_build_street()
	# الناس اللي ماشية في الشارع قدام الكافيه — كانت الدالة موجودة ومش بتتنادى
	_spawn_street_walkers()
	_add_tile_grid()
	_build_ground()
	ysort = Node2D.new()
	ysort.name = "Items"
	ysort.y_sort_enabled = true
	add_child(ysort)
	_add_door_marker()
	# الماشيين اترحّلوا للجهة البعيدة (مش في وش اللاعب)
	_add_back_wall()
	_add_side_door()
	_add_wall_decor()
	refresh_items()
	refresh_staff()
	_build_prep_zone()
	_build_camera()

	spawner = CustomerSpawner.new()
	spawner.name = "Spawner"
	add_child(spawner)
	spawner.setup(self)

	placement = PlacementController.new()
	placement.name = "Placement"
	add_child(placement)
	placement.setup(self)

	EventBus.order_delivered.connect(_on_order_delivered)
	EventBus.order_accepted.connect(_on_order_accepted)
	EventBus.order_failed.connect(_on_order_failed)
	hud = HUD.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(self)

	bubble_layer = CanvasLayer.new()
	bubble_layer.name = "Bubbles"
	bubble_layer.layer = 5
	add_child(bubble_layer)
	EventBus.customer_left.connect(_on_customer_left)
	EventBus.customer_spawned.connect(func(_uid: int) -> void: swing_door())
	EventBus.staff_changed.connect(refresh_staff)
	EventBus.cafe_expanded.connect(func(_w: int, _h: int) -> void: rebuild_ground())
	EventBus.floor_changed.connect(func(_id: String) -> void: rebuild_ground())
	EventBus.furniture_placed.connect(func(_uid: int, _id: String) -> void:
		refresh_items()
		_build_prep_zone())
	EventBus.furniture_stored.connect(func(_id: String) -> void: refresh_items())
	Audio.play_music("cafe")
	Audio.play_ambience()
	SaveManager.start_autosave()
	Missions.update_all()
	EventBus.notify.emit(L.t("tap_station_hint"), "info")

func _read_door() -> void:
	var door: Array = Data.layout.get("door", {}).get("tile", [5, 9])
	if door.size() >= 2:
		door_tile = Vector2i(int(door[0]), int(door[1]))

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Background"
	layer.layer = -10
	add_child(layer)
	var bg := TextureRect.new()
	bg.name = "RoomBg"
	if ResourceLoader.exists("res://assets/art/backgrounds/room_bg.png"):
		bg.texture = load("res://assets/art/backgrounds/room_bg.png")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bg)

## الشارع حوالين القهوة: صف محلات ومباني ورا، ورصيف وطريق قدام.
## طبقة في العالم، فبتتحرك مع الكاميرا لوحدها.
func _build_street() -> void:
	var street := Node2D.new()
	street.name = "Street"
	add_child(street)
	move_child(street, 0)
	var bounds := IsoGrid.grid_bounds(GameState.grid_w, GameState.grid_h)
	var seam_y: float = bounds.position.y + bounds.size.y * 0.55
	var cx: float = bounds.position.x + bounds.size.x * 0.5
	# مقياس ١:١ — الخلفية بنفس مقياس الأثاث (الكرسي ١١٠px) وبتتكرر أفقيًا، مش بتتمدّد.
	var copies := 3
	var bpath := "res://assets/art/street/street_buildings.png"
	if ResourceLoader.exists(bpath):
		var tex: Texture2D = load(bpath)
		for i in copies:
			var b := Sprite2D.new()
			b.name = "Buildings%d" % i
			b.texture = tex
			b.position = Vector2(cx + (float(i) - float(copies - 1) * 0.5) * tex.get_width(),
				seam_y - tex.get_height() * 0.5 + 8.0)
			b.z_index = -20
			street.add_child(b)
	var spath := "res://assets/art/street/island_shadow.png"
	if ResourceLoader.exists(spath):
		var stex: Texture2D = load(spath)
		var sh := Sprite2D.new()
		sh.name = "IslandShadow"
		sh.texture = stex
		var shs: float = (bounds.size.x * 1.06) / stex.get_width()
		sh.scale = Vector2(shs, shs)
		sh.position = Vector2(cx, bounds.position.y + bounds.size.y * 0.5 + 12.0)
		sh.z_index = -19
		street.add_child(sh)
	# حرف الجزيرة = متوازي أضلاع من الأركان الخارجية الحقيقية للشبكة
	var corners := _plate_corners()
	var t_pt: Vector2 = corners[0]
	var r_pt: Vector2 = corners[1]
	var b_pt: Vector2 = corners[2]
	var s_pt: Vector2 = corners[3]
	var ring := Polygon2D.new()
	ring.name = "IslandEdge"
	ring.polygon = PackedVector2Array([t_pt, r_pt, b_pt, s_pt])
	var ctr := (t_pt + b_pt) * 0.5
	var hole := PackedVector2Array()
	for pt in [t_pt, r_pt, b_pt, s_pt]:
		hole.append(ctr + (pt - ctr) * 0.965)
	ring.polygons = [hole]
	ring.color = Color(0.96, 0.92, 0.84, 1.0)
	ring.z_index = 6
	add_child(ring)
	# سُمك الجزيرة: ٤٠px عشان الأرضية تبان مرتفعة عن الرصيف مش لايقة عليه
	var lip_h := 40.0
	var lip := Polygon2D.new()
	lip.name = "IslandEdgeLip"
	var lip_pts := PackedVector2Array()
	for pt in [t_pt, r_pt, b_pt, s_pt]:
		lip_pts.append(pt + Vector2(0, lip_h))
	lip.polygon = lip_pts
	var hole2 := PackedVector2Array()
	for pt in hole:
		hole2.append(pt + Vector2(0, lip_h))
	lip.polygons = [hole2]
	lip.color = Color(0.93, 0.87, 0.78, 1.0)
	lip.z_index = 5
	add_child(lip)
	# ظل ناعم تحت السُمك على الأرض
	var lipsh := Polygon2D.new()
	lipsh.name = "IslandEdgeShadow"
	var lp2 := PackedVector2Array()
	var lh2 := PackedVector2Array()
	for pt in [t_pt, r_pt, b_pt, s_pt]:
		lp2.append(pt + Vector2(0, lip_h))
		lh2.append(pt + Vector2(0, lip_h + 14.0))
	lipsh.polygon = lp2
	lipsh.polygons = [lh2]
	lipsh.color = Color(0.0, 0.0, 0.0, 0.10)
	lipsh.z_index = 4
	add_child(lipsh)
	# أصص نبات على الحرفين القُدّاميين
	var ppath := "res://assets/art/furniture/plant.png"
	if ResourceLoader.exists(ppath):
		var ptex: Texture2D = load(ppath)
		for k in 4:
			var f := float(k) / 3.0
			var edge_pt: Vector2
			if k < 2:
				edge_pt = s_pt.lerp(b_pt, 0.35 + f * 0.4)
			else:
				edge_pt = b_pt.lerp(r_pt, 0.2 + (f - 0.5) * 0.4)
			var pot := Sprite2D.new()
			pot.name = "TerracePot%d" % k
			pot.texture = ptex
			pot.centered = false
			var pr := ptex.get_image().get_used_rect()
			var pk: float = 64.0 / float(pr.size.y)
			pot.scale = Vector2(pk, pk)
			pot.offset = Vector2(-(float(pr.position.x) + float(pr.end.x)) * 0.5, -float(pr.end.y))
			pot.position = edge_pt.lerp(b_pt, 0.06) + Vector2(0, 6.0)
			pot.z_index = 8
			add_child(pot)
	# علامة مساحة التوسّع: إطار متقطّع على الحدين القُدّاميين
	_add_expansion_marker(s_pt, b_pt)
	_add_expansion_marker(b_pt, r_pt)
	# الشارع/الرصيف القُدّامي اتشال: الناحية اللي في وش اللاعب مساحة توسّع، مش شارع.
	# اللي بيفضل ورا الحيطة هو خلفية المدينة (buildings) بس.

## شبكة البلاطات: خطوط رفيعة على أضلاع الشبكة الحقيقية (مش رسم فوق صورة)
func _add_tile_grid() -> void:
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var hw := IsoGrid.HALF_W
	var hh := IsoGrid.HALF_H
	for gx in gw + 1:
		var a := Vector2(float(gx) * hw, float(gx) * hh)
		var b := Vector2(float(gx - gh) * hw, float(gx + gh) * hh)
		_add_grid_line(a, b)
	for gy in gh + 1:
		var a2 := Vector2(float(-gy) * hw, float(gy) * hh)
		var b2 := Vector2(float(gw - gy) * hw, float(gw + gy) * hh)
		_add_grid_line(a2, b2)

func _add_grid_line(a: Vector2, b: Vector2) -> void:
	var ln := Line2D.new()
	ln.name = "TileLine"
	ln.points = PackedVector2Array([a, b])
	ln.width = 1.4
	ln.default_color = Color(0.35, 0.24, 0.14, 0.16)
	ln.z_index = 2
	add_child(ln)

## خط متقطّع على حرف البلاطة: بيقول «هنا هتتوسّع» من غير كلام
func _add_expansion_marker(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	var dir := (b - a).normalized()
	var step := 30.0
	var dash := 17.0
	var d := 6.0
	while d < length:
		var p1: Vector2 = a + dir * d + Vector2(0, 44)
		var p2: Vector2 = a + dir * minf(d + dash, length) + Vector2(0, 44)
		var seg := Line2D.new()
		seg.name = "ExpandDash"
		seg.points = PackedVector2Array([p1, p2])
		seg.width = 3.0
		seg.default_color = Color(0.93, 0.80, 0.52, 0.55)
		seg.z_index = 6
		add_child(seg)
		d += step

func _build_ground() -> void:
	ground = Node2D.new()
	ground.name = "Ground"
	add_child(ground)
	# الأرض لازم تترسم قبل أي عنصر، حتى بعد إعادة البناء
	move_child(ground, 0)
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var floor_def := Data.floor_def(GameState.floor_style)
	var floor_path := String(floor_def.get("texture", "res://assets/art/tiles/floor_a.png"))
	var floor_a: Texture2D = load(floor_path) if ResourceLoader.exists(floor_path) else load("res://assets/art/tiles/floor_a.png")
	var floor_b: Texture2D = floor_a
	var wall: Texture2D = load("res://assets/art/tiles/wall.png")
	for x in gw:
		for y in gh:
			var tile := Vector2i(x, y)
			var s := Sprite2D.new()
			s.texture = floor_a if (x + y) % 2 == 0 else floor_b
			s.centered = false
			s.offset = Vector2(-64, -32)
			s.position = IsoGrid.tile_to_world(tile)
			s.name = "Floor_%d_%d" % [x, y]
			ground.add_child(s)
	# الحوائط المنخفضة اتشالت: كانت بتعمل «حرف منصة» أبيض حوالين الأرضية.
	# الحيطة الحقيقية (ورا البار) هتتبني بكرة كأصل واحد.
	pass

## باب الكافيه في الحيطة الجانبية (الشمال): قايمة ولوحة وحلقة، بيفتح ويتقفل بمفصلة.
## كل حاجة جوّه مجموعة مشوّلة بنفس ميل الحيطة (-0.5) عشان الباب يبقى جوّه الحيطة مش قُدّامها.
func _add_side_door() -> void:
	var cc := _plate_corners()
	var s_pt: Vector2 = cc[3]
	var t_pt: Vector2 = cc[0]
	# الباب في الجزء الفاضي من الحيطة، على يمين المشربية المرسومة
	var p0: Vector2 = s_pt.lerp(t_pt, 0.545) + Vector2(0, WALL_SINK)
	var group := Node2D.new()
	group.name = "SideDoor"
	group.transform = Transform2D(Vector2(1.0, -0.5), Vector2(0.0, 1.0), p0)
	group.z_index = 4
	add_child(group)
	var dw := 46.0
	var dh := 128.0
	# الفتحة: جوّه الكافيه غامق، وأغمق عند السقف (عمق)
	var hole := Polygon2D.new()
	hole.name = "DoorHole"
	hole.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(dw, 0), Vector2(dw, -dh), Vector2(0, -dh)])
	hole.vertex_colors = PackedColorArray([
		Color(0.30, 0.19, 0.11, 1.0), Color(0.30, 0.19, 0.11, 1.0),
		Color(0.06, 0.04, 0.03, 1.0), Color(0.06, 0.04, 0.03, 1.0)])
	group.add_child(hole)
	# الحلق: شرايح رفيعة بلون الحجر/الملاط اللي في الحيطة، مش خشب غامق
	var jamb := Color(0.58, 0.49, 0.37, 1.0)
	var jamb_dark := Color(0.44, 0.36, 0.26, 1.0)
	var t2 := 3.0
	var jl := Polygon2D.new()
	jl.name = "JambL"
	jl.polygon = PackedVector2Array([
		Vector2(-t2, t2), Vector2(0, 0), Vector2(0, -dh), Vector2(-t2, -dh - t2)])
	jl.color = jamb
	group.add_child(jl)
	var jr := Polygon2D.new()
	jr.name = "JambR"
	jr.polygon = PackedVector2Array([
		Vector2(dw, 0), Vector2(dw + t2, t2), Vector2(dw + t2, -dh - t2), Vector2(dw, -dh)])
	jr.color = jamb_dark
	group.add_child(jr)
	var jt := Polygon2D.new()
	jt.name = "JambTop"
	jt.polygon = PackedVector2Array([
		Vector2(-t2, -dh - t2), Vector2(dw + t2, -dh - t2),
		Vector2(dw, -dh), Vector2(0, -dh)])
	jt.color = jamb
	group.add_child(jt)
	# عتبة حجرية بسيطة
	var sill := Polygon2D.new()
	sill.name = "DoorSill"
	sill.polygon = PackedVector2Array([
		Vector2(-t2, t2), Vector2(dw + t2, t2), Vector2(dw + t2 + 5.0, t2 + 6.0), Vector2(-t2 - 5.0, t2 + 6.0)])
	sill.color = Color(0.66, 0.57, 0.45, 1.0)
	group.add_child(sill)
	var lpath := "res://assets/art/street/door_leaf.png"
	if not ResourceLoader.exists(lpath):
		return
	var ltex: Texture2D = load(lpath)
	var pr := ltex.get_image().get_used_rect()
	var tw := maxf(1.0, float(pr.size.x))
	var th := maxf(1.0, float(pr.size.y))
	door_leaf = Sprite2D.new()
	door_leaf.name = "DoorLeaf"
	door_leaf.texture = ltex
	door_leaf.centered = false
	door_base_scale = Vector2((dw - 2.0) / tw, (dh - 1.0) / th)
	door_leaf.scale = door_base_scale
	door_leaf.offset = Vector2(-float(pr.position.x), -float(pr.end.y))
	door_leaf.position = Vector2(1.0, 0.0)
	group.add_child(door_leaf)

## زينة الحيطة الشمال على نفس مستواها: حبل غسيل، لمبة معلّقة، وشباك صغير.
## كلها هندسة على نفس ميل الحيطة، مش رسمة جديدة.
func _add_wall_decor() -> void:
	var cc := _plate_corners()
	var s_pt: Vector2 = cc[3]
	var t_pt: Vector2 = cc[0]
	var grp := Node2D.new()
	grp.name = "WallDecor"
	grp.transform = Transform2D(Vector2(1.0, -0.5), Vector2(0.0, 1.0), s_pt + Vector2(0, WALL_SINK))
	grp.z_index = 3
	add_child(grp)
	# لمبة معلّقة على الحيطة: سلك + بيت لمبة نحاسي + لمبة صغيرة ووهج حواليها
	var lx := 434.0
	var wire := Line2D.new()
	wire.name = "LampWire"
	wire.points = PackedVector2Array([Vector2(lx, -134.0), Vector2(lx, -110.0)])
	wire.width = 1.4
	wire.default_color = Color(0.62, 0.55, 0.45, 0.9)
	grp.add_child(wire)
	var halo := Polygon2D.new()
	halo.name = "LampHalo"
	var hp := PackedVector2Array()
	for i in 14:
		var a2 := TAU * float(i) / 14.0
		hp.append(Vector2(lx + cos(a2) * 15.0, -82.0 + sin(a2) * 15.0))
	halo.polygon = hp
	halo.color = Color(1.0, 0.86, 0.52, 0.30)
	grp.add_child(halo)
	var shade := Polygon2D.new()
	shade.name = "LampShade"
	shade.polygon = PackedVector2Array([
		Vector2(lx - 15.0, -110.0), Vector2(lx + 15.0, -110.0),
		Vector2(lx + 7.0, -90.0), Vector2(lx - 7.0, -90.0)])
	shade.color = Color(0.87, 0.80, 0.68, 1.0)
	grp.add_child(shade)
	var lip := Line2D.new()
	lip.name = "LampLip"
	lip.points = PackedVector2Array([Vector2(lx - 15.0, -110.0), Vector2(lx + 15.0, -110.0)])
	lip.width = 2.0
	lip.default_color = Color(0.62, 0.48, 0.26, 1.0)
	grp.add_child(lip)
	var bulb := Polygon2D.new()
	bulb.name = "LampBulb"
	var bp := PackedVector2Array()
	for i in 12:
		var a3 := TAU * float(i) / 12.0
		bp.append(Vector2(lx + cos(a3) * 7.0, -84.0 + sin(a3) * 7.0))
	bulb.polygon = bp
	bulb.color = Color(1.0, 0.90, 0.62, 1.0)
	grp.add_child(bulb)

func _add_door_marker() -> void:
	# الباب مش بيتـرسم دلوقتي: قاعدته أفقية والحيطة مايلة ٠٫٥ فكان بيبان لوح مسنود
	# قُدّام الحيطة مش باب جوّاها. هيرجع كفتحة مائلة بنفس ميل الحيطة في الخطوة الجاية.
	if true:
		return
	if not ResourceLoader.exists("res://assets/art/furniture/door.png"):
		return
	var pos := IsoGrid.tile_to_world(door_tile) + Vector2(0, 18)
	var off := ArtCatalog.base_offset("res://assets/art/furniture/door.png")
	var hole := Polygon2D.new()
	hole.name = "DoorHole"
	hole.polygon = PackedVector2Array([
		off + Vector2(18, 34), off + Vector2(112, 34),
		off + Vector2(112, 176), off + Vector2(18, 176)])
	hole.color = Color(0.07, 0.045, 0.030, 1.0)
	hole.position = pos
	hole.z_index = 2
	ysort.add_child(hole)
	# جوه الفتحة: نص سفلي دافي + هالة نور من جوّه الكافيه (مش لون واحد)
	var inner := Polygon2D.new()
	inner.name = "DoorInnerGlow"
	inner.polygon = PackedVector2Array([
		off + Vector2(18, 104), off + Vector2(112, 104),
		off + Vector2(112, 176), off + Vector2(18, 176)])
	inner.color = Color(0.34, 0.20, 0.10, 1.0)
	inner.position = pos
	inner.z_index = 2
	ysort.add_child(inner)
	var glow := Polygon2D.new()
	glow.name = "DoorGlow"
	var gp := PackedVector2Array()
	var gcx := off.x + 65.0
	var gcy := off.y + 148.0
	for i in 16:
		var a := TAU * float(i) / 16.0
		gp.append(Vector2(gcx + cos(a) * 34.0, gcy + sin(a) * 19.0))
	glow.polygon = gp
	glow.color = Color(0.80, 0.52, 0.25, 0.85)
	glow.position = pos
	glow.z_index = 2
	ysort.add_child(glow)
	# حلق الخشب حوالين الفتحة
	var fw := Color(0.50, 0.34, 0.20, 1.0)
	var frame_quads := [
		[Vector2(10, 26), Vector2(18, 34), Vector2(18, 176), Vector2(10, 184)],
		[Vector2(112, 34), Vector2(120, 26), Vector2(120, 184), Vector2(112, 176)],
		[Vector2(10, 26), Vector2(120, 26), Vector2(112, 34), Vector2(18, 34)],
	]
	for qi in frame_quads.size():
		var f := Polygon2D.new()
		f.name = "DoorFrame%d" % qi
		var pts := PackedVector2Array()
		for v in frame_quads[qi]:
			pts.append(off + v)
		f.polygon = pts
		f.color = fw
		f.position = pos
		f.z_index = 3
		ysort.add_child(f)
	var sill := Polygon2D.new()
	sill.name = "DoorSill"
	sill.polygon = PackedVector2Array([
		off + Vector2(10, 176), off + Vector2(120, 176),
		off + Vector2(126, 188), off + Vector2(4, 188)])
	sill.color = Color(0.56, 0.39, 0.22, 1.0)
	sill.position = pos
	sill.z_index = 3
	ysort.add_child(sill)
	# ظل الباب على الأرض، بيكبر ويخف مع حركة الباب
	door_shadow = Polygon2D.new()
	door_shadow.name = "DoorShadow"
	door_shadow.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(96, 18), Vector2(96, 40), Vector2(0, 22)])
	door_shadow.color = Color(0.0, 0.0, 0.0, 0.0)
	door_shadow.position = pos + off + Vector2(112, 148)
	door_shadow.z_index = 1
	ysort.add_child(door_shadow)
	# ورقة الباب لوحدها جوه الفتحة، ومحورها على جنب عشان تتفتح زي باب حقيقي
	var lpath := "res://assets/art/street/door_leaf.png"
	if ResourceLoader.exists(lpath):
		var ltex: Texture2D = load(lpath)
		door_leaf = Sprite2D.new()
		door_leaf.name = "DoorLeaf"
		door_leaf.texture = ltex
		door_leaf.centered = false
		var lw := 94.0
		var lh := 142.0
		door_base_scale = Vector2(lw / ltex.get_width(), lh / ltex.get_height())
		door_leaf.scale = door_base_scale
		door_leaf.position = pos + off + Vector2(18, 34)
		door_leaf.modulate = Color(1, 1, 1, 1.0)
		door_leaf.z_index = 4
		# خشب سادة ورا الصورة بنفس مقاس الورقة، عشان الفتحة متبانش من الجناب
		var backing := Polygon2D.new()
		backing.name = "DoorLeafBacking"
		backing.polygon = PackedVector2Array([
			Vector2(0, 0), Vector2(ltex.get_width(), 0),
			Vector2(ltex.get_width(), ltex.get_height()), Vector2(0, ltex.get_height())])
		backing.color = Color(0.45, 0.29, 0.16, 1.0)
		backing.z_index = -1
		door_leaf.add_child(backing)
		ysort.add_child(door_leaf)

## الباب بيتفتح لما حد يدخل، ويرجع يقفل.
func swing_door() -> void:
	if door_leaf == null or not is_instance_valid(door_leaf):
		return
	if door_tween != null and door_tween.is_valid():
		door_tween.kill()
	if shadow_tween != null and shadow_tween.is_valid():
		shadow_tween.kill()
	door_leaf.scale = door_base_scale
	door_tween = create_tween()
	door_tween.tween_property(door_leaf, "scale:x", door_base_scale.x * 0.14, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	door_tween.tween_interval(0.55)
	door_tween.tween_property(door_leaf, "scale:x", door_base_scale.x, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if door_shadow != null and is_instance_valid(door_shadow):
		door_shadow.modulate.a = 0.0
		door_shadow.scale = Vector2(0.25, 1.0)
		shadow_tween = create_tween()
		shadow_tween.tween_property(door_shadow, "modulate:a", 0.42, 0.26)
		shadow_tween.parallel().tween_property(door_shadow, "scale:x", 1.0, 0.26)
		shadow_tween.tween_interval(0.55)
		shadow_tween.tween_property(door_shadow, "modulate:a", 0.0, 0.32)
		shadow_tween.parallel().tween_property(door_shadow, "scale:x", 0.25, 0.32)

func _add_wall(tile: Vector2i, tex: Texture2D) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = ArtCatalog.base_offset("res://assets/art/tiles/wall.png")
	s.position = IsoGrid.tile_to_world(tile)
	s.z_index = -1
	ground.add_child(s)

func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera"
	add_child(camera)
	camera.make_current()
	_frame_camera()

## يظبط مكان وزوم الكاميرا على مساحة القهوة الحالية.
func _frame_camera() -> void:
	if camera == null or not is_instance_valid(camera):
		return
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var bounds := IsoGrid.grid_bounds(gw, gh)
	var center := bounds.position + bounds.size * 0.5
	# الكادر بيرفع الصالة شوية لفوق عشان الشارع اللي قدامها — والناس الماشية فيه — يبانوا
	camera.position = center + Vector2(90, -78)
	var view := get_viewport_rect().size
	var usable_w := view.x - 200.0
	# هامش زيادة تحت عشان الشارع اللي قدام الكافيه والناس الماشية فيه يبانوا كاملين
	var usable_h := view.y - 230.0
	# «قرّب الكادر»: قبل كده كنا بنحشر المساحة كلها في الشاشة (contain) فالكادر بيبان واسع
	# وفاضي. دلوقتي بنملأ الشاشة بالصالة (cover) — نفس المساحة بتكبر على الشاشة، واللاعب
	# بيسحب ويزوّم لو عايز يشوف الأطراف.
	var fit_w := usable_w / (bounds.size.x + 80.0)
	var fit_h := usable_h / (bounds.size.y + 170.0)
	var z := maxf(fit_w, fit_h) * CAM_COVER
	if zoom_override > 0.0:
		z = zoom_override
	z = clampf(z, 0.55, 1.7)
	camera.zoom = Vector2(z, z)
	camera.position_smoothing_enabled = false
	_cam_home = camera.position
	_cam_zoom_home = z

## يعيد بناء عناصر الأثاث من حالة اللعبة (بعد شراء أو تحريك أو تحميل).
func refresh_items() -> void:
	for item in items:
		if is_instance_valid(item):
			item.queue_free()
	items.clear()
	for entry in GameState.placed:
		var p: Dictionary = entry
		var data := Data.furniture_item(String(p.get("item_id", "")))
		if data.is_empty():
			continue
		var item := FurnitureItem.new()
		var at := Vector2i(int(p.get("tile_x", 0)), int(p.get("tile_y", 0)))
		item.setup(data, int(p.get("uid", 0)), at, int(p.get("rot", 0)))
		# إزاحة اختيارية من ملف التخطيط
		item.position += Vector2(float(p.get("dx", 0.0)), float(p.get("dy", 0.0)))
		ysort.add_child(item)
		items.append(item)
		# البوستر بيتعلّق على الحيطة، مش بيقف على الأرض
		if String(data.get("type", "")) == "poster":
			item.visible = false
			_mount_poster(data, at, p)
	# الكرسي يتزق ناحية أقرب ترابيزة عشان يبان ملزوق في حرفها
	# nudge every chair toward its nearest table so it hugs the table edge
	var tables: Array = []
	for it in items:
		if String(it.data.get("type", "")) == "table":
			tables.append(it)
	if not tables.is_empty():
		for it in items:
			if String(it.data.get("type", "")) != "chair":
				continue
			var best: FurnitureItem = null
			for t in tables:
				var tf: FurnitureItem = t
				if best == null or it.position.distance_to(tf.position) < it.position.distance_to(best.position):
					best = tf
			if best != null:
				var d: Vector2 = best.position - it.position
				# الكرسي يبص على ترابيزته: نقلبه لو الترابيزة على شماله
				# face the table: mirror the chair when its table is to its left
				var want_rot: int = 1 if d.x < -1.0 else 0
				if int(it.rot) % 2 != want_rot:
					it.set_tile(it.tile, want_rot)
				if d.length() > 1.0:
					it.position += d.normalized() * 34.0
	selected_uid = -1

## بوستر على الحيطة: مجموعة مشوّلة بميل الحيطة، على ارتفاع النظر
func _mount_poster(data: Dictionary, tile: Vector2i, placed: Dictionary = {}) -> void:
	var path := String(data.get("sprite", ""))
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var grp := Node2D.new()
	grp.name = "WallPoster_%d_%d" % [tile.x, tile.y]
	var base: Vector2
	var slope := 0.5
	if tile.y <= 0:
		base = IsoGrid.tile_to_world(Vector2i(tile.x, 0)) + Vector2(0, -IsoGrid.HALF_H)
		slope = 0.5
	elif tile.x <= 0:
		base = IsoGrid.tile_to_world(Vector2i(0, tile.y)) + Vector2(-IsoGrid.HALF_W, 0)
		slope = -0.5
	else:
		base = IsoGrid.tile_to_world(tile)
	grp.transform = Transform2D(Vector2(1.0, slope), Vector2(0.0, 1.0), base + Vector2(0, WALL_SINK))
	grp.z_index = 3
	add_child(grp)
	var spr := Sprite2D.new()
	spr.name = "Poster"
	spr.texture = tex
	spr.centered = true
	var scl := float(placed.get("wall_scale", 1.0))
	var dx := float(placed.get("dx", 0.0))
	# ارتفاع التعليق من أرض الحيطة (البكسل بالسنتيمتر المحلي)
	var hang := float(placed.get("hang", 61.0))
	var h := 86.0 * scl
	var k := h / maxf(1.0, float(tex.get_height()))
	spr.scale = Vector2(k, k)
	spr.position = Vector2(dx, -(hang + h * 0.5))
	grp.add_child(spr)

## خانات التربيزات المقفولة: مربع متقطّع على الأرض + السعر والمستوى المطلوب.
## الجزء الفاضي من الصالة بيبان «بيتجهّز»: بلاطة أسمنت ناشف في كل خانة ترابيزة لسه
## مقفولة، وكرتونة أو بستلة دهان على بعضها. أول ما الخانة تتفتح تختفي وتقعد الترابيزة.
func _build_prep_zone() -> void:
	for n in prep_nodes:
		if is_instance_valid(n):
			n.queue_free()
	prep_nodes.clear()
	if ground == null or not is_instance_valid(ground) or ysort == null:
		return
	var raw_tex: Texture2D = load("res://assets/art/tiles/floor_raw.png") if ResourceLoader.exists("res://assets/art/tiles/floor_raw.png") else null
	var crate_tex: Texture2D = load("res://assets/art/props/prep_crate.png") if ResourceLoader.exists("res://assets/art/props/prep_crate.png") else null
	var tiles_tex: Texture2D = load("res://assets/art/props/prep_tiles.png") if ResourceLoader.exists("res://assets/art/props/prep_tiles.png") else null
	var bucket_tex: Texture2D = load("res://assets/art/props/prep_bucket.png") if ResourceLoader.exists("res://assets/art/props/prep_bucket.png") else null
	var n := 0
	for entry in Data.layout.get("table_slots", []):
		var sl: Dictionary = entry
		var tl: Array = sl.get("tile", [0, 0])
		var tile := Vector2i(int(tl[0]), int(tl[1]))
		if _table_on(tile):
			continue
		var base := IsoGrid.tile_to_world(tile)
		# أرضية لسه ما اتبلطتش
		if raw_tex != null:
			var raw := Sprite2D.new()
			raw.name = "RawFloor_%d_%d" % [tile.x, tile.y]
			raw.texture = raw_tex
			raw.centered = false
			raw.offset = Vector2(-64, -32)
			raw.position = base
			ground.add_child(raw)
			prep_nodes.append(raw)
		# إطار متقطّع حوالين الخانة — «شغل جاري» مش خرم في الأرض
		var pts := [Vector2(0, -IsoGrid.HALF_H), Vector2(IsoGrid.HALF_W, 0), Vector2(0, IsoGrid.HALF_H),
			Vector2(-IsoGrid.HALF_W, 0), Vector2(0, -IsoGrid.HALF_H)]
		var dash := Line2D.new()
		dash.name = "SlotDash_%d_%d" % [tile.x, tile.y]
		dash.width = 2.0
		dash.default_color = Color(0.34, 0.24, 0.14, 0.75)
		dash.z_index = 3
		for i in pts.size() - 1:
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var segs := 5
			for k in segs:
				if k % 2 == 1:
					continue
				dash.add_point(base + p0.lerp(p1, float(k) / float(segs)))
				dash.add_point(base + p0.lerp(p1, float(k + 1) / float(segs)))
		add_child(dash)
		prep_nodes.append(dash)
		# كل خانة عليها حاجة: كراتين أو كومة بلاط، وبستلة دهان كل رابعة
		var tex: Texture2D = crate_tex if n % 2 == 0 else tiles_tex
		var off := Vector2(-36, -72) if n % 2 == 0 else Vector2(-36, -70)
		if bucket_tex != null and n % 4 == 1:
			tex = bucket_tex
			off = Vector2(-26, -52)
		if tex != null:
			var prop := Sprite2D.new()
			prop.name = "PrepProp_%d" % n
			prop.texture = tex
			prop.centered = false
			prop.offset = off
			prop.position = base + Vector2(8, 6)
			ysort.add_child(prop)
			prep_nodes.append(prop)
		n += 1

func _build_table_slots() -> void:
	for n in slot_nodes:
		if is_instance_valid(n):
			n.queue_free()
	slot_nodes.clear()
	for entry in Data.layout.get("table_slots", []):
		var sl: Dictionary = entry
		var tl: Array = sl.get("tile", [0, 0])
		var tile := Vector2i(int(tl[0]), int(tl[1]))
		if _table_on(tile):
			continue
		slot_nodes.append(_make_slot_marker(tile, sl))

func _table_on(tile: Vector2i) -> bool:
	for entry in GameState.placed:
		var p: Dictionary = entry
		if Vector2i(int(p.get("tile_x", -99)), int(p.get("tile_y", -99))) != tile:
			continue
		var d := Data.furniture_item(String(p.get("item_id", "")))
		if String(d.get("type", "")) == "table":
			return true
	return false

func _make_slot_marker(tile: Vector2i, sl: Dictionary) -> Node2D:
	var node := Node2D.new()
	node.name = "TableSlot_%d_%d" % [tile.x, tile.y]
	node.position = IsoGrid.tile_to_world(tile)
	var price := int(sl.get("price", 0))
	var need_level := int(sl.get("level", 1))
	var locked_level := need_level > GameState.level
	var can_pay := Economy.can_afford(price)
	var col := UITheme.COL_TEXT_ACCENT if not locked_level else UITheme.COL_TEXT_DANGER
	# حد المربع على الأرض — شرطات عشان يبان «مكان فاضي للبيع» مش أرضية
	var pts := [Vector2(0, 0), Vector2(IsoGrid.HALF_W, IsoGrid.HALF_H), Vector2(0, IsoGrid.TILE_H),
		Vector2(-IsoGrid.HALF_W, IsoGrid.HALF_H), Vector2(0, 0)]
	var line := Line2D.new()
	line.width = 2.0
	line.default_color = Color(col.r, col.g, col.b, 0.85)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var segs := 5
		for k in segs:
			if k % 2 == 1:
				continue
			var t0 := float(k) / float(segs)
			var t1 := float(k + 1) / float(segs)
			line.add_point(a.lerp(b, t0))
			line.add_point(a.lerp(b, t1))
	node.add_child(line)
	# لوح صغير في نص الخانة: السعر، وتحته شرط الفتح
	var lbl := Label.new()
	lbl.name = "SlotLabel"
	lbl.text = L.t("table_slot_line", {"price": L.money(price)})
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.95))
	lbl.position = Vector2(-62, 8)
	lbl.custom_minimum_size = Vector2(124, 0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.layout_direction = L.layout_direction()
	node.add_child(lbl)
	var req := Label.new()
	req.name = "SlotReq"
	req.text = L.t("slot_need_level", {"value": L.num(need_level)}) if locked_level else L.t("slot_need_gold", {"price": L.money(price)})
	req.add_theme_font_size_override("font_size", 14)
	req.add_theme_color_override("font_color", UITheme.COL_CREAM if not locked_level else Color(0.95, 0.72, 0.62))
	req.add_theme_constant_override("outline_size", 5)
	req.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.95))
	req.position = Vector2(-70, 28)
	req.custom_minimum_size = Vector2(140, 0)
	req.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	req.layout_direction = L.layout_direction()
	node.add_child(req)
	if not locked_level and not can_pay:
		lbl.modulate = Color(1, 1, 1, 0.55)
		req.modulate = Color(1, 1, 1, 0.55)
	return node

## أول خانة تربيزة لسه مقفولة: اللي الشاشة بتقول للاعب محتاج إيه عشان يفتحها.
func next_table_slot() -> Dictionary:
	for entry in Data.layout.get("table_slots", []):
		var sl: Dictionary = entry
		var tl: Array = sl.get("tile", [0, 0])
		var tile := Vector2i(int(tl[0]), int(tl[1]))
		if not _table_on(tile):
			return sl
	return {}

## الخانة اللي الكارت بيعرضها: اللي اتلمست، وإلا أول خانة مقفولة.
func shown_table_slot() -> Dictionary:
	if not selected_slot.is_empty():
		var tl: Array = selected_slot.get("tile", [0, 0])
		if not _table_on(Vector2i(int(tl[0]), int(tl[1]))):
			return selected_slot
		selected_slot = {}
	return next_table_slot()

func select_table_slot(sl: Dictionary) -> void:
	selected_slot = sl
	if hud != null and is_instance_valid(hud):
		hud.refresh()

func buy_next_table_slot() -> bool:
	var sl := shown_table_slot()
	if sl.is_empty():
		return false
	_buy_table_slot(sl)
	return true

func _slot_at(world_pos: Vector2) -> Dictionary:
	for entry in Data.layout.get("table_slots", []):
		var sl: Dictionary = entry
		var tl: Array = sl.get("tile", [0, 0])
		var tile := Vector2i(int(tl[0]), int(tl[1]))
		if _table_on(tile):
			continue
		var c := IsoGrid.tile_to_world(tile) + Vector2(0, IsoGrid.HALF_H)
		if absf(world_pos.x - c.x) / IsoGrid.HALF_W + absf(world_pos.y - c.y) / IsoGrid.HALF_H <= 1.15:
			return sl
	return {}

## فتح تربيزة: مستوى + فلوس، وبعدها الترابيزة وكرسيين بتوعها بيتحطوا مكانهم.
func _buy_table_slot(sl: Dictionary) -> void:
	var tl: Array = sl.get("tile", [0, 0])
	var tile := Vector2i(int(tl[0]), int(tl[1]))
	var price := int(sl.get("price", 0))
	var need_level := int(sl.get("level", 1))
	if need_level > GameState.level:
		Audio.play_sfx("error")
		EventBus.notify.emit(L.t("slot_need_level", {"value": L.num(need_level)}), "warn")
		return
	if not Economy.can_afford(price):
		Audio.play_sfx("error")
		EventBus.notify.emit(L.t("slot_need_gold", {"price": L.money(price)}), "warn")
		return
	if not Economy.spend_gold(price, "table_slot"):
		return
	Audio.play_sfx("click")
	GameState.add_placed_item("table_baladi", tile)
	for c in [Vector2i(tile.x + 1, tile.y), Vector2i(tile.x, tile.y + 1)]:
		GameState.add_placed_item("chair_straw", c)
	selected_slot = {}
	refresh_items()
	_build_prep_zone()
	if hud != null and is_instance_valid(hud):
		hud.refresh()
	EventBus.notify.emit(L.t("slot_bought", {"price": L.money(price)}), "success")

func item_at(world_pos: Vector2) -> FurnitureItem:
	var best: FurnitureItem = null
	for item in items:
		if item.contains_point(world_pos):
			if best == null or item.position.y > best.position.y:
				best = item
	return best

func item_by_uid(uid: int) -> FurnitureItem:
	for item in items:
		if item.uid == uid:
			return item
	return null

func select_item(uid: int) -> void:
	clear_selection()
	selected_uid = uid
	var item := item_by_uid(uid)
	if item != null and item.sprite != null:
		item.sprite.modulate = Color(1.25, 1.15, 0.95)

func clear_selection() -> void:
	if selected_uid > 0:
		var prev := item_by_uid(selected_uid)
		if prev != null and prev.sprite != null:
			prev.sprite.modulate = Color(1, 1, 1)
	selected_uid = -1

## يعيد بناء الأرض والكاميرا بعد توسعة أو تغيير أرضية.
func rebuild_ground() -> void:
	if ground != null and is_instance_valid(ground):
		ground.queue_free()
	ground = null
	_build_ground()
	_build_prep_zone()
	_frame_camera()
	EventBus.notify.emit(L.t("expansion_done", {"w": L.num(GameState.grid_w), "h": L.num(GameState.grid_h)}), "success")

## يعيد بناء عمال القهوة من الحالة (بعد تعيين أو استغناء أو تحميل).
func refresh_staff() -> void:
	for n in staff_nodes:
		if is_instance_valid(n):
			n.queue_free()
	staff_nodes.clear()
	for entry in Staff.hired():
		var member: Dictionary = entry
		var def := Staff.type_def(String(member.get("type", "")))
		if def.is_empty():
			continue
		var sm := StaffMember.new()
		sm.setup(member, def, self)
		ysort.add_child(sm)
		staff_nodes.append(sm)

## نقطة عشوائية على أرض القهوة — بتستخدمها حركة العمال.
func random_floor_position() -> Vector2:
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var tile := Vector2i(_rng.randi_range(1, maxi(1, gw - 2)), _rng.randi_range(1, maxi(1, gh - 2)))
	return IsoGrid.tile_to_world(tile) + Vector2(0, 8)

## مقعد فاضي: كرسي مش محجوز وملزوق في ترابيزة. الكرسي هو المقعد مش الترابيزة.
func find_free_seat() -> FurnitureItem:
	for item in items:
		if item.seats() <= 0 or item.occupied_by >= 0:
			continue
		if not _chair_has_table(item):
			continue
		return item
	return null

func _chair_has_table(chair: FurnitureItem) -> bool:
	var tile := IsoGrid.world_to_tile(chair.position)
	for other in items:
		var it: FurnitureItem = other
		if String(it.data.get("type", "")) != "table":
			continue
		var t := IsoGrid.world_to_tile(it.position)
		if absi(t.x - tile.x) <= 1 and absi(t.y - tile.y) <= 1:
			return true
	return false

## عدد الكراسي اللي ليها ترابيزة = سعة الصالة. سقف الزباين بيتبني عليها.
func seat_capacity() -> int:
	var n := 0
	for item in items:
		if item.seats() > 0 and _chair_has_table(item):
			n += 1
	return n

func free_seat_count() -> int:
	var n := 0
	for item in items:
		if item.seats() > 0 and item.occupied_by < 0:
			n += 1
	return n

func find_free_table() -> FurnitureItem:
	return find_free_seat()

func has_station_for(station_type: String) -> bool:
	for item in items:
		if item.is_station() and item.station != null and item.station.station_type == station_type:
			return true
	return false

func get_door_position() -> Vector2:
	return IsoGrid.tile_to_world(door_tile)

## الشارع الشمال: خط موازي لقاعدة الحيطة، قُدّامها بـ٢٧ وحدة (باين على الشاشة)
func _street_point(f: float) -> Vector2:
	var cc := _plate_corners()
	return (cc[3] as Vector2).lerp(cc[0], f) + Vector2(0, 27.0)

func street_spawn_point() -> Vector2:
	return _street_point(-0.10)

func street_door_point() -> Vector2:
	return _street_point(0.545)

## الزبون وصل الباب: الباب يفتح، والزبون يعدّي الفتحة ويروح للترابيزة
func enter_from_street(c: Customer) -> void:
	swing_door()
	c.state = Customer.State.ENTERING
	c.through_door = true
	c.target = get_door_position()

func get_cashier_position() -> Vector2:
	for item in items:
		if String(item.data.get("type", "")) == "cashier":
			return item.position
	return get_door_position()

func add_customer(c: Customer) -> void:
	ysort.add_child(c)
	customers.append(c)

func customer_count() -> int:
	var n := 0
	for c in customers:
		if is_instance_valid(c) and c.state != Customer.State.GONE:
			n += 1
	return n

func _on_customer_left(uid: int, _happy: bool) -> void:
	for i in range(customers.size() - 1, -1, -1):
		var c: Customer = customers[i]
		if not is_instance_valid(c) or c.uid == uid:
			customers.remove_at(i)

func _unhandled_input(event: InputEvent) -> void:
	# — كاميرا اللاعب: عجلة الماوس/القرصة للزوم، والسحب (زر أوسط أو قرصة بإصبعين) للتحريك
	if camera != null:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				_zoom_camera(1.1); return
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				_zoom_camera(1.0 / 1.1); return
			if event.button_index == MOUSE_BUTTON_MIDDLE:
				_cam_dragging = event.pressed; return
		elif event is InputEventMouseMotion and _cam_dragging:
			_pan_camera(event.relative); return
		elif event is InputEventMagnifyGesture:
			_zoom_camera(event.factor); return
		elif event is InputEventPanGesture:
			_pan_camera(-event.delta * 24.0); return
	if event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)
	elif event is InputEventMouseMotion and placement != null and placement.is_active():
		placement.set_preview(IsoGrid.world_to_tile(_screen_to_world(event.position)))

## زوّم حوالين نفس النقطة، وبحدود
func _zoom_camera(factor: float) -> void:
	var z := clampf(camera.zoom.x * factor, CAM_ZOOM_MIN, CAM_ZOOM_MAX)
	camera.zoom = Vector2(z, z)
	_clamp_camera()

## حرّك الكادر بمقدار بكسل شاشة (بيتحوّل لوحدات العالم بالزوم)
func _pan_camera(screen_delta: Vector2) -> void:
	camera.position -= screen_delta / camera.zoom.x
	_clamp_camera()

## خلّي الكادر جوّه حدود الصالة — عشان اللاعب ما يضيّعش الكافيه
func _clamp_camera() -> void:
	var b := IsoGrid.grid_bounds(GameState.grid_w, GameState.grid_h)
	var pad := 220.0
	camera.position.x = clampf(camera.position.x, b.position.x - pad, b.position.x + b.size.x + pad)
	camera.position.y = clampf(camera.position.y, b.position.y - pad, b.position.y + b.size.y + pad)

func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos

func _handle_tap(screen_pos: Vector2) -> void:
	var world := _screen_to_world(screen_pos)
	if placement != null and placement.is_active():
		placement.handle_tap(world)
		return
	var slot := _slot_at(world)
	if not slot.is_empty():
		# الضغط على الخانة بيختارها: الكارت بيوري سعرها وحالتها، والشراء من زرار الكارت
		Audio.play_sfx("click")
		select_table_slot(slot)
		return
	var item := item_at(world)
	if item == null:
		clear_selection()
		return
	if item.is_station() and item.station != null:
		Audio.play_sfx("click")
		hud.open_cooking(item.station)
		return
	select_item(item.uid)
	EventBus.notify.emit(item.display_name(), "info")

## فقاعات الزباين بتترسم في مساحة الشاشة (مش العالم) عشان النص يفضل واضح
## مهما كان زوم الكاميرا، ومفيش تشكيل عربي بيتلخبط.
var _qa_poll: float = 0.0

func _process(delta: float) -> void:
	_auto_cook(delta)
	_update_orders(delta)
	_qa_poll += delta
	if _qa_poll >= 1.0:
		_qa_poll = 0.0
		_check_forced_customer()
	if bubble_layer == null:
		return
	_update_bubbles()

## المطبخ شغال لوحده: أول ما زبون يقعد ويطلب، المحطة الفاضية بتبدأ طبخ طلبه،
## والأكل الجاهز بيتحول لمخزون الوجبات عشان الجرسون يخدمه. (زي كوفي لاند)
const PRECOOK_TARGET := 4
var _auto_cook_left: float = 0.0

func _auto_cook(delta: float) -> void:
	_auto_cook_left -= delta
	if _auto_cook_left > 0.0:
		return
	_auto_cook_left = 0.8
	var wanted: Array[String] = []
	for c in customers:
		if not is_instance_valid(c) or c.state != Customer.State.WAITING:
			continue
		var rid := String(c.order.get("recipe_id", ""))
		if not rid.is_empty():
			wanted.append(rid)
	for item in items:
		if not item.is_station() or item.station == null:
			continue
		var st: Station = item.station
		# الأكل الجاهز على المحطة يتحول للمخزون. لو الكاونتر مش قابله بيتحول برضه
		# عشان الزبون مايقعدش يستنى على الفاضي.
		if not st.ready_meals.is_empty():
			st.collect_all()
			while not st.ready_meals.is_empty():
				var done_id := String(st.ready_meals.pop_back())
				GameState.add_ready_meal(done_id, 1)
				GameState.note_recipe_cooked(done_id)
		var started := false
		for rid in wanted:
			if st.can_start(rid):
				st.start(rid)
				started = true
				break
		if started:
			continue
		# مفيش طلب مستني للنوع ده: بنطبخ كمية صغيرة تتخزن على الكاونتر عشان
		# الزبون الجاي يتخدم على طول — زي كاونترات العرض في كوفي لاند.
		if not st.active_recipe.is_empty() or not st.queue.is_empty():
			continue
		var quick: Array[String] = []
		for rid2 in Data.recipes_unlocked(GameState.level):
			var rec := Data.recipe(rid2)
			if String(rec.get("station", "")) != st.station_type:
				continue
			if GameState.ready_count(rid2) >= PRECOOK_TARGET:
				continue
			quick.append(rid2)
		# الأسرع تحضيرًا الأول عشان المخزون يبان بسرعة.
		quick.sort_custom(func(a: String, b: String) -> bool:
			return float(Data.recipe(a).get("prep_time", 99.0)) < float(Data.recipe(b).get("prep_time", 99.0)))
		for rid3 in quick:
			if st.can_start(rid3):
				st.start(rid3)
				break

## اللاعب بيدوس كارت الطبق: بنخدم أول زبون مستني طالب نفس الطبق.
func serve_ready_dish(recipe_id: String) -> bool:
	if recipe_id.is_empty():
		return false
	for c in customers:
		if not is_instance_valid(c):
			continue
		if c.state != Customer.State.WAITING:
			continue
		if String(c.order.get("recipe_id", "")) != recipe_id:
			continue
		if c.serve_from_inventory():
			return true
	return false


## عامل التوصيل بيطلع من الكاشير للباب شايل الطلب بعد التسليم.
func _on_order_delivered(order: Dictionary) -> void:
	if String(order.get("kind", "")) == "takeaway":
		_release_takeaway(order, true)
		return
	_spawn_courier([get_cashier_position(), get_door_position()])

## طلب ضاع: زبون التيك أواي بيمشي من غير طلبه.
func _on_order_failed(order: Dictionary) -> void:
	_release_takeaway(order, false)

## وقبلها، لما تقبل الطلب، بييجي من الباب للكاشير يستلمه — الحركة دي بتخلي
## الطلب يبان إنه اتحرّك فعلًا مش رقم في لستة.
func _on_order_accepted(order: Dictionary) -> void:
	if String(order.get("kind", "")) == "takeaway":
		var c: DeliveryWorker = _spawn_courier([get_door_position(), get_cashier_position()], "customer_farmer.png")
		if c != null:
			c.stay_on_arrival = true
			waiting_takeaway[int(order.get("uid", -1))] = c
		return
	_spawn_courier([get_door_position(), get_cashier_position()])

## الزبون اللي كان مستني ياخد طلبه ويمشي، أو يمشي زعلان لو الطلب ضاع.
func _release_takeaway(order: Dictionary, happy: bool) -> void:
	var uid := int(order.get("uid", -1))
	if not waiting_takeaway.has(uid):
		return
	var c: DeliveryWorker = waiting_takeaway[uid]
	waiting_takeaway.erase(uid)
	if c != null and is_instance_valid(c):
		c.leave([get_cashier_position(), get_door_position()], 140.0 if happy else 90.0)

func _spawn_courier(points: Array, art: String = "customer_businessman.png") -> DeliveryWorker:
	var w := DeliveryWorker.new()
	w.name = "Courier"
	w.setup("res://assets/art/customers/" + art, points, 115.0)
	w.position = points[0]
	w.gone.connect(func() -> void: couriers.erase(w))
	add_child(w)
	couriers.append(w)
	return w

## الطلبات الخارجية: عقارب وقت الطلبات + طلب جديد كل فترة (المدد من data/orders/orders.json).
func _update_orders(delta: float) -> void:
	if not Orders.is_open():
		return
	# عقارب الطلبات بتتحرك بس والشيفت شغال ومفيش لوحة مفتوحة:
	# قبل كده كانت بتعد ولوحة آخر اليوم مفتوحة، فالطلب يضيع واللاعب مش شايفه.
	if not DayClock.running:
		return
	if hud != null and hud.active_panel != null and hud.active_panel.visible:
		return
	Orders.tick(delta)
	offer_timer -= delta
	if offer_timer <= 0.0:
		offer_timer = Orders.next_arrival_seconds()
		if Orders.pending.size() < 3:
			Orders.offer()

## فقاعة كلام حقيقية: مستطيل غامق بحد كريمي، والكلام جواه، وذيل قصير عريض
## من نفس الستايل بيشاور على الزبون صاحب الفقاعة.
const BUBBLE_PAD := Vector2(14.0, 7.0)
const BUBBLE_GAP := 26.0

func _make_bubble() -> Dictionary:
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.998, 0.996, 0.988, 0.98)
	sb.border_color = Color(0.36, 0.72, 0.62, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(9)
	bg.add_theme_stylebox_override("panel", sb)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble_layer.add_child(bg)
	var lb := Label.new()
	lb.add_theme_font_override("font", UITheme.font())
	lb.add_theme_font_size_override("font_size", 18)
	lb.add_theme_color_override("font_color", Color(0.13, 0.16, 0.15))
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lb.layout_direction = L.layout_direction()
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble_layer.add_child(lb)
	var t1 := Polygon2D.new()
	t1.color = Color(0.36, 0.72, 0.62, 1.0)
	bubble_layer.add_child(t1)
	var t2 := Polygon2D.new()
	t2.color = Color(0.998, 0.996, 0.988, 0.98)
	bubble_layer.add_child(t2)
	# صورة الطبق جوه الفقاعة بدل النص
	var ic := TextureRect.new()
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.visible = false
	bubble_layer.add_child(ic)
	return {"bg": bg, "lb": lb, "t1": t1, "t2": t2, "ic": ic}

## عدّاد الطلب المتعدد: «المتقدم/الإجمالي» بأرقام عربية-هندية، وبيظهر جنب صورة الطبق.
## طلب صنف واحد بيرجع نص فاضي — مفيش عدّاد لحاجة واحدة.
static func multi_dish_badge(order: Dictionary) -> String:
	var dishes: Array = order.get("dishes", [])
	if dishes.size() <= 1:
		return ""
	return "%s/%s" % [L.num(int(order.get("served", 0))), L.num(dishes.size())]

func _update_bubbles() -> void:
	var canvas := get_viewport().get_canvas_transform()
	var placed: Array = []
	for c in customers:
		if not is_instance_valid(c):
			continue
		# الفقاعة مربوطة بكراكتر قاعد في الكادر — لو مش قاعد، متظهرش
		var text := String(c.bubble_text) if bool(c.get("seated")) else ""
		var dish_tex: Texture2D = null
		var rid := String(c.order.get("recipe_id", ""))
		if not rid.is_empty() and (c.state == Customer.State.WAITING or c.state == Customer.State.ORDERING):
			var dp := "res://assets/art/dishes/%s.png" % rid
			if ResourceLoader.exists(dp):
				dish_tex = load(dp)
				text = ""
		# الطلب اللي فيه أكتر من صنف: عدّاد «المتقدم/الإجمالي» جنب صورة الطبق مش بدلها.
		# قبل كده النص كان بيتمسح عشان الصورة، فالعدّاد عمره ما بان للمستخدم.
		var badge := ""
		if dish_tex != null:
			badge = multi_dish_badge(c.order)
		var b: Dictionary = bubbles.get(c.uid, {})
		if text.is_empty() and dish_tex == null and badge.is_empty():
			if not b.is_empty():
				(b["bg"] as Control).visible = false
				(b["lb"] as Control).visible = false
				(b["t1"] as Node2D).visible = false
				(b["t2"] as Node2D).visible = false
				if b.has("ic"):
					(b["ic"] as Control).visible = false
			continue
		if b.is_empty():
			b = _make_bubble()
			bubbles[c.uid] = b
		var lb: Label = b["lb"]
		var lb_text := text
		if dish_tex != null and not badge.is_empty():
			lb_text = badge
		if String(lb.text) != lb_text:
			lb.text = lb_text
		var tsz: Vector2 = lb.get_minimum_size()
		var w: float = maxf(tsz.x + BUBBLE_PAD.x * 2.0, 64.0)
		var h: float = tsz.y + BUBBLE_PAD.y * 2.0
		if dish_tex != null:
			h = 64.0
			w = 64.0 if badge.is_empty() else 64.0 + tsz.x + BUBBLE_PAD.x
		var head: Vector2 = canvas * (c.position + Vector2(0, -118))
		# فوق الراس الأول، ولو فيه تصادم نلفّ حواليه — مش نطوّل الذيل
		var cands := [Vector2.ZERO, Vector2(0, -30), Vector2(0, -58), Vector2(52, -30),
			Vector2(-52, -30), Vector2(0, -86), Vector2(96, -30), Vector2(-96, -30)]
		var best := Rect2()
		var best_hits := 999
		for cd in cands:
			var off: Vector2 = cd
			var r := Rect2(Vector2(head.x - w * 0.5 + off.x, head.y - BUBBLE_GAP - h + off.y), Vector2(w, h))
			var hits := 0
			for pr in placed:
				if r.intersects(pr):
					hits += 1
			if hits == 0:
				best = r
				best_hits = 0
				break
			if hits < best_hits:
				best = r
				best_hits = hits
		var view: Vector2 = get_viewport().get_visible_rect().size
		best.position.x = clampf(best.position.x, 8.0, view.x - w - 8.0)
		best.position.y = maxf(best.position.y, 82.0)
		# لو الراس قريبة من فوق ومفيش مكان فوقها: الفقاعة تتحط جنب الراس
		# على نفس مستواها — مش تطفو بعيد على الحيطة وتبان من غير صاحبها
		if head.y - BUBBLE_GAP - h < 82.0:
			best.position.y = clampf(head.y - h - 4.0, 82.0, maxf(84.0, view.y - h - 10.0))
			# الفقاعة تبقى ملزوقة في الراس: الحرف القريب منها على ١٤ بكسل منه
			var sx: float = head.x + 14.0
			if sx + w > view.x - 10.0:
				sx = head.x - 14.0 - w
			best.position.x = clampf(sx, 8.0, view.x - w - 8.0)
		# ممنوع فقاعتين على نفس البكسل: ندفع لأعلى لحد ما تبقى فاضية
		var guard := 0
		while guard < 16:
			guard += 1
			var moved := false
			for pr in placed:
				var other: Rect2 = pr
				if best.intersects(other):
					best.position.y = other.position.y - best.size.y - 4.0
					moved = true
			if not moved:
				break
		if best.position.y < 82.0:
			# مفيش مكان فوق: نزيح لجنب آخر فاضي
			best.position.y = 82.0
			var side := w + 8.0
			var tries := 0
			while tries < 6:
				tries += 1
				var clash := false
				for pr in placed:
					var other: Rect2 = pr
					if best.intersects(other):
						clash = true
				if not clash:
					break
				best.position.x = clampf(best.position.x + side, 8.0, view.x - w - 8.0)
				side = -side
		# بنحجز مساحة الذيل كمان، مش صندوق النص بس — الذيل هو اللي كان بيدخل في اللي تحته
		placed.append(Rect2(best.position, best.size + Vector2(0, 24)))
		var bg: Control = b["bg"]
		bg.position = best.position
		bg.size = best.size
		bg.visible = true
		lb.position = Vector2(best.position.x, best.position.y + BUBBLE_PAD.y)
		lb.size = Vector2(w, h - BUBBLE_PAD.y * 2.0)
		lb.visible = dish_tex == null or not badge.is_empty()
		var ic: TextureRect = b["ic"]
		ic.texture = dish_tex
		ic.visible = dish_tex != null
		if dish_tex != null:
			if badge.is_empty():
				ic.position = Vector2(best.position.x + 6.0, best.position.y + 6.0)
				ic.size = Vector2(w - 12.0, h - 12.0)
			else:
				# الصورة على اليمين (اتجاه عربي) والعدّاد على شمالها
				ic.position = Vector2(best.position.x + w - 58.0, best.position.y + 6.0)
				ic.size = Vector2(52.0, 52.0)
				# في RTL الحجم بيتحسب من الحرف اليمين، فتغيير المقاس بعد الموضع بيزحزحه.
				# المقاس الأول وبعده الموضع — وإلا العدّاد يركب على صورة الطبق.
				lb.size = Vector2(maxf(w - 64.0, 20.0), h - BUBBLE_PAD.y * 2.0)
				lb.position = Vector2(best.position.x + 4.0, best.position.y + BUBBLE_PAD.y)
		# الذيل: قصير وعريض، من تحت الفقاعة على عمود الزبون
		var cx: float = clampf(head.x, best.position.x + 13.0, best.position.x + w - 13.0)
		var by: float = best.position.y + h - 2.0
		var tip: float = clampf(head.y - 9.0, by + 8.0, by + 20.0)
		var t1: Polygon2D = b["t1"]
		var t2: Polygon2D = b["t2"]
		t1.polygon = PackedVector2Array([Vector2(cx - 10.0, by - 4.0), Vector2(cx + 10.0, by - 4.0), Vector2(cx, tip + 3.0)])
		t2.polygon = PackedVector2Array([Vector2(cx - 6.5, by - 4.0), Vector2(cx + 6.5, by - 4.0), Vector2(cx, tip)])
		t1.visible = true
		t2.visible = true

## ملف تشخيصي (user://qa_spawn.json) بيجبر زبون بنمط معيّن — بيتقري والكافيه شغال،
## فالاختبار البصري يقدر يطلب الحالة من غير ما يقفل اللعبة ويفتحها.
## للاختبار على المحاكي بس: مفيش لاعب عادي بيكتب الملف ده. الشكل: {"type":"businessman"}
func _check_forced_customer() -> void:
	var path := "user://qa_spawn.json"
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	var type_id := String(d.get("type", ""))
	var delay := float(d.get("delay_sec", 2.0))
	print("QA_SPAWN_REQUEST type=", type_id, " delay=", delay)
	await get_tree().create_timer(delay).timeout
	if spawner == null or not is_instance_valid(spawner):
		return
	var c: Customer = spawner.spawn_now(type_id)
	if c == null:
		print("QA_SPAWN FAILED type=", type_id)
		return
	print("QA_SPAWN OK type=", type_id, " max_dishes=", c.max_dishes(), " uid=", c.uid)

func _exit_tree() -> void:
	if GameState.started:
		SaveManager.save_game()
	SaveManager.stop_autosave()

var walkers: Array = []

## ٧ ماشيين في الشارع: مسار مستقيم، ظل، وسرعات مختلفة.
func _spawn_street_walkers() -> void:
	# الماشيين على الرصيف اتقفلوا: مساراتهم على الميل ده كانت بترجع كلهم على نفس
	# النقطة (٥ سبريتات فوق بعض) وبعضهم كان بيقف على شريط الحيطة. شارع فاضي أنضف
	# من سبريت واقف في مكان غلط. لو رجعنا للميزة، تتحل مساراتها الأول.
	if true:
		return
	# الرصيف اللي قدام الكافيه بيمشي بميل ٠٫٥ (نفس ميل حرف البلاطة)، فكل ماشي
	# لازم يبدأ من ارتفاع الحرف عنده هو — مش من ارتفاع الركن القُدّامي لكلهم.
	var cc := _plate_corners()
	var left: Vector2 = cc[3]
	var bottom: Vector2 = cc[2]
	var slope := (bottom.y - left.y) / maxf(1.0, bottom.x - left.x)
	var edge_y := func(x: float) -> float: return left.y + slope * (x - left.x)
	# حد الشاشة السفلي بالفضاء المحلي: مفيش ماشي يتقطع تحت الكادر على أي مقاس
	var vh: float = get_viewport().get_visible_rect().size.y
	var xf: Transform2D = get_global_transform_with_canvas()
	var ys: float = xf.get_scale().y
	var y_limit: float = vh - 26.0
	if absf(ys) > 0.001:
		y_limit = (vh - 26.0 - xf.origin.y) / ys
	var names := ["a", "b", "c", "a", "c"]
	var speeds := [90.0, 74.0, 108.0, 66.0, 84.0]
	for i in names.size():
		var tex_path := "res://assets/art/people/walker_%s.png" % names[i]
		if not ResourceLoader.exists(tex_path):
			continue
		# على الرصيف بره الخط المتقطّع، وكل واحد بيبدأ من مكان مختلف على الحرف
		var x0: float = left.x + 100.0
		var off: float = 128.0 + float(i % 3) * 16.0
		# آخر نقطة في المسار: رجلين الماشي تفضل جوه الكادر (مش مقطوعة تحت الشاشة)
		var x1: float = minf(bottom.x - 60.0, left.x + (y_limit - off - left.y) / slope)
		var y0: float = float(edge_y.call(x0)) + off
		# مسار مش على الرصيف (بيطلع تحت الكادر أو متلخبط) = مفيش ماشي خالص.
		# سبريت واقف بين الحيطة والأرضية أسوأ من شارع فاضي.
		if x1 <= x0 + 60.0 or y0 > y_limit - 24.0:
			continue
		var w := preload("res://scripts/gameplay/street_walker.gd").new()
		w.name = "Walker%d" % i
		add_child(w)
		w.z_index = 7
		w.setup(load(tex_path), x0, x1, y0, speeds[i], float(i) / float(names.size()))
		walkers.append(w)

## الحيطة اللي ورا الكافيه: متوازي أضلاع مضبوط بالـuv.
## أركان الرسمة نفسها بتتلّبس على أركان الحرف، فمفيش تشويه ولا ميل غلط.
const WALL_BASE_L := Vector2(147.0, 583.0)
const WALL_BASE_R := Vector2(1527.0, 1272.0)
const WALL_ART_TOP := 27.0
const WALL_ART_H := 556.0
const WALL_H := 250.0
## سُمك الحيطة على الشاشة باتجاه المحور التاني (ميل ٠٫٥) — بيبان في طرفي الحيطة.
const WALL_TH := Vector2(-15.0, -7.5)
## الحيطة بتنزل ٤ بكسل تحت حرف البلاطة عشان تلحم فيه وميبقاش فيه فرجة.
const WALL_SINK := 4.0
## الرسمة التانية للحيطة (الوش اليمين): مشتقة من wall_back4 بنفس الميل +٠٫٥
const WALL2_PATH := "res://assets/art/street/wall_back4_sheared.png"
const WALL2_BASE_L := Vector2(0.0, 941.0)
const WALL2_BASE_R := Vector2(1672.0, 1777.0)
const WALL2_ART_H := 941.0

## الأركان الخارجية الأربعة للبلاطة: فوق، يمين، تحت، شمال.
func _plate_corners() -> Array:
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var t := IsoGrid.tile_to_world(Vector2i(0, 0)) + Vector2(0, -IsoGrid.HALF_H)
	var r := IsoGrid.tile_to_world(Vector2i(gw - 1, 0)) + Vector2(IsoGrid.HALF_W, 0)
	var b := IsoGrid.tile_to_world(Vector2i(gw - 1, gh - 1)) + Vector2(0, IsoGrid.HALF_H)
	var sw := IsoGrid.tile_to_world(Vector2i(0, gh - 1)) + Vector2(-IsoGrid.HALF_W, 0)
	return [t, r, b, sw]

func _add_back_wall() -> void:
	var path := "res://assets/art/street/wall_back3.png"
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var gw := GameState.grid_w
	var gh := GameState.grid_h
	var cc := _plate_corners()
	var t_pt: Vector2 = cc[0]
	var r_pt: Vector2 = cc[1]
	var s_pt: Vector2 = cc[3]
	# الحرفين الورانيين بس: شمال-فوق ← فوق ← يمين
	_add_wall_face("BackWallLeft", tex, s_pt, t_pt)
	var tex2: Texture2D = tex
	if ResourceLoader.exists(WALL2_PATH):
		tex2 = load(WALL2_PATH)
	_add_wall_face("BackWallRight", tex2, t_pt, r_pt, WALL2_BASE_L, WALL2_BASE_R, WALL2_ART_H)
	# الحيطة الشمال في الضل: تدرّج غامق من الوزرة لفوق عشان متبقاش لوح بلون واحد
	var shade := Polygon2D.new()
	shade.name = "BackWallLeftShade"
	shade.polygon = PackedVector2Array([
		s_pt + Vector2(0, WALL_SINK), t_pt + Vector2(0, WALL_SINK),
		t_pt - Vector2(0, WALL_H), s_pt - Vector2(0, WALL_H)])
	shade.vertex_colors = PackedColorArray([
		Color(0.05, 0.035, 0.02, 0.46), Color(0.05, 0.035, 0.02, 0.46),
		Color(0.05, 0.035, 0.02, 0.04), Color(0.05, 0.035, 0.02, 0.04)])
	shade.z_index = 2
	add_child(shade)
	# وش السُمك في طرفي الحيطة: الحيطة متقطعة بخط حاد كانت بتبان كارتون
	_add_wall_end("WallEndNorth", s_pt)
	_add_wall_end("WallEndEast", r_pt)
	var post := Polygon2D.new()
	post.name = "BackWallCorner"
	var pw: float = 7.0
	post.polygon = PackedVector2Array([
		Vector2(-pw, -WALL_H), Vector2(pw, -WALL_H), Vector2(pw, 6), Vector2(-pw, 6)])
	post.color = Color(0.34, 0.23, 0.14, 1.0)
	post.position = t_pt
	post.z_index = 3
	add_child(post)

## طرف الحيطة: وش رفيع بيدّيها سُمك، بلون أغمق من الوش الأمامي.
func _add_wall_end(nm: String, at: Vector2) -> void:
	var end := Polygon2D.new()
	end.name = nm
	end.polygon = PackedVector2Array([
		at + Vector2(0, WALL_SINK),
		at + WALL_TH + Vector2(0, WALL_SINK),
		at + WALL_TH - Vector2(0, WALL_H),
		at - Vector2(0, WALL_H)])
	end.color = Color(0.42, 0.31, 0.21, 1.0)
	end.z_index = 2
	add_child(end)
	var cap := Line2D.new()
	cap.name = nm + "Top"
	cap.points = PackedVector2Array([at + WALL_TH - Vector2(0, WALL_H), at - Vector2(0, WALL_H)])
	cap.width = 3.0
	cap.default_color = Color(0.58, 0.46, 0.32, 1.0)
	cap.z_index = 2
	add_child(cap)

## وش واحد: القاعدة على الحرف، والأعلى بنفس الميل، والـuv من أركان الرسمة.
func _add_wall_face(nm: String, tex: Texture2D, a: Vector2, b: Vector2,
		base_l: Vector2 = WALL_BASE_L, base_r: Vector2 = WALL_BASE_R,
		art_h: float = WALL_ART_H) -> void:
	var face := Polygon2D.new()
	face.name = nm
	face.texture = tex
	face.polygon = PackedVector2Array([
		a + Vector2(0, WALL_SINK), b + Vector2(0, WALL_SINK),
		b - Vector2(0, WALL_H), a - Vector2(0, WALL_H)])
	var dy := base_r.y - base_l.y
	face.uv = PackedVector2Array([
		Vector2(base_l.x, base_l.y),
		Vector2(base_r.x, base_l.y + dy),
		Vector2(base_r.x, base_l.y + dy - art_h),
		Vector2(base_l.x, base_l.y - art_h)])
	face.z_index = 1
	add_child(face)
