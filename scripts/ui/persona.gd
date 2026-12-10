class_name Persona
extends RefCounted

## The auditor's sprite set, extracted from persona.png into four directions
## of four frames each.

const DIR := "res://assets/persona/"
static var _cache: Dictionary = {}

static func frames(direction: String) -> Array:
	if _cache.has(direction):
		return _cache[direction]
	var out: Array = []
	for i in range(4):
		var path := DIR + direction + "_%d.png" % i
		if ResourceLoader.exists(path):
			out.append(load(path))
	if out.is_empty():
		var fallback := DIR + "front_0.png"
		if ResourceLoader.exists(fallback):
			out.append(load(fallback))
	_cache[direction] = out
	return out

static func idle() -> Texture2D:
	var set := frames("front")
	return set[0] if not set.is_empty() else null
