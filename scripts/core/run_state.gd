class_name RunState
extends RefCounted

## Everything that persists during a run. No Rig deck anymore: resources are
## produced by the Models you play.

const START_HP := 50
const START_FLOPS := 80

const STARTERS := {
	"dense": [
		"sonde", "serveur", "dense_scaler", "dense_marteau", "d_reacteur",
		"requete", "requete", "cache", "analyse", "fine_tuning", "rafale", "dense_rupture",
	],
	"moe": [
		"sonde", "moe_routeur", "moe_routeur", "serveur", "moe_choeur", "moe_gate",
		"moe_experts", "requete", "cache", "moe_redistribution", "surcharge", "rag",
	],
	"latent": [
		"sonde", "latent_embeddeur", "latent_embeddeur", "relais", "latent_reveur",
		"latent_compresseur", "l_songe", "requete", "l_projection", "l_onde",
		"latent_decodage", "latent_brouillard",
	],
	"gofai": [
		"sonde", "sonde", "gofai_arbre", "gofai_symbolique", "gofai_solveur",
		"gofai_base", "g_procureur", "g_automate", "requete", "requete",
		"gofai_plan", "g_heuristique",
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
	map_data = MapGenerator.generate(act, rng)
	reachable = _first_row_ids()

## Progressive income: CPU/NPU start at 1 and reach 3, GPU starts at 3 and
## ramps to 5. Each archetype adds one unit of the resource it is built around
## to every turn's income.
func income_bonus() -> Dictionary:
	match family:
		"moe", "latent":
			return { "npu": 1 }
		"gofai":
			return { "cpu": 1 }
	return {}

## Everything the combat needs to know about the archetype: its identity and
## its income bonus.
func combat_profile() -> Dictionary:
	return { "family": family, "income": income_bonus() }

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
		if CardDB.has_card(str(card_id)):
			deck.append(str(card_id))
	if bool(effects.get("remove_random_card", false)) and deck.size() > 8:
		deck.remove_at(rng.range_int(0, deck.size() - 1))

func can_unlock_stability() -> bool:
	return empreinte <= 50 and emprise <= 50 and proofs >= 3

func resolve_ending(protocol: String) -> String:
	match protocol:
		"delegation": ending = "DOOMED BY AI"
		"expansion": ending = "ECOLOGIC FAILURE"
		"cogov": ending = "STABILITY" if can_unlock_stability() else "DOOMED BY AI"
	completed = true
	return ending

## Offers three cards. Archetypes are mixable: every family can appear,
## with a bias towards the one you started with.
func reward_cards(count: int, rare_allowed: bool = true) -> Array:
	var pool: Array = []
	for card in CardDB.all_cards():
		var card_type := str(card.get("type", ""))
		if card_type == "enemy":
			continue
		var card_family := str(card.get("family", "neutral"))
		if card_family == "enemy":
			continue
		if str(card.get("rarity", "common")) == "rare" and not rare_allowed:
			continue
		pool.append(str(card["id"]))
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
		"version": 2,
		"seed": seed_value,
		"rng_state": rng.get_state() if rng != null else 2099,
		"family": family, "hp": hp, "max_hp": max_hp,
		"empreinte": empreinte, "emprise": emprise, "proofs": proofs, "flops": flops,
		"act": act, "map": map_data, "current_node": current_node_id,
		"reachable": reachable, "visited": visited, "deck": deck,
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
	run.deck = data.get("deck", [])
	run.floor_index = int(data.get("floor", 0))
	run.route = str(data.get("route", "cohabitation"))
	run.awaiting_final_choice = bool(data.get("awaiting_final_choice", false))
	run.completed = bool(data.get("completed", false))
	run.ending = str(data.get("ending", ""))
	return run

static func _normalize_map(raw: Dictionary) -> Dictionary:
	var map_data := raw.duplicate(true)
	map_data["act"] = int(map_data.get("act", 1))
	for row in map_data.get("rows", []):
		for node in row:
			node["row"] = int(node.get("row", 0))
			node["col"] = int(node.get("col", 0))
			node["visited"] = bool(node.get("visited", false))
	return map_data
