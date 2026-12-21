extends TestCase
## نجوم التقييم في الشريط العلوي: المتوسط بيتحول لعدد نجوم ملوّنة (٠–٥).

const StarScript := preload("res://scripts/ui/star_rating.gd")


func run() -> Array:
	SaveManager.new_game()
	var stars := StarScript.new()
	stars.refresh()
	eq("no reviews -> 0 filled stars", stars.filled_stars(), 0)

	Reviews.add(5, "تسلم إيدك")
	stars.refresh()
	eq("one five -> 5 filled", stars.filled_stars(), 5)

	Reviews.add(3, "ماشي الحال")
	stars.refresh()
	eq("average 4.0 -> 4 filled", stars.filled_stars(), 4)

	Reviews.add(5, "تحفة")
	stars.refresh()
	eq("average 4.33 -> 4 filled", stars.filled_stars(), 4)

	Reviews.add(5, "برافو")
	stars.refresh()
	eq("average 4.5 -> 5 filled", stars.filled_stars(), 5)

	SaveManager.new_game()
	var empty := StarScript.new()
	empty.refresh()
	eq("new game -> 0 filled again", empty.filled_stars(), 0)
	eq("new game average text", Reviews.average_text(), "—")

	return []
