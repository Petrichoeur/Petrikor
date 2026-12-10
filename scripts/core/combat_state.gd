class_name CombatState
extends RefCounted

## Board combat. The player and the opponent each have an operator (HP),
## a board of Models, and a deck. Models attack, can be upgraded and die.
## Resources follow a progressive income curve: CPU and NPU grow from 1 to 3,
## GPU starts at 3 and ramps late, and only GPU carries over in a battery.
## Models never produce anything.

signal changed
signal combat_finished(won: bool)

const BOARD_LIMIT := 4
const HAND_LIMIT := 7
const BASE_GPU := 3
const BASE_NPU := 1
const BASE_CPU := 1
const CPU_CAP := 3
const NPU_CAP := 3
const GPU_CAP := 6
const START_HAND := 4

var rng: GameRng
var seed_value := 2099

var player_hp := 30
var player_max_hp := 30
var player_shield := 0
var resources := { "cpu": 0, "gpu": 0, "npu": 0 }

var board: Array = []
var hand: Array = []
var draw_pile: Array = []
var discard_pile: Array = []

var enemy: Dictionary = {}
var enemy_board: Array = []
var enemy_data: Dictionary = {}
var enemy_intent: Dictionary = {}
var income_bonus: Dictionary = {}
var family := ""
var last_archetype := ""
var _routed := false

var turn := 0
var ended := false
var player_won := false
var fatigue := 0
var log_lines: Array = []
var run_empreinte_gain := 0
var _next_enemy_id := 0
var last_hit: Dictionary = {}
var _enemy_acted: Array = []

# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func setup(stack_ids: Array, enemy_source: Dictionary, hp: int, max_hp: int, combat_seed: int, profile: Dictionary = {}) -> void:
	seed_value = combat_seed
	rng = GameRng.new(combat_seed)
	family = str(profile.get("family", ""))
	var income_source: Dictionary = profile.get("income", {})
	income_bonus = income_source.duplicate()
	player_hp = hp
	player_max_hp = max_hp
	player_shield = 0
	resources = { "cpu": 0, "gpu": 0, "npu": 0 }
	board.clear()
	hand.clear()
	draw_pile.clear()
	discard_pile.clear()
	enemy_board.clear()
	log_lines.clear()
	ended = false
	player_won = false
	fatigue = 0
	turn = 0
	run_empreinte_gain = 0
	_next_enemy_id = 0

	for card_id in stack_ids:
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
		"intent_index": 0,
	}
	var actions: Array = enemy_source.get("actions", [])
	for action in actions:
		enemy["deck"].append(action.duplicate(true))
	if not bool(enemy_source.get("ordered", false)):
		rng.shuffle(enemy["deck"])
	_refresh_enemy_intent()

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
	last_archetype = ""
	for model in board:
		model.can_attack = true
	# Progressive income. Only unspent GPU carries over, in the battery, up to
	# the cap. NPU and CPU are reset to the income of the current turn.
	resources["gpu"] = min(GPU_CAP, int(resources.get("gpu", 0)) + current_income("gpu"))
	resources["npu"] = current_income("npu")
	resources["cpu"] = current_income("cpu")
	_draw_one()
	log_lines.append("Tour %d. %d CPU, %d GPU, %d NPU." % [turn, resources["cpu"], resources["gpu"], resources["npu"]])
	_trim_log()
	changed.emit()

## Base income for a given turn, before the archetype bonus.
## CPU / NPU: 1, 2, 3, 3, 3... (cap 3). GPU: 3, 3, 3, 4, 4, 4, 5...
## GPU income stops at 5: the battery cap of 6 still allows 6-cost cards.
static func base_income_for_turn(turn_number: int, resource: String) -> int:
	var t := maxi(1, turn_number)
	match resource:
		"cpu":
			return mini(t, CPU_CAP)
		"npu":
			return mini(t, NPU_CAP)
		"gpu":
			if t >= 7:
				return 5
			if t >= 4:
				return 4
			return BASE_GPU
	return 0

## Income granted on a specific turn, including the archetype bonus
## (GOFAI +1 CPU, MoE/Latent +1 NPU). Used by the HUD to preview a turn.
func income_for_turn(turn_number: int, resource: String) -> int:
	return base_income_for_turn(turn_number, resource) + int(income_bonus.get(resource, 0))

## Income granted at the start of the current turn, archetype bonus included.
func current_income(resource: String) -> int:
	return income_for_turn(turn, resource)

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
	if family == "latent" and int(resources.get("npu", 0)) > 0:
		var converted := int(resources["npu"])
		shield_player(converted)
		last_archetype = "Cache latent · +%d bouclier" % converted
		log_lines.append("Cache latent : %d NPU convertis en bouclier." % converted)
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
	if family == "gofai" and inst.cost_resource() == "cpu" and not _routed:
		_routed = true
		draw_cards(1)
		last_archetype = "Arbre de décision · pioche 1"
		log_lines.append("Arbre de décision : pioche 1.")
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
		last_archetype = "Routage · pioche 1"
		log_lines.append("Routage : pioche 1.")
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

## Returns true if the attack happened.
func attack_with(model, target_kind: String, target_index: int = -1) -> bool:
	if ended or not board.has(model) or not model.can_attack or model.attack <= 0:
		return false
	var guards := enemy_guards()
	if target_kind == "operator" and not guards.is_empty():
		return false
	if target_kind == "model" and not guards.is_empty():
		if target_index < 0 or target_index >= enemy_board.size() or not guards.has(enemy_board[target_index]):
			return false
	model.can_attack = false
	if target_kind == "operator":
		var damage: int = model.attack
		damage_enemy_operator(damage)
		log_lines.append("%s attaque l'opérateur (%d)." % [model.name(), damage])
		last_hit = { "attacker": model.name(), "target": "operator", "damage": damage, "side": "player", "attacker_index": board.find(model) }
	else:
		if target_index < 0 or target_index >= enemy_board.size():
			model.can_attack = true
			return false
		var defender = enemy_board[target_index]
		var atk: int = model.attack
		var def_atk: int = defender.attack
		defender.health -= atk
		model.health -= def_atk
		log_lines.append("%s attaque %s." % [model.name(), defender.name()])
		last_hit = { "attacker": model.name(), "target": defender.name(), "damage": atk, "side": "player", "attacker_index": board.find(model), "target_index": target_index }
		_cleanup_board(enemy_board)
		_cleanup_player_board()
	_trim_log()
	_check_end()
	changed.emit()
	return true

func enemy_model_count() -> int:
	return enemy_board.size()

# ---------------------------------------------------------------------------
# Enemy turn
# ---------------------------------------------------------------------------

func enemy_turn() -> void:
	enemy_begin()
	var guard := 0
	while enemy_attack_next() and guard < 12:
		guard += 1
	enemy_end()

## The three steps below let the view animate the enemy turn one action at a time.
func enemy_begin() -> void:
	if ended:
		return
	_enemy_acted.clear()
	var intent := enemy_intent
	if not intent.is_empty():
		log_lines.append("%s : %s." % [enemy["name"], str(intent.get("name", "?")).capitalize()])
		_resolve(intent.get("effects", []), { "side": "enemy" }, null)
		_advance_enemy_intent()
	_trim_log()

## Resolves one enemy model attack. Returns false when there is nothing left.
func enemy_attack_next() -> bool:
	if ended:
		return false
	for index in range(enemy_board.size()):
		var model = enemy_board[index]
		if not model.is_alive() or _enemy_acted.has(model.uid):
			continue
		var guard = _player_guard()
		if guard != null:
			var damage: int = model.attack
			guard.health -= damage
			model.health -= guard.attack
			log_lines.append("%s attaque %s." % [model.name(), guard.name()])
			last_hit = { "attacker": model.name(), "target": guard.name(), "damage": damage, "side": "enemy", "model_index": index, "guard_index": board.find(guard) }
			_cleanup_player_board()
			_cleanup_board(enemy_board)
		else:
			damage_player(model.attack)
			log_lines.append("%s attaque l'auditeur (%d)." % [model.name(), model.attack])
			last_hit = { "attacker": model.name(), "target": "operator", "damage": model.attack, "side": "enemy", "model_index": index }
		_enemy_acted.append(model.uid)
		_trim_log()
		return true
	return false

func enemy_end() -> void:
	if ended:
		return
	_trim_log()
	start_player_turn()

func _refresh_enemy_intent() -> void:
	var deck: Array = enemy["deck"]
	if deck.is_empty():
		enemy_intent = {
			"name": "Recharge",
			"kind": "buff",
			"text": "L'opérateur recharge ses serveurs.",
			"effects": [],
		}
		return
	enemy["intent_index"] = int(enemy["intent_index"]) % deck.size()
	enemy_intent = deck[int(enemy["intent_index"])]

func _advance_enemy_intent() -> void:
	var deck: Array = enemy["deck"]
	if deck.is_empty():
		return
	enemy["intent_index"] = (int(enemy["intent_index"]) + 1) % deck.size()
	_refresh_enemy_intent()

# ---------------------------------------------------------------------------
# Effects
# ---------------------------------------------------------------------------

func _resolve(effects: Array, source, target) -> void:
	EffectResolver.resolve(effects, source, target, self)

func damage_enemy_operator(amount: int) -> void:
	if amount <= 0:
		return
	var blocked: int = min(amount, int(enemy.get("shield", 0)))
	enemy["shield"] = int(enemy.get("shield", 0)) - blocked
	enemy["hp"] = max(0, int(enemy["hp"]) - (amount - blocked))
	_check_end()

func damage_player(amount: int, ignore_shield: bool = false) -> void:
	if amount <= 0:
		return
	if not ignore_shield:
		var blocked: int = min(amount, player_shield)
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
	if resources.has(resource):
		resources[resource] = max(0, int(resources[resource]) + amount)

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

func stun_model(model) -> void:
	if model == null:
		return
	model.can_attack = false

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
		if discard_pile.is_empty():
			fatigue += 1
			damage_player(fatigue, true)
			log_lines.append("Fatigue : %d dégâts." % fatigue)
			return
		draw_pile = discard_pile.duplicate()
		discard_pile.clear()
		rng.shuffle(draw_pile)
	var inst = draw_pile.pop_back()
	if hand.size() < HAND_LIMIT:
		hand.append(inst)
	else:
		discard_pile.append(inst)

# ---------------------------------------------------------------------------
# Costs
# ---------------------------------------------------------------------------

## CPU is a last-resort wildcard: it pays for any GPU or NPU card, one for one.
## CPU cards themselves can only be paid with CPU.
func _can_pay(inst: CardInstance) -> bool:
	return payment_plan(inst).get("possible", false)

func payment_plan(inst: CardInstance) -> Dictionary:
	var resource := inst.cost_resource()
	var amount := inst.cost_amount()
	if resource == "cpu":
		return { "possible": int(resources["cpu"]) >= amount, "cpu": amount, "other": 0 }
	var have := int(resources.get(resource, 0))
	if have >= amount:
		return { "possible": true, resource: amount, "cpu": 0 }
	var missing := amount - have
	if int(resources["cpu"]) >= missing:
		return { "possible": true, resource: have, "cpu": missing }
	return { "possible": false, resource: have, "cpu": 0 }

func _play_cost(inst: CardInstance) -> void:
	var plan := payment_plan(inst)
	var resource := inst.cost_resource()
	if resource == "cpu":
		resources["cpu"] = max(0, int(resources["cpu"]) - inst.cost_amount())
		return
	resources[resource] = max(0, int(resources.get(resource, 0)) - int(plan.get(resource, 0)))
	resources["cpu"] = max(0, int(resources["cpu"]) - int(plan.get("cpu", 0)))

# ---------------------------------------------------------------------------
# Board helpers
# ---------------------------------------------------------------------------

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

func _player_guard():
	for model in board:
		if model.has_keyword("garde"):
			return model
	return null

func enemy_guards() -> Array:
	var guards: Array = []
	for model in enemy_board:
		if model.has_keyword("garde"):
			guards.append(model)
	return guards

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

func enemy_intent_kind() -> String:
	return str(enemy_intent.get("kind", ""))

func intents_remaining() -> int:
	return 0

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
		"dense": return "Surparamétrage · chaque Modèle gagne +1 PV"
		"moe": return "Routage · le premier Modèle du tour pioche 1"
		"latent": return "Cache latent · le NPU non dépensé devient bouclier"
		"gofai": return "Arbre de décision · la première carte CPU du tour pioche 1"
	return "Aucun passif d'archétype"

static func resource_short(resource: String) -> String:
	match resource:
		"cpu": return "CPU"
		"gpu": return "GPU"
		"npu": return "NPU"
	return resource.to_upper()
