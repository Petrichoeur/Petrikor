extends RefCounted

## Run layer tests: content, map connectivity, run state, save/load.

static func _reachable(map_data: Dictionary) -> Dictionary:
	var seen := {}
	var frontier: Array = []
	for node in map_data["rows"][0]:
		frontier.append(node["id"])
		seen[node["id"]] = true
	while not frontier.is_empty():
		var node_id: String = frontier.pop_back()
		var node := MapGenerator.node_by_id(map_data, node_id)
		for next_id in node.get("next", []):
			if not seen.has(next_id):
				seen[next_id] = true
				frontier.append(next_id)
	return seen

static func _total(map_data: Dictionary) -> int:
	var total := 0
	for row in map_data["rows"]:
		total += row.size()
	return total

static func _boss_id(map_data: Dictionary) -> String:
	for node in map_data["rows"][map_data["rows"].size() - 1]:
		if str(node.get("type", "")) == "boss":
			return str(node["id"])
	return ""

static func _can_reach_boss(map_data: Dictionary, start_id: String) -> bool:
	var boss_id := _boss_id(map_data)
	if boss_id.is_empty():
		return false
	var seen := {}
	var frontier: Array = [start_id]
	seen[start_id] = true
	while not frontier.is_empty():
		var node_id: String = frontier.pop_back()
		if node_id == boss_id:
			return true
		var node := MapGenerator.node_by_id(map_data, node_id)
		for next_id in node.get("next", []):
			if not seen.has(next_id):
				seen[next_id] = true
				frontier.append(next_id)
	return false

## Two edges cross when a node further left reaches a node further right than
## the edge of a node further right on the same layer.
static func _has_crossing(map_data: Dictionary) -> bool:
	for row_index in range(map_data["rows"].size() - 1):
		var edges: Array = []
		for node in map_data["rows"][row_index]:
			for next_id in node.get("next", []):
				var target := MapGenerator.node_by_id(map_data, str(next_id))
				if target.is_empty() or int(target["row"]) != row_index + 1:
					return true
				edges.append([int(node["col"]), int(target["col"])])
		for a in edges:
			for b in edges:
				if int(a[0]) < int(b[0]) and int(a[1]) > int(b[1]):
					return true
	return false

static func _incoming(map_data: Dictionary, row_index: int) -> Dictionary:
	var counts := {}
	for node in map_data["rows"][row_index]:
		counts[node["id"]] = 0
	if row_index == 0:
		return counts
	for node in map_data["rows"][row_index - 1]:
		for next_id in node.get("next", []):
			if counts.has(next_id):
				counts[next_id] = int(counts[next_id]) + 1
	return counts

static func _main_route_is_continuous(map_data: Dictionary) -> bool:
	var rows: Array = map_data["rows"]
	for row_index in range(rows.size() - 1):
		var main := {}
		for node in rows[row_index]:
			if int(node.get("role", -1)) == MapGenerator.MAIN_ROLE:
				main = node
				break
		if main.is_empty():
			return false
		if row_index == rows.size() - 2:
			continue
		var next_main := {}
		for node in rows[row_index + 1]:
			if int(node.get("role", -1)) == MapGenerator.MAIN_ROLE:
				next_main = node
				break
		if next_main.is_empty() or not main["next"].has(str(next_main["id"])):
			return false
	return true

static func _count(list: Array, card_id: String) -> int:
	var total := 0
	for raw_id in list:
		if str(raw_id) == card_id:
			total += 1
	return total

static func run(r: TestReporter) -> void:
	CardDB.load_file("res://data/cards.json")
	r.suite("Contenu")
	r.equal(ContentDB.load_enemies("res://data/enemies.json"), [], "ennemis valides")
	r.check(ContentDB.enemies.size() >= 10, "au moins 10 ennemis")
	r.equal(ContentDB.load_events("res://data/events.json"), [], "événements valides")
	r.check(ContentDB.events.size() >= 10, "au moins 10 événements")
	var story := ContentDB.load_story("res://data/story.json")
	r.check(story.has("intro"), "histoire : intro présente")
	r.check(story.get("acts", {}).has("2"), "histoire : acte II présent")
	r.check(story.get("endings", {}).size() >= 3, "histoire : trois fins")

	r.suite("Premier combat : drone d'ouverture")
	var tutorial := ContentDB.enemy("drone_premier")
	r.check(not tutorial.is_empty(), "drone_premier existe")
	r.check(int(tutorial.get("hp", 99)) <= 24, "drone_premier a des PV bas (<= 24)")
	var short_actions := true
	for action in tutorial.get("actions", []):
		if str(action.get("kind", "")) in ["summon", "defend"]:
			short_actions = false
		for effect in action.get("effects", []):
			if str(effect.get("op", "")) in ["summon", "shield", "heal", "stun"]:
				short_actions = false
	r.check(short_actions, "drone_premier n'a ni invocation ni défense qui étire le combat")
	var normal_pool: Array = ContentDB.enemies_for(1, "normal")
	var tutorial_in_pool := false
	for enemy in normal_pool:
		if str(enemy.get("id", "")) == "drone_premier":
			tutorial_in_pool = true
	r.check(not tutorial_in_pool, "drone_premier reste hors du pool aléatoire d'acte I")

	r.suite("Carte : structure de l'arbre")
	r.equal(MapGenerator.ROWS, 8, "huit couches par acte")
	var all_connected := true
	var deterministic := true
	var shape_ok := true
	var rows_ok := true
	var no_dead_end := true
	var convergent := true
	var branch_ok := true
	var main_route_ok := true
	var boss_path_ok := true
	var types_ok := true
	var direction_ok := true
	for act in [1, 2, 3]:
		for seed_value in range(1, 21):
			var map_data := MapGenerator.generate(act, GameRng.new(seed_value + act * 100))
			var rows: Array = map_data["rows"]
			if str(map_data.get("direction", "")) != ("descente" if act >= 3 else "ascension"):
				direction_ok = false
			if _reachable(map_data).size() != _total(map_data):
				all_connected = false

			# 8 layers: 2 entries, three lanes, then the single boss.
			if rows.size() != 8 or rows[7].size() != 1 or str(rows[7][0]["type"]) != "boss":
				rows_ok = false
			if rows[0].size() != 2:
				rows_ok = false
			for row_index in range(1, rows.size() - 1):
				if rows[row_index].size() != 3:
					rows_ok = false

			# A real braid: side nodes offer 2 exits, the centre offers 3, and
			# the last non-boss layer converges on the single boss.
			for row_index in range(rows.size()):
				var incoming := _incoming(map_data, row_index)
				for node in rows[row_index]:
					var exits: int = node.get("next", []).size()
					if row_index == rows.size() - 1:
						if exits != 0:
							shape_ok = false
					elif row_index == rows.size() - 2:
						if exits != 1:
							shape_ok = false
							branch_ok = false
					else:
						var pivot_has_three := row_index > 0 and row_index < rows.size() - 2 and int(node.get("role", 0)) == 1
						var min_exits := 3 if pivot_has_three else 2
						if exits < min_exits or exits > 3:
							shape_ok = false
							branch_ok = false
						for next_id in node.get("next", []):
							var target := MapGenerator.node_by_id(map_data, str(next_id))
							if target.is_empty() or int(target.get("row", -1)) != row_index + 1:
								branch_ok = false
					if row_index > 0 and int(incoming.get(node["id"], 0)) < 1:
						no_dead_end = false
					if not _can_reach_boss(map_data, str(node["id"])):
						no_dead_end = false
						convergent = false

			# Convergence: every entrance to the boss comes from the last layer,
			# and all those nodes point only at the boss.
			var boss_id := _boss_id(map_data)
			var last_row: Array = rows[rows.size() - 2]
			if last_row.size() < 2:
				convergent = false
			for node in last_row:
				if node.get("next", []) != [boss_id]:
					convergent = false
			if int(_incoming(map_data, rows.size() - 1).get(boss_id, 0)) != last_row.size():
				convergent = false

			if not _main_route_is_continuous(map_data):
				main_route_ok = false
			if not _can_reach_boss(map_data, str(rows[0][0]["id"])):
				boss_path_ok = false

			# The act always offers every special detour and known node types.
			var seen_types := {}
			var detours := {}
			for row in rows:
				for node in row:
					var node_type := str(node.get("type", ""))
					seen_types[node_type] = true
					if node_type in ["elite", "market", "rest", "forge"]:
						detours[node_type] = true
			if detours.size() < 4:
				types_ok = false
			for node_type in seen_types.keys():
				if not node_type in ["combat", "elite", "event", "market", "rest", "forge", "boss"]:
					types_ok = false

			var a := MapGenerator.generate(act, GameRng.new(777))
			var b := MapGenerator.generate(act, GameRng.new(777))
			if JSON.stringify(a) != JSON.stringify(b):
				deterministic = false

	r.check(all_connected, "tous les nœuds sont atteignables (20 seeds x 3 actes)")
	r.check(rows_ok, "8 couches, 3 voies, 2-3 choix par couche, un seul boss")
	r.check(shape_ok, "les sceaux latéraux offrent 2 sorties, le carrefour 3")
	r.check(no_dead_end, "aucun cul-de-sac, aucune entrée orpheline")
	r.check(convergent, "les branches convergent sur le Gardien")
	r.check(branch_ok, "chaque arête va vers la couche suivante, sans tout-à-tout")
	r.check(main_route_ok, "la route principale (rôle gauche) reste continue")
	r.check(boss_path_ok, "au moins un chemin mène de la première rangée au boss")
	r.check(types_ok, "types valides, quatre détours présents par acte")
	r.check(direction_ok, "sens constant : actes I-II ascension, acte III descente")
	r.check(deterministic, "même seed = même carte")

	r.suite("RunState : démarrage")
	for family in ["dense", "moe", "latent", "gofai"]:
		var run := RunState.new()
		run.start_run(family, 42)
		r.equal(run.deck.size(), 20, "%s : 20 cartes" % family)
		r.equal(run.collection.size(), 20, "%s : collection initiale = 20" % family)
		r.equal(run.collection, run.deck, "%s : collection initiale = deck" % family)
		r.equal(run.hp, RunState.START_HP, "%s : PV de départ" % family)
		r.equal(run.reachable.size(), 2, "%s : 2 embranchements" % family)

	r.suite("RunState : archétype verrouillé")
	for family in ["dense", "moe", "latent", "gofai"]:
		var locked := RunState.new()
		locked.start_run(family, 77)
		var bad_offers := []
		for card_id in locked.reward_cards(8, true):
			var offer_family := str(CardDB.get_card(card_id).get("family", "neutral"))
			if offer_family != family and offer_family != "neutral":
				bad_offers.append(card_id)
		r.equal(bad_offers, [], "%s : récompenses limitées à la famille + neutres" % family)
		var bad_pool := []
		for card_id in locked.family_card_pool(true):
			var pool_family := str(CardDB.get_card(card_id).get("family", "neutral"))
			if pool_family != family and pool_family != "neutral":
				bad_pool.append(card_id)
		r.equal(bad_pool, [], "%s : pool verrouillé" % family)

	var locked_effects := RunState.new()
	locked_effects.start_run("dense", 78)
	var deck_before: int = locked_effects.deck.size()
	var collection_before: int = locked_effects.collection.size()
	locked_effects.apply_effects({ "add_cards": ["latent_model_nocturne_40b", "gofai_upgrade_guardrail"] })
	r.equal(locked_effects.collection.size(), collection_before + 1, "événement : carte hors famille ignorée, neutre ajoutée à la collection")
	r.equal(locked_effects.deck.size(), deck_before, "événement : le deck actif ne change pas")

	r.suite("RunState : nœuds et effets")
	var run2 := RunState.new()
	run2.start_run("dense", 9)
	var node := run2.enter_node(str(run2.reachable[0]))
	r.equal(node.get("type", ""), "combat", "le premier nœud est un combat")
	run2.apply_effects({ "empreinte": 12, "emprise": 7, "flops": 50, "proof": 1, "add_cards": ["dense_tactic_requete"] })
	r.equal(run2.empreinte, 12, "Empreinte appliquée")
	r.equal(run2.flops, 130, "FLOPs appliqués")
	r.equal(run2.proofs, 1, "preuve appliquée")
	r.equal(run2.deck.size(), 20, "carte acquise : deck inchangé")
	r.equal(run2.collection.size(), 21, "carte ajoutée à la collection")

	r.suite("RunState : fins")
	r.check(not run2.can_unlock_stability(), "Stability verrouillée")
	run2.empreinte = 40
	run2.emprise = 40
	run2.proofs = 3
	r.check(run2.can_unlock_stability(), "Stability débloquée")
	r.equal(run2.resolve_ending("cogov"), "STABILITY", "fin Stability")
	r.equal(run2.resolve_ending("expansion"), "ECOLOGIC FAILURE", "fin écologique")
	r.equal(run2.resolve_ending("delegation"), "DOOMED BY AI", "fin dépendance")

	r.suite("Acte III : route selon les compteurs")
	var climb := RunState.new()
	climb.start_run("dense", 76)
	climb.act = 1
	climb.current_node_id = str(climb.map_data["rows"][MapGenerator.ROWS - 1][0]["id"])
	climb.complete_node()
	r.equal(climb.act, 2, "le boss de l'acte I ouvre l'acte II")
	r.equal(str(climb.map_data.get("direction", "")), "ascension", "l'acte II monte encore")
	r.equal(climb.current_node_id, "", "l'acte II repart d'une entrée neuve")
	r.check(not climb.reachable.is_empty() and str(climb.reachable[0]).begins_with("a2_r0_"), "l'entrée de l'acte II est la couche 1")

	var calm := RunState.new()
	calm.start_run("dense", 77)
	calm.act = 2
	calm.empreinte = 20
	calm.emprise = 20
	calm.current_node_id = str(calm.map_data["rows"][MapGenerator.ROWS - 1][0]["id"])
	calm.complete_node()
	r.equal(calm.act, 3, "le boss de l'acte II ouvre l'acte III")
	r.equal(calm.route, "cohabitation", "compteurs bas = cohabitation")
	r.equal(str(calm.map_data.get("direction", "")), "descente", "l'acte III descend dans le Noyau")
	r.check(not calm.reachable.is_empty() and str(calm.reachable[0]).begins_with("a3_r0_"), "l'entrée de l'acte III est la couche 1")

	var burned := RunState.new()
	burned.start_run("dense", 78)
	burned.act = 2
	burned.empreinte = 80
	burned.emprise = 20
	burned.current_node_id = str(burned.map_data["rows"][MapGenerator.ROWS - 1][0]["id"])
	burned.complete_node()
	r.equal(burned.route, "apocalypse", "empreinte haute = apocalypse")

	r.suite("Collection, deck builder et améliorations")
	var builder := RunState.new()
	builder.start_run("dense", 55)
	r.equal(builder.collection.size(), 20, "collection de départ = 20")
	r.check(builder.add_card_to_collection("dense_tactic_requete"), "récompense ajoutée à la collection")
	r.equal(builder.deck.size(), 20, "récompense : deck actif toujours à 20")
	r.equal(builder.collection.size(), 21, "collection agrandie")
	var short_deck: Array = builder.deck.duplicate()
	short_deck.resize(19)
	r.check(not builder.set_deck(short_deck), "deck builder refuse 19 cartes")
	var rebuilt: Array = builder.deck.duplicate()
	rebuilt.remove_at(0)
	rebuilt.append("dense_tactic_requete")
	r.check(builder.set_deck(rebuilt), "deck builder confirme 20 cartes possédées")
	r.equal(builder.deck.size(), 20, "deck confirmé à 20")
	r.check(builder.deck.has("dense_tactic_requete"), "la nouvelle carte peut entrer dans le deck")
	var bogus: Array = []
	for _i in range(20):
		bogus.append("dense_model_monolithe_1_8t")
	r.check(not builder.set_deck(bogus), "deck builder refuse des copies non possédées")

	var upgraded_run := RunState.new()
	upgraded_run.start_run("dense", 56)
	var upgraded_id := "dense_model_kren_8_4_8b"
	var deck_before_upgrade: int = upgraded_run.deck.size()
	r.check(upgraded_run.upgrade_card(upgraded_id), "une copie est améliorée")
	r.equal(upgraded_run.deck.size(), deck_before_upgrade, "améliorer ne change pas la taille du deck")
	r.equal(_count(upgraded_run.collection, upgraded_id + "+"), 1, "la collection contient la version +")
	r.equal(_count(upgraded_run.deck, upgraded_id + "+"), 1, "le deck contient la version +")
	r.check(not upgraded_run.upgrade_card(upgraded_id + "+"), "refus d'améliorer une carte déjà +")
	r.check(not upgraded_run.upgrade_card(upgraded_id), "refus de ré-améliorer la même copie")

	var boosted := CardInstance.create(upgraded_id + "+")
	r.check(boosted.upgraded, "CardInstance marque upgraded")
	r.equal(boosted.card_id, upgraded_id, "ArtDB reçoit l'id de base")
	r.equal(boosted.attack(), 5, "upgrade catalogue : ATQ absolue")
	r.equal(boosted.health(), 2, "upgrade catalogue : VIE absolue")
	r.equal(boosted.name(), "Kren 8.4 8B+", "upgrade catalogue : nom")
	r.check(boosted.text().contains("1 dégât"), "upgrade catalogue : texte")
	r.check(CardDB.has_card(upgraded_id + "+"), "CardDB accepte le suffixe +")
	r.equal(str(CardDB.get_card(upgraded_id + "+").get("base_id", "")), upgraded_id, "get_card fusionne la base")

	# Enemy models have no catalogue upgrade: the generic fallback still
	# produces a usable + variant.
	var fallback := CardInstance.create("enemy_drone+")
	var fallback_attack := int(CardDB.get_card("enemy_drone").get("attack", 0))
	var fallback_health := int(CardDB.get_card("enemy_drone").get("health", 0))
	r.check(fallback.upgraded, "fallback : CardInstance marque upgraded")
	r.equal(fallback.attack(), fallback_attack + 1, "fallback : +1 ATQ")
	r.equal(fallback.health(), fallback_health + 1, "fallback : +1 VIE")
	r.check(fallback.text().ends_with("Améliorée."), "fallback : texte amélioré")

	# A catalogue definition overrides the generic fallback and its absolute
	# stats/text/effects are applied.
	var upgrade_path := "user://test_card_upgrades.json"
	var upgrade_file := FileAccess.open(upgrade_path, FileAccess.WRITE)
	if upgrade_file != null:
		upgrade_file.store_string(JSON.stringify({
			"upgrades": [{
				"id": "dense_tactic_requete",
				"upgrade_name": "Requête affûtée",
				"text": "4 dégâts à un Modèle ennemi ou à l'adversaire.",
				"cost": { "resource": "gpu", "amount": 2 },
				"attack": 0,
				"health": 0,
				"effects": [{ "op": "damage", "amount": 4, "target": "enemy_model_or_operator" }],
			}],
		}))
		upgrade_file.close()
	CardDB.load_upgrades(upgrade_path)
	var defined := CardInstance.create("dense_tactic_requete+")
	r.equal(defined.name(), "Requête affûtée", "upgrade : nom du catalogue")
	r.equal(defined.text(), "4 dégâts à un Modèle ennemi ou à l'adversaire.", "upgrade : texte du catalogue")
	r.equal(defined.cost_amount(), 2, "upgrade : coût du catalogue")
	r.equal(int(defined.data.get("effects", [{}])[0].get("amount", 0)), 4, "upgrade : effets du catalogue")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(upgrade_path))

	r.suite("Sauvegarde")
	var run3 := RunState.new()
	run3.start_run("gofai", 12345)
	run3.empreinte = 22
	run3.flops = 77
	run3.upgrade_card("gofai_model_heuristique_3b")
	run3.add_card_to_collection("dense_tactic_requete")
	var save_path := "user://test_petrikor_run.json"
	r.check(SaveManager.save_run(run3, save_path), "sauvegarde écrite")
	var loaded := SaveManager.load_run(save_path)
	r.not_null(loaded, "sauvegarde relue")
	if loaded != null:
		r.equal(loaded.family, "gofai", "famille conservée")
		r.equal(loaded.empreinte, 22, "Empreinte conservée")
		r.equal(loaded.flops, 77, "FLOPs conservés")
		r.equal(loaded.deck.size(), 20, "deck conservé")
		r.equal(loaded.collection.size(), 21, "collection conservée")
		r.check(loaded.collection.has("gofai_model_heuristique_3b+"), "upgrade conservée dans la collection")
		r.check(loaded.deck.has("gofai_model_heuristique_3b+"), "upgrade conservée dans le deck")
		r.check(CardInstance.create("gofai_model_heuristique_3b+").upgraded, "un id + se recharge en carte améliorée")
		r.equal(loaded.rng.get_state(), run3.rng.get_state(), "état RNG conservé")
	SaveManager.delete_run(save_path)
