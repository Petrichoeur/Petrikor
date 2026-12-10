extends Node
func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._start_run("dense")
	await get_tree().process_frame
	for row in range(5):
		for node in main.run.map_data["rows"][row]:
			main.run.visited.append(node["id"])
	main.run.reachable = [main.run.map_data["rows"][5][1]["id"]]
	main._show_map()
	await get_tree().process_frame
	await get_tree().process_frame
	var mv = main.get_child(0)
	print("visited last: ", main.run.visited.back())
	print("nodes: ", mv._canvas.nodes.size())
	print("walker pos: ", mv._canvas.walker.position, " size: ", mv._canvas.walker.size)
	print("canvas pos: ", mv._canvas.position, " vp: ", mv._viewport.size, " canvas size: ", mv._canvas.size)
	print("visible: ", mv._canvas.walker.visible, " z: ", mv._canvas.walker.z_index)
	get_tree().quit()
