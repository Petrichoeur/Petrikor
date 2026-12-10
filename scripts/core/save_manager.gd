class_name SaveManager
extends RefCounted

## JSON save of the current run plus small settings.

const RUN_PATH := "user://petrikor_run.json"
const SETTINGS_PATH := "user://petrikor_settings.json"

static func save_run(run: RunState, path: String = RUN_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(run.to_dict(), "\t"))
	file.close()
	return true

static func load_run(path: String = RUN_PATH) -> RunState:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return null
	return RunState.from_dict(parsed)

static func has_run(path: String = RUN_PATH) -> bool:
	return FileAccess.file_exists(path)

static func delete_run(path: String = RUN_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func save_settings(settings: Dictionary, path: String = SETTINGS_PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(settings, "\t"))
	file.close()
	return true

static func load_settings(path: String = SETTINGS_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
