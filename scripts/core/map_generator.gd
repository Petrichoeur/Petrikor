class_name MapGenerator
extends RefCounted

## Generates one act of the run path: eight layers, three lanes, one boss.
##
## The centre lane (col 1) is the main route and exists on every layer, so a
## single readable spine always leads to the Gardien. The outer lanes are
## optional detours (elite, market, forge, rest) that merge back into the spine.
##
## Edges only go to the next layer. A node keeps its lane when possible and may
## open one extra exit to the lane on its right; when a lane disappears the
## node merges into the nearest remaining lane. This keeps every edge monotone
## (no crossing), every non-boss node at 1-2 exits, and every node able to reach
## the boss.

const ROWS := 8
const COLS := 3
const BOSS_ROW := ROWS - 1
const MAIN_COL := 1

## Rows 0-7. Two-node rows are deliberate merge points: they close one outer
## lane, then the next row reopens a choice. The last row is the single boss.
static func _row_plan(rng: GameRng) -> Array:
	return [
		[0, 1, 2],
		[0, 1, 2],
		_two_or_three(rng),
		[0, 1, 2],
		_two_or_three(rng),
		[0, 1, 2],
		_two_lanes(rng),
		[MAIN_COL],
	]

static func _two_or_three(rng: GameRng) -> Array:
	if rng.range_int(0, 99) < 62:
		return _two_lanes(rng)
	return [0, 1, 2]

static func _two_lanes(rng: GameRng) -> Array:
	return [0, 1] if rng.range_int(0, 1) == 0 else [1, 2]

static func generate(act: int, rng: GameRng) -> Dictionary:
	var rows: Array = []
	var plan := _row_plan(rng)
	for row in range(ROWS):
		var nodes: Array = []
		for col in plan[row]:
			var node_type := _node_type(row, int(col), rng)
			nodes.append({
				"id": "a%d_r%d_c%d" % [act, row, col],
				"type": node_type,
				"row": row,
				"col": col,
				"main": int(col) == MAIN_COL,
				"risk": _risk(node_type),
				"reward": _reward(node_type),
				"next": [],
				"visited": false,
			})
		rows.append(nodes)

	for row in range(ROWS - 1):
		_connect(rows[row], rows[row + 1], rng)
	_ensure_branches(rows, rng)

	# Act I climbs the city, Act II climbs the towers, Act III goes down into
	# the Noyau. The view uses this to orient the board and its arrows.
	var direction := "descente" if act >= 3 else "ascension"
	return { "act": act, "direction": direction, "rows": rows }

## Main route: centre lane. Outer lanes hold the detours. Two outer slots swap
## between acts/seeds so the same act does not always present the same order.
static func _node_type(row: int, col: int, rng: GameRng) -> String:
	if row == 0:
		return "combat"
	if row == BOSS_ROW:
		return "boss"
	var swap := rng.range_int(0, 1) == 0
	match row:
		1:
			return "event" if (col == 0 and swap) or (col == 2 and not swap) else ("forge" if col != MAIN_COL else "combat")
		2:
			if col == 0:
				return "elite"
			return "event" if col == MAIN_COL else "combat"
		3:
			if col == MAIN_COL:
				return "rest"
			return ("market" if col == 0 else "elite") if swap else ("elite" if col == 0 else "market")
		4:
			if col == MAIN_COL:
				return "event"
			return ("elite" if col == 0 else "forge") if swap else ("forge" if col == 0 else "elite")
		5:
			if col == MAIN_COL:
				return "combat"
			return ("market" if col == 0 else "elite") if swap else ("elite" if col == 0 else "market")
		6:
			return "rest" if col == MAIN_COL else "forge"
	return "combat"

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

# ---------------------------------------------------------------------------
# Edges
# ---------------------------------------------------------------------------

static func _connect(current: Array, following: Array, rng: GameRng) -> void:
	# 1. Every node keeps its lane when that lane still exists; otherwise it
	#    merges into the nearest remaining lane.
	for node in current:
		var col := int(node["col"])
		var same := _node_at_col(following, col)
		if not same.is_empty():
			_add_edge(node, same)
		else:
			var nearest := _nearest_node(following, col)
			if not nearest.is_empty():
				_add_edge(node, nearest)

	# 2. A lane that just reopened must receive at least one edge.
	for target in following:
		if _incoming_count(current, target) == 0:
			var source := _nearest_node(current, int(target["col"]))
			if not source.is_empty():
				_add_edge(source, target)

	# 3. Optional extra exit to the lane on the right: the visible decision
	#    point. Leftward extras are impossible, so edges never cross.
	for node in current:
		if node["next"].size() >= 2:
			continue
		var right := _node_at_col(following, int(node["col"]) + 1)
		if right.is_empty() or node["next"].has(str(right["id"])):
			continue
		if _incoming_count(current, right) >= 2:
			continue
		if rng.range_int(0, 99) < 48:
			_add_edge(node, right)

## The map must read as a decision tree, not a corridor: guarantee at least
## two branch points even when the weighted extras are unlucky.
static func _ensure_branches(rows: Array, _rng: GameRng) -> void:
	var branches := 0
	for row in rows:
		for node in row:
			if node["next"].size() >= 2:
				branches += 1
	if branches >= 2:
		return
	for row_index in [1, 4, 2, 3, 5, 0, 6]:
		if branches >= 2:
			break
		var row: Array = rows[row_index]
		var following: Array = rows[row_index + 1]
		for node in row:
			if branches >= 2:
				break
			if node["next"].size() >= 2:
				continue
			var right := _node_at_col(following, int(node["col"]) + 1)
			if right.is_empty() or node["next"].has(str(right["id"])):
				continue
			if _incoming_count(row, right) >= 2:
				continue
			_add_edge(node, right)
			branches += 1

static func _add_edge(from_node: Dictionary, to_node: Dictionary) -> void:
	var target_id := str(to_node["id"])
	if not from_node["next"].has(target_id):
		from_node["next"].append(target_id)

static func _node_at_col(row: Array, col: int) -> Dictionary:
	for node in row:
		if int(node["col"]) == col:
			return node
	return {}

static func _nearest_node(row: Array, col: int) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := 99
	for node in row:
		var distance: int = abs(int(node["col"]) - col)
		if distance < best_distance:
			best_distance = distance
			best = node
	return best

static func _incoming_count(row: Array, target: Dictionary) -> int:
	var target_id := str(target["id"])
	var count := 0
	for node in row:
		if node["next"].has(target_id):
			count += 1
	return count

static func node_by_id(map_data: Dictionary, node_id: String) -> Dictionary:
	for row in map_data.get("rows", []):
		for node in row:
			if str(node["id"]) == node_id:
				return node
	return {}
