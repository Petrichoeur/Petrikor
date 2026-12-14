class_name GofaiAssets
extends RefCounted
## Central texture and resource loader for Lethal Beat — GOFAI Edition.
## Loads every sliced sprite from `res://gofai/sliced/manifest.json` with caching.

const MANIFEST_PATH := "res://gofai/sliced/manifest.json"
const BACKGROUND_PATH := "res://gofai/backgroundgofai.jpeg"
const AUDIO_PATH := "res://gofai/GOFAI.mp3"
const BEATMAP_PATH := "res://gofai/data/gofai_beatmap.json"

static var _manifest: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("GofaiAssets: missing manifest at %s" % MANIFEST_PATH)
		return
	var txt := FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_manifest = parsed


static func get_texture(sprite_name: String) -> Texture2D:
	ensure_loaded()
	if _tex_cache.has(sprite_name):
		return _tex_cache[sprite_name]
	var path := ""
	if _manifest.has(sprite_name):
		var entry: Dictionary = _manifest[sprite_name]
		path = String(entry.get("path", ""))
	if path.is_empty():
		push_warning("GofaiAssets: unknown sprite '%s'" % sprite_name)
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_tex_cache[sprite_name] = tex
	return tex


static func get_background() -> Texture2D:
	if _tex_cache.has("__bg__"):
		return _tex_cache["__bg__"]
	var tex: Texture2D = null
	if ResourceLoader.exists(BACKGROUND_PATH):
		tex = load(BACKGROUND_PATH) as Texture2D
	if tex == null and FileAccess.file_exists(BACKGROUND_PATH):
		var img := Image.load_from_file(ProjectSettings.globalize_path(BACKGROUND_PATH))
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_tex_cache["__bg__"] = tex
	return tex


static func get_audio_stream() -> AudioStream:
	if ResourceLoader.exists(AUDIO_PATH):
		var res := load(AUDIO_PATH) as AudioStream
		if res != null:
			return res
	if FileAccess.file_exists(AUDIO_PATH):
		var bytes := FileAccess.get_file_as_bytes(AUDIO_PATH)
		var mp3 := AudioStreamMP3.new()
		mp3.data = bytes
		return mp3
	return null


static func get_frames(prefix: String, count: int) -> Array[Texture2D]:
	var arr: Array[Texture2D] = []
	for i in range(count):
		var t := get_texture("%s_%d" % [prefix, i])
		if t != null:
			arr.append(t)
	return arr


static func clear_cache() -> void:
	_tex_cache.clear()
	_manifest.clear()
	_loaded = false
