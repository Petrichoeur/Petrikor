class_name CombatState
extends RefCounted

## Board combat. The player and the opponent each have an operator (HP),
## a board of Models, and a deck. Models attack, can be upgraded and die.
## There is one resource, GPU: income progresses from 1 to 6, unspent GPU
## stays in a battery, and models never produce anything.
##
## The enemy is a real card player: it owns a deck built from its named
## actions, draws a hand, has a per-turn "Débit" budget and announces the
## 1-2 cards it will play next turn. The plan is readable through
## `enemy_intent` and can be disrupted by cards such as Contradiction.

signal changed
signal combat_finished(won: bool)

const BOARD_LIMIT := 4
const HAND_LIMIT := 7
const ENEMY_HAND_LIMIT := 7
const BASE_GPU := 1
const GPU_CAP := 6
const DENSE_GPU_CAP := 7
const START_HAND := 4
const START_ENEMY_HAND := 4
const MAX_ENEMY_CARDS_PER_TURN := 2
const RIPOSTE_DAMAGE := 2
## Safety valve: a fight that reaches turn 16 starts overheating. Both
## operators lose an increasing share of their maximum integrity, ignoring
## shields, so no combat can drift past ~20 turns.
const OVERTIME_TURN := 16

var rng: GameRng
var seed_value := 2099

var player_hp := 30
var player_max_hp := 30
var player_shield := 0
var resources := { "gpu": 0 }
var gpu_progress := 0
var gofai_reset_pending := false
var gofai_reset_turn := 0
## Tests and balance probes can switch the anti-stall clock off.
var overtime_enabled := true

## GOFAI resets the next income to 4 instead of 1: a deck made only of GOFAI
## cards would otherwise be locked at 1 GPU per turn. The floor keeps the
## archetype playable in acts II-III while preserving its loss of scaling:
## with the 2026 pacing (higher enemy Débits), 4 proved the right trade-off.
const GOFAI_RESET_FLOOR := 4

var board: Array = []
var hand: Array = []
var draw_pile: Array = []
var discard_pile: Array = []

## Enemy state. `enemy["deck"]` is the full deck list, `draw_pile`, `hand`
## and `discard` are the live piles. `enemy_intent` is the announced plan.
var enemy: Dictionary = {}
var enemy_board: Array = []
var enemy_data: Dictionary = {}
var enemy_intent: Dictionary = {}
var family := ""
var last_archetype := ""
var _routed := false
var _gofai_bonus_used := false

var turn := 0
var ended := false
var player_won := false
var exhaustions := 0
var last_exhaustion_loss := 0
var log_lines: Array = []
var run_empreinte_gain := 0
var _next_enemy_id := 0
var _next_enemy_card_uid := 0
var last_hit: Dictionary = {}
## Set by enemy_card_next(): the single enemy card the UI should reveal before
## asking the player to continue.
var last_played_card: Dictionary = {}
var _enemy_plan_index := 0
var _enemy_acted: Array = []
var _deck_ids: Array = []

# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func setup(stack_ids: Array, enemy_source: Dictionary, hp: int, max_hp: int, combat_seed: int, profile: Dictionary = {}) -> void:
	seed_value = combat_seed
	rng = GameRng.new(combat_seed)
	family = str(profile.get("family", ""))
	player_hp = hp
	player_max_hp = max_hp
	player_shield = 0
	resources = { "gpu": 0 }
	gpu_progress = 0
	gofai_reset_pending = false
	board.clear()
	hand.clear()
	draw_pile.clear()
	discard_pile.clear()
	enemy_board.clear()
	log_lines.clear()
	ended = false
	player_won = false
	exhaustions = 0
	last_exhaustion_loss = 0
	turn = 0
	run_empreinte_gain = 0
	_next_enemy_id = 0
	_next_enemy_card_uid = 1
	last_hit = {}
	last_played_card = {}
	_enemy_plan_index = 0
	_enemy_acted.clear()

	_deck_ids.clear()
	for card_id in stack_ids:
		_deck_ids.append(str(card_id))
		draw_pile.append(CardInstance.create(str(card_id)))
	rng.shuffle(draw_pile)

	enemy_data = enemy_source
	var enemy_hp := int(enemy_source.get("hp", 30))
	enemy = {
		"id": str(enemy_source.get("id", "operator")),
		"name": str(enemy_source.get("name", "Opérateur")),
		"hp": enemy_hp,
		"max_hp": enemy_hp,
		"shield": 0,
		"deck": [],
		"draw_pile": [],
		"hand": [],
		"discard": [],
		"flow": 0,
		"flow_cap": int(enemy_source.get("flow_cap", 5)),
		"flow_next": 0,
		"turns_taken": 0,
		"played_total": 0,
		"last_played": [],
		"intent_index": 0,
		"ordered": bool(enemy_source.get("ordered", false)),
	}
	var deck := _build_enemy_deck(enemy_source)
	enemy["deck"] = deck.duplicate(true)
	enemy["draw_pile"] = deck.duplicate(true)
	if not bool(enemy["ordered"]):
		rng.shuffle(enemy["draw_pile"])
	for _i in range(int(enemy_source.get("hand_size", START_ENEMY_HAND))):
		_draw_enemy_card()
	_plan_enemy_turn()

	# opening hands
	for i in range(START_HAND):
		_draw_one()
	start_player_turn()

func start_player_turn() -> void:
	if ended:
		return
	turn += 1
	player_shield = 0
	_routed = false
	_gofai_bonus_used = false
	last_archetype = ""
	_begin_player_models_turn()
	# One resource: GPU. Income progresses 1, 2, 3... up to 6. A GOFAI card
	# played last turn sets the next income to 3. Unspent GPU carries
	# over in the battery, capped at 6 (7 for Dense).
	if gofai_reset_pending:
		gpu_progress = GOFAI_RESET_FLOOR
		gofai_reset_pending = false
		gofai_reset_turn = turn
	else:
		gpu_progress = mini(gpu_progress + 1, GPU_CAP)
	resources["gpu"] = mini(gpu_cap(), int(resources.get("gpu", 0)) + gpu_progress)
	_draw_one()
	log_lines.append("Tour %d. %d GPU." % [turn, resources["gpu"]])
	if overtime_enabled and turn >= OVERTIME_TURN:
		_apply_overtime()
	_trim_log()
	changed.emit()

## The battery cap depends on the archetype: Dense banks one extra GPU.
func gpu_cap() -> int:
	return DENSE_GPU_CAP if family == "dense" else GPU_CAP

## Theoretical progression for a turn, without a GOFAI reset: 1, 2, 3, 4, 5, 6.
static func base_income_for_turn(turn_number: int, resource: String = "gpu") -> int:
	if resource != "gpu":
		return 0
	return clampi(turn_number, 1, GPU_CAP)

## Actual income for a specific turn, following the current progression and
## any pending GOFAI reset. Used by the HUD to preview future turns.
func income_for_turn(turn_number: int, resource: String = "gpu") -> int:
	if resource != "gpu":
		return 0
	if turn_number <= turn:
		return gpu_progress
	var level := gpu_progress
	var reset := gofai_reset_pending
	for _step in range(turn + 1, turn_number + 1):
		if reset:
			level = GOFAI_RESET_FLOOR
			reset = false
		else:
			level = mini(level + 1, GPU_CAP)
	return level

## Income granted at the start of the current turn.
func current_income(resource: String = "gpu") -> int:
	return gpu_progress if resource == "gpu" else 0

## Income that will be granted next turn if no new GOFAI card is played.
func next_income(resource: String = "gpu") -> int:
	return income_for_turn(turn + 1, resource)

func end_player_turn() -> void:
	if ended:
		return
	apply_end_of_turn_passives()
	enemy_turn()

## End-of-turn archetype effects that must also run when the view animates the
## enemy turn manually. Kept separate from end_player_turn() so the UI can call
## it without starting the whole enemy turn twice.
func apply_end_of_turn_passives() -> void:
	if ended:
		return
	if family == "latent" and int(resources.get("gpu", 0)) > 0:
		var converted := int(resources["gpu"])
		shield_player(converted)
		resources["gpu"] = 0
		last_archetype = "Cache latent · +%d bouclier" % converted
		log_lines.append("Cache latent : %d GPU convertis en bouclier." % converted)
		_trim_log()

# ---------------------------------------------------------------------------
# Player actions
# ---------------------------------------------------------------------------

## What the UI must ask the player to target before playing this card.
## "" means no target; "enemy_model", "enemy_model_or_operator", "any_model"
## and "friendly_model" are the supported scopes.
func target_scope_for(inst: CardInstance) -> String:
	return _target_scope_in(inst.data.get("effects", []))

func _target_scope_in(value: Variant) -> String:
	var found := ""
	if value is Array:
		for entry in value:
			var scope := _target_scope_in(entry)
			if scope == "enemy_model_or_operator":
				return scope
			if scope != "" and found == "":
				found = scope
	elif value is Dictionary:
		var op := str(value.get("op", ""))
		var target := str(value.get("target", ""))
		if op in ["damage", "destroy", "stun", "buff"]:
			match target:
				"enemy_model_or_operator":
					return "enemy_model_or_operator"
				"enemy_model", "random_enemy_model":
					if found == "":
						found = "enemy_model"
				"any_model":
					if found == "":
						found = "any_model"
				"friendly_model", "self":
					if found == "":
						found = "friendly_model"
		for key in ["then", "else", "effects"]:
			var nested := _target_scope_in(value.get(key, []))
			if nested == "enemy_model_or_operator":
				return nested
			if nested != "" and found == "":
				found = nested
	return found

func can_play(inst: CardInstance) -> bool:
	if ended or not hand.has(inst):
		return false
	if not _can_pay(inst):
		return false
	if inst.is_model() and board.size() >= BOARD_LIMIT:
		return false
	if inst.is_upgrade() and board.is_empty():
		return false
	return true

func play_card(inst: CardInstance, target = null) -> bool:
	if not can_play(inst):
		return false
	_play_cost(inst)
	hand.erase(inst)
	if inst.family() == "gofai":
		_trigger_gofai()
	match inst.type():
		"model":
			_play_model(inst)
		"upgrade":
			_attach_upgrade(inst, target)
		"tactic":
			_resolve(inst.data.get("effects", []), inst, target)
	discard_pile.append(inst)
	changed.emit()
	return true

## GOFAI trades future economy for immediate control: the next turn's income
## is capped at 3, then climbs again. The first GOFAI card of the turn draws 1.
func _trigger_gofai() -> void:
	gofai_reset_pending = true
	if _gofai_bonus_used:
		last_archetype = "Progression GPU ramenée à 4"
		log_lines.append("Arbre de décision : progression GPU ramenée à 4 au prochain tour.")
		return
	_gofai_bonus_used = true
	draw_cards(1)
	last_archetype = "Arbre de décision · pioche 1 · progression ramenée à 4"
	log_lines.append("Arbre de décision : pioche 1, progression GPU ramenée à 4 au prochain tour.")
	_trim_log()

func _play_model(inst: CardInstance) -> void:
	var model := ModelInstance.create(inst, turn, "player")
	board.append(model)
	log_lines.append("%s entre en jeu." % model.name())
	_resolve(inst.data.get("effects", []), model, null)
	if family == "dense":
		buff_model(model, 0, 1)
		last_archetype = "Surparamétrage · +1 PV"
		log_lines.append("Surparamétrage : +1 PV.")
	elif family == "moe" and not _routed:
		_routed = true
		draw_cards(1)
		gain_resource("gpu", 1)
		last_archetype = "Routage · pioche 1, +1 GPU"
		log_lines.append("Routage : pioche 1 et rembourse 1 GPU.")
	_trim_log()

func _attach_upgrade(inst: CardInstance, target) -> void:
	var model = target
	if model == null or not board.has(model):
		model = board[0] if not board.is_empty() else null
	if model == null:
		return
	model.upgrades.append(inst)
	model.recalc()
	log_lines.append("%s améliore %s." % [inst.name(), model.name()])
	_resolve(inst.data.get("effects", []), model, null)
	_trim_log()

## Returns true if the attack happened. Models now trade freely: no keyword
## forces a target. A defender with Riposte deals RIPOSTE_DAMAGE extra back.
func attack_with(model, target_kind: String, target_index: int = -1) -> bool:
	if ended or not board.has(model) or not model.can_attack or model.attack <= 0:
		return false
	if target_kind == "operator":
		model.can_attack = false
		var damage: int = model.attack
		damage_enemy_operator(damage)
		log_lines.append("%s attaque l'opérateur (%d)." % [model.name(), damage])
		last_hit = { "attacker": model.name(), "target": "operator", "damage": damage, "side": "player", "attacker_index": board.find(model) }
	elif target_kind == "model":
		if target_index < 0 or target_index >= enemy_board.size():
			return false
		var defender = enemy_board[target_index]
		model.can_attack = false
		var atk: int = model.attack
		var retaliation: int = defender.attack + _riposte_damage(defender)
		defender.health -= atk
		model.health -= retaliation
		log_lines.append("%s attaque %s (%d / riposte %d)." % [model.name(), defender.name(), atk, _riposte_damage(defender)])
		last_hit = {
			"attacker": model.name(), "target": defender.name(), "damage": atk,
			"retaliation": retaliation, "riposte": _riposte_damage(defender),
			"side": "player", "attacker_index": board.find(model), "target_index": target_index,
		}
		_cleanup_board(enemy_board)
		_cleanup_player_board()
	else:
		return false
	_trim_log()
	_check_end()
	changed.emit()
	return true

func enemy_model_count() -> int:
	return enemy_board.size()

func enemy_hand_size() -> int:
	return (enemy.get("hand", []) as Array).size()

func enemy_deck_size() -> int:
	return (enemy.get("deck", []) as Array).size()

func enemy_draw_pile_size() -> int:
	return (enemy.get("draw_pile", []) as Array).size()

func enemy_discard_size() -> int:
	return (enemy.get("discard", []) as Array).size()

# ---------------------------------------------------------------------------
# Enemy card economy and announced plan
# ---------------------------------------------------------------------------

func _build_enemy_deck(source: Dictionary) -> Array:
	var actions: Array = source.get("actions", [])
	var explicit: Array = source.get("deck", [])
	var deck: Array = []
	# Real enemy decks are lists of card ids from data/cards.json. They contain
	# Model cards (played on the enemy board), Tactics and Upgrades.
	if not explicit.is_empty():
		var overrides: Dictionary = {}
		for action in actions:
			if action is Dictionary and not str(action.get("id", "")).is_empty():
				overrides[str(action["id"])] = action
		for raw_id in explicit:
			var card_id := str(raw_id)
			if not CardDB.has_card(card_id):
				continue
			var card := _enemy_card_from_data(card_id)
			if card.is_empty():
				continue
			# Early-act scaling in main.gd edits `actions`; keep tactic cards in
			# sync with those overrides. Model/upgrade cards are never overridden.
			var override = overrides.get(card_id, null)
			if override is Dictionary and str(card.get("type", "tactic")) == "tactic":
				var override_effects = override.get("effects", [])
				card["effects"] = override_effects.duplicate(true) if override_effects is Array else []
				card["text"] = str(override.get("text", card.get("text", "")))
				card["kind"] = str(override.get("kind", card.get("kind", "attack")))
				card["cost"] = maxi(0, int(override.get("cost", card.get("cost", 1))))
				card["debit"] = int(card["cost"])
				card["signature"] = bool(override.get("signature", card.get("signature", false)))
			deck.append(card)
	# Fallback for hand-written tests and old enemy definitions.
	if deck.is_empty():
		for action in actions:
			if not action is Dictionary:
				continue
			var copies := maxi(1, int(action.get("copies", 2)))
			for _i in range(copies):
				var card: Dictionary = action.duplicate(true)
				if not card.has("id") or str(card.get("id", "")).is_empty():
					card["id"] = "enemy_action_%d" % deck.size()
				card["type"] = "tactic"
				card["cost"] = maxi(0, int(card.get("cost", 1)))
				card["debit"] = int(card["cost"])
				card["kind"] = str(card.get("kind", "attack"))
				card["signature"] = bool(card.get("signature", false))
				card["family"] = "enemy"
				card["art_id"] = str(card.get("id", ""))
				deck.append(card)
	if deck.is_empty():
		deck.append({
			"id": "enemy_recharge", "name": "Recharge", "type": "tactic", "kind": "buff",
			"cost": 0, "debit": 0, "text": "L'opérateur recharge ses serveurs.", "effects": [],
		})
	return deck

func _enemy_card_from_data(card_id: String) -> Dictionary:
	var data := CardDB.get_card(card_id)
	if data.is_empty():
		return {}
	var card_type := str(data.get("type", "tactic"))
	var cost := maxi(0, int(data.get("debit", data.get("cost", {}).get("amount", 1))))
	var kind := str(data.get("kind", ""))
	if kind.is_empty():
		match card_type:
			"model": kind = "summon"
			"upgrade": kind = "buff"
			_: kind = "attack"
	var effects = data.get("effects", [])
	var keywords = data.get("keywords", [])
	var stat_bonus = data.get("stat_bonus", {})
	return {
		"id": card_id,
		"card_id": card_id,
		"name": str(data.get("name", "?")),
		"type": card_type,
		"kind": kind,
		"cost": cost,
		"debit": cost,
		"text": str(data.get("text", "")),
		"effects": effects.duplicate(true) if effects is Array else [],
		"attack": int(data.get("attack", 0)),
		"health": int(data.get("health", 1)),
		"keywords": keywords.duplicate() if keywords is Array else [],
		"stat_bonus": stat_bonus.duplicate(true) if stat_bonus is Dictionary else {},
		"signature": bool(data.get("signature", false)),
		"rarity": str(data.get("rarity", "common")),
		"family": "enemy",
		"art_id": card_id,
	}

## Per-turn enemy budget. It grows every other turn and caps by tier.
func enemy_flow_for_turn(enemy_turn_number: int) -> int:
	var base := int(enemy_data.get("flow", 2))
	var cap := int(enemy_data.get("flow_cap", enemy.get("flow_cap", 5)))
	return mini(base + int(maxi(0, enemy_turn_number - 1) / 2), cap)

func _enemy_hand_card(card: Dictionary) -> bool:
	for hand_card in enemy.get("hand", []):
		if int(hand_card.get("hand_uid", -1)) == int(card.get("hand_uid", -1)):
			return true
	return false

func _discard_enemy_card(card: Dictionary) -> void:
	var hand_cards: Array = enemy.get("hand", [])
	for index in range(hand_cards.size()):
		if int(hand_cards[index].get("hand_uid", -1)) == int(card.get("hand_uid", -1)):
			hand_cards.remove_at(index)
			(enemy["discard"] as Array).append(card)
			return

func _draw_enemy_card() -> void:
	var draw_pile_cards: Array = enemy.get("draw_pile", [])
	var discard_cards: Array = enemy.get("discard", [])
	if draw_pile_cards.is_empty():
		if discard_cards.is_empty():
			return
		enemy["draw_pile"] = discard_cards.duplicate()
		discard_cards.clear()
		if not bool(enemy.get("ordered", false)):
			rng.shuffle(enemy["draw_pile"])
		draw_pile_cards = enemy.get("draw_pile", [])
	var card: Dictionary = draw_pile_cards.pop_front() if bool(enemy.get("ordered", false)) else draw_pile_cards.pop_back()
	card["hand_uid"] = _next_enemy_card_uid
	_next_enemy_card_uid += 1
	if (enemy.get("hand", []) as Array).size() < ENEMY_HAND_LIMIT:
		(enemy["hand"] as Array).append(card)
	else:
		(enemy["discard"] as Array).append(card)

func draw_enemy_cards(amount: int) -> void:
	for _i in range(amount):
		_draw_enemy_card()

## Deterministic plan for the next enemy turn. The player sees the same cards
## that will be executed: no hidden re-roll after the announcement.
func _plan_enemy_turn() -> void:
	if enemy.is_empty():
		return
	var turn_number := int(enemy.get("turns_taken", 0)) + 1
	var flow_available := enemy_flow_for_turn(turn_number)
	enemy["flow_next"] = flow_available
	var candidates: Array = (enemy.get("hand", []) as Array).duplicate()
	candidates.sort_custom(func(a, b):
		var score_a := _enemy_card_score(a)
		var score_b := _enemy_card_score(b)
		if is_equal_approx(score_a, score_b):
			return int(a.get("hand_uid", 0)) < int(b.get("hand_uid", 0))
		return score_a > score_b
	)
	var chosen: Array = []
	var chosen_ids: Array = []
	var remaining := flow_available
	var projected_models := enemy_board.size()
	for card in candidates:
		if chosen.size() >= MAX_ENEMY_CARDS_PER_TURN:
			break
		var card_id := str(card.get("id", ""))
		if chosen_ids.has(card_id):
			continue
		var card_type := str(card.get("type", "tactic"))
		if card_type == "model" and projected_models >= BOARD_LIMIT:
			continue
		if card_type == "upgrade" and projected_models == 0:
			continue
		var cost := int(card.get("cost", 1))
		if cost > remaining:
			continue
		var score := _enemy_card_score(card, projected_models)
		if not chosen.is_empty() and score < 1.0:
			continue
		chosen.append(card)
		chosen_ids.append(card_id)
		if card_type == "model":
			projected_models += 1
		remaining -= cost
	# Models first, then upgrades, then tactics: a buff/upgrade must see the
	# Model it is meant to improve, and the player reads the arrival first.
	chosen.sort_custom(func(a, b):
		var pa := _enemy_play_priority(a)
		var pb := _enemy_play_priority(b)
		if pa == pb:
			return int(a.get("hand_uid", 0)) < int(b.get("hand_uid", 0))
		return pa < pb
	)
	_rebuild_enemy_intent(chosen, flow_available)

func _enemy_play_priority(card: Dictionary) -> int:
	match str(card.get("type", "tactic")):
		"model": return 0
		"upgrade": return 1
	return 2

func _rebuild_enemy_intent(cards: Array, flow_available: int = -1) -> void:
	var flow := flow_available
	if flow < 0:
		flow = int(enemy.get("flow_next", enemy_flow_for_turn(int(enemy.get("turns_taken", 0)) + 1)))
	var cost := 0
	var names: Array = []
	var texts: Array = []
	var effects: Array = []
	var kinds: Array = []
	var types: Array = []
	var model_count := 0
	for card in cards:
		cost += int(card.get("cost", 1))
		names.append(str(card.get("name", "?")))
		texts.append(str(card.get("text", "")))
		kinds.append(str(card.get("kind", "attack")))
		var card_type := str(card.get("type", "tactic"))
		types.append(card_type)
		if card_type == "model":
			model_count += 1
		var card_effects = card.get("effects", [])
		if card_effects is Array:
			effects.append_array(card_effects.duplicate(true))
	var kind := "buff"
	for candidate_kind in ["attack", "summon", "debuff", "defend", "buff"]:
		if kinds.has(candidate_kind):
			kind = candidate_kind
			break
	enemy_intent = {
		"name": "Recharge" if cards.is_empty() else " + ".join(names),
		"kind": kind,
		"text": "L'opérateur recharge son plan." if cards.is_empty() else " ".join(texts),
		"effects": effects,
		"cards": cards.duplicate(),
		"cards_count": cards.size(),
		"types": types,
		"has_model": model_count > 0,
		"model_count": model_count,
		"flow": flow,
		"cost": cost,
		"remaining": flow - cost,
		"turn": int(enemy.get("turns_taken", 0)) + 1,
	}
	enemy["flow"] = flow

func _enemy_card_score(card: Dictionary, projected_models: int = -1) -> float:
	var effects = card.get("effects", [])
	var damage := _effect_amount(effects, "damage", "player")
	var aoe := _effect_amount(effects, "damage_all", "")
	var heal := _effect_amount(effects, "heal", "operator")
	var shield := _effect_amount(effects, "shield", "")
	var summons := _effect_count(effects, "summon")
	var stuns := _effect_count(effects, "stun")
	var discards := _effect_count(effects, "discard")
	var score := 0.0
	var player_models := board.size()
	var own_models := projected_models if projected_models >= 0 else enemy_board.size()
	var own_hp := int(enemy.get("hp", 1))
	var own_max := int(enemy.get("max_hp", 1))
	var card_type := str(card.get("type", "tactic"))
	var card_cost := int(card.get("cost", 1))
	if card_type == "model":
		if own_models >= BOARD_LIMIT:
			return -100.0
		var attack_value := int(card.get("attack", 0))
		var health_value := int(card.get("health", 1))
		score = 24.0 + float(attack_value) * 5.0 + float(health_value) * 3.0
		if (card.get("keywords", []) as Array).has("riposte"):
			score += 8.0
		if own_models == 0:
			score += 8.0
		score += float(damage) * 4.0
		score += float(aoe) * (2.0 + float(player_models) * 2.0)
		score += float(heal) * 1.2
		score += float(shield) * 1.0
		score -= float(card_cost) * 0.4
		return score
	if card_type == "upgrade":
		if own_models == 0:
			return -100.0
		var bonus: Dictionary = card.get("stat_bonus", {})
		score = 16.0 + float(int(bonus.get("attack", 0))) * 5.0 + float(int(bonus.get("health", 0))) * 3.0
		var wants_riposte := (card.get("keywords", []) as Array).has("riposte")
		if wants_riposte:
			var already_has := false
			for model in enemy_board:
				if model.has_keyword("riposte"):
					already_has = true
					break
			if not already_has:
				score += 8.0
		score -= float(card_cost) * 0.4
		return score
	if damage >= player_hp + player_shield:
		score += 1000.0
	if aoe > 0 and aoe * maxi(1, player_models) >= player_hp:
		score += 400.0
	score += float(damage) * 6.0
	score += float(aoe) * (2.0 + float(player_models) * 2.5)
	if heal > 0:
		score += float(heal) * (2.0 if own_hp < own_max * 0.6 else 0.6)
	if shield > 0:
		score += float(shield) * (1.2 if player_models >= 2 or own_hp < own_max * 0.6 else 0.6)
	if summons > 0:
		if own_models >= BOARD_LIMIT:
			score -= 40.0
		else:
			score += 24.0 - float(own_models) * 8.0
	if stuns > 0:
		score += 10.0 + float(player_models) * 2.0
	if discards > 0:
		score += 6.0 + float(maxi(0, hand.size() - 2)) * 2.0
	match str(card.get("kind", "attack")):
		"attack":
			score += 6.0
		"buff":
			score += 12.0 if own_models > 0 else -20.0
		"defend":
			score += 4.0
		"summon":
			score += 2.0
	if bool(card.get("signature", false)):
		score += 5.0
	if int(card.get("cost", 1)) == 0:
		score += 2.0
	score -= float(card.get("cost", 1)) * 0.4
	return score

## Sums an effect amount, recursively. `target` empty means any target.
func _effect_amount(effects: Variant, op: String, target_filter: String) -> int:
	var total := 0
	if effects is Array:
		for effect in effects:
			if effect is Dictionary:
				if str(effect.get("op", "")) == op:
					var target := str(effect.get("target", ""))
					if target_filter.is_empty() or target == target_filter:
						total += int(effect.get("amount", 1))
				for key in ["then", "else", "effects"]:
					total += _effect_amount(effect.get(key, []), op, target_filter)
				if str(effect.get("op", "")) == "repeat":
					total += _effect_amount(effect.get("effects", []), op, target_filter) * maxi(0, int(effect.get("times", 1)) - 1)
	return total

func _effect_count(effects: Variant, op: String) -> int:
	var total := 0
	if effects is Array:
		for effect in effects:
			if effect is Dictionary:
				if str(effect.get("op", "")) == op:
					total += int(effect.get("count", 1))
				for key in ["then", "else", "effects"]:
					total += _effect_count(effect.get(key, []), op)
	return total

# ---------------------------------------------------------------------------
# Enemy turn
# ---------------------------------------------------------------------------

func enemy_turn() -> void:
	enemy_begin()
	var card_steps := 0
	while enemy_card_next() and card_steps < 8:
		card_steps += 1
	var attack_steps := 0
	while enemy_attack_next() and attack_steps < 12:
		attack_steps += 1
	enemy_end()

## Prepares the announced enemy plan without resolving a card. The UI should
## reveal enemy_intent, then call enemy_card_next() once per card, waiting for
## the player's PASSER/CONTINUER between calls.
func enemy_begin() -> void:
	if ended:
		return
	_enemy_acted.clear()
	_begin_enemy_models_turn()
	var plan := enemy_intent
	var cards: Array = plan.get("cards", [])
	enemy["last_played"] = []
	last_played_card = {}
	_enemy_plan_index = 0
	var flow := int(plan.get("flow", enemy.get("flow", 0)))
	enemy["flow"] = flow
	if cards.is_empty():
		log_lines.append("%s n'a aucune carte jouable." % str(enemy.get("name", "L'adversaire")))
	else:
		log_lines.append("%s joue : %s." % [str(enemy.get("name", "L'adversaire")), str(plan.get("name", "?"))])
	_trim_log()

## Resolves exactly ONE card of the announced plan and exposes it through
## last_played_card. Returns false when the plan is exhausted; the UI then
## moves to enemy_attack_next(). Model cards are placed on the enemy board here.
func enemy_card_next() -> bool:
	if ended:
		return false
	var cards: Array = enemy_intent.get("cards", [])
	if _enemy_plan_index >= cards.size():
		last_played_card = {}
		return false
	var card: Dictionary = cards[_enemy_plan_index]
	var index := _enemy_plan_index
	_enemy_plan_index += 1
	last_played_card = (card as Dictionary).duplicate(true)
	last_played_card["index"] = index
	last_played_card["cards_total"] = cards.size()
	if not _enemy_hand_card(card):
		last_played_card["skipped"] = true
		log_lines.append("  · %s : carte déjà défaussée, étape ignorée." % str(card.get("name", "?")))
		_trim_log()
		return true
	var cost := int(card.get("cost", 1))
	enemy["flow"] = maxi(0, int(enemy.get("flow", 0)) - cost)
	log_lines.append("  · %s (%d Débit) : %s" % [str(card.get("name", "?")), cost, str(card.get("text", ""))])
	_play_enemy_card(card)
	_discard_enemy_card(card)
	(enemy["last_played"] as Array).append(card)
	enemy["played_total"] = int(enemy.get("played_total", 0)) + 1
	_trim_log()
	changed.emit()
	return true

func enemy_cards_remaining() -> int:
	var cards: Array = enemy_intent.get("cards", [])
	return maxi(0, cards.size() - _enemy_plan_index)

func enemy_cards_total() -> int:
	return (enemy_intent.get("cards", []) as Array).size()

func enemy_cards_resolved() -> int:
	return _enemy_plan_index

## Plays a real enemy card. Model cards are placed on the enemy board with
## summoning sickness; Upgrades attach to the best enemy Model; Tactics resolve
## their effects. This is the public behaviour the UI can animate card by card.
func _play_enemy_card(card: Dictionary) -> void:
	var card_type := str(card.get("type", "tactic"))
	if card_type == "model":
		if enemy_board.size() >= BOARD_LIMIT:
			log_lines.append("  Table ennemie pleine : %s reste en main." % str(card.get("name", "?")))
			return
		var card_id := str(card.get("card_id", card.get("id", "")))
		var inst := CardInstance.create(card_id)
		if inst.data.is_empty():
			return
		var model := ModelInstance.create(inst, turn, "enemy")
		model.can_attack = false
		enemy_board.append(model)
		log_lines.append("  %s pose %s (%d/%d)." % [
			str(enemy.get("name", "L'adversaire")), model.name(), model.attack, model.health])
		_resolve(card.get("effects", []), model, null)
		return
	if card_type == "upgrade":
		var target = _best_enemy_upgrade_target(card)
		if target == null:
			log_lines.append("  Aucun Modèle à améliorer pour %s." % str(card.get("name", "?")))
			return
		var upgrade_id := str(card.get("card_id", card.get("id", "")))
		var upgrade_inst := CardInstance.create(upgrade_id)
		if upgrade_inst.data.is_empty():
			return
		target.upgrades.append(upgrade_inst)
		target.recalc()
		log_lines.append("  %s équipe %s sur %s." % [
			str(enemy.get("name", "L'adversaire")), upgrade_inst.name(), target.name()])
		_resolve(card.get("effects", []), target, null)
		return
	_resolve(card.get("effects", []), { "side": "enemy" }, null)

func _best_enemy_upgrade_target(card: Dictionary):
	if enemy_board.is_empty():
		return null
	var wants_riposte := (card.get("keywords", []) as Array).has("riposte")
	var best = null
	var best_score := -9999.0
	for model in enemy_board:
		if not model.is_alive():
			continue
		var score := float(model.attack) * 3.0 + float(model.health)
		if wants_riposte and not model.has_keyword("riposte"):
			score += 5.0
		if score > best_score:
			best_score = score
			best = model
	return best

## Resolves one enemy model attack. Returns false when there is nothing left.
func enemy_attack_next() -> bool:
	if ended:
		return false
	for index in range(enemy_board.size()):
		var model = enemy_board[index]
		if not model.is_alive() or _enemy_acted.has(model.uid) or not model.can_attack:
			continue
		var target = _enemy_attack_target(model)
		if target != null:
			var damage: int = model.attack
			var retaliation: int = target.attack + _riposte_damage(target)
			target.health -= damage
			model.health -= retaliation
			log_lines.append("%s attaque %s (%d / riposte %d)." % [model.name(), target.name(), damage, _riposte_damage(target)])
			last_hit = {
				"attacker": model.name(), "target": target.name(), "damage": damage,
				"retaliation": retaliation, "riposte": _riposte_damage(target),
				"side": "enemy", "model_index": index, "target_index": board.find(target),
			}
			_cleanup_player_board()
			_cleanup_board(enemy_board)
		else:
			damage_player(model.attack, false, true)
			log_lines.append("%s attaque l'auditeur (%d)." % [model.name(), model.attack])
			last_hit = { "attacker": model.name(), "target": "operator", "damage": model.attack, "side": "enemy", "model_index": index }
		_enemy_acted.append(model.uid)
		_trim_log()
		return true
	return false

func enemy_end() -> void:
	if ended:
		return
	_draw_enemy_card()
	enemy["turns_taken"] = int(enemy.get("turns_taken", 0)) + 1
	_plan_enemy_turn()
	_trim_log()
	start_player_turn()

## Enemy models choose a readable target: a lethal operator hit, otherwise the
## most threatening player Model (killable targets first, Riposte discounted).
func _enemy_attack_target(attacker):
	if player_hp <= attacker.attack:
		return null
	var best = null
	var best_score := -9999.0
	for model in board:
		if not model.is_alive():
			continue
		var score := float(model.attack) * 10.0 + float(model.health)
		if attacker.attack >= model.health:
			score += 100.0
		if model.has_keyword("riposte"):
			score -= 5.0
		if score > best_score:
			best_score = score
			best = model
	return best

func _riposte_damage(model) -> int:
	if model != null and model.has_keyword("riposte"):
		return RIPOSTE_DAMAGE
	return 0

## Legacy UI hook, now a target preview: returns the player Model the next
## pending enemy attacker will hit, or null when it will hit the operator.
func _player_guard():
	for model in enemy_board:
		if not model.is_alive() or _enemy_acted.has(model.uid) or not model.can_attack:
			continue
		return _enemy_attack_target(model)
	return null

func enemy_guards() -> Array:
	# Kept for UI compatibility: no keyword forces a target anymore.
	return []

# ---------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------

func _resolve(effects: Array, source, target) -> void:
	EffectResolver.resolve(effects, source, target, self)

func damage_enemy_operator(amount: int, ignore_shield: bool = false) -> void:
	if amount <= 0:
		return
	var blocked := 0
	if not ignore_shield:
		blocked = mini(amount, int(enemy.get("shield", 0)))
		enemy["shield"] = int(enemy.get("shield", 0)) - blocked
	enemy["hp"] = max(0, int(enemy["hp"]) - (amount - blocked))
	_check_end()

func damage_player(amount: int, ignore_shield: bool = false, from_enemy: bool = false) -> void:
	if amount <= 0:
		return
	if not ignore_shield:
		var blocked: int = mini(amount, player_shield)
		player_shield -= blocked
		amount -= blocked
	player_hp = max(0, player_hp - amount)
	_check_end()

func damage_model(model, amount: int) -> void:
	if model == null or amount <= 0:
		return
	model.health -= amount
	if model.owner == "player":
		_cleanup_player_board()
	else:
		_cleanup_board(enemy_board)
	_check_end()

func heal_player(amount: int) -> void:
	player_hp = min(player_max_hp, player_hp + amount)

func heal_model(model, amount: int) -> void:
	if model == null:
		return
	model.health = min(model.max_health, model.health + amount)

func buff_model(model, attack_delta: int, health_delta: int) -> void:
	if model == null:
		return
	model.attack = max(0, model.attack + attack_delta)
	model.max_health += health_delta
	model.health = clamp(model.health + health_delta, 0, model.max_health)
	if model.health <= 0:
		if model.owner == "player":
			_cleanup_player_board()
		else:
			_cleanup_board(enemy_board)

func shield_player(amount: int) -> void:
	player_shield += amount

func gain_resource(resource: String, amount: int) -> void:
	if resource == "gpu":
		resources["gpu"] = clampi(int(resources.get("gpu", 0)) + amount, 0, gpu_cap())

func gain_enemy_flow(amount: int) -> void:
	enemy["flow"] = clampi(int(enemy.get("flow", 0)) + amount, 0, int(enemy.get("flow_cap", 7)))

func summon_model(card_id: String, side: String = "player") -> void:
	if not CardDB.has_card(card_id):
		return
	var inst := CardInstance.create(card_id)
	var model := ModelInstance.create(inst, turn, side)
	model.can_attack = false
	if side == "player":
		if board.size() >= BOARD_LIMIT:
			return
		board.append(model)
	else:
		if enemy_board.size() >= BOARD_LIMIT:
			return
		enemy_board.append(model)
	log_lines.append("%s est invoqué." % model.name())
	_trim_log()

func stun_model(model) -> void:
	if model == null:
		return
	model.stunned = true
	model.can_attack = false

## Cancels the last card(s) of the announced enemy plan. Cancelled cards stay
## in the enemy hand: the enemy may plan them again next turn.
func cancel_enemy_plan(amount: int = 1) -> int:
	if amount <= 0:
		return 0
	var cards: Array = enemy_intent.get("cards", [])
	if cards.is_empty():
		return 0
	var flow := int(enemy_intent.get("flow", enemy.get("flow", 0)))
	var cancelled := 0
	var names: Array = []
	for _i in range(mini(amount, cards.size())):
		var card: Dictionary = cards.pop_back()
		names.append(str(card.get("name", "?")))
		cancelled += 1
	_rebuild_enemy_intent(cards, flow)
	if cancelled > 0:
		log_lines.append("Plan adverse interrompu : %s." % ", ".join(names))
		_trim_log()
		changed.emit()
	return cancelled

func draw_cards(amount: int) -> void:
	for i in range(amount):
		_draw_one()

func add_card_to_hand(card_id: String) -> void:
	if not CardDB.has_card(card_id):
		return
	var inst := CardInstance.create(card_id)
	if hand.size() < HAND_LIMIT:
		hand.append(inst)
	else:
		discard_pile.append(inst)

func _draw_one() -> void:
	if draw_pile.is_empty():
		# Deck exhaustion: 10% max integrity, direct. Then recompile the deck
		# from the discard, or from the original deck list if the discard is empty.
		if discard_pile.is_empty():
			for card_id in _deck_ids:
				draw_pile.append(CardInstance.create(card_id))
		else:
			draw_pile = discard_pile.duplicate()
			discard_pile.clear()
		rng.shuffle(draw_pile)
		exhaustions += 1
		last_exhaustion_loss = maxi(1, ceili(float(player_max_hp) * 0.10))
		damage_player(last_exhaustion_loss, true)
		log_lines.append("Deck épuisé : -%d PV. Recompilation." % last_exhaustion_loss)
		_trim_log()
		if draw_pile.is_empty():
			return
	var inst = draw_pile.pop_back()
	if hand.size() < HAND_LIMIT:
		hand.append(inst)
	else:
		discard_pile.append(inst)

## Damage the next deck exhaustion will deal, for HUD previews.
func exhaustion_damage() -> int:
	return maxi(1, ceili(float(player_max_hp) * 0.10))

## Number of cards in the combat deck (including draw, hand, board and discard).
func deck_size() -> int:
	return _deck_ids.size()

# ---------------------------------------------------------------------------
# Costs
# ---------------------------------------------------------------------------

## Every card is paid with GPU.
func _can_pay(inst: CardInstance) -> bool:
	return payment_plan(inst).get("possible", false)

func payment_plan(inst: CardInstance) -> Dictionary:
	var amount := inst.cost_amount()
	var have := int(resources.get("gpu", 0))
	return { "possible": have >= amount, "gpu": mini(have, amount) }

func _play_cost(inst: CardInstance) -> void:
	resources["gpu"] = max(0, int(resources.get("gpu", 0)) - inst.cost_amount())

# ---------------------------------------------------------------------------
# Board helpers
# ---------------------------------------------------------------------------

func _begin_player_models_turn() -> void:
	for model in board:
		if model.stunned:
			model.stunned = false
			model.can_attack = false
		else:
			model.can_attack = true

func _begin_enemy_models_turn() -> void:
	for model in enemy_board:
		if model.stunned:
			model.stunned = false
			model.can_attack = false
		else:
			model.can_attack = true

func _cleanup_player_board() -> void:
	for model in board.duplicate():
		if not model.is_alive():
			board.erase(model)
			log_lines.append("%s est détruit." % model.name())

func _cleanup_board(target_board: Array) -> void:
	for model in target_board.duplicate():
		if not model.is_alive():
			target_board.erase(model)
			log_lines.append("%s est détruit." % model.name())

func _check_end() -> void:
	if ended:
		return
	if int(enemy.get("hp", 0)) <= 0:
		_end_combat(true)
	elif player_hp <= 0:
		_end_combat(false)

func _end_combat(won: bool) -> void:
	if ended:
		return
	ended = true
	player_won = won
	run_empreinte_gain = 0
	log_lines.append("Victoire." if won else "Défaite.")
	changed.emit()
	combat_finished.emit(won)

func _trim_log() -> void:
	while log_lines.size() > 60:
		log_lines.pop_front()

func log_message(message: String) -> void:
	log_lines.append(message)
	_trim_log()

func _apply_overtime() -> void:
	var stack := turn - OVERTIME_TURN + 1
	var ratio := 0.10 + 0.10 * float(stack)
	var player_damage := maxi(1, ceili(float(player_max_hp) * ratio))
	var enemy_damage := maxi(1, ceili(float(enemy.get("max_hp", 1)) * ratio))
	log_lines.append("Surchauffe du nœud : -%d PV à l'auditeur, -%d PV à l'opérateur." % [player_damage, enemy_damage])
	damage_enemy_operator(enemy_damage, true)
	damage_player(player_damage, true)

func enemy_intent_kind() -> String:
	return str(enemy_intent.get("kind", ""))

func intents_remaining() -> int:
	return (enemy_intent.get("cards", []) as Array).size()

static func family_name(value: String) -> String:
	match value:
		"dense": return "Dense"
		"moe": return "Mixture-of-Experts"
		"latent": return "Latent Space"
		"gofai": return "GOFAI"
	return "Neutre"

static func family_short(value: String) -> String:
	match value:
		"dense": return "Surparamétrage"
		"moe": return "Routage"
		"latent": return "Cache latent"
		"gofai": return "Arbre de décision"
	return "Sans passif"

static func family_passive(value: String) -> String:
	match value:
		"dense": return "Surparamétrage · chaque Modèle posé gagne +1 VIE · batterie 7 GPU"
		"moe": return "Routage · le premier Modèle du tour pioche 1 carte et rembourse 1 GPU"
		"latent": return "Cache latent · le GPU non dépensé devient Bouclier en fin de tour"
		"gofai": return "Arbre de décision · la première carte GOFAI du tour pioche 1 carte ; jouer GOFAI ramène la progression GPU à 4"
	return "Aucun passif d'archétype"

static func resource_short(resource: String) -> String:
	return "GPU" if resource == "gpu" else resource.to_upper()
