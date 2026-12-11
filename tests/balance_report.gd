extends Node

## Balance probe: plays starter decks against act-1 enemies with a greedy
## policy and prints win rates, turns and an estimated match duration.
## The first six fights follow the layer ramp: 2-4, 3-5, 4-6, 5-7 and 6-9
## turns at roughly 25 seconds per turn. Act-I normals target 8-13 turns.
## EARLY_HP is the recommended ramp for the 1->6 GPU economy; scripts/main.gd
## must reuse the same table (that file is owned by the UI agent).

const MATCHUPS := ["drone_federation", "moderateur", "ver_donnees", "debranchee", "sycophante"]
const FAMILIES := ["dense", "moe", "latent", "gofai"]
const SEEDS := 8
const SECONDS_PER_TURN := 25.0
const EARLY_HP := { 1: 7, 2: 12, 3: 20, 4: 25, 5: 34, 6: 39 }
const EARLY_DAMAGE := { 1: 1.0, 2: 0.75, 3: 0.85, 4: 0.95, 5: 1.0, 6: 1.05 }
const EARLY_TARGETS := { 1: [2, 4], 2: [3, 5], 3: [4, 6], 4: [5, 7], 5: [6, 9], 6: [6, 9] }

## Optional sweep knobs: BALANCE_HP_MULT, BALANCE_DMG_MULT, BALANCE_START_HP.
func _hp_mult() -> float:
	return float(OS.get_environment("BALANCE_HP_MULT")) if not OS.get_environment("BALANCE_HP_MULT").is_empty() else 1.0

func _dmg_mult() -> float:
	return float(OS.get_environment("BALANCE_DMG_MULT")) if not OS.get_environment("BALANCE_DMG_MULT").is_empty() else 1.0

func _start_hp() -> int:
	return int(OS.get_environment("BALANCE_START_HP")) if not OS.get_environment("BALANCE_START_HP").is_empty() else 0

func _scaled_enemy(enemy_id: String) -> Dictionary:
	var enemy := ContentDB.enemy(enemy_id).duplicate(true)
	enemy["hp"] = maxi(1, roundi(float(enemy.get("hp", 30)) * _hp_mult()))
	for action in enemy.get("actions", []):
		for effect in action.get("effects", []):
			if effect.has("amount") and str(effect.get("op", "")) in ["damage", "damage_all", "heal", "shield"]:
				effect["amount"] = maxi(1, roundi(float(effect["amount"]) * _dmg_mult()))
	return enemy

## Mirrors main.gd's early-act-I curve. Fights 1 is the dedicated tutorial
## drone; fights 2-6 keep their identity but borrow the layer HP budget.
func _early_enemy(source: Dictionary, layer: int) -> Dictionary:
	var enemy := source.duplicate(true)
	if layer <= 1:
		if not ContentDB.enemy("drone_premier").is_empty():
			enemy = ContentDB.enemy("drone_premier").duplicate(true)
		return enemy
	var key := clampi(layer, 2, 6)
	enemy["hp"] = int(EARLY_HP[key])
	_scale_early_damage(enemy.get("actions", []), float(EARLY_DAMAGE[key]))
	return enemy

## Every act-I normal enemy is a possible draw for fights 2-6. Averaging the
## table over that pool gives the real difficulty of a layer, not one lucky
## or unlucky matchup.
func _early_sources(layer: int) -> Array:
	if layer <= 1:
		return [ContentDB.enemy("drone_premier")]
	var pool := ContentDB.enemies_for(1, "normal")
	return pool if not pool.is_empty() else [ContentDB.enemy("drone_federation")]

func _early_label(layer: int) -> String:
	if layer <= 1:
		return "drone_premier"
	return "pool acte I (%d)" % _early_sources(layer).size()

func _scale_early_damage(actions: Array, scale: float) -> void:
	for action in actions:
		for effect in action.get("effects", []):
			if str(effect.get("op", "")) in ["damage", "damage_all"] and effect.has("amount"):
				effect["amount"] = maxi(1, roundi(float(effect["amount"]) * scale))
			for key in ["then", "else"]:
				for nested in effect.get(key, []):
					if str(nested.get("op", "")) in ["damage", "damage_all"] and nested.has("amount"):
						nested["amount"] = maxi(1, roundi(float(nested["amount"]) * scale))

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	print("BALANCE - %d combats par ligne, estimation à %.0f s/tour (HP x%.2f, dégâts x%.2f, PV joueur %d)" % [
		SEEDS, SECONDS_PER_TURN, _hp_mult(), _dmg_mult(), _start_hp() if _start_hp() > 0 else RunState.START_HP])
	print("Rampe premiers combats proposée : %s (main.gd doit reprendre cette table)" % [str(EARLY_HP)])
	for family in FAMILIES:
		for enemy_id in MATCHUPS:
			var wins := 0
			var turns := 0
			var hp_left := 0
			for seed_value in range(1, SEEDS + 1):
				var run := RunState.new()
				run.start_run(family, seed_value * 137 + 11)
				if _start_hp() > 0:
					run.hp = _start_hp()
					run.max_hp = _start_hp()
				var enemy := _scaled_enemy(enemy_id)
				var combat := CombatState.new()
				combat.setup(run.deck, enemy, run.hp, run.max_hp, seed_value, run.combat_profile())
				var won := _auto_play(combat)
				turns += combat.turn
				if won:
					wins += 1
					hp_left += combat.player_hp
			var avg_turns := float(turns) / SEEDS
			print("%-7s vs %-18s victoires=%2d/%2d  tours=%.1f  duree=%3.0f-%3.0f min  PV=%.1f" % [
				family, enemy_id, wins, SEEDS, avg_turns,
				avg_turns * SECONDS_PER_TURN / 60.0, avg_turns * SECONDS_PER_TURN * 1.6 / 60.0,
				float(hp_left) / max(1, wins)])
	# First six fights: same layer curve as main.gd. Fights 2-6 average the
	# four act-I normal enemies, because any of them can be drawn.
	var early_turns := {}
	var early_hp := {}
	for family in FAMILIES:
		early_turns[family] = {}
		early_hp[family] = {}
		for layer in range(1, 7):
			var wins := 0
			var attempts := 0
			var turns := 0
			var hp_left := 0
			for source in _early_sources(layer):
				for seed_value in range(1, SEEDS + 1):
					var run := RunState.new()
					run.start_run(family, seed_value * 137 + 11)
					var combat := CombatState.new()
					combat.setup(run.deck, _early_enemy(source, layer), run.hp, run.max_hp, seed_value, run.combat_profile())
					var won := _auto_play(combat)
					attempts += 1
					turns += combat.turn
					if won:
						wins += 1
						hp_left += combat.player_hp
			early_turns[family][layer] = float(turns) / float(maxi(1, attempts))
			early_hp[family][layer] = float(hp_left) / float(maxi(1, wins))

	print("PREMIERS COMBATS - rampe acte I : PV fixés par couche, dégâts x0.75 -> x1.05")
	print("%-6s %-17s %6s %6s %6s %6s %6s %-8s %-7s %s" % [
		"combat", "ennemi", "dense", "moe", "latent", "gofai", "moy.", "durée", "cible", "état"])
	for layer in range(1, 7):
		var mean := 0.0
		for family in FAMILIES:
			mean += float(early_turns[family][layer])
		mean /= float(FAMILIES.size())
		var target: Array = EARLY_TARGETS[layer]
		var in_target: bool = mean >= float(target[0]) and mean <= float(target[1])
		print("%-6d %-17s %6.1f %6.1f %6.1f %6.1f %6.1f %-8s %-7s %s" % [
			layer, _early_label(layer),
			float(early_turns["dense"][layer]), float(early_turns["moe"][layer]),
			float(early_turns["latent"][layer]), float(early_turns["gofai"][layer]),
			mean, "%.0f-%.0f min" % [mean * SECONDS_PER_TURN / 60.0, mean * SECONDS_PER_TURN * 1.6 / 60.0],
			"%d-%d" % [target[0], target[1]], "OK" if in_target else "HORS CIBLE"])

	print("PV RESTANTS (moyenne des victoires)")
	print("%-6s %6s %6s %6s %6s" % ["combat", "dense", "moe", "latent", "gofai"])
	for layer in range(1, 7):
		print("%-6d %6.1f %6.1f %6.1f %6.1f" % [
			layer, float(early_hp["dense"][layer]), float(early_hp["moe"][layer]),
			float(early_hp["latent"][layer]), float(early_hp["gofai"][layer])])

	for family in FAMILIES:
		var monotone := true
		for layer in range(2, 7):
			if float(early_turns[family][layer]) + 0.05 < float(early_turns[family][layer - 1]):
				monotone = false
		print("  %-7s monotonie : %s" % [family, "OK" if monotone else "NON MONOTONE"])
	get_tree().quit()

func _auto_play(combat: CombatState) -> bool:
	var guard := 0
	while not combat.ended and guard < 300:
		guard += 1
		var played := true
		while played and not combat.ended:
			played = false
			for inst in combat.hand.duplicate():
				if not combat.can_play(inst):
					continue
				var target = null
				if inst.is_upgrade() and not combat.board.is_empty():
					target = combat.board[0]
				combat.play_card(inst, target)
				played = true
		for model in combat.board:
			if combat.ended:
				break
			if not model.can_attack or model.attack <= 0:
				continue
			var guards := combat.enemy_guards()
			if not guards.is_empty():
				var index := combat.enemy_board.find(guards[0])
				combat.attack_with(model, "model", index)
			elif not combat.enemy_board.is_empty():
				combat.attack_with(model, "model", 0)
			else:
				combat.attack_with(model, "operator")
		if not combat.ended:
			combat.end_player_turn()
	return combat.player_won
