class_name AndroidBridge
extends RefCounted
## جسر أندرويد: بيسلّم ملف الـAPK لمثبّت النظام عبر FileProvider.
## Thin bridge to the Android plugin. Everything degrades to "unavailable"
## when the plugin is not installed (editor, desktop, or a build without it).

const PLUGIN_NAME := "QahwaUpdateInstaller"

static func is_available() -> bool:
	if OS.get_name() != "Android":
		return false
	return Engine.has_singleton(PLUGIN_NAME)

static func can_install_packages() -> bool:
	if not is_available():
		return false
	var plugin: Object = Engine.get_singleton(PLUGIN_NAME)
	if plugin == null or not plugin.has_method("canInstallPackages"):
		return false
	return bool(plugin.call("canInstallPackages"))

static func open_install_settings() -> bool:
	if not is_available():
		return false
	var plugin: Object = Engine.get_singleton(PLUGIN_NAME)
	if plugin == null or not plugin.has_method("openInstallSettings"):
		return false
	return bool(plugin.call("openInstallSettings"))

static func install_apk(absolute_path: String) -> bool:
	if not is_available():
		return false
	var plugin: Object = Engine.get_singleton(PLUGIN_NAME)
	if plugin == null or not plugin.has_method("installApk"):
		return false
	return bool(plugin.call("installApk", absolute_path))
