class_name MapGenerator
extends RefCounted

## L'acte I est LE deckbuilder : vingt couches, de l'entrée des quartiers
## inondés jusqu'au boss du refuge. Les actes II et III gardent la carte de
## dix couches (contenu dormant, en attendant d'autres systèmes de jeu) ;
## la géométrie ne change jamais — seules la longueur et la pression
## diffèrent.
##
##   Acte I   (deckbuilder) 20 couches, ~47 sceaux : ~25 combats, 4 élites
##                          en détours, 3 marchés, 3 forges, 4 repos dont
##                          la porte avant le boss, 5 événements, boss
##                          unique en couche 20 ;
##   Acte II  (dormant)    10 couches, 10 combats, 2 élites précoces,
##                          3 repos dont un juste avant le Gardien,
##                          un marché, une forge ;
##   Acte III (dormant)    10 couches, 10 combats, 3 élites, 2 repos dont
##                          un juste avant Petrikor, un marché, une forge.
##
## Les fenêtres de placement par acte sont dans ACT_SPECIALS ; le tronc
## principal doré traverse les combats et évite les détours.

const ACT_ROWS := { 1: 20, 2: 10, 3: 10 }

## Ten-layer layout, shared by the dormant acts II-III.
const PLAN_10_SIZES := [2, 2, 3, 2, 3, 3, 2, 3, 2, 1]
const PLAN_10_NEXT := [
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
const PLAN_10_X := [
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

## Twenty-layer layout: the full Act I ascent, built for variety over
## grinding — narrow bands, one pinch gate mid-route, dense detours.
const ACT_LAYER_SIZES := {
	1: [2, 2, 2, 3, 2, 3, 2, 2, 2, 3, 2, 3, 1, 2, 3, 2, 3, 2, 2, 1],
	2: PLAN_10_SIZES,
	3: PLAN_10_SIZES,
}

## Fixed, hand-shaped wiring. Each entry lists the target indices on the
## next layer for the source nodes, in order.
const ACT_NEXT_PLAN := {
	1: [
		[[0], [1]],
		[[0], [0, 1]],
		[[0, 1], [2]],
		[[0], [0], [1]],
		[[0, 1], [2]],
		[[0], [0], [1]],
		[[0], [1]],
		[[0], [1]],
		[[0, 1], [2]],
		[[0], [0], [1]],
		[[0, 1], [2]],
		[[0], [0], [0]],
		[[0, 1]],
		[[0, 1], [2]],
		[[0], [0], [1]],
		[[0, 1], [2]],
		[[0], [0], [1]],
		[[0], [1]],
		[[0], [0]],
	],
	2: PLAN_10_NEXT,
	3: PLAN_10_NEXT,
}

## Wide, deliberately different x layouts per layer: the branches fan out
## across the parchment instead of stacking in display columns. Seeds add a
## small drift to every seal.
const ACT_X_PLANS := {
	1: [
		[0.42, 0.58],
		[0.38, 0.62],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.38, 0.62],
		[0.38, 0.62],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.50],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.38, 0.62],
		[0.26, 0.50, 0.74],
		[0.38, 0.62],
		[0.40, 0.60],
		[0.50],
	],
	2: PLAN_10_X,
	3: PLAN_10_X,
}

## Répartition différenciée par acte : chaque entrée est [type, couche_min,
## couche_max], les indices étant ceux de `row` (0 = entrée, dernière = boss).
## Le générateur tire un sceau encore en combat dans la fenêtre ; si elle est
## saturée, il élargit aux couches intérieures restées libres. L'ordre des
## entrées fixe la priorité : les élites se réservent leurs fenêtres avant
## les détours de soutien.
const ACT_SPECIALS := {
	1: [
		["elite", 5, 6], ["elite", 9, 10], ["elite", 12, 14], ["elite", 15, 16], ["elite", 17, 18],
		["market", 4, 5], ["market", 10, 11], ["market", 14, 15],
		["forge", 7, 8], ["forge", 12, 14], ["forge", 16, 17],
		["rest", 2, 3], ["rest", 8, 9], ["rest", 13, 15], ["rest", 16, 17], ["rest", 17, 18],
		["event", 1, 2], ["event", 5, 6], ["event", 9, 10], ["event", 11, 12], ["event", 14, 15], ["event", 16, 17],
	],
	2: [
		["elite", 2, 3], ["elite", 5, 6],
		["market", 4, 5],
		["forge", 6, 7],
		["rest", 3, 4], ["rest", 6, 7], ["rest", 8, 8],
		["event", 1, 2], ["event", 3, 5], ["event", 6, 7], ["event", 8, 8],
	],
	3: [
		["elite", 2, 3], ["elite", 4, 5], ["elite", 6, 7],
		["market", 3, 4],
		["forge", 5, 6],
		["rest", 3, 4], ["rest", 8, 8],
		["event", 1, 2], ["event", 4, 5], ["event", 6, 7], ["event", 7, 8],
	],
}

static func rows_for(act: int) -> int:
	return int(ACT_ROWS.get(act, 10))

static func boss_row_for(act: int) -> int:
	return rows_for(act) - 1

const COMBAT_VARIANTS := ["Patrouille", "Barrage", "Verrou", "Escorte", "Relais"]

## Acte I : les variantes racontent la remontée. Chaque zone de couches porte
## ses propres mots, pour que la carte se lise comme un itinéraire.
const ACT1_VARIANTS := [
	[0, 5, ["Palplanches", "Pompage de nuit", "Marée", "Gouttière"]],
	[6, 9, ["Ronde du marché", "Guetteurs de toit", "Filet de secours", "Patrouille"]],
	[10, 12, ["Escorte", "Convocation", "Clause", "Verrou"]],
	[13, 14, ["Écluse", "Vanne", "Centrifugeuse", "Gardienne"]],
]

static func generate(act: int, rng: GameRng) -> Dictionary:
	var rows_count := rows_for(act)
	var layer_sizes: Array = ACT_LAYER_SIZES.get(act, PLAN_10_SIZES)
	var rows: Array = []
	for row_index in range(rows_count):
		var nodes: Array = []
		for index in range(int(layer_sizes[row_index])):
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

	_assign_types(rows, act, rng)
	for row_index in range(rows_count - 1):
		_wire(rows[row_index], rows[row_index + 1], row_index, act)
	_place_nodes(rows, act, rng)
	_mark_main_route(rows)

	var direction := "descente" if act >= 3 else "ascension"
	return { "act": act, "direction": direction, "rows": rows }

# ---------------------------------------------------------------------------
# Types : l'entrée reste combat + événement, le boss reste seul, et chaque
# nœud spécial est placé dans la fenêtre de couches prévue par son acte.
# ---------------------------------------------------------------------------

static func _assign_types(rows: Array, act: int, rng: GameRng) -> void:
	var rows_count := rows.size()
	var boss_row := rows_count - 1
	rows[boss_row][0]["type"] = "boss"
	rows[0][0]["type"] = "combat"
	rows[0][1]["type"] = "event"

	var specials: Array = ACT_SPECIALS.get(act, ACT_SPECIALS[3])
	for entry in specials:
		_place_special(rows, str(entry[0]), int(entry[1]), int(entry[2]), rng)

	for row in rows:
		for node in row:
			var node_type := str(node["type"])
			node["risk"] = _risk(node_type)
			node["reward"] = _reward(node_type)
	for row_index in range(rows_count):
		var row: Array = rows[row_index]
		for index in range(row.size()):
			var node: Dictionary = row[index]
			if str(node["type"]) == "combat":
				node["variant"] = _variant_for(act, row_index, index)

## Le libellé de variantes suit la remontée de l'acte I : la ligne de
## flottaison, les quartiers habités, les délégations, la digue. Les actes
## dormants gardent le cycle générique.
static func _variant_for(act: int, row_index: int, index: int) -> String:
	if act == 1:
		for window in ACT1_VARIANTS:
			if row_index >= int(window[0]) and row_index <= int(window[1]):
				var words: Array = window[2]
				return str(words[(row_index + index) % words.size()])
	var pick_index := (row_index * 2 + index) % COMBAT_VARIANTS.size()
	return str(COMBAT_VARIANTS[pick_index])

## Place un nœud spécial dans sa fenêtre de couches, en tirant au hasard
## l'ordre des couches puis un sceau libre dedans. Le repli élargit la
## recherche aux couches intérieures : le budget par acte (au plus onze
## spéciaux pour vingt sceaux) garantit qu'il reste toujours une place.
static func _place_special(rows: Array, node_type: String, low: int, high: int, rng: GameRng) -> void:
	var rows_count := rows.size()
	var lo := clampi(low, 1, maxi(1, rows_count - 2))
	var hi := clampi(high, lo, maxi(lo, rows_count - 2))
	var window: Array = []
	for row_index in range(lo, hi + 1):
		window.append(row_index)
	rng.shuffle(window)
	for row_index in window:
		if _fill_free_slot(rows, int(row_index), node_type, rng):
			return
	var wider: Array = []
	for row_index in range(1, rows_count - 1):
		wider.append(row_index)
	rng.shuffle(wider)
	for row_index in wider:
		if _fill_free_slot(rows, int(row_index), node_type, rng):
			return

static func _fill_free_slot(rows: Array, row_index: int, node_type: String, rng: GameRng) -> bool:
	var row: Array = rows[row_index]
	var free: Array = []
	for index in range(row.size()):
		if str(row[index]["type"]) == "combat":
			free.append(index)
	if free.is_empty():
		return false
	var pick := int(free[rng.range_int(0, free.size() - 1)])
	row[pick]["type"] = node_type
	return true

# ---------------------------------------------------------------------------
# Fixed wiring: one or two exits per node, four forks, merges before the boss.
# ---------------------------------------------------------------------------

static func _wire(current: Array, following: Array, row_index: int, act: int = 1) -> void:
	var next_plans: Array = ACT_NEXT_PLAN.get(act, PLAN_10_NEXT)
	var plan: Array = next_plans[row_index]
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

static func _place_nodes(rows: Array, act: int, rng: GameRng) -> void:
	var rows_count := rows.size()
	var boss_row := rows_count - 1
	var x_plans: Array = ACT_X_PLANS.get(act, PLAN_10_X)
	for row_index in range(rows_count):
		var row: Array = rows[row_index]
		var plan: Array = x_plans[row_index]
		for index in range(row.size()):
			var node: Dictionary = row[index]
			var base := float(plan[index]) if index < plan.size() else 0.5
			var drift := 0.0 if row_index == 0 or row_index == boss_row else float(rng.range_int(-32, 32)) / 1000.0
			node["x"] = clampf(base + drift, 0.10, 0.90)
			node["y_jitter"] = 0.0 if row_index == 0 or row_index == boss_row else float(rng.range_int(-14, 14))

## One continuous audit trunk is marked for orientation. It prefers a combat
## child near the current axis, so the golden thread leads through fights.
static func _mark_main_route(rows: Array) -> void:
	var current: Dictionary = rows[0][0]
	current["main"] = true
	for _row in range(rows.size() - 1):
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
		"elite": return "Carte rare garantie + FLOPs."
		"event": return "Preuve, Empreinte ou Emprise."
		"market": return "Cartes et artefacts."
		"rest": return "PV, Empreinte ou Emprise."
		"forge": return "Retirer une carte du deck."
		"boss": return "Une Preuve et une carte rare, puis l'acte suivant."
	return ""

static func node_by_id(map_data: Dictionary, node_id: String) -> Dictionary:
	for row in map_data.get("rows", []):
		for node in row:
			if str(node["id"]) == node_id:
				return node
	return {}
