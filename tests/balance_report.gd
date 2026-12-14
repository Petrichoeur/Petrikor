extends Node

## Balance probe for the signature-mechanics combat.
##
## It replays the whole roster with a deterministic greedy bot that uses the
## four archetype mechanics (Fondation, Chaîne, Mutation, Relance) and the
## boss passives. Targets are deliberately narrow:
##   tutorial 2-4 · normal 5-9 · elite 7-11 · boss 10-16 · hard cap 20.
##
## A cell fails when a family never wins or when the average turn count leaves
## its tier window. `make balance` exits non-zero on such a failure.

const FAMILIES := ["dense", "moe", "latent", "gofai"]
const SEEDS := 8
const PLAYER_HP := 50

const STAGES := [
	{ "id": "tutoriel", "label": "Ouverture", "enemy": "drone_premier", "upgrades": 0 },
	{ "id": "acte1", "label": "Acte I · Fédération", "enemy": "drone_federation", "upgrades": 0 },
	{ "id": "acte1", "label": "Acte I · conformité", "enemy": "moderateur", "upgrades": 1 },
	{ "id": "acte1", "label": "Acte I · ver", "enemy": "ver_donnees", "upgrades": 2 },
	{ "id": "acte1", "label": "Acte I · débranchée", "enemy": "debranchee", "upgrades": 2 },
	{ "id": "acte1", "label": "Acte I · rongeuse", "enemy": "rongeuse", "upgrades": 3 },
	{ "id": "acte1", "label": "Acte I · collecteur", "enemy": "collecteur", "upgrades": 3 },
	{ "id": "acte2", "label": "Acte II · agent", "enemy": "agent_autonome", "upgrades": 6 },
	{ "id": "acte2", "label": "Acte II · benchmark", "enemy": "benchmarkeur", "upgrades": 8 },
	{ "id": "acte2", "label": "Acte II · représentant", "enemy": "representant", "upgrades": 8 },
	{ "id": "elite", "label": "Élite · ferme", "enemy": "ferme_calcul", "upgrades": 10 },
	{ "id": "elite", "label": "Élite · station", "enemy": "station_pompage", "upgrades": 12 },
	{ "id": "boss", "label": "Boss · Sycophante", "enemy": "sycophante", "upgrades": 14 },
	{ "id": "boss", "label": "Boss · Oracle", "enemy": "oracle", "upgrades": 16 },
	{ "id": "boss", "label": "Boss · Petrikor", "enemy": "noyau", "upgrades": 20 },
]

const TIER_TARGETS := {
	"tutorial": [2, 4],
	"normal": [5, 9],
	"elite": [7, 11],
	"boss": [10, 16],
}

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_decision_trees("res://data/decision_trees.json")

	print("BALANCE ARCHÉTYPES — %d seeds/cellule, PV joueur %d" % [SEEDS, PLAYER_HP])
	print("Cibles : tutoriel 2-4 · normal 5-9 · élite 7-11 · boss 10-16 · plafond 20")
	print("")

	var failures := 0
	var max_turn := 0
	var max_label := ""
	for stage in STAGES:
		var enemy: Dictionary = ContentDB.enemy(stage["enemy"]).duplicate(true)
		var tier := str(enemy.get("tier", "normal"))
		print("— %s · %s (%s, %d PV, +%d améliorations) —" % [
			stage["label"], str(enemy.get("name", stage["enemy"])), tier,
			int(enemy.get("hp", 0)), int(stage["upgrades"])])
		for family in FAMILIES:
			var result := _run_matchup(family, enemy, int(stage["upgrades"]))
			var avg_turns := float(result["turns"]) / float(maxi(1, result["attempts"]))
			var verdict := _verdict(avg_turns, tier)
			if result["wins"] <= 0 or verdict != "OK":
				failures += 1
			if avg_turns > float(max_turn):
				max_turn = int(ceil(avg_turns))
				max_label = "%s · %s · %s" % [stage["id"], stage["enemy"], family]
			print("  %-7s victoires=%2d/%2d tours=%5.1f  PV restants=%4.1f  cible=%s %s" % [
				family, result["wins"], result["attempts"], avg_turns,
				float(result["hp"]) / float(maxi(1, result["wins"])),
				_target_for_tier(tier), verdict])
		print("")

	print("PLAFOND : tour maximal moyen observé = %d (%s) → %s" % [
		max_turn, max_label, "OK (<= 20)" if max_turn <= 20 else "À RÉDUIRE"])
	if max_turn > 20:
		failures += 1
	if failures == 0:
		print("✔ Balance OK — toutes les cellules dans les cibles")
	else:
		print("✘ Balance hors cible — %d cellule(s) à corriger" % failures)
	get_tree().quit(0 if failures == 0 else 1)

func _run_matchup(family: String, enemy: Dictionary, upgrades: int) -> Dictionary:
	var wins := 0
	var turns := 0
	var hp_left := 0
	for seed_value in range(1, SEEDS + 1):
		var run := RunState.new()
		run.start_run(family, seed_value * 137 + 11)
		var deck := _deck_with_upgrades(family, upgrades)
		var combat := CombatState.new()
		combat.setup(deck, enemy, PLAYER_HP, PLAYER_HP, seed_value, run.combat_profile())
		var won := _auto_play(combat)
		turns += combat.turn
		if won:
			wins += 1
			hp_left += combat.player_hp
	return { "wins": wins, "attempts": SEEDS, "turns": turns, "hp": hp_left }

## The collection grows with the act: rewards and forge stops. The probe
## upgrades the first N cards so all four families see the same curve.
func _deck_with_upgrades(family: String, upgrades: int) -> Array:
	var starter: Array = RunState.STARTERS[family]
	var deck: Array = []
	for index in range(starter.size()):
		var card_id := str(starter[index])
		deck.append(card_id + CardDB.UPGRADE_SUFFIX if index < upgrades else card_id)
	return deck

func _target_for_tier(tier: String) -> String:
	var target: Array = TIER_TARGETS.get(tier, [4, 8])
	return "%d-%d" % [int(target[0]), int(target[1])]

func _verdict(turns: float, tier: String) -> String:
	var target: Array = TIER_TARGETS.get(tier, [4, 8])
	if turns < float(target[0]):
		return "TROP COURT"
	if turns > float(target[1]):
		return "TROP LONG"
	return "OK"

## Deterministic greedy bot. It sequences MoE cards, mutates a Latent card at
## the start of the turn, and arms a GOFAI reroll before a Jet.
func _auto_play(combat: CombatState) -> bool:
	var guard := 0
	while not combat.ended and guard < 80:
		guard += 1
		if combat.family == "latent" and combat.mutation_available() \
				and int(combat.resources.get("gpu", 0)) >= CombatState.LATENT_MUTATION_COST + 1:
			var candidate = combat.best_mutation_candidate()
			if candidate != null:
				combat.mutate_card(candidate)
		var played := true
		while played and not combat.ended:
			played = false
			for inst in _ordered_hand(combat):
				if combat.ended:
					break
				if not combat.can_play(inst):
					continue
				if _should_arm_reroll(combat, inst):
					combat.arm_gofai_reroll()
				var target = _play_target(combat, inst)
				if combat.play_card(inst, target):
					played = true
		for model in combat.board:
			if combat.ended:
				break
			if not model.can_attack or model.attack <= 0:
				continue
			_attack_best(combat, model)
		if not combat.ended:
			combat.end_player_turn()
	return combat.player_won

## MoE wants same-family cards in a row; the other families still develop
## Models and Upgrades before spending on Tactics.
func _ordered_hand(combat: CombatState) -> Array:
	var cards: Array = combat.hand.duplicate()
	cards.sort_custom(func(a, b):
		var pa := _play_priority(combat, a)
		var pb := _play_priority(combat, b)
		if pa == pb:
			return int(a.uid) < int(b.uid)
		return pa < pb
	)
	return cards

func _play_priority(combat: CombatState, inst: CardInstance) -> int:
	var family_priority := 0
	if combat.family == "moe":
		family_priority = 0 if inst.family() == "moe" else 4
	var type_priority := 2
	if inst.is_model() or inst.is_upgrade():
		type_priority = 0
	elif inst.is_tactic():
		type_priority = 1
	return family_priority + type_priority

func _should_arm_reroll(combat: CombatState, inst: CardInstance) -> bool:
	if not combat.can_arm_gofai_reroll():
		return false
	if not _has_roll(inst.data.get("effects", [])):
		return false
	return int(combat.resources.get("gpu", 0)) >= inst.cost_amount() + 1

func _has_roll(value: Variant) -> bool:
	if value is Array:
		for entry in value:
			if _has_roll(entry):
				return true
	elif value is Dictionary:
		if str(value.get("op", "")) == "roll":
			return true
		for key in ["then", "else", "effects"]:
			if _has_roll(value.get(key, [])):
				return true
	return false

func _play_target(combat: CombatState, inst: CardInstance):
	if inst.is_upgrade():
		var best = null
		for model in combat.board:
			if model.is_alive() and (best == null or model.attack > best.attack):
				best = model
		return best
	var scope := combat.target_scope_for(inst)
	match scope:
		"friendly_model":
			var best = null
			for model in combat.board:
				if model.is_alive() and (best == null or model.attack > best.attack):
					best = model
			return best
		"enemy_model":
			return _best_enemy_model(combat)
		"enemy_model_or_operator":
			var model = _best_enemy_model(combat)
			if model != null:
				return model
			return &"enemy_operator"
		"any_model":
			var enemy = _best_enemy_model(combat)
			if enemy != null:
				return enemy
			return combat.board[0] if not combat.board.is_empty() else null
	return null

func _best_enemy_model(combat: CombatState):
	var best = null
	for model in combat.enemy_board:
		if model.is_alive() and (best == null or model.attack > best.attack):
			best = model
	return best

func _attack_best(combat: CombatState, model) -> void:
	var best_index := -1
	var best_score := -9999.0
	for index in range(combat.enemy_board.size()):
		var target = combat.enemy_board[index]
		var retaliation: int = target.attack + (CombatState.RIPOSTE_DAMAGE if target.has_keyword("riposte") else 0)
		var score := float(target.attack) * 2.0 - float(target.health)
		if combat.model_attack_power(model) >= target.health:
			score += 20.0
		if model.health <= retaliation:
			score -= 15.0
		if score > best_score:
			best_score = score
			best_index = index
	if best_index >= 0 and best_score > 0.0:
		combat.attack_with(model, "model", best_index)
	else:
		combat.attack_with(model, "operator")
