extends TestCase
## ليستة صور الفن (assets/art/manifest.json): لازم تطابق الشجرة بالحرف.
## لو اتضافت صورة واتنسي توليد الليستة، الاختبار ده بيفشل — وشريط التحميل
## بيرجع يقيس شغل مش حقيقي من غير ما حد ياخد باله.

const MANIFEST := "res://assets/art/load_list.json"
const ART_ROOT := "res://assets/art"


func run() -> Array:
	truthy("manifest exists", FileAccess.file_exists(MANIFEST), MANIFEST)
	if not FileAccess.file_exists(MANIFEST):
		return results

	var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	truthy("manifest is a dictionary", typeof(parsed) == TYPE_DICTIONARY, str(typeof(parsed)))
	if typeof(parsed) != TYPE_DICTIONARY:
		return results

	var listed: Array = parsed.get("paths", [])
	truthy("manifest is not empty", listed.size() > 100, str(listed.size()))
	eq("count field matches list", int(parsed.get("count", -1)), listed.size())

	var on_disk := _scan(ART_ROOT)
	eq("manifest matches the art tree", listed.size(), on_disk.size())

	var missing := 0
	for p in listed:
		if not ResourceLoader.exists(String(p)):
			missing += 1
	eq("every listed image exists", missing, 0)

	var not_listed := 0
	var set_listed := {}
	for p in listed:
		set_listed[String(p)] = true
	for p in on_disk:
		if not set_listed.has(p):
			not_listed += 1
	eq("no image missing from the manifest", not_listed, 0)
	return results


func _scan(root: String) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var n := d.get_next()
		while n != "":
			var full := dir_path.path_join(n)
			if d.current_is_dir():
				if not n.begins_with("."):
					stack.append(full)
			elif n.ends_with(".png"):
				out.append(full)
			n = d.get_next()
		d.list_dir_end()
	return out
