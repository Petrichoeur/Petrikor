class_name CardDB
extends RefCounted

## Loads and validates data/cards.json. Three card types only:
## model (creature), upgrade (attachment), tactic (one-shot).

const VALID_TYPES := ["model", "upgrade", "tactic"]
const VALID_FAMILIES := ["dense", "moe", "latent", "gofai", "neutral", "enemy"]
const VALID_RESOURCES := ["gpu"]
const VALID_OPS := [
	"damage", "damage_all", "damage_all_enemy_models", "damage_random_enemy_model",
	"heal", "shield", "draw", "resource", "buff", "destroy", "stun",
	"summon", "add_card", "if", "repeat", "discard", "max_hp",
	"cancel_enemy_plan", "evolve", "merge", "roll",
]
const VALID_TARGETS := [
	"operator", "enemy_model", "enemy_model_or_operator", "any_model",
	"random_enemy_model", "all_enemy_models",
	"friendly_model", "all_friendly_models", "self", "player", "auto",
]

const UPGRADES_PATH := "res://docs/CARD_UPGRADES.json"
const UPGRADE_SUFFIX := "+"

static var _cards: Dictionary = {}
static var _order: Array = []
static var _upgrades: Dictionary = {}
static var _aliases: Dictionary = {}
static var _errors: Array = []

static func load_file(path: String = "res://data/cards.json") -> Array:
	_cards.clear()
	_order.clear()
	_upgrades.clear()
	_aliases.clear()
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
	# Legacy ids keep old saves and old content references loadable without
	# duplicating a single card in the 4 pools.
	for card_id in _order:
		var legacy = _cards[card_id].get("legacy", "")
		if legacy is Array:
			for alias in legacy:
				if not str(alias).is_empty():
					_aliases[str(alias)] = card_id
		elif not str(legacy).is_empty():
			_aliases[str(legacy)] = card_id
	# Inline upgrades are a convenience for a card that ships its own variant.
	# The shared catalogue in docs/CARD_UPGRADES.json (written by the content
	# agent) takes precedence when it exists.
	for card_id in _order:
		var inline = _cards[card_id].get("upgrade", null)
		if inline is Dictionary:
			_register_upgrade(inline, card_id)
	load_upgrades(UPGRADES_PATH)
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
	_normalize_sacrifice(card)
	_cards[card_id] = card
	_order.append(card_id)

## Content marks the cost in `sacrifice` (hp/model/gpu/discard/max_hp) and
## normally also ships a matching `cost` effect. Inject the missing primitives
## here so every sacrifice is actually paid before the card resolves.
static func _normalize_sacrifice(entry: Dictionary) -> void:
	var sacrifice = entry.get("sacrifice", null)
	if not sacrifice is Dictionary:
		return
	var kind := str(sacrifice.get("kind", ""))
	var amount := int(sacrifice.get("amount", 0))
	if kind.is_empty():
		return
	var effects: Array = entry.get("effects", [])
	effects = effects.duplicate(true) if effects is Array else []
	var has_cost_effect := false
	for effect in effects:
		if effect is Dictionary and bool(effect.get("cost", false)):
			has_cost_effect = true
			break
	if has_cost_effect:
		entry["effects"] = effects
		return
	var cost_effect: Dictionary = { "cost": true }
	match kind:
		"hp":
			cost_effect.merge({ "op": "damage", "target": "player", "amount": amount, "ignore_shield": true })
		"gpu":
			cost_effect.merge({ "op": "resource", "resource": "gpu", "amount": -amount })
		"discard":
			cost_effect.merge({ "op": "discard", "amount": amount })
		"max_hp":
			cost_effect.merge({ "op": "max_hp", "amount": amount })
		"model":
			cost_effect.merge({ "op": "destroy", "target": "friendly_model" })
		_:
			return
	effects.insert(0, cost_effect)
	entry["effects"] = effects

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
	if not VALID_RESOURCES.has(str(cost.get("resource", "gpu"))):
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

# ---------------------------------------------------------------------------
# Upgrades
# ---------------------------------------------------------------------------

## Accepts both "dense_tactic_requete" and "dense_tactic_requete+". The suffix
## marks an upgraded copy while the definition always lives under the base id.
static func base_id(card_id: String) -> String:
	var result := card_id
	while result.ends_with(UPGRADE_SUFFIX):
		result = result.substr(0, result.length() - UPGRADE_SUFFIX.length())
	if _aliases.has(result):
		result = str(_aliases[result])
	return result

static func is_upgraded_id(card_id: String) -> bool:
	return card_id.ends_with(UPGRADE_SUFFIX)

## Canonicalises a legacy id while preserving an upgrade suffix. Used when a
## run saved before the content merge is reloaded.
static func canonical_id(card_id: String) -> String:
	var upgraded := is_upgraded_id(card_id)
	var result := base_id(card_id)
	return result + UPGRADE_SUFFIX if upgraded else result

static func legacy_aliases() -> Dictionary:
	return _aliases.duplicate()

## Loads docs/CARD_UPGRADES.json without clearing the ones already registered.
## Missing file is fine: `_apply_upgrade` then synthesises a generic variant.
static func load_upgrades(path: String) -> Array:
	var errors: Array = []
	if not FileAccess.file_exists(path):
		return errors
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		errors.append("JSON d'améliorations invalide: %s" % path)
		return errors
	var entries: Array = []
	if parsed is Array:
		entries = parsed
	elif parsed is Dictionary:
		for key in ["upgrades", "cards", "variants"]:
			if parsed.get(key) is Array:
				entries = parsed[key]
				break
		if entries.is_empty():
			# Also accept a dictionary keyed by card id.
			for key in parsed.keys():
				var value = parsed[key]
				if value is Dictionary:
					var entry: Dictionary = value.duplicate(true)
					if not entry.has("id"):
						entry["id"] = str(key)
					entries.append(entry)
	for entry in entries:
		if entry is Dictionary:
			_register_upgrade(entry, "")
	return errors

static func _register_upgrade(entry: Dictionary, fallback_id: String = "") -> void:
	var upgrade: Dictionary = entry.duplicate(true)
	var card_id := str(upgrade.get("id", upgrade.get("base_id", fallback_id)))
	card_id = base_id(card_id)
	if card_id.is_empty():
		_errors.append("Amélioration sans id: %s" % str(upgrade.get("upgrade_name", "?")))
		return
	if not _cards.has(card_id):
		_errors.append("Amélioration pour une carte inconnue: %s" % card_id)
		return
	_normalize_sacrifice(upgrade)
	_upgrades[card_id] = upgrade
	_validate_effects(card_id + UPGRADE_SUFFIX, upgrade.get("effects", []))
	_validate_effects(card_id + UPGRADE_SUFFIX, upgrade.get("additional_effects", []))

static func has_upgrade(card_id: String) -> bool:
	return _upgrades.has(base_id(card_id))

static func upgrade_definition(card_id: String) -> Dictionary:
	return _upgrades.get(base_id(card_id), {}).duplicate(true)

## Returns the base card, or a merged copy carrying the upgrade deltas when the
## id ends with "+". A card with no catalogue definition still receives a
## generic variant so the collection never locks the player out.
static func get_card(card_id: String) -> Dictionary:
	var base := base_id(card_id)
	var card: Dictionary = _cards.get(base, {})
	if card.is_empty():
		return {}
	if not is_upgraded_id(card_id):
		return _with_runtime_family(card)
	return _apply_upgrade(base, card)

static func has_card(card_id: String) -> bool:
	return _cards.has(base_id(card_id))

## Legacy neutral cards keep their old universal behaviour after being assigned
## to a family pool: they stay in that pool but can join any deck. The raw card
## family is untouched, so the 50/family catalogue remains exact.
static func _with_runtime_family(card: Dictionary) -> Dictionary:
	if not bool(card.get("universal", false)):
		return card
	var copy := card.duplicate(true)
	copy["family"] = "neutral"
	return copy

static func _apply_upgrade(base: String, card: Dictionary) -> Dictionary:
	var definition: Dictionary = _upgrades.get(base, {})
	var upgraded := card.duplicate(true)
	var is_model := str(card.get("type", "")) == "model"
	if bool(card.get("universal", false)):
		upgraded["family"] = "neutral"
	upgraded["id"] = base + UPGRADE_SUFFIX
	upgraded["base_id"] = base
	upgraded["upgraded"] = true
	upgraded["name"] = str(definition.get("upgrade_name", str(card.get("name", "")) + UPGRADE_SUFFIX))

	# The catalogue stores absolute upgraded stats. `_delta` variants are also
	# accepted for hand-written definitions. Without a definition, Models get
	# the documented generic +1 ATK / +1 HP fallback.
	if is_model and definition.get("attack") != null and definition.has("attack"):
		upgraded["attack"] = int(definition["attack"])
	elif definition.has("attack_delta"):
		upgraded["attack"] = max(0, int(card.get("attack", 0)) + int(definition["attack_delta"]))
	elif definition.is_empty() and is_model:
		upgraded["attack"] = int(card.get("attack", 0)) + 1

	if is_model and definition.get("health") != null and definition.has("health"):
		upgraded["health"] = max(1, int(definition["health"]))
	elif definition.has("health_delta"):
		upgraded["health"] = max(1, int(card.get("health", 1)) + int(definition["health_delta"]))
	elif definition.is_empty() and is_model:
		upgraded["health"] = int(card.get("health", 1)) + 1

	_merge_upgrade_cost(upgraded, card, definition)

	var base_effects = card.get("effects", [])
	if definition.has("effects"):
		upgraded["effects"] = definition["effects"].duplicate(true) if definition["effects"] is Array else []
	elif definition.is_empty() and base_effects is Array:
		upgraded["effects"] = _bump_effects(base_effects)
	if definition.has("additional_effects") and definition["additional_effects"] is Array:
		var combined: Array = upgraded.get("effects", []).duplicate(true)
		combined.append_array(definition["additional_effects"].duplicate(true))
		upgraded["effects"] = combined

	if definition.is_empty():
		# Generic fallback also lifts numeric values carried by triggers and
		# other effect blocks, keeping upgraded cards coherent with their text.
		_bump_effect_blocks(upgraded)

	if definition.has("text"):
		upgraded["text"] = str(definition["text"])
	elif definition.is_empty():
		var base_text := str(card.get("text", ""))
		upgraded["text"] = base_text + ("" if base_text.ends_with("Améliorée.") else " Améliorée.")
	return upgraded

static func _merge_upgrade_cost(upgraded: Dictionary, card: Dictionary, definition: Dictionary) -> void:
	var base_cost: Dictionary = card.get("cost", {}).duplicate(true)
	if definition.has("cost"):
		var raw = definition["cost"]
		if raw is Dictionary:
			for key in raw.keys():
				base_cost[key] = raw[key]
		else:
			base_cost["amount"] = int(raw)
	elif definition.has("cost_delta"):
		base_cost["amount"] = int(base_cost.get("amount", 0)) + int(definition["cost_delta"])
	if base_cost.has("amount"):
		base_cost["amount"] = max(0, int(base_cost["amount"]))
	upgraded["cost"] = base_cost

static func _bump_effect_blocks(card: Dictionary) -> void:
	for key in ["effects", "attack_effects", "death_effects"]:
		if card.get(key) is Array:
			card[key] = _bump_effects(card[key])
	for trigger in card.get("triggers", []):
		if trigger is Dictionary and trigger.get("effects") is Array:
			trigger["effects"] = _bump_effects(trigger["effects"])
	for mode in card.get("modes", []):
		if mode is Dictionary and mode.get("effects") is Array:
			mode["effects"] = _bump_effects(mode["effects"])

## +1 to every numeric effect value, recursively.
static func _bump_effects(effects: Array) -> Array:
	var result: Array = []
	for effect in effects:
		if not effect is Dictionary:
			result.append(effect)
			continue
		var copy: Dictionary = effect.duplicate(true)
		for key in ["amount", "count", "attack"]:
			if copy.has(key) and (copy[key] is int or copy[key] is float):
				copy[key] = int(copy[key]) + 1
		for key in ["then", "else", "effects"]:
			if copy.get(key) is Array:
				copy[key] = _bump_effects(copy[key])
		result.append(copy)
	return result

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
