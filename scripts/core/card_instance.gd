class_name CardInstance
extends RefCounted

## One copy of a card in a deck, hand, board or upgrade slot.

static var _next_uid: int = 1

var uid: int = 0
var card_id: String = ""
var data: Dictionary = {}
var upgraded: bool = false
var temporary: bool = false

static func reset_uids() -> void:
	_next_uid = 1

static func create(id: String) -> CardInstance:
	var inst := CardInstance.new()
	var base := CardDB.base_id(id)
	inst.card_id = base if not base.is_empty() else id
	inst.upgraded = CardDB.is_upgraded_id(id)
	inst.data = CardDB.get_card(id).duplicate(true)
	inst.uid = _next_uid
	_next_uid += 1
	return inst

func name() -> String:
	return str(data.get("name", "?"))

func type() -> String:
	return str(data.get("type", ""))

func family() -> String:
	return str(data.get("family", "neutral"))

func rarity() -> String:
	return str(data.get("rarity", "common"))

func text() -> String:
	return str(data.get("text", ""))

func cost() -> Dictionary:
	var raw: Dictionary = data.get("cost", {})
	var result: Dictionary = {}
	var resource := str(raw.get("resource", "gpu"))
	var amount := int(raw.get("amount", 0))
	if amount > 0:
		result[resource] = amount
	return result

func cost_amount() -> int:
	return int(data.get("cost", {}).get("amount", 0))

func cost_resource() -> String:
	return str(data.get("cost", {}).get("resource", "gpu"))

func attack() -> int:
	return int(data.get("attack", 0))

func health() -> int:
	return int(data.get("health", 1))

func is_model() -> bool:
	return type() == "model"

func is_upgrade() -> bool:
	return type() == "upgrade"

func is_tactic() -> bool:
	return type() == "tactic"
