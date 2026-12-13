extends Node

## Balance probe for the redesigned card combat.
##
## The deckbuilder lives entirely in Act I: one long ascent through the
## flooded quarters. This probe replays that ascent for the four player
## archetypes:
##
## - ouverture (floor 1): the tutorial drone, starter deck untouched;
## - quartiers (floors 2-9): the regulars of the low quarters, starter;
## - delegation (floors 10-12): the towers' enforcers join the pool,
##   starter + 6 upgrades;
## - pression (floors 13-14): the elite farm node, starter + 10 upgrades;
## - refuge (floor 15): the Sycophante as the closing boss, starter + 16.
##
## Upgrades simulate the card picks and forge stops a real run makes. This
## is a probe, not a perfect player: use it to catch runaway pacing and
## unreadable damage spikes, then confirm in game.

const FAMILIES := ["dense", "moe", "latent", "gofai"]
const SEEDS := 8
const SECONDS_PER_TURN := 25.0
const PLAYER_HP := 50

## One stage per stretch of the Act I map. `upgrades` approximates the
## collection growth across that stretch (rewards + forge).
const STAGES := [
	{ "id": "ouverture", "label": "couches 2-6 · rampe", "enemy": "drone_federation", "upgrades": 0 },
	{ "id": "quartiers", "label": "couches 7-9 · quartiers", "enemy": "moderateur", "upgrades": 3 },
	{ "id": "quartiers", "label": "couches 7-9 · quartiers", "enemy": "ver_donnees", "upgrades": 3 },
	{ "id": "delegation", "label": "couches 10-12 · délégation", "enemy": "agent_autonome", "upgrades": 6 },
	{ "id": "delegation", "label": "couches 10-12 · délégation", "enemy": "benchmarkeur", "upgrades": 6 },
	{ "id": "pression", "label": "couches 13-14 · pression (élite)", "enemy": "ferme_calcul", "upgrades": 10 },
	{ "id": "refuge", "label": "couche 15 · boss du refuge", "enemy": "sycophante", "upgrades": 16 },
]

const TIER_TARGETS := {
	"tutorial": [2, 4],
	"normal": [5, 11],
	"elite": [7, 14],
	# The closing boss may run into the anti-stall clock (surcharge au tour
	# 16): voulu, le plafond absolu reste 20 tours.
	"boss": [10, 17],
}

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	print("BALANCE ACTE I — %d combats par cellule, estimation %.0f s/tour, PV joueur %d" % [SEEDS, SECONDS_PER_TURN, PLAYER_HP])
	print("Cibles : normal 5-11 · élite 7-14 · boss 10-17 · plafond 20 tours")
	print("")

	var max_turn := 0
	var max_label := ""
	for stage in STAGES:
		var enemy: Dictionary = ContentDB.enemy(stage["enemy"])
		var tier := str(enemy.get("tier", "normal"))
		print("— %s · %s (%s, %d PV, deck %s) —" % [
			stage["label"], str(enemy.get("name", stage["enemy"])), tier,
			int(enemy.get("hp", 0)), int(stage["upgrades"])])
		for family in FAMILIES:
			var result := _run_matchup(family, stage["enemy"], int(stage["upgrades"]))
			var avg_turns := float(result["turns"]) / float(maxi(1, result["attempts"]))
			if avg_turns > float(max_turn):
				max_turn = int(ceil(avg_turns))
				max_label = "%s · %s · %s" % [stage["id"], stage["enemy"], family]
			print("  %-7s victoires=%2d/%2d tours=%5.1f  PV restants=%4.1f  cible=%s %s" % [
				family, result["wins"], result["attempts"], avg_turns,
				float(result["hp"]) / float(maxi(1, result["wins"])),
				_target_for_tier(tier), _verdict(avg_turns, tier)])
		print("")

	print("PREMIER COMBAT")
	var tutorial := ContentDB.enemy("drone_premier")
	for family in FAMILIES:
		var result := _run_matchup(family, "drone_premier", 0)
		var avg_turns := float(result["turns"]) / float(maxi(1, result["attempts"]))
		print("  %-7s victoires=%d/%d tours=%.1f cible=%s %s" % [
			family, result["wins"], result["attempts"], avg_turns,
			_target_for_tier("tutorial"), _verdict(avg_turns, "tutorial")])

	print("")
	print("PLAFOND : tour maximal moyen observé = %d (%s) → %s" % [
		max_turn, max_label, "OK (<= 20)" if max_turn <= 20 else "À RÉDUIRE"])
	get_tree().quit()

func _run_matchup(family: String, enemy_id: String, upgrades: int) -> Dictionary:
	var wins := 0
	var turns := 0
	var hp_left := 0
	for seed_value in range(1, SEEDS + 1):
		var run := RunState.new()
		run.start_run(family, seed_value * 137 + 11)
		var deck := _deck_with_upgrades(family, upgrades)
		var enemy := ContentDB.enemy(enemy_id).duplicate(true)
		var combat := CombatState.new()
		combat.setup(deck, enemy, PLAYER_HP, PLAYER_HP, seed_value, run.combat_profile())
		var won := _auto_play(combat)
		turns += combat.turn
		if won:
			wins += 1
			hp_left += combat.player_hp
	return { "wins": wins, "attempts": SEEDS, "turns": turns, "hp": hp_left }

## The long Act I grows the collection along the way: rewards, forge stops.
## Mechanical upgrades approximate those picks for the probe.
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
