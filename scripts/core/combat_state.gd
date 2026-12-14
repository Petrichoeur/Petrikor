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
## Dense — Fondation. Persistent armour built by holding a board. It absorbs
## damage before integrity, powers a damage aura, and enables the Fondation
## payoffs printed on Dense cards.
const FOUNDATION_START := 2
const FOUNDATION_MAX := 6
const FOUNDATION_ATK_STEP := 2
const FOUNDATION_ATK_CAP := 2
## MoE — Chaîne. Consecutive MoE cards played in one turn. Breaking the chain
## with another family resets it. Threshold rewards fire once per turn.
const MOE_CHAIN_MAX := 6
const MOE_CHAIN_REWARDS := { 2: "gpu", 3: "shield", 4: "draw" }
## Latent — Mutation. Once per turn, upgrade one Latent card in hand for GPU.
const LATENT_MUTATION_COST := 1
## GOFAI — Relance. Once per turn, pay 1 GPU to roll the next Jet twice and
## keep the better result.
const GOFAI_REROLL_COST := 1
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

## GOFAI resets the next income to 5 instead of 1: a deck made only of GOFAI
## cards would otherwise be locked at 1 GPU per turn. The floor keeps the
## archetype playable in acts II-III while preserving its loss of scaling:
## with the 2026 pacing (higher enemy Débits), 5 proved the right trade-off.
const GOFAI_RESET_FLOOR := 5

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
## Perk de run : Empreinte/Emprise franchissent 50 → le combat en profite.
## `extra_start_hand` : une carte de plus en main de départ.
## `gpu_turn_one_bonus` : un GPU offert au premier tour.
var profile_flags: Dictionary = {}
## Cartes jouées ce tour, toutes familles confondues (compatibilité).
var cards_played_this_turn := 0
## Chaîne (MoE) : cartes MoE jouées successivement, carte en cours incluse.
## Toute carte d'une autre famille remet le compteur à zéro.
var moe_chain := 0
var moe_chain_peak := 0
var _chain_rewards: Dictionary = {}
## Fondation (Dense) : armure persistante et palier de puissance.
var foundation := 0
## Mutation (Latent) : une carte en main améliorée par tour.
var latent_mutations_this_turn := 0
var latent_mutations_total := 0
## Jet (GOFAI) : le premier Jet d'un tour GOFAI vaut la borne haute.
var gofai_first_roll_used := false
## Relance (GOFAI) : armée avant un Jet, une fois par tour.
var gofai_reroll_used := false
var gofai_reroll_armed := false
var last_roll: Dictionary = {}
## Passif d'élite/boss (bloc "passive" de data/enemies.json).
var enemy_passive: Dictionary = {}
var enemy_feed_count := 0
var enemy_approval := 0
var oracle_mark: Dictionary = {}
var petrikor_memory: Dictionary = {}
var petrikor_memory_charge := 0
var last_replayed_card: Dictionary = {}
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
	profile_flags = profile.duplicate()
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
	cards_played_this_turn = 0
	moe_chain = 0
	moe_chain_peak = 0
	_chain_rewards.clear()
	foundation = FOUNDATION_START if family == "dense" else 0
	latent_mutations_this_turn = 0
	latent_mutations_total = 0
	gofai_first_roll_used = false
	gofai_reroll_used = false
	gofai_reroll_armed = false
	last_roll = {}
	enemy_passive = enemy_source.get("passive", {}).duplicate(true)
	enemy_feed_count = 0
	enemy_approval = 0
	oracle_mark = {}
	petrikor_memory = {}
	petrikor_memory_charge = 0
	last_replayed_card = {}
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

	# opening hands. Empreinte >= 50 : la ville veille sur l'Auditeur,
	# une carte de plus pour préparer le coup.
	var extra_hand := clampi(int(profile_flags.get("extra_start_hand", 0)), 0, 3)
	for i in range(START_HAND + extra_hand):
		_draw_one()
	start_player_turn()

func start_player_turn() -> void:
	if ended:
		return
	turn += 1
	player_shield = 0
	_routed = false
	_gofai_bonus_used = false
	gofai_first_roll_used = false
	gofai_reroll_used = false
	gofai_reroll_armed = false
	cards_played_this_turn = 0
	moe_chain = 0
	_chain_rewards.clear()
	latent_mutations_this_turn = 0
	last_archetype = ""
	_begin_player_models_turn()
	# Fondation (Dense) : la forteresse gagne une couche par tour tant qu'elle
	# tient au moins deux Modèles. L'armure est consommée par les dégâts.
	if family == "dense" and turn > 1 and board.size() >= 2 and foundation < FOUNDATION_MAX:
		foundation += 1
		log_lines.append("Fondation : +1 armure (%d/%d)." % [foundation, FOUNDATION_MAX])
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
	# Emprise >= 50 : Petrikor prête ses circuits, +1 GPU au premier tour
	# de chaque combat. Le HUD l'expose via gpu_turn_one_bonus.
	if turn == 1:
		var bonus := clampi(int(profile_flags.get("gpu_turn_one_bonus", 0)), 0, 3)
		if bonus > 0:
			resources["gpu"] = mini(gpu_cap(), int(resources["gpu"]) + bonus)
			log_lines.append("Emprise : +%d GPU au premier tour." % bonus)
	_draw_one()
	log_lines.append("Tour %d. %d GPU." % [turn, resources["gpu"]])
	_refresh_oracle_mark()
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
		if op in ["damage", "destroy", "stun", "buff", "evolve", "merge"]:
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

func play_card(inst: CardInstance, target = null, mode_index := -1, path: Array = []) -> bool:
	if not can_play(inst):
		return false
	var was_first_card := cards_played_this_turn == 0
	_play_cost(inst)
	hand.erase(inst)
	cards_played_this_turn += 1
	_update_moe_chain(inst)
	if inst.family() == "gofai":
		_trigger_gofai()
	_check_oracle_prediction(inst, was_first_card)
	match inst.type():
		"model":
			_play_model(inst)
		"upgrade":
			_attach_upgrade(inst, target)
		"tactic":
			_resolve(_tactic_effects(inst, mode_index, path), inst, target)
	discard_pile.append(inst)
	_record_petrikor_memory(inst)
	_feed_enemy_passive(inst)
	changed.emit()
	return true

## MoE — Chaîne. A MoE card extends the chain; any other family breaks it.
## Reaching 2, 3 and 4 grants a small once-per-turn reward so sequencing is
## always useful, even without a conditional card in hand.
func _update_moe_chain(inst: CardInstance) -> void:
	if inst.family() == "moe":
		moe_chain = mini(MOE_CHAIN_MAX, moe_chain + 1)
		moe_chain_peak = maxi(moe_chain_peak, moe_chain)
		if moe_chain >= 2 and not _chain_rewards.has(2):
			_chain_rewards[2] = true
			gain_resource("gpu", 1)
			last_archetype = "Chaîne %d · +1 GPU" % moe_chain
			log_lines.append("Chaîne %d : +1 GPU remboursé." % moe_chain)
		if moe_chain >= 3 and not _chain_rewards.has(3):
			_chain_rewards[3] = true
			shield_player(2)
			last_archetype = "Chaîne %d · +2 Bouclier" % moe_chain
			log_lines.append("Chaîne %d : +2 Bouclier." % moe_chain)
		if moe_chain >= 4 and not _chain_rewards.has(4):
			_chain_rewards[4] = true
			draw_cards(1)
			last_archetype = "Chaîne %d · pioche 1" % moe_chain
			log_lines.append("Chaîne %d : pioche 1 carte." % moe_chain)
	elif moe_chain > 0:
		log_lines.append("Chaîne rompue (%d → 0) par %s." % [moe_chain, inst.family()])
		moe_chain = 0

## UI helpers: which Chaîne thresholds are already paid this turn.
func moe_chain_reward_claimed(threshold: int) -> bool:
	return bool(_chain_rewards.get(threshold, false))

func moe_chain_next_threshold() -> int:
	for threshold in [2, 3, 4]:
		if not moe_chain_reward_claimed(threshold):
			return threshold
	return 0

## GOFAI — Relance. The player arms it before playing a card with a Jet.
## The next roll is thrown twice and the best die is kept.
func can_arm_gofai_reroll() -> bool:
	return family == "gofai" and not ended and gofai_first_roll_used \
		and not gofai_reroll_used and not gofai_reroll_armed \
		and int(resources.get("gpu", 0)) >= GOFAI_REROLL_COST

func arm_gofai_reroll() -> bool:
	if not can_arm_gofai_reroll():
		return false
	gain_resource("gpu", -GOFAI_REROLL_COST)
	gofai_reroll_armed = true
	last_archetype = "Relance armée · %d GPU" % GOFAI_REROLL_COST
	log_lines.append("Relance armée : le prochain Jet lance deux dés.")
	_trim_log()
	changed.emit()
	return true

## Latent — Mutation. Once per turn, a Latent card in hand becomes its
## upgraded variant for the rest of the combat. The run deck is untouched.
func mutation_cost() -> int:
	return LATENT_MUTATION_COST

func mutation_available() -> bool:
	return family == "latent" and not ended and latent_mutations_this_turn == 0 \
		and int(resources.get("gpu", 0)) >= LATENT_MUTATION_COST

func can_mutate(inst: CardInstance) -> bool:
	return mutation_available() and hand.has(inst) and inst.family() == "latent" and not inst.upgraded

func mutate_card(inst: CardInstance) -> bool:
	if not can_mutate(inst):
		return false
	if not inst.apply_upgraded_variant():
		return false
	gain_resource("gpu", -LATENT_MUTATION_COST)
	latent_mutations_this_turn += 1
	latent_mutations_total += 1
	last_archetype = "Mutation · %s · pioche 1" % inst.name()
	log_lines.append("Mutation latente : %s devient %s, pioche 1." % [inst.card_id, inst.name()])
	draw_cards(1)
	_trim_log()
	changed.emit()
	return true

## Highest-value mutation candidate for bots and the UI button.
func best_mutation_candidate():
	var best = null
	var best_score := -9999.0
	var budget := int(resources.get("gpu", 0)) - LATENT_MUTATION_COST
	for inst in hand:
		if not can_mutate(inst):
			continue
		var score := float(inst.cost_amount()) * 10.0
		if inst.is_model():
			score += float(inst.attack()) * 2.0 + float(inst.health())
		# A mutation that leaves the card unplayable this turn is much less
		# attractive than one the player can immediately use.
		if inst.cost_amount() > budget:
			score -= 100.0
		if score > best_score:
			best_score = score
			best = inst
	return best

## Effects of a tactic. GOFAI cards point to one of the ten prefabricated
## decision trees: the chosen `path` selects a leaf. Without a path (bots,
## probes, old saves) the first choice resolves at every step — the trees
## are authored so that every leaf has the same power.
func _tactic_effects(inst: CardInstance, mode_index: int = -1, path: Array = []) -> Array:
	var tree_id := str(inst.data.get("tree", ""))
	if not tree_id.is_empty():
		return ContentDB.tree_effects(tree_id, path)
	var effects: Array = inst.data.get("effects", [])
	var modes: Array = inst.data.get("modes", [])
	if modes.is_empty() or mode_index < 0:
		return effects
	if mode_index >= modes.size():
		mode_index = 0
	var mode = modes[mode_index]
	if mode is Dictionary and mode.get("effects", []) is Array:
		return mode["effects"].duplicate(true)
	return effects

## GOFAI trades future economy for immediate control: the next turn's income
## is capped at 3, then climbs again. The first GOFAI card of the turn draws 1.
func _trigger_gofai() -> void:
	gofai_reset_pending = true
	if _gofai_bonus_used:
		last_archetype = "Progression GPU ramenée à 5"
		log_lines.append("Arbre de décision : progression GPU ramenée à 5 au prochain tour.")
		return
	_gofai_bonus_used = true
	draw_cards(1)
	last_archetype = "Arbre de décision · pioche 1 · progression ramenée à 5"
	log_lines.append("Arbre de décision : pioche 1, progression GPU ramenée à 5 au prochain tour.")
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
		var damage: int = model_attack_power(model)
		damage_enemy_operator(damage)
		log_lines.append("%s attaque l'opérateur (%d)." % [model.name(), damage])
		last_hit = { "attacker": model.name(), "target": "operator", "damage": damage, "side": "player", "attacker_index": board.find(model) }
	elif target_kind == "model":
		if target_index < 0 or target_index >= enemy_board.size():
			return false
		var defender = enemy_board[target_index]
		model.can_attack = false
		var atk: int = model_attack_power(model)
		var retaliation: int = model_attack_power(defender) + _riposte_damage(defender)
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
	# Mémoire de Petrikor is a virtual card built from the player's last
	# Tactic: it is announced in the plan but never lives in the enemy hand.
	if bool(card.get("memory", false)):
		return true
	for hand_card in enemy.get("hand", []):
		if int(hand_card.get("hand_uid", -1)) == int(card.get("hand_uid", -1)):
			return true
	return false

func _discard_enemy_card(card: Dictionary) -> void:
	if bool(card.get("memory", false)):
		return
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
	# Les élites et les boss accélèrent : au cinquième tour, leur débit
	# peut porter trois cartes. Le plan reste lisible et annoncé.
	var max_cards := MAX_ENEMY_CARDS_PER_TURN
	if turn_number >= 5 and str(enemy_data.get("tier", "")) in ["elite", "boss"]:
		max_cards = 3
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
	# Combo létal : si deux cartes d'attaque tuent l'Auditeur ce tour, le plan
	# les réserve d'abord. C'est la décision la plus humaine de l'IA.
	var lethal_combo := _find_lethal_combo(candidates, flow_available)
	for card in lethal_combo:
		chosen.append(card)
		chosen_ids.append(str(card.get("id", "")))
		if str(card.get("type", "")) == "model":
			projected_models += 1
		remaining -= int(card.get("cost", 1))
	for card in candidates:
		if chosen.size() >= max_cards:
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
	# Mémoire de Petrikor : la dernière Tactique du joueur rejoint le plan,
	# en dernier, pour que Contradiction puisse encore l'annuler.
	var memory := _planned_memory_card()
	if not memory.is_empty():
		chosen.append(memory)
	_rebuild_enemy_intent(chosen, flow_available)

## Virtual enemy card replaying the player's last eligible Tactic. Only
## announced when the memory is charged; resolving it clears the memory.
func _planned_memory_card() -> Dictionary:
	if str(enemy_passive.get("kind", "")) != "memory":
		return {}
	if petrikor_memory.is_empty():
		return {}
	var threshold := maxi(1, int(enemy_passive.get("threshold", 2)))
	if petrikor_memory_charge < threshold:
		return {}
	var data: Dictionary = petrikor_memory.duplicate(true)
	var effects = data.get("effects", [])
	if not effects is Array or effects.is_empty():
		return {}
	return {
		"id": "petrikor_memoire",
		"card_id": str(data.get("id", "")),
		"name": "Mémoire · %s" % str(data.get("name", "?")),
		"type": "tactic",
		"kind": "attack",
		"cost": 0,
		"debit": 0,
		"text": "Rejoue votre dernière Tactique : %s" % str(data.get("text", "")),
		"effects": effects.duplicate(true),
		"signature": true,
		"family": "enemy",
		"art_id": str(data.get("art_id", data.get("id", ""))),
		"memory": true,
		"hand_uid": -1,
	}

## Deux cartes d'attaque dont la somme tue l'Auditeur : l'IA les voit et
## les réserve. Renvoie [] si aucune paire abordable n'est létale.
func _find_lethal_combo(candidates: Array, flow_available: int) -> Array:
	var hp_target := player_hp + player_shield + (foundation if family == "dense" else 0)
	if hp_target <= 0:
		return []
	var attacks: Array = []
	for card in candidates:
		if str(card.get("type", "tactic")) != "tactic":
			continue
		var dmg := _effect_amount(card.get("effects", []), "damage", "player")
		if dmg <= 0:
			continue
		var cost := int(card.get("cost", 1))
		if cost > flow_available:
			continue
		attacks.append({ "card": card, "dmg": dmg, "cost": cost })
	attacks.sort_custom(func(a, b): return int(a["dmg"]) > int(b["dmg"]))
	for i in range(attacks.size()):
		for j in range(i + 1, attacks.size()):
			var total := int(attacks[i]["dmg"]) + int(attacks[j]["dmg"])
			var cost := int(attacks[i]["cost"]) + int(attacks[j]["cost"])
			if total >= hp_target and cost <= flow_available:
				return [attacks[i]["card"], attacks[j]["card"]]
	return []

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
	# Menace : ce que la table adverse peut infliger au prochain tour.
	# Si l'opérateur est en danger, défense et soin prennent le dessus.
	var incoming := 0
	for model in board:
		if model.is_alive() and model.attack > 0:
			incoming += model.attack
	var threatened := (own_hp + int(enemy.get("shield", 0))) <= incoming * 2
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
		if threatened:
			score += float(heal) * 3.0
		else:
			score += float(heal) * (2.0 if own_hp < own_max * 0.6 else 0.6)
	if shield > 0:
		if threatened:
			score += float(shield) * 2.0
		else:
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
	_apply_enemy_turn_passive()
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
	# Petrikor's Mémoire: the announced virtual card replays the player's last
	# Tactic with the enemy as source, then the memory is spent.
	if bool(card.get("memory", false)):
		last_replayed_card = card.duplicate(true)
		log_lines.append("  Mémoire de Petrikor : %s." % str(card.get("name", "?")))
		_resolve(card.get("effects", []), { "side": "enemy" }, null)
		petrikor_memory = {}
		petrikor_memory_charge = 0
		return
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
		_enemy_summon_boost(model)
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
			var retaliation: int = model_attack_power(target) + _riposte_damage(target)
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

## Enemy models choose a readable target: a lethal operator hit, otherwise
## the most threatening player Model. A Model that would die to the trade
## without killing its target is skipped — l'IA ne se suicide plus pour rien.
func _enemy_attack_target(attacker):
	if player_hp <= attacker.attack:
		return null
	var best = null
	var best_score := -9999.0
	for model in board:
		if not model.is_alive():
			continue
		var retaliation: int = model_attack_power(model) + _riposte_damage(model)
		var suicidal: bool = attacker.health <= retaliation and attacker.attack < model.health
		var score := float(model.attack) * 10.0 + float(model.health)
		if attacker.attack >= model.health:
			score += 100.0
		if model.has_keyword("riposte"):
			score -= 5.0
		if suicidal:
			score -= 120.0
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
		# Fondation (Dense) is persistent armour: shield first, then the
		# fortress, then integrity. Direct damage bypasses both.
		if amount > 0 and family == "dense" and foundation > 0:
			var absorbed: int = mini(amount, foundation)
			foundation -= absorbed
			amount -= absorbed
			if absorbed > 0:
				log_lines.append("Fondation absorbe %d dégât(s) (%d restants)." % [absorbed, foundation])
	player_hp = max(0, player_hp - amount)
	_check_end()

## Dense damage aura: every three Fondation points grant +1 ATQ to Models.
func foundation_attack_bonus() -> int:
	if family != "dense":
		return 0
	return mini(FOUNDATION_ATK_CAP, foundation / FOUNDATION_ATK_STEP)

## Attack value actually dealt by a Model, including the Dense aura.
func model_attack_power(model) -> int:
	if model == null:
		return 0
	var power: int = int(model.attack)
	if family == "dense" and model.owner == "player":
		power += foundation_attack_bonus()
	return max(0, power)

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
		_enemy_summon_boost(model)
	log_lines.append("%s est invoqué." % model.name())
	_trim_log()

## Passif d'élite/boss. Le Sycophante accumule l'Approbation, l'Oracle marque
## une carte, Petrikor mémorise les Tactiques. Les ennemis sans bloc "passive"
## ne déclenchent rien.
func _feed_enemy_passive(inst: CardInstance = null) -> void:
	var kind := str(enemy_passive.get("kind", ""))
	if kind == "feed_on_activity":
		var every := maxi(1, int(enemy_passive.get("every", 1)))
		if enemy_feed_count > 0 and (enemy_feed_count + 1) % every != 0:
			enemy_feed_count += 1
			return
		enemy_feed_count += 1
		var gain := maxi(0, int(enemy_passive.get("amount", 1)))
		enemy["max_hp"] = int(enemy.get("max_hp", 0)) + gain
		enemy["hp"] = int(enemy.get("hp", 0)) + gain
		log_lines.append("%s se nourrit : +%d PV." % [str(enemy.get("name", "L'ennemi")), gain])
	elif kind == "approval":
		var amount := maxi(1, int(enemy_passive.get("amount", 1)))
		var threshold := maxi(1, int(enemy_passive.get("threshold", 3)))
		var before := enemy_approval
		enemy_approval = mini(9, enemy_approval + amount)
		if before < threshold and enemy_approval >= threshold:
			log_lines.append("Approbation %d/%d : le Sycophante se prépare." % [enemy_approval, threshold])

## Petrikor's Mémoire: only safe Tactics are recorded, so a replay can never
## execute a sacrifice cost or destroy the boss's own board by accident.
func _record_petrikor_memory(inst: CardInstance) -> void:
	if str(enemy_passive.get("kind", "")) != "memory":
		return
	if inst == null or inst.type() != "tactic":
		return
	if not _memory_replayable(inst.data):
		return
	petrikor_memory = inst.data.duplicate(true)
	var threshold := maxi(1, int(enemy_passive.get("threshold", 2)))
	petrikor_memory_charge = mini(threshold, petrikor_memory_charge + 1)
	if petrikor_memory_charge >= threshold:
		log_lines.append("Mémoire prête : %s." % str(petrikor_memory.get("name", "?")))

func _memory_replayable(data: Dictionary) -> bool:
	var effects = data.get("effects", [])
	if not effects is Array or effects.is_empty():
		return false
	return _memory_effects_safe(effects)

func _memory_effects_safe(value: Variant) -> bool:
	var allowed := ["damage", "damage_all", "damage_all_enemy_models",
		"damage_random_enemy_model", "heal", "shield", "draw", "buff", "stun",
		"discard", "roll", "if", "repeat"]
	if value is Array:
		for entry in value:
			if not _memory_effects_safe(entry):
				return false
		return true
	if value is Dictionary:
		if bool(value.get("cost", false)):
			return false
		if not allowed.has(str(value.get("op", ""))):
			return false
		for key in ["then", "else", "effects"]:
			if not _memory_effects_safe(value.get(key, [])):
				return false
		return true
	return true

## Oracle — Prédiction. At the start of the player's turn, mark the most
## expensive affordable card in hand. Playing it first confirms the
## prediction (boss shield); playing another card first breaks it (damage +
## draw); ignoring it lets the boss bank a smaller shield.
func _refresh_oracle_mark() -> void:
	oracle_mark = {}
	if str(enemy_passive.get("kind", "")) != "prediction" or hand.is_empty():
		return
	var budget := int(resources.get("gpu", 0))
	var marked = null
	var marked_score := -1
	for inst in hand:
		if inst.cost_amount() > budget:
			continue
		var score: int = inst.cost_amount() * 100
		if inst.is_tactic():
			score += 10
		if score > marked_score:
			marked_score = score
			marked = inst
	if marked == null:
		return
	oracle_mark = {
		"uid": int(marked.uid),
		"card_id": str(marked.card_id),
		"name": marked.name(),
		"cost": marked.cost_amount(),
	}
	log_lines.append("Prédiction de l'Oracle : %s est marquée." % marked.name())

func _check_oracle_prediction(inst: CardInstance, was_first_card: bool) -> void:
	if oracle_mark.is_empty():
		return
	if int(oracle_mark.get("uid", -1)) != int(inst.uid):
		return
	var first_shield := maxi(0, int(enemy_passive.get("first_shield", 3)))
	var break_damage := maxi(0, int(enemy_passive.get("break_damage", 2)))
	var break_draw := maxi(0, int(enemy_passive.get("break_draw", 1)))
	if was_first_card:
		enemy["shield"] = int(enemy.get("shield", 0)) + first_shield
		log_lines.append("Prédiction confirmée : +%d Bouclier pour l'Oracle." % first_shield)
	else:
		damage_enemy_operator(break_damage, true)
		draw_cards(break_draw)
		log_lines.append("Prédiction contredite : %d dégâts à l'Oracle, pioche %d." % [break_damage, break_draw])
	oracle_mark = {}

## Appelé en tête de enemy_begin : effets de début de tour adverse.
func _apply_enemy_turn_passive() -> void:
	var kind := str(enemy_passive.get("kind", ""))
	match kind:
		"mechanic_guard":
			var want := str(enemy_passive.get("model", ""))
			for model in enemy_board:
				if model.is_alive() and model.card.card_id == want:
					var amount := maxi(0, int(enemy_passive.get("amount", 2)))
					enemy["shield"] = int(enemy.get("shield", 0)) + amount
					log_lines.append("Station : +%d Bouclier (Mécanicien en jeu)." % amount)
					break
		"late_bloom":
			var from_turn := int(enemy_passive.get("from_turn", 6))
			if turn == from_turn:
				log_lines.append("%s accélère : ses Modèles arrivent avec +%d/+%d." % [
					str(enemy.get("name", "L'ennemi")),
					int(enemy_passive.get("amount", 1)), int(enemy_passive.get("amount", 1))])
		"approval":
			var threshold := maxi(1, int(enemy_passive.get("threshold", 3)))
			if enemy_approval >= threshold:
				enemy_approval -= threshold
				var heal := maxi(0, int(enemy_passive.get("heal", 3)))
				var shield := maxi(0, int(enemy_passive.get("shield", 3)))
				var attack := maxi(0, int(enemy_passive.get("attack", 0)))
				enemy["hp"] = mini(int(enemy.get("max_hp", 0)), int(enemy.get("hp", 0)) + heal)
				enemy["shield"] = int(enemy.get("shield", 0)) + shield
				if attack > 0:
					for model in enemy_board:
						buff_model(model, attack, 0)
				log_lines.append("Approbation : soin %d, bouclier %d%s." % [
					heal, shield, ", +%d ATQ" % attack if attack > 0 else ""])
		"prediction":
			if not oracle_mark.is_empty():
				var shield := maxi(0, int(enemy_passive.get("unresolved_shield", 2)))
				enemy["shield"] = int(enemy.get("shield", 0)) + shield
				log_lines.append("Prédiction non contredite : +%d Bouclier pour l'Oracle." % shield)
				oracle_mark = {}

## Invocations ennemies renforcées (Ferme, à partir de son tour déclenché).
func _enemy_summon_boost(model) -> void:
	if str(enemy_passive.get("kind", "")) != "late_bloom":
		return
	if turn < int(enemy_passive.get("from_turn", 6)):
		return
	var bonus := maxi(0, int(enemy_passive.get("amount", 1)))
	if bonus > 0:
		buff_model(model, bonus, bonus)

## Nom de la carte au-dessus de la pioche (visible pour les runs GOFAI).
func top_card_name() -> String:
	if draw_pile.is_empty():
		return ""
	var top = draw_pile[draw_pile.size() - 1]
	return str(top.name()) if top is CardInstance else ""

## Libellé court du passif ennemi, pour le HUD.
func enemy_passive_label() -> String:
	match str(enemy_passive.get("kind", "")):
		"feed_on_activity":
			var gain := int(enemy_passive.get("amount", 1))
			return "SE NOURRIT · +%d PV/carte" % gain
		"approval":
			var threshold := maxi(1, int(enemy_passive.get("threshold", 3)))
			return "APPROBATION %d/%d · soin %d, bouclier %d" % [
				enemy_approval, threshold,
				int(enemy_passive.get("heal", 3)), int(enemy_passive.get("shield", 3))]
		"prediction":
			if oracle_mark.is_empty():
				return "PRÉDICTION · aucune carte marquée"
			return "PRÉDICTION · %s marquée" % str(oracle_mark.get("name", "?"))
		"memory":
			var threshold := maxi(1, int(enemy_passive.get("threshold", 2)))
			if petrikor_memory.is_empty():
				return "MÉMOIRE 0/%d" % threshold
			if petrikor_memory_charge >= threshold:
				return "MÉMOIRE PRÊTE · %s" % str(petrikor_memory.get("name", "?"))
			return "MÉMOIRE %d/%d · %s" % [
				petrikor_memory_charge, threshold, str(petrikor_memory.get("name", "?"))]
		"mechanic_guard":
			return "VEILLE MÉCANIQUE · +%d Bouclier/tour" % int(enemy_passive.get("amount", 2))
		"late_bloom":
			if turn >= int(enemy_passive.get("from_turn", 6)):
				return "CUVES CHAUDES · invocations +%d/+%d" % [
					int(enemy_passive.get("amount", 1)), int(enemy_passive.get("amount", 1))]
	return ""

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
		_model_turn_start(model)

func _begin_enemy_models_turn() -> void:
	for model in enemy_board:
		_model_turn_start(model)

## Début de tour d'un Modèle : l'étourdissement se consomme, et les deux
## mécaniques de croissance s'appliquent — « growth » chaque tour,
## « hatch » une seule fois au tour suivant sa pose.
func _model_turn_start(model) -> void:
	if model.stunned:
		model.stunned = false
		model.can_attack = false
	else:
		model.can_attack = true
	if not model.is_alive():
		return
	var data: Dictionary = model.card.data
	var growth: Dictionary = data.get("growth", {})
	if not growth.is_empty() and model.summoned_turn < turn:
		var atk := int(growth.get("attack", 0))
		var hp := int(growth.get("health", 0))
		if atk > 0 or hp > 0:
			buff_model(model, atk, hp)
			log_lines.append("%s grandit : +%d ATQ, +%d VIE." % [model.name(), atk, hp])
	if not model.hatched:
		var hatch: Dictionary = data.get("hatch", {})
		if not hatch.is_empty() and model.summoned_turn < turn:
			model.hatched = true
			var atk := int(hatch.get("attack", 0))
			var hp := int(hatch.get("health", 0))
			if atk > 0 or hp > 0:
				buff_model(model, atk, hp)
				log_lines.append("%s éclot : +%d ATQ, +%d VIE." % [model.name(), atk, hp])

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
		"dense": return "Surparamétrage · chaque Modèle posé gagne +1 VIE · Fondation : armure persistante, +1 ATQ tous les 2 points · batterie 7 GPU"
		"moe": return "Routage · le premier Modèle du tour pioche 1 et rembourse 1 GPU · Chaîne : cartes MoE consécutives, +1 GPU (2), +2 Bouclier (3), pioche 1 (4)"
		"latent": return "Cache latent · le GPU non dépensé devient Bouclier en fin de tour · Mutation : 1 GPU pour améliorer une carte Latent en main (1/tour, pioche 1, coût -1)"
		"gofai": return "Arbre de décision · la première carte GOFAI du tour pioche 1 ; jouer GOFAI ramène la progression GPU à 5 ; le premier Jet du tour vaut sa borne haute ; Relance 1 GPU après le premier Jet"
	return "Aucun passif d'archétype"

static func resource_short(resource: String) -> String:
	return "GPU" if resource == "gpu" else resource.to_upper()
