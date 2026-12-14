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

## The map must feel like a wide expedition, not a grid: many distinct x values
## and seeded vertical drift on the interior layers.
static func _organic_layout(map_data: Dictionary) -> bool:
	var xs := {}
	var jittered := 0
	for row in map_data["rows"]:
		for node in row:
			xs[int(round(float(node.get("x", 0.5)) * 1000.0))] = true
			if absf(float(node.get("y_jitter", 0.0))) > 0.0:
				jittered += 1
	return xs.size() >= 8 and jittered >= 6

## One golden audit trunk crosses every layer, from the combat entrance to the
## Gardien, and always follows a real edge.
static func _main_route_ok(map_data: Dictionary) -> bool:
	var rows: Array = map_data["rows"]
	var current: Dictionary = rows[0][0]
	if not bool(current.get("main", false)):
		return false
	for _row in range(rows.size() - 1):
		var next_id := str(current.get("main_next", ""))
		if next_id.is_empty() or not current.get("next", []).has(next_id):
			return false
		var target := MapGenerator.node_by_id(map_data, next_id)
		if target.is_empty() or not bool(target.get("main", false)):
			return false
		current = target
	return str(current.get("type", "")) == "boss"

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
	r.equal(ContentDB.load_decision_trees("res://data/decision_trees.json"), [], "arbres préfabriqués valides")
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

	r.suite("Arbres de décision préfabriqués")
	r.equal(ContentDB.trees.size(), 10, "dix arbres préfabriqués, aucun tirage à la volée")
	var trees_ok := true
	for id in ContentDB.trees.keys():
		var data: Dictionary = ContentDB.trees[id]
		var steps: Dictionary = data.get("steps", {})
		var first: Array = steps.get("s1", {}).get("choices", [])
		if first.size() != 2:
			trees_ok = false
			continue
		for a in first:
			var second: Array = steps.get(str(a.get("next", "")), {}).get("choices", [])
			if second.size() != 2:
				trees_ok = false
			for b in second:
				if (a.get("effects", []) as Array).is_empty() and (b.get("effects", []) as Array).is_empty():
					trees_ok = false
	r.check(trees_ok, "chaque arbre a deux étages de deux choix aboutissant à une feuille")

	r.suite("Carte : structure de l'arbre")
	r.equal(MapGenerator.rows_for(1), 20, "vingt couches en acte I")
	r.equal(MapGenerator.rows_for(2), 10, "dix couches en actes II-III")
	var all_connected := true
	var deterministic := true
	var rows_ok := true
	var exits_ok := true
	var branch_ok := true
	var no_dead_end := true
	var convergent := true
	var entries_ok := true
	var boss_path_ok := true
	var types_ok := true
	var forks_ok := true
	var mergers_ok := true
	var direction_ok := true
	var total_ok := true
	var distribution_ok := true
	var organic_ok := true
	var main_route_ok := true
	var entries_central_ok := true
	var early_fork_ok := true
	for act in [1, 2, 3]:
		var exp_rows := MapGenerator.rows_for(act)
		var exp_total := 44 if act == 1 else 23
		for seed_value in range(1, 21):
			var map_data := MapGenerator.generate(act, GameRng.new(seed_value + act * 100))
			var rows: Array = map_data["rows"]
			if str(map_data.get("direction", "")) != ("descente" if act >= 3 else "ascension"):
				direction_ok = false
			if _reachable(map_data).size() != _total(map_data):
				all_connected = false
			if _total(map_data) != exp_total:
				total_ok = false
			if rows.size() != exp_rows:
				rows_ok = false
			if str(rows[rows.size() - 1][0].get("type", "")) != "boss":
				rows_ok = false

			# 2 to 4 seals per layer, one boss, at most one pinch gate of a
			# single seal mid-route (a door, not a rail).
			var gate_rows := 0
			for row_index in range(rows.size()):
				if row_index == rows.size() - 1:
					if rows[row_index].size() != 1:
						rows_ok = false
				elif rows[row_index].size() == 1:
					if row_index <= 1 or row_index >= rows.size() - 2:
						rows_ok = false
					else:
						gate_rows += 1
				elif rows[row_index].size() < 2 or rows[row_index].size() > 4:
					rows_ok = false
			if gate_rows > 1:
				rows_ok = false

			var combat_count := 0
			var event_count := 0
			var elite_count := 0
			var rest_count := 0
			var forge_count := 0
			var market_count := 0
			var non_boss := 0
			var split_count := 0
			for row_index in range(rows.size()):
				var incoming := _incoming(map_data, row_index)
				var merge := 0
				for node in rows[row_index]:
					var exits: int = node.get("next", []).size()
					if row_index == rows.size() - 1:
						if exits != 0:
							exits_ok = false
					elif row_index == rows.size() - 2:
						if exits != 1:
							exits_ok = false
					else:
						if exits < 1 or exits > 2:
							exits_ok = false
						if exits == 2:
							split_count += 1
					if row_index <= 1 and exits >= 2:
						early_fork_ok = true
					if row_index > 0 and int(incoming.get(node["id"], 0)) < 1:
						no_dead_end = false
					if int(incoming.get(node["id"], 0)) >= 2:
						merge += 1
					var node_type := str(node.get("type", ""))
					if node_type == "combat":
						combat_count += 1
					elif node_type == "event":
						event_count += 1
					elif node_type == "elite":
						elite_count += 1
					elif node_type == "rest":
						rest_count += 1
					elif node_type == "forge":
						forge_count += 1
					elif node_type == "market":
						market_count += 1
					if node_type != "boss":
						non_boss += 1
					for next_id in node.get("next", []):
						var target := MapGenerator.node_by_id(map_data, str(next_id))
						if target.is_empty() or int(target.get("row", -1)) != row_index + 1:
							branch_ok = false
				if row_index > 1 and row_index < rows.size() - 2 and merge > 0:
					mergers_ok = true
				if not _can_reach_boss(map_data, str(rows[row_index][0]["id"])):
					boss_path_ok = false
				for node in rows[row_index]:
					if not _can_reach_boss(map_data, str(node["id"])):
						no_dead_end = false
						convergent = false
			var max_splits := 8 if act == 1 else 5
			if split_count >= 3 and split_count <= max_splits:
				forks_ok = true
			elif split_count > max_splits:
				branch_ok = false

			# Convergence: the two gateways both point only at the boss, and
			# the boss receives exactly one edge from each gateway.
			var boss_id := _boss_id(map_data)
			var last_row: Array = rows[rows.size() - 2]
			if last_row.size() != 2:
				convergent = false
			for node in last_row:
				if node.get("next", []) != [boss_id]:
					convergent = false
			if int(_incoming(map_data, rows.size() - 1).get(boss_id, 0)) != last_row.size():
				convergent = false

			# Both entrances are adjacent and centred at the bottom; the first
			# fork is visible by layer 3.
			if str(rows[0][0]["type"]) != "combat" or str(rows[0][1]["type"]) != "event":
				entries_ok = false
			var entry_x0 := float(rows[0][0].get("x", 1.0))
			var entry_x1 := float(rows[0][1].get("x", 0.0))
			if absf(entry_x0 - 0.5) > 0.18 or absf(entry_x1 - 0.5) > 0.18:
				entries_central_ok = false
			if absf(entry_x0 - entry_x1) > 0.28:
				entries_central_ok = false

			# The act always offers every special detour, but combat dominates.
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
			var exp_market := 3 if act == 1 else 1
			if market_count != exp_market:
				distribution_ok = false
			if elite_count < 2 or rest_count < 2 or forge_count < 1:
				distribution_ok = false
			if event_count < 3:
				distribution_ok = false
			var min_combat := 18 if act == 1 else 10
			var max_combat := 23 if act == 1 else 11
			if combat_count < min_combat or combat_count > max_combat:
				distribution_ok = false
			var ratio := float(combat_count) / float(max(1, non_boss))
			if ratio < 0.44 or ratio > 0.65:
				distribution_ok = false
			if not _organic_layout(map_data):
				organic_ok = false
			if not _main_route_ok(map_data):
				main_route_ok = false

			var a := MapGenerator.generate(act, GameRng.new(777))
			var b := MapGenerator.generate(act, GameRng.new(777))
			if JSON.stringify(a) != JSON.stringify(b):
				deterministic = false

	r.check(all_connected, "tous les nœuds sont atteignables (20 seeds x 3 actes)")
	r.check(total_ok, "nœuds attendus : deux entrées centrales, deux portes, un boss")
	r.check(rows_ok, "10 couches, 2–4 sceaux par couche, un seul Gardien")
	r.check(exits_ok, "chaque nœud a 1 ou 2 sorties, les portes convergent sur le boss")
	r.check(branch_ok, "les embranchements restent rares, sans tout-à-tout")
	r.check(forks_ok, "3 à 5 vrais carrefours à deux voies par acte")
	r.check(mergers_ok, "les branches se rejoignent avant les portes finales")
	r.check(no_dead_end, "aucun cul-de-sac, aucune entrée orpheline")
	r.check(convergent, "les deux portes finales convergent sur le Gardien")
	r.check(entries_ok, "entrée = combat puis événement")
	r.check(entries_central_ok, "les deux entrées sont adjacentes et centrées")
	r.check(early_fork_ok, "premier embranchement visible dès la couche 2")
	r.check(boss_path_ok, "au moins un chemin mène de l'entrée au boss")
	r.check(types_ok, "types valides, quatre détours présents par acte")
	r.check(distribution_ok, "≈45–55 % de combats, plus d'événements, repos, élites et marchés")
	r.check(organic_ok, "positions larges, x variés et dérive verticale")
	r.check(main_route_ok, "un tronc principal continu de l'entrée au Gardien")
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

	r.suite("Hub : événements et rareté garantie")
	# Les événements ne proposent plus que des cartes universelles : aucune
	# architecture ne peut payer pour une carte silencieusement refusée.
	for event in ContentDB.events:
		for choice in event.get("choices", []):
			for card_id in choice.get("effects", {}).get("add_cards", []):
				var runtime_family := str(CardDB.get_card(str(card_id)).get("family", "neutral"))
				r.equal(runtime_family, "neutral", "événement %s : carte %s universelle" % [str(event.get("id", "?")), str(card_id)])
	# Le refus éventuel remonte à l'appelant au lieu d'être muet.
	var refuse_run := RunState.new()
	refuse_run.start_run("dense", 79)
	var refused: Array = refuse_run.apply_effects({ "add_cards": ["latent_model_nocturne_40b", "dense_tactic_cache"] })
	r.equal(refused, ["latent_model_nocturne_40b"], "événement : refus signalé à l'appelant")
	r.equal(refuse_run.collection.size(), 21, "événement : seule la carte autorisée entre")
	# Élites et Gardiens promettent une carte rare : l'offre la garantit.
	for family in ["dense", "moe", "latent", "gofai"]:
		var elite_run := RunState.new()
		elite_run.start_run(family, 512)
		for _attempt in range(12):
			var offers := elite_run.reward_cards(3, true, true)
			var rare_count := 0
			for card_id in offers:
				if str(CardDB.get_card(str(card_id)).get("rarity", "common")) == "rare":
					rare_count += 1
			r.check(rare_count >= 1, "%s : récompense d'élite avec carte rare garantie" % family)
			for card_id in offers:
				var offer_family := str(CardDB.get_card(str(card_id)).get("family", "neutral"))
				r.check(offer_family == family or offer_family == "neutral", "%s : offre %s dans la famille" % [family, str(card_id)])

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
	climb.current_node_id = str(climb.map_data["rows"][MapGenerator.boss_row_for(1)][0]["id"])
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
	calm.current_node_id = str(calm.map_data["rows"][MapGenerator.boss_row_for(1)][0]["id"])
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
	burned.current_node_id = str(burned.map_data["rows"][MapGenerator.boss_row_for(1)][0]["id"])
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
	var req_index := rebuilt.find("dense_tactic_requete")
	if req_index >= 0:
		rebuilt.remove_at(req_index)
	rebuilt.append("dense_tactic_requete")
	r.check(builder.set_deck(rebuilt), "deck builder confirme 20 cartes possédées (2 copies max)")
	r.equal(builder.deck.size(), 20, "deck confirmé à 20")
	r.check(builder.deck.has("dense_tactic_requete"), "la nouvelle carte peut entrer dans le deck")
	var triple: Array = rebuilt.duplicate()
	triple.append("dense_tactic_requete")
	r.check(not builder.set_deck(triple), "deck builder refuse plus de deux copies d'une même carte")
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
	run3.record_act_score("moto_transition", { "sync_pct": 88, "sync_ratio": 0.8834, "validated_elements": 144, "total_elements": 163 })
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
		r.equal(int(loaded.act_scores.get("moto_transition", {}).get("sync_pct", -1)), 88, "score moto conservé dans la sauvegarde")
		r.equal(loaded.rng.get_state(), run3.rng.get_state(), "état RNG conservé")
	SaveManager.delete_run(save_path)

	r.suite("Synchronisation moto (prorata strict)")
	r.equal(MotoTransitionView.compute_sync_pct(163, 163), 100, "100 % uniquement si tous les éléments sont réussis")
	r.equal(MotoTransitionView.compute_sync_pct(162, 163), 99, "1 élément manqué => strictement inférieur à 100 %")
	r.equal(MotoTransitionView.compute_sync_pct(999, 1000), 99, "aucun arrondi à 100 % sans sans-faute")
	r.equal(MotoTransitionView.compute_sync_pct(81, 163), 50, "prorata intermédiaire exact")
	r.equal(MotoTransitionView.compute_sync_pct(0, 163), 0, "0 élément réussi => 0 %")
	r.equal(MotoTransitionView.compute_sync_ratio(163, 163), 1.0, "ratio 1.0 sur sans-faute")
	r.check(MotoTransitionView.compute_sync_ratio(162, 163) < 1.0, "ratio strictement < 1.0 si un élément manqué")

	r.suite("Mixture of Experts : précision rythmique & config")
	r.equal(MoeRhythmView.compute_accuracy(10, 0, 10), 100.0, "100% si tous les tirs sont PERFECT")
	r.equal(MoeRhythmView.compute_accuracy(0, 10, 10), 65.0, "65% si tous les tirs sont GOOD")
	r.equal(MoeRhythmView.compute_accuracy(0, 0, 10), 0.0, "0% si tous les tirs sont OFF-BEAT")
	r.check(FileAccess.file_exists("res://moe/moe_config.json"), "moe/moe_config.json présent")
	var moe_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://moe/moe_config.json"))
	r.check(moe_cfg is Dictionary and moe_cfg.has("BPM_TIMELINE") and moe_cfg.has("LYRICS_TIMELINE") and moe_cfg.has("WAVE_SCRIPT") and moe_cfg.has("AUDIO_OFFSET_MS"), "config moe contient les 4 tables attendues")

	r.suite("Mixture of Experts : grille de beats & paroles")
	var moe_tel = JSON.parse_string(FileAccess.get_file_as_string("res://data/mixofexpert_audio.json"))
	r.check(moe_tel is Dictionary, "télémétrie moe présente")
	if moe_tel is Dictionary:
		var tele: Dictionary = moe_tel
		var beats: Array = tele.get("beat_times", [])
		r.equal(beats.size(), 238, "grille complète de 238 beats")
		var min_gap := 999.0
		var max_gap := 0.0
		for i in range(1, beats.size()):
			var gap := float(beats[i]) - float(beats[i - 1])
			min_gap = minf(min_gap, gap)
			max_gap = maxf(max_gap, gap)
		r.check(min_gap > 0.55 and max_gap < 0.58, "aucun beat manquant ni doublé")
		r.check(absf(float(beats[0]) - 14.4326) < 0.02, "phase de grille calée sur la beatmap Mapperatorinator")
		var notes: Array = tele.get("note_chart", [])
		r.check(notes.size() >= 270, "chart complet multi-stems (>= 270 notes)")
		var lane_counts := [0, 0, 0, 0]
		var pitched := true
		var bad_double_jump := false
		var hazard_count := 0
		var prev_target_lane := -1
		var prev_target_end := -9.0
		for ni in range(notes.size()):
			var note_v: Variant = notes[ni]
			if note_v is Dictionary:
				var kind_s := str(note_v.get("kind", "tap"))
				var li := clampi(int(note_v.get("lane", 0)), 0, 3)
				if not note_v.has("pitch") or int(note_v["pitch"]) < 0 or int(note_v["pitch"]) > 35:
					pitched = false
				if kind_s == "hazard":
					hazard_count += 1
				else:
					lane_counts[li] += 1
					if prev_target_lane >= 0:
						var dt_n := float(note_v.get("t", 0.0)) - prev_target_end
						if absf(li - prev_target_lane) > 1 and dt_n < 0.54:
							bad_double_jump = true
					prev_target_lane = li
					prev_target_end = float(note_v.get("t_end", note_v.get("t", 0.0)))
		r.check(pitched, "toutes les notes portent une hauteur 0..35")
		r.check(hazard_count >= 5, "présence de hazards d'esquive Boss synchronisés (>= 5)")
		r.check(not bad_double_jump, "aucun saut de 2 colonnes sous 0,54 s (jouable au pad/flèches)")
		r.check(lane_counts[0] >= 40 and lane_counts[1] >= 40 and lane_counts[2] >= 40 and lane_counts[3] >= 40, "les 4 colonnes restent équilibrées")

	var lyric_cues: Array = []
	if moe_cfg is Dictionary:
		lyric_cues = (moe_cfg as Dictionary).get("LYRICS_TIMELINE", [])
	var cue_late := MoeRhythmView.pick_active_lyric_cue(lyric_cues, 120.4)
	r.check(not cue_late.is_empty(), "une cue est active à 120,4 s")
	if not cue_late.is_empty():
		r.equal(str(cue_late.get("section", "")), "FINAL CHORUS", "la dernière cue finale gagne sur la cue chevauchante")
		var lyric_words := ""
		for word_v in cue_late.get("words", []):
			if word_v is Dictionary:
				lyric_words += " " + str(word_v.get("w", ""))
		r.check(lyric_words.contains("FAKE") and lyric_words.contains("GODS"), "NO FAKE GODS left to OWN est bien disponible")
	var cue_old := MoeRhythmView.pick_active_lyric_cue(lyric_cues, 116.5)
	r.check(not cue_old.is_empty() and absf(float(cue_old.get("t_start", 0.0)) - 113.4) < 0.01, "la cue STAND ALONE reste active à 116,5 s")

	var moe_presets := {
		"auditeur": MoeRhythmView.resolve_preset({}, "auditeur"),
		"confort": MoeRhythmView.resolve_preset({}, "confort"),
	}
	r.equal(int(moe_presets["auditeur"].get("max_hp", 0)), 8, "preset Auditeur calibré : 8 PV")
	r.equal(int(moe_presets["confort"].get("max_hp", 0)), 12, "preset Confort calibré : 12 PV")
	r.equal(float(moe_presets["auditeur"].get("drop_chance", 1.0)), 0.0, "aucun bonus consommable descendant")
	r.check(not bool(moe_presets["confort"].get("rank_s", true)), "le rang S reste réservé à Auditeur")
	r.check(is_equal_approx(MoeRhythmView.lead_for_timeline([], 0.0, 1.44), 1.44), "lead de secours")

