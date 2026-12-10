class_name MapGenerator
extends RefCounted

## Generates one act of the run path. Edges only go forward (same column or
## one to the right), so the graph never crosses itself and stays readable.

const ROWS := 12
const COLS := 3

static func generate(act: int, rng: GameRng) -> Dictionary:
	var rows: Array = []
	for row in range(ROWS):
		var nodes: Array = []
		var count := 1 if row == ROWS - 1 else COLS
		for col in range(count):
			nodes.append({
				"id": "a%d_r%d_c%d" % [act, row, col],
				"type": _node_type(act, row, rng),
				"row": row,
				"col": col,
				"next": [],
				"visited": false,
			})
		rows.append(nodes)

	for row in range(ROWS - 1):
		var current: Array = rows[row]
		var following: Array = rows[row + 1]
		if following.size() == 1:
			for node in current:
				node["next"].append(following[0]["id"])
			continue
		for node in current:
			var col: int = int(node["col"])
			var candidates: Array = [col]
			if col + 1 < following.size() and rng.range_int(0, 1) == 0:
				candidates.append(col + 1)
			for target_col in candidates:
				var target_id := str(following[target_col]["id"])
				if not node["next"].has(target_id):
					node["next"].append(target_id)
		# every node must be reachable from below
		for next_node in following:
			var incoming := false
			for node in current:
				if node["next"].has(next_node["id"]):
					incoming = true
					break
			if not incoming:
				var nearest: Dictionary = current[0]
				for node in current:
					if abs(int(node["col"]) - int(next_node["col"])) < abs(int(nearest["col"]) - int(next_node["col"])):
						nearest = node
				if int(nearest["col"]) > int(next_node["col"]):
					nearest = current[int(next_node["col"])] if int(next_node["col"]) < current.size() else nearest
				nearest["next"].append(next_node["id"])

	return { "act": act, "rows": rows }

static func _node_type(act: int, row: int, rng: GameRng) -> String:
	if row == 0:
		return "combat"
	if row == ROWS - 1:
		return "boss"
	if row == ROWS - 2:
		return "rest"
	var entries: Array = [
		{ "value": "combat", "weight": 46 },
		{ "value": "event", "weight": 20 },
		{ "value": "rest", "weight": 10 },
		{ "value": "market", "weight": 9 },
		{ "value": "forge", "weight": 7 },
	]
	if row >= 4:
		entries.append({ "value": "elite", "weight": 7 + act * 2 })
	var picked := str(rng.weighted_pick(entries))
	if row <= 1:
		picked = "combat"
	return picked

static func node_by_id(map_data: Dictionary, node_id: String) -> Dictionary:
	for row in map_data.get("rows", []):
		for node in row:
			if str(node["id"]) == node_id:
				return node
	return {}
