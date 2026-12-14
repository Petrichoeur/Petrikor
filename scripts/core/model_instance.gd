class_name ModelInstance
extends RefCounted

## A Model in play: a creature on the table with attack, health,
## and optional keywords. Upgrades are attached to it.
##
## Models never produce resources: the economy is a fixed per-turn income.

static var _next_uid: int = 1

var uid: int = 0
var card: CardInstance
var attack: int = 0
var health: int = 1
var max_health: int = 1
var upgrades: Array = []
var can_attack: bool = true
var stunned: bool = false
## Dormance (Latent) : le gain d'éclosion n'est appliqué qu'une seule fois.
var hatched: bool = false
var summoned_turn: int = 0
var keywords: Dictionary = {}
var owner: String = "player"

static func reset_uids() -> void:
	_next_uid = 1

static func create(card_inst: CardInstance, turn: int, side: String = "player") -> ModelInstance:
	var model := ModelInstance.new()
	model.uid = _next_uid
	_next_uid += 1
	model.card = card_inst
	model.owner = side
	model.attack = int(card_inst.data.get("attack", 0))
	model.health = int(card_inst.data.get("health", 1))
	model.max_health = model.health
	model.summoned_turn = turn
	model.can_attack = false if bool(card_inst.data.get("summoning_sick", true)) else true
	for keyword in card_inst.data.get("keywords", []):
		model.keywords[str(keyword)] = true
	model.recalc()
	return model

func name() -> String:
	return card.name()

func family() -> String:
	return card.family()

func is_alive() -> bool:
	return health > 0

func has_keyword(keyword: String) -> bool:
	return keywords.has(keyword)

func text() -> String:
	return card.text()

## Recomputes stats from the base card plus attached upgrades.
func recalc() -> void:
	var bonus_attack := 0
	var bonus_health := 0
	var cost_delta := 0
	for upgrade in upgrades:
		var bonus: Dictionary = upgrade.data.get("stat_bonus", {})
		bonus_attack += int(bonus.get("attack", 0))
		bonus_health += int(bonus.get("health", 0))
		cost_delta += int(upgrade.data.get("cost_delta", 0))
		for keyword in upgrade.data.get("keywords", []):
			keywords[str(keyword)] = true
	var new_max: int = max(1, int(card.data.get("health", 1)) + bonus_health)
	var delta: int = new_max - max_health
	max_health = new_max
	if delta != 0:
		health = clamp(health + delta, 0, max_health)
	attack = max(0, int(card.data.get("attack", 0)) + bonus_attack)
