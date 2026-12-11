extends Node

## Balance probe for the redesigned card combat.
##
## The probe plays deterministic greedy decks for the four player archetypes
## against every enemy of acts I-III. Act progression is simulated by upgrading
## the starter deck (act II: 10 upgrades, act III: the full 20). It prints:
## - a per-enemy table (turns and win rate by family),
## - an act x family pacing table,
## - the tutorial fight,
## - a max-turn verdict for the anti-stall clock.
##
## This is a probe, not a perfect player: use it to catch runaway pacing and
## unreadable damage spikes, then confirm in game.

const FAMILIES := ["dense", "moe", "latent", "gofai"]
const SEEDS := 8
const SECONDS_PER_TURN := 25.0
const PLAYER_HP := 50

const ACT_ENEMIES := {
	1: ["drone_federation", "moderateur", "ver_donnees", "debranchee", "sycophante"],
	2: ["agent_autonome", "benchmarkeur", "ferme_calcul", "oracle"],
	3: ["chien_garde", "archive_vivante", "noyau"],
}

const TIER_TARGETS := {
	"tutorial": [2, 4],
	"normal": [5, 9],
	"elite": [7, 11],
	"boss": [10, 16],
}

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	print("BALANCE REFONTE — %d combats par cellule, estimation %.0f s/tour, PV joueur %d" % [SEEDS, SECONDS_PER_TURN, PLAYER_HP])
	print("Cibles : tutoriel 2-4 · normal 5-9 · élite 7-11 · boss 10-16 · plafond 20 tours")
	print("")

	var aggregate := {}
	var max_turn := 0
	var max_label := ""
	for act in [1, 2, 3]:
		aggregate[act] = {}
		for family in FAMILIES:
			aggregate[act][family] = { "wins": 0, "attempts": 0, "turns": 0, "hp": 0 }
		for enemy_id in ACT_ENEMIES[act]:
			var enemy: Dictionary = ContentDB.enemy(enemy_id)
			var tier := str(enemy.get("tier", "normal"))
			print("— ACTE %d · %s (%s, %d PV) —" % [act, str(enemy.get("name", enemy_id)), tier, int(enemy.get("hp", 0))])
			for family in FAMILIES:
				var result := _run_matchup(family, enemy_id, act)
				aggregate[act][family]["wins"] += result["wins"]
				aggregate[act][family]["attempts"] += result["attempts"]
				aggregate[act][family]["turns"] += result["turns"]
				aggregate[act][family]["hp"] += result["hp"]
				var avg_turns := float(result["turns"]) / float(maxi(1, result["attempts"]))
				if avg_turns > float(max_turn):
					max_turn = int(ceil(avg_turns))
					max_label = "acte %d · %s · %s" % [act, enemy_id, family]
				print("  %-7s victoires=%2d/%2d tours=%5.1f  PV restants=%4.1f  cible=%s %s" % [
					family, result["wins"], result["attempts"], avg_turns,
					float(result["hp"]) / float(maxi(1, result["wins"])),
					_target_for_tier(tier), _verdict(avg_turns, tier)])
			print("")

	print("SYNTHÈSE PAR ACTE × FAMILLE")
	print("%-5s %-7s %8s %8s %9s %8s %s" % ["acte", "famille", "victoires", "tours", "PV restants", "durée", "état"])
	for act in [1, 2, 3]:
		for family in FAMILIES:
			var row: Dictionary = aggregate[act][family]
			var avg_turns := float(row["turns"]) / float(maxi(1, row["attempts"]))
			var win_rate := 100.0 * float(row["wins"]) / float(maxi(1, row["attempts"]))
			print("%-5d %-7s %7.0f%% %8.1f %9.1f %5.0f-%3.0f min %s" % [
				act, family, win_rate, avg_turns, float(row["hp"]) / float(maxi(1, row["wins"])),
				avg_turns * SECONDS_PER_TURN / 60.0, avg_turns * SECONDS_PER_TURN * 1.6 / 60.0,
				"OK" if avg_turns <= 20.0 else "TROP LONG"])
		print("")

	print("PREMIER COMBAT")
	var tutorial := ContentDB.enemy("drone_premier")
	for family in FAMILIES:
		var result := _run_matchup(family, "drone_premier", 1)
		var avg_turns := float(result["turns"]) / float(maxi(1, result["attempts"]))
		print("  %-7s victoires=%d/%d tours=%.1f cible=%s %s" % [
			family, result["wins"], result["attempts"], avg_turns,
			_target_for_tier("tutorial"), _verdict(avg_turns, "tutorial")])

	print("")
	print("PLAFOND : tour maximal moyen observé = %d (%s) → %s" % [
		max_turn, max_label, "OK (<= 20)" if max_turn <= 20 else "À RÉDUIRE"])
	get_tree().quit()

func _run_matchup(family: String, enemy_id: String, act: int) -> Dictionary:
	var wins := 0
	var turns := 0
	var hp_left := 0
	for seed_value in range(1, SEEDS + 1):
		var run := RunState.new()
		run.start_run(family, seed_value * 137 + 11)
		var deck := _deck_for_act(family, act)
		var enemy := ContentDB.enemy(enemy_id).duplicate(true)
		var combat := CombatState.new()
		combat.setup(deck, enemy, PLAYER_HP, PLAYER_HP, seed_value, run.combat_profile())
		var won := _auto_play(combat)
		turns += combat.turn
		if won:
			wins += 1
			hp_left += combat.player_hp
	return { "wins": wins, "attempts": SEEDS, "turns": turns, "hp": hp_left }

## Simulated run progression: starters are upgraded over the acts.
func _deck_for_act(family: String, act: int) -> Array:
	var starter: Array = RunState.STARTERS[family]
	var upgraded := 0 if act <= 1 else (10 if act == 2 else 20)
	var deck: Array = []
	for index in range(starter.size()):
		var card_id := str(starter[index])
		deck.append(card_id + CardDB.UPGRADE_SUFFIX if index < upgraded else card_id)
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

## Greedy but coherent: deploy first, use removal before racing, attack a
## killable Model, otherwise hit the enemy operator.
func _auto_play(combat: CombatState) -> bool:
	var guard := 0
	while not combat.ended and guard < 80:
		guard += 1
		var played := true
		while played and not combat.ended:
			played = false
			# Development first.
			for inst in combat.hand.duplicate():
				if combat.ended:
					break
				if not (inst.is_model() or inst.is_upgrade()):
					continue
				if not combat.can_play(inst):
					continue
				var target = combat.board[0] if inst.is_upgrade() and not combat.board.is_empty() else null
				combat.play_card(inst, target)
				played = true
		# Then tactics, with sensible targeting.
		played = true
		while played and not combat.ended:
			played = false
			for inst in combat.hand.duplicate():
				if combat.ended:
					break
				if inst.is_model() or inst.is_upgrade() or not combat.can_play(inst):
					continue
				combat.play_card(inst, _tactic_target(combat, inst))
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

func _tactic_target(combat: CombatState, inst: CardInstance):
	var scope := combat.target_scope_for(inst)
	match scope:
		"friendly_model":
			return combat.board[0] if not combat.board.is_empty() else null
		"enemy_model", "enemy_model_or_operator":
			if combat.enemy_board.is_empty():
				return &"enemy_operator"
			var best = combat.enemy_board[0]
			for model in combat.enemy_board:
				if model.attack > best.attack:
					best = model
			return best
		"any_model":
			if not combat.enemy_board.is_empty():
				return combat.enemy_board[0]
			return combat.board[0] if not combat.board.is_empty() else null
	return null

func _attack_best(combat: CombatState, model) -> void:
	var best_index := -1
	var best_score := -9999.0
	for index in range(combat.enemy_board.size()):
		var target = combat.enemy_board[index]
		var retaliation: int = target.attack + (CombatState.RIPOSTE_DAMAGE if target.has_keyword("riposte") else 0)
		var score := float(target.attack) * 2.0 - float(target.health)
		if model.attack >= target.health:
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
