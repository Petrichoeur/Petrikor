class_name MapGenerator
extends RefCounted

## Generates one act as a real braided tree: eight layers, three nodes on the
## non-boss layers (two entries on the first), one boss. The display columns
## deliberately shift from layer to layer (four possible columns, three used),
## so the map does not read as three parallel rails. Choices are wired by the
## role inside the layer: left main stays left or moves to the pivot, the pivot
## can choose any branch, the right detour stays right or moves to the pivot.

const ROWS := 8
const COLS := 4
const BOSS_ROW := ROWS - 1
const BOSS_COL := 1
const MAIN_ROLE := 0
const PIVOT_ROLE := 1
const DETOUR_ROLE := 2

## Three display columns per row, chosen among four, so consecutive layers
## visibly weave instead of stacking into vertical rails.
const ROW_PLANS := [
	[0, 2],
	[0, 1, 3],
	[0, 2, 3],
	[1, 2, 3],
	[0, 1, 3],
	[0, 1, 2],
	[0, 2, 3],
	[1],
]

static func generate(act: int, rng: GameRng) -> Dictionary:
	var rows: Array = []
	for row_index in range(ROWS):
		var nodes: Array = []
		var plan: Array = ROW_PLANS[row_index]
		for role in range(plan.size()):
			var node_type := _node_type(row_index, role, rng)
			nodes.append({
				"id": "a%d_r%d_c%d" % [act, row_index, int(plan[role])],
				"type": node_type,
				"row": row_index,
				"col": int(plan[role]),
				"role": role,
				"main": role == MAIN_ROLE,
				"risk": _risk(node_type),
				"reward": _reward(node_type),
				"next": [],
				"visited": false,
			})
		rows.append(nodes)

	for row_index in range(ROWS - 1):
		_connect(rows[row_index], rows[row_index + 1])
	_ensure_detours(rows)

	var direction := "descente" if act >= 3 else "ascension"
	return { "act": act, "direction": direction, "rows": rows }

static func _node_type(row: int, role: int, rng: GameRng) -> String:
	if row == BOSS_ROW:
		return "boss"
	if row == 0:
		return "combat" if role == MAIN_ROLE else "event"
	var main := role == MAIN_ROLE
	var pivot := role == PIVOT_ROLE
	match row:
		1: return "event" if main else ("combat" if pivot else "forge")
		2: return "combat" if main else ("elite" if pivot else "combat")
		3: return "rest" if main else ("event" if pivot else "market")
		4:
			return ("event" if main else ("elite" if pivot else "forge")) if rng.range_int(0, 1) == 0 else ("elite" if main else ("forge" if pivot else "event"))
		5: return "combat" if main else ("elite" if pivot else "market")
		6: return "rest" if main else ("forge" if pivot else "combat")
	return "combat"

## Two-entry layer to three-node layer: each entry opens on two adjacent roles.
## From a three-node layer, the pivot is the only seal that can reach all three
## next roles; the side seals stay on their side or move inward.
static func _connect(current: Array, following: Array) -> void:
	if following.size() == 1:
		for node in current:
			_add_edge(node, following[0])
		return
	if current.size() == 2:
		for index in range(current.size()):
			var targets := [index, index + 1]
			for target_role in targets:
				if target_role < following.size():
					_add_edge(current[index], following[target_role])
		return
	for node in current:
		var role := int(node["role"])
		var targets: Array = []
		match role:
			0: targets = [0, 1]
			1: targets = [0, 1, 2]
			2: targets = [1, 2]
		for target_role in targets:
			if target_role < following.size():
				_add_edge(node, following[target_role])

## Make sure the act always exposes elite, market, rest and forge.
static func _ensure_detours(rows: Array) -> void:
	var found := {}
	for row in rows:
		for node in row:
			found[str(node["type"])] = true
	for required in ["elite", "market", "rest", "forge"]:
		if found.has(required):
			continue
		for row_index in [2, 4, 5, 3, 1, 6]:
			var row: Array = rows[row_index]
			for node in row:
				if int(node["role"]) == PIVOT_ROLE:
					node["type"] = required
					node["risk"] = _risk(required)
					node["reward"] = _reward(required)
					found[required] = true
					break
			if found.has(required):
				break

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

static func _add_edge(from_node: Dictionary, to_node: Dictionary) -> void:
	var target_id := str(to_node["id"])
	if not from_node["next"].has(target_id):
		from_node["next"].append(target_id)

static func _node_at_col(row: Array, col: int) -> Dictionary:
	for node in row:
		if int(node["col"]) == col:
			return node
	return {}

static func node_by_id(map_data: Dictionary, node_id: String) -> Dictionary:
	for row in map_data.get("rows", []):
		for node in row:
			if str(node["id"]) == node_id:
				return node
	return {}
