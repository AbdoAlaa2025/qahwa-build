extends Node
## Router — التنقل بين الشاشات في مكان واحد.
## One place for scene changes, so tests and UI do not hardcode paths.

const MENU_SCENE := "res://scenes/main/main_menu.tscn"
const CAFE_SCENE := "res://scenes/cafe/cafe.tscn"
const LOADING_SCENE := "res://scenes/boot/graphics_loader.tscn"

var pending_notice: String = ""

func goto_main_menu() -> void:
	_change(MENU_SCENE)

## الدخول للعب: شاشة تحميل الجرافيك الأول، وبعدها الكافيه.
func goto_cafe_loading() -> void:
	_change(LOADING_SCENE)

## تغيير مباشر للكافيه — بتستعمله شاشة التحميل نفسها والاختبارات.
func goto_cafe() -> void:
	_change(CAFE_SCENE)

func _change(path: String) -> void:
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Router: cannot load %s (%d)" % [path, err])
		EventBus.notify.emit("Router error: %s" % path, "error")
