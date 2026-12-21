extends Control
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	L.set_locale("ar")
	var p := UpdatePanel.new()
	p.setup_update({
		"version_name": "0.9.9",
		"version_code": 999,
		"size": 46398492,
		"apk_url": "https://example.invalid/qahwa-0.9.9.apk",
		"sha256": "",
		"notes_ar": "ده نص طويل قوي للتجربة: بنشوف هل النافذة بتفضل جوه الشاشة وزر «بعدين» بيفضل باين مهما طال الكلام. الشاشة الأولى بقت بتعرض التحديث من جواها، وبعدها الواجهة الرئيسية بالاسم والشكل، وبعدها تحميل الجرافيك، وبعدها اللعب. وده سطر زيادة عشان نطوّل النص أكتر ونختبر إن المحتوى بيتسكرول والأزرار ثابتة تحت. وسطر تالت كمان عشان نضمن إن النافذة مش هتكبر لحد ما الأزرار تخرج بره الكادر، وده اللي كان بيحصل قبل كده.",
		"notes_en": "Long test notes."})
	add_child(p)
	p.open()
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://shots")
	get_viewport().get_texture().get_image().save_png("user://shots/panel.png")
	print("SHOT panel rect=", p.panel.get_global_rect())
	get_tree().quit(0)
