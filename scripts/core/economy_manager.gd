extends Node
## Economy — كل فلوس اللعبة بتعدي من هنا. مفيش خصم أو إضافة مباشرة على GameState.gold.
## Every gold/gem change goes through this node, with a reason, and payouts are
## idempotent so a double tap or a repeated signal can never pay twice.

const LEDGER_MAX := 150

var ledger: Array = []
var awarded: Dictionary = {}

func add_gold(amount: int, reason: String) -> int:
	if amount <= 0:
		return GameState.gold
	GameState.gold += amount
	_record(amount, reason)
	EventBus.gold_changed.emit(GameState.gold, amount, reason)
	if reason.begins_with("order:") or reason.begins_with("sale:"):
		GameState.session_earned += amount
		GameState.add_stat("gold_earned", amount)
	return GameState.gold

func can_afford(amount: int) -> bool:
	return GameState.gold >= amount

func spend_gold(amount: int, reason: String) -> bool:
	if amount < 0:
		return false
	if amount > GameState.gold:
		return false
	GameState.gold -= amount
	GameState.session_spent += amount
	_record(-amount, reason)
	EventBus.gold_changed.emit(GameState.gold, -amount, reason)
	return true

func add_gems(amount: int, reason: String) -> int:
	if amount <= 0:
		return GameState.gems
	GameState.gems += amount
	EventBus.gems_changed.emit(GameState.gems, amount, reason)
	return GameState.gems

## يصرف مكافأة مرة واحدة بس لكل tx_id (مهمة، طلب، مكافأة مستوى).
func award_once(tx_id: String, gold_amount: int, gems_amount: int, reason: String) -> bool:
	if awarded.has(tx_id):
		return false
	awarded[tx_id] = true
	if gold_amount > 0:
		add_gold(gold_amount, reason)
	if gems_amount > 0:
		add_gems(gems_amount, reason)
	return true

## بيبدأ دفتر جديد (لعبة جديدة أو مسح حفظ).
func reset() -> void:
	ledger.clear()
	awarded.clear()

func has_awarded(tx_id: String) -> bool:
	return awarded.has(tx_id)

func _record(amount: int, reason: String) -> void:
	ledger.append({"amount": amount, "reason": reason, "gold_after": GameState.gold,
		"at": Time.get_datetime_string_from_system()})
	while ledger.size() > LEDGER_MAX:
		ledger.pop_front()

func ledger_total() -> int:
	var sum := 0
	for entry in ledger:
		sum += int((entry as Dictionary).get("amount", 0))
	return sum
