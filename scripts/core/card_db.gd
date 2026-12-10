class_name CardDB
extends RefCounted

## Loads and validates data/cards.json. Three card types only:
## model (creature), upgrade (attachment), tactic (one-shot).

const VALID_TYPES := ["model", "upgrade", "tactic"]
const VALID_FAMILIES := ["dense", "moe", "latent", "gofai", "neutral", "enemy"]
const VALID_RESOURCES := ["cpu", "gpu", "npu"]
const VALID_OPS := [
	"damage", "damage_all", "damage_all_enemy_models", "damage_random_enemy_model",
	"heal", "shield", "draw", "resource", "buff", "destroy", "stun",
	"summon", "add_card", "if", "repeat",
]
const VALID_TARGETS := [
	"operator", "enemy_model", "enemy_model_or_operator", "any_model",
	"random_enemy_model", "all_enemy_models",
	"friendly_model", "all_friendly_models", "self", "player", "auto",
]

static var _cards: Dictionary = {}
static var _order: Array = []
static var _errors: Array = []

static func load_file(path: String = "res://data/cards.json") -> Array:
	_cards.clear()
	_order.clear()
	_errors.clear()
	if not FileAccess.file_exists(path):
		_errors.append("Fichier de cartes introuvable: %s" % path)
		return _errors
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		_errors.append("JSON invalide: %s" % path)
		return _errors
	var entries: Array = parsed.get("cards", []) if parsed is Dictionary else []
	for entry in entries:
		if entry is Dictionary:
			_register(entry)
	for card_id in _order:
		_validate(_cards[card_id])
	return _errors

static func _register(entry: Dictionary) -> void:
	var card: Dictionary = entry.duplicate(true)
	var card_id := str(card.get("id", ""))
	if card_id.is_empty():
		_errors.append("Carte sans id: %s" % str(card.get("name", "?")))
		return
	if _cards.has(card_id):
		_errors.append("Id dupliqué: %s" % card_id)
		return
	_cards[card_id] = card
	_order.append(card_id)

static func _validate(card: Dictionary) -> void:
	var card_id := str(card.get("id", "?"))
	for field in ["name", "type", "text"]:
		if not card.has(field):
			_errors.append("%s: champ manquant '%s'" % [card_id, field])
	var card_type := str(card.get("type", ""))
	if not VALID_TYPES.has(card_type):
		_errors.append("%s: type inconnu '%s'" % [card_id, card_type])
	if not VALID_FAMILIES.has(str(card.get("family", "neutral"))):
		_errors.append("%s: famille inconnue" % card_id)
	var cost: Dictionary = card.get("cost", {})
	if not VALID_RESOURCES.has(str(cost.get("resource", "cpu"))):
		_errors.append("%s: ressource de coût inconnue" % card_id)
	if int(cost.get("amount", 0)) < 0:
		_errors.append("%s: coût négatif" % card_id)
	if card_type == "model":
		if not card.has("attack") or not card.has("health"):
			_errors.append("%s: Modèle sans ATQ/VIE" % card_id)
		if int(card.get("health", 0)) < 1:
			_errors.append("%s: Modèle avec 1 VIE ou moins" % card_id)
	_validate_effects(card_id, card.get("effects", []))
	_validate_effects(card_id, card.get("attack_effects", []))
	_validate_effects(card_id, card.get("death_effects", []))
	for trig in card.get("triggers", []):
		_validate_effects(card_id, trig.get("effects", []))
	for mode in card.get("modes", []):
		_validate_effects(card_id, mode.get("effects", []))

static func _validate_effects(card_id: String, effects: Variant) -> void:
	if effects == null:
		return
	if not effects is Array:
		_errors.append("%s: effets invalides" % card_id)
		return
	for effect in effects:
		if not effect is Dictionary:
			_errors.append("%s: effet non-dictionnaire" % card_id)
			continue
		var op := str(effect.get("op", ""))
		if not VALID_OPS.has(op):
			_errors.append("%s: opération inconnue '%s'" % [card_id, op])
		if effect.has("target") and not VALID_TARGETS.has(str(effect["target"])):
			_errors.append("%s: cible inconnue '%s'" % [card_id, effect["target"]])
		_validate_effects(card_id, effect.get("then", []))
		_validate_effects(card_id, effect.get("else", []))
		_validate_effects(card_id, effect.get("effects", []))

static func get_card(card_id: String) -> Dictionary:
	return _cards.get(card_id, {})

static func has_card(card_id: String) -> bool:
	return _cards.has(card_id)

static func ids() -> Array:
	return _order.duplicate()

static func all_cards() -> Array:
	var result: Array = []
	for card_id in _order:
		result.append(_cards[card_id])
	return result

static func by_type(card_type: String) -> Array:
	var result: Array = []
	for card_id in _order:
		if str(_cards[card_id].get("type", "")) == card_type:
			result.append(_cards[card_id])
	return result

static func errors() -> Array:
	return _errors.duplicate()

static func count() -> int:
	return _cards.size()
