extends TestCase
## تباين ألوان النص: كل لون نص على سطح فاتح لازم يعدّي 4.5:1 (WCAG AA).
## الوالد قاس لقطة السوق بنفسه ورفض الأخضر والأحمر الفاتحين (2.50 و3.35)،
## والقاعدة من هنا ورايح: اللون يتقاس مش يتحكم عليه بالعين.

const MIN_RATIO := 4.5

func _lum(c: Color) -> float:
	var r := c.r
	var g := c.g
	var b := c.b
	r = r / 12.92 if r <= 0.03928 else pow((r + 0.055) / 1.055, 2.4)
	g = g / 12.92 if g <= 0.03928 else pow((g + 0.055) / 1.055, 2.4)
	b = b / 12.92 if b <= 0.03928 else pow((b + 0.055) / 1.055, 2.4)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b

func _ratio(fg: Color, bg: Color) -> float:
	var a := _lum(fg)
	var b := _lum(bg)
	var hi: float = maxf(a, b)
	var lo: float = minf(a, b)
	return (hi + 0.05) / (lo + 0.05)

func run() -> Array:
	await host.get_tree().process_frame
	var texts := {
		"COL_CREAM": UITheme.COL_CREAM,
		"COL_MUTED": UITheme.COL_MUTED,
		"COL_TEAL": UITheme.COL_TEAL,
		"COL_TEXT_ACCENT": UITheme.COL_TEXT_ACCENT,
		"COL_TEXT_DANGER": UITheme.COL_TEXT_DANGER,
	}
	var surfaces := {
		"panel_white": UITheme.COL_PANEL,
		"panel_light": UITheme.COL_PANEL_LIGHT,
		"app_bg": UITheme.COL_BG,
	}
	for tname in texts:
		for sname in surfaces:
			var r := _ratio(texts[tname], surfaces[sname])
			truthy("contrast %s on %s = %.2f (min %.1f)" % [tname, sname, r, MIN_RATIO],
				r >= MIN_RATIO, "ratio=%.2f" % r)

	# الألوان القديمة الفاتحة كانت بتفشل — بنتأكد إنها مش راجعة في النصوص
	# بعد التوحيد على ثيم ٢٠٢٧، COL_GOLD بقى بني غامق (#63371f) مش نعناعي فاتح —
	# فبدل ما نمنعه من النص، بنشترط إنه يعدّي AA زي أي لون بنكتب بيه
	truthy("COL_GOLD (brown accent) passes AA on the lightest surface",
		_ratio(UITheme.COL_GOLD, UITheme.COL_PANEL_LIGHT) >= MIN_RATIO,
		"ratio=%.2f" % _ratio(UITheme.COL_GOLD, UITheme.COL_PANEL_LIGHT))
	truthy("old light red is below AA (so it must not be used for text)",
		_ratio(UITheme.COL_RED, UITheme.COL_PANEL) < MIN_RATIO,
		"ratio=%.2f" % _ratio(UITheme.COL_RED, UITheme.COL_PANEL))

	# ونفس اللونين الجديدين لازم يعدّوا على أخفت سطح عندنا
	truthy("accent passes on the lightest surface",
		_ratio(UITheme.COL_TEXT_ACCENT, UITheme.COL_PANEL) >= MIN_RATIO,
		"ratio=%.2f" % _ratio(UITheme.COL_TEXT_ACCENT, UITheme.COL_PANEL))
	truthy("danger passes on the lightest surface",
		_ratio(UITheme.COL_TEXT_DANGER, UITheme.COL_PANEL) >= MIN_RATIO,
		"ratio=%.2f" % _ratio(UITheme.COL_TEXT_DANGER, UITheme.COL_PANEL))

	return results
