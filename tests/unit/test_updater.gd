extends TestCase
## التحديث: سكوت كامل بدون مانيفست، تحقق sha256 حقيقي، ومسح الملفات القديمة.
## Updater: silent without a manifest, real sha256 verification, stale cleanup.

func run() -> Array:
	await host.get_tree().process_frame
	truthy("updater exists", Updater != null)
	var shipped_url := Updater.manifest_url
	Updater.manifest_url = ""
	check("updater is inert when no manifest url is configured", not Updater.is_enabled(), "url empty")
	truthy("check_for_update is a no-op while unconfigured", not Updater.check_for_update())
	eq("no error recorded for an unconfigured check", Updater.last_error, "")
	Updater.manifest_url = shipped_url
	check("shipped manifest url is https", Updater.manifest_url.is_empty() or Updater.manifest_url.begins_with("https://"), Updater.manifest_url)
	# النسخة لازم تتقري من إعدادات المشروع نفسها (مش رقم مكتوب في الاختبار)
	eq("current version code comes from project settings", Updater.current_version_code(),
		int(ProjectSettings.get_setting("application/config/version_code", 1)))
	eq("current version name comes from project settings", Updater.current_version_name(),
		String(ProjectSettings.get_setting("application/config/version", "")))
	truthy("version code is a positive integer", Updater.current_version_code() >= 1,
		"code=%d" % Updater.current_version_code())
	truthy("version name looks like a release number",
		RegEx.create_from_string("^[0-9]+\\.[0-9]+\\.[0-9]+$").search(Updater.current_version_name()) != null,
		Updater.current_version_name())

	# مانيفست ناقص مرفوض
	truthy("manifest without sha is rejected", not Updater._manifest_valid({"version_code": 2, "version_name": "0.2.0", "apk_url": "x", "size": 1}))
	truthy("manifest without url is rejected", not Updater._manifest_valid({"version_code": 2, "version_name": "0.2.0", "apk_url": "", "sha256": "a".repeat(64), "size": 1}))
	truthy("complete manifest is accepted", Updater._manifest_valid({"version_code": 2, "version_name": "0.2.0", "apk_url": "https://example.invalid/x.apk", "sha256": "a".repeat(64), "size": 10}))

	# sha256 حقيقي على ملف
	var path := "user://sha_test.bin"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("qahwa")
	f.close()
	var digest := Updater.sha256_of_file(path)
	eq("sha256 of a known file", digest, _known_sha())
	truthy("sha256 is 64 hex chars", digest.length() == 64, digest)

	# ملف قديم بيتشال لما ينزل إصدار أحدث
	var dir := String(Updater.config.get("download_dir", "user://updates"))
	DirAccess.make_dir_recursive_absolute(dir)
	var old_file := dir + "/qahwa-2.apk"
	var g := FileAccess.open(old_file, FileAccess.WRITE)
	g.store_string("old")
	g.close()
	Updater._discard_stale(3)
	check("stale update file removed", not FileAccess.file_exists(old_file), old_file)

	DirAccess.remove_absolute(path)
	return results

func _known_sha() -> String:
	# sha256("qahwa") محسوب بـpython3 -c 'import hashlib;print(hashlib.sha256(b"qahwa").hexdigest())'
	return "79bd707c2450fdf01363574cf6284adee0a4e218e72101b490f57533e6023a3e"
