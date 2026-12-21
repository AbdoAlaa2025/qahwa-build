extends Node
## تقييمات الزباين: آخر ٢٤ تقييم، متوسط النجوم، والتعليقات المصرية.
## Customer reviews: last 24 ratings, star average and the comment shown to the player.

const MAX_REVIEWS := 24
const POOL_SIZE := 4

## نجوم من الرضا (٠–١٠٠): ٩٠+ خمسة، ٧٠+ أربعة، ٥٠+ تلاتة، ٣٠+ اتنين، وأقل من كده نجمة.
func stars_for(satisfaction: float) -> int:
	if satisfaction >= 90.0:
		return 5
	if satisfaction >= 70.0:
		return 4
	if satisfaction >= 50.0:
		return 3
	if satisfaction >= 30.0:
		return 2
	return 1

## بيختار تعليق من طبقة النجوم دي.
func comment_for(stars: int) -> String:
	var tier := clampi(stars, 1, 5)
	var idx := randi() % POOL_SIZE + 1
	return L.t("review_%d_%d" % [tier, idx])

func add(stars: int, comment: String, dish_id: String = "") -> void:
	var entry := {
		"stars": clampi(stars, 1, 5),
		"text": comment,
		"dish": dish_id,
		"day": int(GameState.day_number),
	}
	var list: Array = GameState.reviews
	list.push_front(entry)
	while list.size() > MAX_REVIEWS:
		list.pop_back()
	GameState.reviews = list
	EventBus.review_added.emit(entry)

## بيسجّل تقييم من زبون اتخدم برضا معيّن.
func add_from_satisfaction(satisfaction: float, dish_id: String = "") -> void:
	var stars := stars_for(satisfaction)
	add(stars, comment_for(stars), dish_id)

func average() -> float:
	var list: Array = GameState.reviews
	if list.is_empty():
		return 0.0
	var total := 0
	for e in list:
		total += int((e as Dictionary).get("stars", 0))
	return float(total) / float(list.size())

func count() -> int:
	return (GameState.reviews as Array).size()

## «٤٫٣» بأرقام لاتينية وكسر عشري واحد؛ «—» لو مفيش تقييمات.
func average_text() -> String:
	var list: Array = GameState.reviews
	if list.is_empty():
		return "—"
	var tenths := int(round(average() * 10.0))
	# «٥» مش «٥.٠»: الصفر بعد الفاصلة بيتقري غلط (٥ دايرة و٠ نقطة)
	if tenths % 10 == 0:
		return L.num(tenths / 10)
	return L.num(tenths / 10) + "." + L.num(tenths % 10)

func list() -> Array:
	return GameState.reviews
