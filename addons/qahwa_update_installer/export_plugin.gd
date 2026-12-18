@tool
extends EditorExportPlugin
## Godot 4.2+ بيسيب الـgdap ويتوقع EditorExportPlugin يعلن مكتبات أندرويد.
## بيرجّع مسار الـAAR عشان البناء يضمّه كـplugins_local_binaries.

func _get_name() -> String:
	return "QahwaUpdateInstaller"

func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformAndroid

func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
	var aar := "res://android/plugins/QahwaUpdateInstaller.release.aar"
	if FileAccess.file_exists(aar):
		return PackedStringArray([aar])
	return PackedStringArray()
