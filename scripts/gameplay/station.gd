class_name Station
extends Node2D
## محطة طبخ: طابور وصفات، مؤقت تحضير، وأكل جاهز للاستلام.
## A cooking station: queue, prep timer, ready meals. All numbers come from data.

signal opened(station: Station)

var station_type: String = ""
var station_uid: int = 0
var capacity: int = 2
var queue: Array[String] = []
var active_recipe: String = ""
var active_left: float = 0.0
var active_total: float = 0.0
var ready_meals: Array[String] = []

func setup(type_id: String, uid: int) -> void:
	station_type = type_id
	station_uid = uid
	var eq := Data.equipment_def(type_id)
	capacity = maxi(1, int(eq.get("queue_size", 2)))

func busy_slots() -> int:
	return queue.size() + (1 if not active_recipe.is_empty() else 0)

func can_start(recipe_id: String) -> bool:
	var recipe := Data.recipe(recipe_id)
	if recipe.is_empty():
		return false
	if String(recipe.get("station", "")) != station_type:
		return false
	if not GameState.is_recipe_unlocked(recipe_id):
		return false
	if not GameState.has_ingredients(recipe):
		return false
	if busy_slots() >= capacity + Staff.station_capacity_bonus() + Kitchen.capacity_bonus(station_type):
		return false
	return true

func start(recipe_id: String) -> bool:
	if not can_start(recipe_id):
		return false
	var recipe := Data.recipe(recipe_id)
	if not GameState.take_ingredients(recipe):
		return false
	if active_recipe.is_empty():
		_begin(recipe_id)
	else:
		queue.append(recipe_id)
	EventBus.dish_started.emit(station_uid, recipe_id)
	return true

func _begin(recipe_id: String) -> void:
	var recipe := Data.recipe(recipe_id)
	active_recipe = recipe_id
	active_total = maxf(0.1, float(recipe.get("prep_time", 5.0)) * Staff.prep_multiplier() * Kitchen.speed_multiplier(station_type))
	active_left = active_total
	Audio.play_sfx(Audio.station_sfx(station_type))
	queue_redraw()

func _process(delta: float) -> void:
	if active_recipe.is_empty():
		return
	active_left -= delta
	if active_left <= 0.0:
		_finish_active()
	queue_redraw()

func _finish_active() -> void:
	var done := active_recipe
	active_recipe = ""
	active_left = 0.0
	ready_meals.append(done)
	EventBus.dish_ready.emit(station_uid, done)
	Audio.play_sfx("cook_done")
	if not queue.is_empty():
		var next_id: String = queue.pop_front()
		_begin(next_id)

## ينقل الأكل الجاهز لمخزون الوجبات الجاهزة ويسجل الطبخة.
func collect_all() -> int:
	if ready_meals.is_empty():
		return 0
	var moved := 0
	var blocked := 0
	var copy := ready_meals.duplicate()
	ready_meals.clear()
	for rid in copy:
		var recipe_id := String(rid)
		if not Kitchen.can_collect(recipe_id):
			# مفيش كاونتر للنوع ده أو الكاونتر مليان: الأكل بيفضل على المحطة
			ready_meals.append(recipe_id)
			blocked += 1
			continue
		GameState.add_ready_meal(recipe_id, 1)
		GameState.note_recipe_cooked(recipe_id)
		EventBus.dish_collected.emit(recipe_id, 1)
		moved += 1
	if blocked > 0:
		EventBus.notify.emit(L.t("counter_no_space"), "error")
	queue_redraw()
	return moved

func progress_ratio() -> float:
	if active_recipe.is_empty() or active_total <= 0.0:
		return 0.0
	return clampf(1.0 - active_left / active_total, 0.0, 1.0)

func status_text() -> String:
	if not active_recipe.is_empty():
		return L.t("cooking_now", {"name": L.name_of(Data.recipe(active_recipe))})
	if not ready_meals.is_empty():
		return L.t("ready_count", {"value": L.num(ready_meals.size())})
	return L.t("station_empty")

func _draw() -> void:
	if active_recipe.is_empty():
		return
	var w := 84.0
	var h := 12.0
	var origin := Vector2(-w * 0.5, -24.0)
	draw_rect(Rect2(origin, Vector2(w, h)), Color(0.12, 0.09, 0.07, 0.85))
	draw_rect(Rect2(origin + Vector2(2, 2), Vector2((w - 4) * progress_ratio(), h - 4)), Color(0.84, 0.66, 0.33, 1.0))
