class_name MapGenerator
extends RefCounted

## One act is a simple, wide expedition map: ten layers, two to three seals per
## layer, and only four real forks. Most seals continue the current path; the
## branches appear at layers 2, 4, 5 and 7, spread horizontally, then merge
## again before the two gateways and the Gardien. The player climbs the tall
## map with the camera; the silhouette stays readable at a glance.
##
## 23 nodes per act, 14 combats (63.6 % of the 22 non-boss nodes), 2 elites,
## 3 events, 1 market, 1 rest, 1 forge and the boss.

const ROWS := 10
const BOSS_ROW := ROWS - 1
const LAYER_SIZES := [2, 2, 3, 2, 3, 3, 2, 3, 2, 1]

## Fixed, hand-shaped wiring. Each entry lists the target indices on the next
## layer for the source nodes, in order. Only four sources open two exits:
## row 1 left, row 3 right, row 4 centre, row 6 right.
const NEXT_PLAN := [
	[[0], [1]],
	[[0, 1], [2]],
	[[0], [0], [1]],
	[[0], [1, 2]],
	[[0], [1, 2], [2]],
	[[0], [0], [1]],
	[[0], [1, 2]],
	[[0], [0], [1]],
	[[0], [0]],
]

## Wide, deliberately different x layouts per layer: the branches fan out
## across the parchment instead of stacking in display columns. Seeds add a
## small drift to every seal.
const X_PLANS := [
	[0.44, 0.56],
	[0.40, 0.60],
	[0.10, 0.46, 0.88],
	[0.26, 0.74],
	[0.14, 0.52, 0.86],
	[0.10, 0.50, 0.90],
	[0.30, 0.70],
	[0.16, 0.48, 0.84],
	[0.34, 0.66],
	[0.50],
]

## Eleven detours spread over the eight non-boss layers; the entry event makes
## the fourth event of the act. Combat is now a minority (10/22 non-boss).
const SPECIAL_TYPES := [
	"elite", "elite", "elite",
	"event", "event", "event",
	"rest", "rest", "rest",
	"market", "forge",
]
const COMBAT_VARIANTS := ["Patrouille", "Barrage", "Verrou", "Escorte", "Relais"]

static func generate(act: int, rng: GameRng) -> Dictionary:
	var rows: Array = []
	for row_index in range(ROWS):
		var nodes: Array = []
		for index in range(int(LAYER_SIZES[row_index])):
			nodes.append({
				"id": "a%d_r%d_n%d" % [act, row_index, index],
				"type": "combat",
				"variant": "",
				"row": row_index,
				"col": index,
				"x": 0.5,
				"y_jitter": 0.0,
				"risk": "",
				"reward": "",
				"main": false,
				"main_next": "",
				"next": [],
				"visited": false,
			})
		rows.append(nodes)

	_assign_types(rows, rng)
	for row_index in range(ROWS - 1):
		_wire(rows[row_index], rows[row_index + 1], row_index)
	_place_nodes(rows, rng)
	_mark_main_route(rows)

	var direction := "descente" if act >= 3 else "ascension"
	return { "act": act, "direction": direction, "rows": rows }

# ---------------------------------------------------------------------------
# Types: one special detour on seven layers out of eight, the rest combat.
# ---------------------------------------------------------------------------

static func _assign_types(rows: Array, rng: GameRng) -> void:
	rows[BOSS_ROW][0]["type"] = "boss"
	rows[0][0]["type"] = "combat"
	rows[0][1]["type"] = "event"

	var specials: Array = SPECIAL_TYPES.duplicate()
	rng.shuffle(specials)
	var layers: Array = []
	for row_index in range(1, ROWS - 1):
		layers.append(row_index)
	rng.shuffle(layers)
	var special_index := 0
	for row_index in layers:
		if special_index >= specials.size():
			break
		var row: Array = rows[int(row_index)]
		var node: Dictionary = row[rng.range_int(0, row.size() - 1)]
		node["type"] = str(specials[special_index])
		special_index += 1
	# The remaining detours go to free seals on random interior layers.
	var free_nodes: Array = []
	for row_index in range(1, ROWS - 1):
		for node in rows[row_index]:
			if str(node["type"]) == "combat":
				free_nodes.append(node)
	rng.shuffle(free_nodes)
	for node in free_nodes:
		if special_index >= specials.size():
			break
		node["type"] = str(specials[special_index])
		special_index += 1

	for row in rows:
		for node in row:
			var node_type := str(node["type"])
			node["risk"] = _risk(node_type)
			node["reward"] = _reward(node_type)
	for row_index in range(ROWS):
		var row: Array = rows[row_index]
		for index in range(row.size()):
			var node: Dictionary = row[index]
			if str(node["type"]) == "combat":
				var pick_index := (row_index * 2 + index) % COMBAT_VARIANTS.size()
				node["variant"] = str(COMBAT_VARIANTS[pick_index])

# ---------------------------------------------------------------------------
# Fixed wiring: one or two exits per node, four forks, merges before the boss.
# ---------------------------------------------------------------------------

static func _wire(current: Array, following: Array, row_index: int) -> void:
	var plan: Array = NEXT_PLAN[row_index]
	for index in range(current.size()):
		for target_index in plan[index]:
			if int(target_index) < following.size():
				_add_edge(current[index], following[int(target_index)])

static func _add_edge(from_node: Dictionary, to_node: Dictionary) -> void:
	var target_id := str(to_node["id"])
	if not from_node["next"].has(target_id):
		from_node["next"].append(target_id)

# ---------------------------------------------------------------------------
# Wide organic placement. The layouts are intentionally different from layer
# to layer; jitter keeps the silhouette from looking like a printed grid.
# ---------------------------------------------------------------------------

static func _place_nodes(rows: Array, rng: GameRng) -> void:
	for row_index in range(ROWS):
		var row: Array = rows[row_index]
		var plan: Array = X_PLANS[row_index]
		for index in range(row.size()):
			var node: Dictionary = row[index]
			var base := float(plan[index]) if index < plan.size() else 0.5
			var drift := 0.0 if row_index == 0 or row_index == BOSS_ROW else float(rng.range_int(-32, 32)) / 1000.0
			node["x"] = clampf(base + drift, 0.10, 0.90)
			node["y_jitter"] = 0.0 if row_index == 0 or row_index == BOSS_ROW else float(rng.range_int(-14, 14))

## One continuous audit trunk is marked for orientation. It prefers a combat
## child near the current axis, so the golden thread leads through fights.
static func _mark_main_route(rows: Array) -> void:
	var current: Dictionary = rows[0][0]
	current["main"] = true
	for _row in range(ROWS - 1):
		var nexts: Array = current.get("next", [])
		if nexts.is_empty():
			return
		var best_id := str(nexts[0])
		var best_score := 999.0
		for next_id in nexts:
			var target := node_by_id({"rows": rows}, str(next_id))
			if target.is_empty():
				continue
			var score: float = absf(float(target.get("x", 0.5)) - float(current.get("x", 0.5)))
			if str(target.get("type", "")) != "combat":
				score += 0.35
			if score < best_score:
				best_score = score
				best_id = str(next_id)
		current["main_next"] = best_id
		var next_node := node_by_id({"rows": rows}, best_id)
		if next_node.is_empty():
			return
		next_node["main"] = true
		current = next_node

static func _risk(node_type: String) -> String:
	match node_type:
		"combat": return "Modéré · attrition."
		"elite": return "Élevé · combat d'élite."
		"event": return "Variable · choix moral."
		"market": return "Aucun · dépense de FLOPs."
		"rest": return "Aucun · récupération."
		"forge": return "Coût · une carte retirée."
		"boss": return "Maximal · Gardien d'acte."
	return ""

static func _reward(node_type: String) -> String:
	match node_type:
		"combat": return "Une carte."
		"elite": return "Carte rare + FLOPs."
		"event": return "Preuve, Empreinte ou Emprise."
		"market": return "Cartes et artefacts."
		"rest": return "PV, Empreinte ou Emprise."
		"forge": return "Retirer une carte du deck."
		"boss": return "Une Preuve, puis l'acte suivant."
	return ""

static func node_by_id(map_data: Dictionary, node_id: String) -> Dictionary:
	for row in map_data.get("rows", []):
		for node in row:
			if str(node["id"]) == node_id:
				return node
	return {}
