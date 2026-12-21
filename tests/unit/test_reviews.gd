extends TestCase
## التقييمات: نجوم من الرضا، متوسط، آخر ٢٤ بس، والحفظ والرجوع.

func run() -> Array:
	SaveManager.new_game()
	eq("no reviews at start", Reviews.count(), 0)
	eq("empty average text", Reviews.average_text(), "—")

	eq("satisfaction 95 -> 5 stars", Reviews.stars_for(95.0), 5)
	eq("satisfaction 75 -> 4 stars", Reviews.stars_for(75.0), 4)
	eq("satisfaction 55 -> 3 stars", Reviews.stars_for(55.0), 3)
	eq("satisfaction 35 -> 2 stars", Reviews.stars_for(35.0), 2)
	eq("satisfaction 10 -> 1 star", Reviews.stars_for(10.0), 1)

	Reviews.add(5, "تسلم إيدك")
	Reviews.add(3, "ماشي الحال")
	eq("two reviews stored", Reviews.count(), 2)
	truthy("average is 4.0", absf(Reviews.average() - 4.0) < 0.01, str(Reviews.average()))
	# المتوسط الصحيح بيتكتب من غير كسر («٤» مش «٤.٠»)
	eq("average text whole number", Reviews.average_text(), "٤")
	Reviews.add(3, "ماشي")
	truthy("average is 3.67", absf(Reviews.average() - 3.6667) < 0.01, str(Reviews.average()))
	eq("average text keeps decimal", Reviews.average_text(), "٣.٧")

	var text := Reviews.comment_for(5)
	truthy("comment is not empty", not text.is_empty(), text)

	for i in 40:
		Reviews.add(4, "تمام")
	eq("keeps only the last 24", Reviews.count(), Reviews.MAX_REVIEWS)

	var d := GameState.to_dict()
	truthy("reviews are saved", (d.get("reviews", []) as Array).size() == Reviews.MAX_REVIEWS)
	SaveManager.new_game()
	eq("cleared on new game", Reviews.count(), 0)
	GameState.apply_dict(d)
	eq("restored from save", Reviews.count(), Reviews.MAX_REVIEWS)
	truthy("restored stars", int((Reviews.list()[0] as Dictionary).get("stars", 0)) == 4)
	return results
