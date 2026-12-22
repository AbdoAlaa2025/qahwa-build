extends TestCase
## كل سكربتات اللعبة لازم تتحمّل (parse) — عشان خطأ زي استدعاء دالة مش موجودة
## ما يوصلش لنسخة منشورة وتكسر شاشة كاملة. حصل فعلًا في 0.9.8.

func run() -> Array:
	var files: Array = []
	_scan("res://scripts", files)
	truthy("scripts found", files.size() > 20, str(files.size()))
	var broken: Array = []
	for f in files:
		var res = load(String(f))
		if res == null:
			broken.append(String(f))
	eq("every script parses", broken.size(), 0)
	for b in broken:
		truthy("parses: " + String(b), false, String(b))
	return results

func _scan(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var n := d.get_next()
	while n != "":
		var full := dir_path.path_join(n)
		if d.current_is_dir():
			if not n.begins_with("."):
				_scan(full, out)
		elif n.ends_with(".gd"):
			out.append(full)
		n = d.get_next()
	d.list_dir_end()
