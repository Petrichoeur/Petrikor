class_name MapGenerator
extends RefCounted

## Generates one act as a braided decision tree: eight layers, three lanes, one
## boss. The side lanes stay on their side or move to the centre; the centre
## lane is the pivot that can switch to either side. Choices therefore lead to
## genuinely different sequences instead of two parallel rails. The left lane
## is the main route, the centre is the pivot, the right lane is the detour.

const ROWS := 8
const COLS := 3
const BOSS_ROW := ROWS - 1
const MAIN_COL := 0
const BOSS_COL := 1

## Row 0 opens with two entries. Rows 1-6 have three lanes; the last row is
## the single boss.
static func _row_plan(_rng: GameRng) -> Array:
	var plan: Array = [[0, 2]]
	for row in range(1, ROWS - 1):
		plan.append([0, 1, 2])
	plan.append([BOSS_COL])
	return plan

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
		_connect(rows[row], rows[row + 1])

	# Act I climbs the city, Act II climbs the towers, Act III goes down into
	# the Noyau. The view uses this to orient the board and its arrows.
	var direction := "descente" if act >= 3 else "ascension"
	return { "act": act, "direction": direction, "rows": rows }

## Left lane = main route (safe), centre = pivot, right = detour. The node
## types are tied to the lane so a chosen branch really changes the run.
static func _node_type(row: int, col: int, rng: GameRng) -> String:
	if row == 0:
		return "combat" if col == 0 else "event"
	if row == BOSS_ROW:
		return "boss"
	var main := col == 0
	var centre := col == 1
	match row:
		1:
			return "event" if main else ("combat" if centre else "forge")
		2:
			return "combat" if main else ("elite" if centre else "combat")
		3:
			return "rest" if main else ("event" if centre else "market")
		4:
			return ("event" if main else ("elite" if centre else "forge")) if rng.range_int(0, 1) == 0 else ("elite" if main else ("forge" if centre else "event"))
		5:
			return "combat" if main else ("elite" if centre else "market")
		6:
			return "rest" if main else ("forge" if centre else "combat")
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

static func _connect(current: Array, following: Array) -> void:
	# Sparse, directed braid: the two side lanes can stay or move inward, the
	# centre lane can stay or switch to either side. No node opens on every
	# node of the next layer, so each decision changes the actual sequence.
	if following.size() == 1:
		for node in current:
			_add_edge(node, following[0])
		return
	for node in current:
		var col := int(node["col"])
		var targets: Array = []
		match col:
			0:
				targets = [0, 1] if following.size() > 1 else [0]
			1:
				targets = [0, 1, 2] if following.size() > 2 else [0, 1]
			2:
				targets = [1, 2] if following.size() > 1 else [0]
		for target_col in targets:
			var target := _node_at_col(following, int(target_col))
			if not target.is_empty():
				_add_edge(node, target)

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
