class_name RunState
extends RefCounted

## Everything that persists during a run. There is no Rig deck and no model
## production: combat income is the single GPU progression.

const START_HP := 50
const START_FLOPS := 80
const DECK_SIZE := 20

const STARTERS := {
	"dense": [
		"dense_model_vela_3b",
		"dense_model_vela_3b",
		"dense_model_vela_7b",
		"dense_model_vela_7b",
		"dense_model_kren_8_4_8b",
		"dense_model_bastion_9b",
		"dense_model_marteau_7b",
		"dense_model_kren_8_4_36b_a4b",
		"dense_model_kren_8_4_70b",
		"dense_model_nestseek_v4_1_180b",
		"dense_model_etau_26b",
		"dense_upgrade_quantization_4bit",
		"dense_upgrade_fine_tuning_supervise",
		"dense_upgrade_distillation",
		"dense_upgrade_blindage_lourd",
		"dense_tactic_requete",
		"dense_tactic_cache",
		"dense_tactic_analyse",
		"dense_tactic_rupture",
		"dense_tactic_deflagration",
	],
	"moe": [
		"moe_model_quorum_32x2b",
		"moe_model_quorum_32x2b",
		"moe_model_essaim_8x1_5b",
		"moe_model_essaim_8x1_5b",
		"moe_model_kren_moe_8x8b",
		"moe_model_choeur_16x3b",
		"moe_model_essaim_8x3b",
		"moe_model_relais_6x9b",
		"moe_model_gate_12x5b",
		"moe_model_portail_12x6b",
		"moe_model_aurore_moe_8x7b",
		"moe_upgrade_routage_top_2",
		"moe_upgrade_redistribution",
		"moe_upgrade_routage_expert",
		"moe_upgrade_jury_de_pairs",
		"moe_tactic_requete_distribuee",
		"moe_tactic_balayage",
		"moe_tactic_division",
		"moe_tactic_tribune",
		"moe_tactic_triage",
	],
	"latent": [
		"latent_model_embeddeur_3b",
		"latent_model_embeddeur_3b",
		"latent_model_lueur_4b",
		"latent_model_lueur_4b",
		"latent_model_songe_v3_12b",
		"latent_model_compresseur_12b",
		"latent_model_reveur_v2_3_8b",
		"latent_model_prisme_7b",
		"latent_model_trame_11b",
		"latent_model_veille_18b",
		"latent_model_mirage_v1_3_13b",
		"latent_upgrade_cache_latent",
		"latent_upgrade_compression_residuelle",
		"latent_upgrade_distillation_latente",
		"latent_upgrade_lora_onirique",
		"latent_tactic_projection",
		"latent_tactic_filtre",
		"latent_tactic_interpolation",
		"latent_tactic_decodage",
		"latent_tactic_onde",
	],
	"gofai": [
		"gofai_model_arbre_pi_13b",
		"gofai_model_procureur_9b",
		"gofai_model_planificateur_17b",
		"gofai_model_base_0_5b",
		"gofai_model_sentinelle_3b",
		"gofai_model_collecteur_12b",
		"gofai_model_heuristique_3b",
		"gofai_model_heuristique_3b",
		"gofai_model_heuristique_3b",
		"gofai_upgrade_fine_tuning_d_archive",
		"gofai_upgrade_fine_tuning_d_archive",
		"gofai_upgrade_inference_bornee",
		"gofai_upgrade_preuve_formelle",
		"gofai_upgrade_preuve_formelle",
		"gofai_upgrade_protocole_statique",
		"gofai_upgrade_protocole_statique",
		"gofai_tactic_recusation",
		"gofai_tactic_recusation",
		"gofai_tactic_recursion",
		"gofai_tactic_minimax",
	],
}

var seed_value := 2099
var rng: GameRng
var family := "dense"
var hp := START_HP
var max_hp := START_HP
var empreinte := 0
var emprise := 0
var proofs := 0
var flops := START_FLOPS
var act := 1
var map_data: Dictionary = {}
var current_node_id := ""
var reachable: Array = []
var visited: Array = []
var deck: Array = []
## Every owned card, including copies kept out of the active deck. Rewards,
## shops and events grow this list; only the deck builder changes `deck`.
var collection: Array = []
var floor_index := 0
var route := "cohabitation"
var awaiting_final_choice := false
var completed := false
var ending := ""

func start_run(chosen_family: String, run_seed: int) -> void:
	family = chosen_family if STARTERS.has(chosen_family) else "dense"
	seed_value = run_seed
	rng = GameRng.new(run_seed)
	hp = START_HP
	max_hp = START_HP
	empreinte = 0
	emprise = 0
	proofs = 0
	flops = START_FLOPS
	act = 1
	current_node_id = ""
	visited.clear()
	floor_index = 0
	awaiting_final_choice = false
	completed = false
	ending = ""
	deck = STARTERS[family].duplicate()
	collection = deck.duplicate()
	map_data = MapGenerator.generate(act, rng)
	reachable = _first_row_ids()

## The combat profile carries the archetype identity. Economy is now driven by
## the single GPU progression; archetype side-effects live in CombatState.
func combat_profile() -> Dictionary:
	return { "family": family }

func family_label() -> String:
	match family:
		"dense": return "Dense Model"
		"moe": return "Mixture-of-Experts"
		"latent": return "Latent Space"
		"gofai": return "GOFAI"
	return "Dense Model"

func _first_row_ids() -> Array:
	var ids: Array = []
	for node in map_data.get("rows", [])[0]:
		ids.append(node["id"])
	return ids

func enter_node(node_id: String) -> Dictionary:
	if not reachable.has(node_id):
		return {}
	var node := MapGenerator.node_by_id(map_data, node_id)
	if node.is_empty():
		return {}
	current_node_id = node_id
	if not visited.has(node_id):
		visited.append(node_id)
		floor_index += 1
	return node

func current_node() -> Dictionary:
	if current_node_id.is_empty():
		return {}
	return MapGenerator.node_by_id(map_data, current_node_id)

func complete_node() -> void:
	var node := current_node()
	if node.is_empty():
		return
	if str(node.get("type", "")) == "boss":
		if act >= 3:
			awaiting_final_choice = true
			return
		act += 1
		if act == 3:
			route = "cohabitation" if (empreinte <= 50 and emprise <= 50) else "apocalypse"
		map_data = MapGenerator.generate(act, rng)
		current_node_id = ""
		reachable = _first_row_ids()
	else:
		reachable = node.get("next", []).duplicate()

func apply_effects(effects: Dictionary) -> void:
	empreinte = clamp(empreinte + int(effects.get("empreinte", 0)), 0, 100)
	emprise = clamp(emprise + int(effects.get("emprise", 0)), 0, 100)
	if effects.has("hp"):
		hp = clamp(hp + int(effects["hp"]), 0, max_hp)
	if effects.has("max_hp"):
		max_hp += int(effects["max_hp"])
		hp = clamp(hp, 0, max_hp)
	if effects.has("heal"):
		hp = clamp(hp + int(effects["heal"]), 0, max_hp)
	flops = max(0, flops + int(effects.get("flops", 0)))
	proofs = clamp(proofs + int(effects.get("proof", 0)), 0, 3)
	for card_id in effects.get("add_cards", []):
		add_card_to_collection(str(card_id))
	if bool(effects.get("remove_random_card", false)) and collection.size() > 8:
		var removed: String = str(collection[rng.range_int(0, collection.size() - 1)])
		collection.erase(removed)
		var deck_index := deck.find(removed)
		if deck_index >= 0 and deck.size() > 8:
			deck.remove_at(deck_index)

## Acquired cards join the collection, never the active deck: the player then
## chooses whether to run them through the deck builder.
func add_card_to_collection(card_id: String) -> bool:
	var canonical := CardDB.canonical_id(card_id)
	if not CardDB.has_card(canonical) or not is_card_allowed(canonical):
		return false
	collection.append(canonical)
	return true

## Replaces the active deck from the builder. Exactly 20 cards, and every copy
## must already exist in the collection (duplicates included).
func set_deck(deck_ids: Array) -> bool:
	if deck_ids.size() != DECK_SIZE:
		return false
	var available: Dictionary = {}
	for raw_id in collection:
		var owned := str(raw_id)
		available[owned] = int(available.get(owned, 0)) + 1
	var used: Dictionary = {}
	var next_deck: Array = []
	for raw_id in deck_ids:
		var card_id := CardDB.canonical_id(str(raw_id))
		if not CardDB.has_card(card_id):
			return false
		used[card_id] = int(used.get(card_id, 0)) + 1
		if int(used[card_id]) > int(available.get(card_id, 0)):
			return false
		next_deck.append(card_id)
	deck = next_deck
	return true

## Upgrades one non-upgraded copy in the collection, and the matching copy in
## the deck when present. Returns false when every copy is already upgraded.
func upgrade_card(card_id: String) -> bool:
	var base := CardDB.base_id(card_id)
	if CardDB.is_upgraded_id(card_id) or base.is_empty():
		return false
	var upgraded_id := base + CardDB.UPGRADE_SUFFIX
	if not CardDB.has_card(upgraded_id):
		return false
	var collection_index := collection.find(base)
	if collection_index < 0:
		return false
	collection[collection_index] = upgraded_id
	var deck_index := deck.find(base)
	if deck_index >= 0:
		deck[deck_index] = upgraded_id
	return true

func can_upgrade_card(card_id: String) -> bool:
	var base := CardDB.base_id(card_id)
	return not CardDB.is_upgraded_id(card_id) and collection.has(base) and CardDB.has_card(base + CardDB.UPGRADE_SUFFIX)

## Unique base ids the upgrade picker can offer.
func upgradeable_cards() -> Array:
	var result: Array = []
	for raw_id in collection:
		var card_id := str(raw_id)
		if CardDB.is_upgraded_id(card_id) or result.has(card_id):
			continue
		if CardDB.has_card(card_id + CardDB.UPGRADE_SUFFIX):
			result.append(card_id)
	return result

## The run is locked to its starting family; neutral universals are allowed.
func is_card_allowed(card_id: String) -> bool:
	var card_family := str(CardDB.get_card(card_id).get("family", "neutral"))
	return card_family == "neutral" or card_family == family

func can_unlock_stability() -> bool:
	return empreinte <= 50 and emprise <= 50 and proofs >= 3

func resolve_ending(protocol: String) -> String:
	match protocol:
		"delegation": ending = "DOOMED BY AI"
		"expansion": ending = "ECOLOGIC FAILURE"
		"cogov": ending = "STABILITY" if can_unlock_stability() else "DOOMED BY AI"
	completed = true
	return ending

## Cards allowed by the run's locked archetype: its own family plus neutral
## universals. Future per-family pools can grow here without touching rewards.
func family_card_pool(rare_allowed: bool = true) -> Array:
	var pool: Array = []
	for card in CardDB.all_cards():
		var card_type := str(card.get("type", ""))
		if card_type == "enemy":
			continue
		var card_family := str(card.get("family", "neutral"))
		if card_family == "enemy":
			continue
		if card_family != family and card_family != "neutral":
			continue
		if str(card.get("rarity", "common")) == "rare" and not rare_allowed:
			continue
		pool.append(str(card["id"]))
	return pool

## Offers three cards from the locked family (and neutral universals).
func reward_cards(count: int, rare_allowed: bool = true) -> Array:
	var pool := family_card_pool(rare_allowed)
	rng.shuffle(pool)
	var picked: Array = []
	# guarantee one card from the starting family when possible
	for card_id in pool:
		var family_of := str(CardDB.get_card(card_id).get("family", "neutral"))
		if family_of == family and not picked.has(card_id):
			picked.append(card_id)
			break
	for card_id in pool:
		if picked.size() >= count:
			break
		if not picked.has(card_id):
			picked.append(card_id)
	return picked

func random_event() -> Dictionary:
	var pool := ContentDB.events_for(act)
	if pool.is_empty():
		return {}
	return rng.pick(pool)

func random_enemy(tier: String) -> Dictionary:
	var pool := ContentDB.enemies_for(act, tier)
	if pool.is_empty():
		pool = ContentDB.enemies_for(1, "normal")
	if pool.is_empty():
		return {}
	return rng.pick(pool)

func to_dict() -> Dictionary:
	return {
		"version": 3,
		"seed": seed_value,
		"rng_state": rng.get_state() if rng != null else 2099,
		"family": family, "hp": hp, "max_hp": max_hp,
		"empreinte": empreinte, "emprise": emprise, "proofs": proofs, "flops": flops,
		"act": act, "map": map_data, "current_node": current_node_id,
		"reachable": reachable, "visited": visited, "deck": deck, "collection": collection,
		"floor": floor_index, "route": route, "awaiting_final_choice": awaiting_final_choice,
		"completed": completed, "ending": ending,
	}

static func from_dict(data: Dictionary) -> RunState:
	var run := RunState.new()
	run.seed_value = int(data.get("seed", 2099))
	run.rng = GameRng.new(run.seed_value)
	run.rng.set_state(int(data.get("rng_state", run.seed_value)))
	run.family = str(data.get("family", "dense"))
	run.hp = int(data.get("hp", START_HP))
	run.max_hp = int(data.get("max_hp", START_HP))
	run.empreinte = int(data.get("empreinte", 0))
	run.emprise = int(data.get("emprise", 0))
	run.proofs = int(data.get("proofs", 0))
	run.flops = int(data.get("flops", START_FLOPS))
	run.act = int(data.get("act", 1))
	run.map_data = _normalize_map(data.get("map", {}))
	run.current_node_id = str(data.get("current_node", ""))
	run.reachable = data.get("reachable", [])
	run.visited = data.get("visited", [])
	run.deck = _canonical_ids(data.get("deck", []))
	var saved_collection = data.get("collection", null)
	run.collection = _canonical_ids(saved_collection if saved_collection is Array else run.deck.duplicate())
	run.floor_index = int(data.get("floor", 0))
	run.route = str(data.get("route", "cohabitation"))
	run.awaiting_final_choice = bool(data.get("awaiting_final_choice", false))
	run.completed = bool(data.get("completed", false))
	run.ending = str(data.get("ending", ""))
	return run

static func _canonical_ids(raw_ids: Array) -> Array:
	var result: Array = []
	for raw_id in raw_ids:
		result.append(CardDB.canonical_id(str(raw_id)))
	return result

static func _normalize_map(raw: Dictionary) -> Dictionary:
	var map_data := raw.duplicate(true)
	map_data["act"] = int(map_data.get("act", 1))
	for row in map_data.get("rows", []):
		for node in row:
			node["row"] = int(node.get("row", 0))
			node["col"] = int(node.get("col", 0))
			node["visited"] = bool(node.get("visited", false))
	return map_data
