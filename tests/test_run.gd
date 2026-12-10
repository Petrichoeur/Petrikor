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

static func run(r: TestReporter) -> void:
	r.suite("Contenu")
	r.equal(ContentDB.load_enemies("res://data/enemies.json"), [], "ennemis valides")
	r.check(ContentDB.enemies.size() >= 10, "au moins 10 ennemis")
	r.equal(ContentDB.load_events("res://data/events.json"), [], "événements valides")
	r.check(ContentDB.events.size() >= 10, "au moins 10 événements")
	var story := ContentDB.load_story("res://data/story.json")
	r.check(story.has("intro"), "histoire : intro présente")
	r.check(story.get("acts", {}).has("2"), "histoire : acte II présent")
	r.check(story.get("endings", {}).size() >= 3, "histoire : trois fins")

	r.suite("Carte : connectivité")
	var all_connected := true
	var deterministic := true
	for act in [1, 2, 3]:
		for seed_value in range(1, 21):
			var map_data := MapGenerator.generate(act, GameRng.new(seed_value + act * 100))
			if _reachable(map_data).size() != _total(map_data):
				all_connected = false
			var a := MapGenerator.generate(act, GameRng.new(777))
			var b := MapGenerator.generate(act, GameRng.new(777))
			if JSON.stringify(a) != JSON.stringify(b):
				deterministic = false
	r.check(all_connected, "tous les nœuds sont atteignables (20 seeds x 3 actes)")
	r.check(deterministic, "même seed = même carte")

	r.suite("RunState : démarrage")
	for family in ["dense", "moe", "latent", "gofai"]:
		var run := RunState.new()
		run.start_run(family, 42)
		r.equal(run.deck.size(), 12, "%s : 12 cartes" % family)
		r.equal(run.hp, RunState.START_HP, "%s : PV de départ" % family)
		r.equal(run.reachable.size(), 3, "%s : 3 embranchements" % family)

	r.suite("RunState : nœuds et effets")
	var run2 := RunState.new()
	run2.start_run("dense", 9)
	var node := run2.enter_node(str(run2.reachable[0]))
	r.equal(node.get("type", ""), "combat", "le premier nœud est un combat")
	run2.apply_effects({ "empreinte": 12, "emprise": 7, "flops": 50, "proof": 1, "add_cards": ["requete"] })
	r.equal(run2.empreinte, 12, "Empreinte appliquée")
	r.equal(run2.flops, 130, "FLOPs appliqués")
	r.equal(run2.proofs, 1, "preuve appliquée")
	r.equal(run2.deck.size(), 13, "carte ajoutée")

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
	var calm := RunState.new()
	calm.start_run("dense", 77)
	calm.act = 2
	calm.empreinte = 20
	calm.emprise = 20
	calm.current_node_id = str(calm.map_data["rows"][11][0]["id"])
	calm.complete_node()
	r.equal(calm.act, 3, "le boss de l'acte II ouvre l'acte III")
	r.equal(calm.route, "cohabitation", "compteurs bas = cohabitation")

	var burned := RunState.new()
	burned.start_run("dense", 78)
	burned.act = 2
	burned.empreinte = 80
	burned.emprise = 20
	burned.current_node_id = str(burned.map_data["rows"][11][0]["id"])
	burned.complete_node()
	r.equal(burned.route, "apocalypse", "empreinte haute = apocalypse")

	r.suite("Sauvegarde")
	var run3 := RunState.new()
	run3.start_run("gofai", 12345)
	run3.empreinte = 22
	run3.flops = 77
	var save_path := "user://test_petrikor_run.json"
	r.check(SaveManager.save_run(run3, save_path), "sauvegarde écrite")
	var loaded := SaveManager.load_run(save_path)
	r.not_null(loaded, "sauvegarde relue")
	if loaded != null:
		r.equal(loaded.family, "gofai", "famille conservée")
		r.equal(loaded.empreinte, 22, "Empreinte conservée")
		r.equal(loaded.flops, 77, "FLOPs conservés")
		r.equal(loaded.deck.size(), 12, "deck conservé")
		r.equal(loaded.rng.get_state(), run3.rng.get_state(), "état RNG conservé")
	SaveManager.delete_run(save_path)
