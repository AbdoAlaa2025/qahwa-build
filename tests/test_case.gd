class_name TestCase
extends RefCounted
## أساس الاختبارات: تسجيل نتائج حقيقية (ناجح/فاشل) مع تفاصيل.
## Base test helper: records real pass/fail results with details.

var results: Array = []
var host: Node = null

func check(name: String, ok: bool, detail: String = "") -> void:
	results.append({"name": name, "ok": ok, "detail": detail})

func eq(name: String, actual: Variant, expected: Variant) -> void:
	check(name, actual == expected, "actual=%s expected=%s" % [str(actual), str(expected)])

func near(name: String, actual: float, expected: float, eps: float = 0.01) -> void:
	check(name, absf(actual - expected) <= eps, "actual=%f expected=%f" % [actual, expected])

func truthy(name: String, value: bool, detail: String = "") -> void:
	check(name, value, detail)
