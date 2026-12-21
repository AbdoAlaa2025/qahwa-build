extends Control
## مقارنة بصرية: بنرسم نفس المرشّحين بنفس الخط والمقاس، ونصوّرهم جنب بعض
## عشان نعرف أي نص بيطابق اللي على جهاز المستخدم بالظبط.

const CANDIDATES := [
	"١٢٣٤ ج.م",
	"٣٦ ج.م",
	"٣٦٥ ج.م",
	"٤٣ ج.م",
	"٤٣٥ ج.م",
	"٣٦.٥ ج.م",
	"٤٣.٥ ج.م",
]

func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("user://shots")
	L.set_locale("ar")
	theme = UITheme.build()
	var bg := ColorRect.new()
	bg.color = Color(0.99, 0.98, 0.96)
	bg.position = Vector2.ZERO
	bg.size = Vector2(1280, 720)
	add_child(bg)
	size = Vector2(1280, 720)
	layout_direction = LAYOUT_DIRECTION_LTR
	var y := 20.0
	for c in CANDIDATES:
		var l := UITheme.label(c, 34, Color(0.13, 0.16, 0.15))
		l.position = Vector2(100, y)
		l.size = Vector2(500, 50)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		y += 60.0
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://shots/money_candidates.png")
	print("SHOT money_candidates")
	get_tree().quit(0)
