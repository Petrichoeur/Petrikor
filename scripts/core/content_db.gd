class_name ContentDB
extends RefCounted

## Loads enemies and events. Cards live in CardDB.

static var enemies: Dictionary = {}
static var events: Array = []
static var errors: Array = []

static func load_enemies(path: String = "res://data/enemies.json") -> Array:
	enemies.clear()
	errors.clear()
	var parsed = _read_json(path)
	if parsed == null:
		errors.append("Ennemis illisibles: %s" % path)
		return errors
	var entries: Array = parsed.get("enemies", []) if parsed is Dictionary else []
	for entry in entries:
		if not entry is Dictionary:
			continue
		var enemy_id := str(entry.get("id", ""))
		if enemy_id.is_empty():
			errors.append("Ennemi sans id.")
			continue
		if enemies.has(enemy_id):
			errors.append("Ennemi dupliqué: %s" % enemy_id)
			continue
		if entry.get("actions", []).is_empty():
			errors.append("%s: aucune action." % enemy_id)
		enemies[enemy_id] = entry
	return errors

static func load_events(path: String = "res://data/events.json") -> Array:
	events.clear()
	errors.clear()
	var parsed = _read_json(path)
	if parsed == null:
		errors.append("Événements illisibles: %s" % path)
		return errors
	var entries: Array = parsed.get("events", []) if parsed is Dictionary else []
	for entry in entries:
		if entry is Dictionary and not str(entry.get("id", "")).is_empty():
			events.append(entry)
	return errors

static func load_story(path: String = "res://data/story.json") -> Dictionary:
	var parsed = _read_json(path)
	return parsed if parsed is Dictionary else {}

static func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	return JSON.parse_string(text)

static func enemy(enemy_id: String) -> Dictionary:
	return enemies.get(enemy_id, {})

static func enemies_for(act: int, tier: String) -> Array:
	var result: Array = []
	for enemy_id in enemies.keys():
		var entry: Dictionary = enemies[enemy_id]
		if int(entry.get("act", 1)) == act and str(entry.get("tier", "normal")) == tier:
			result.append(entry)
	return result

static func events_for(act: int) -> Array:
	var result: Array = []
	for event in events:
		var acts: Array = event.get("acts", [1, 2, 3])
		if acts.has(act):
			result.append(event)
	return result
