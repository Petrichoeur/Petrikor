class_name GameRng
extends RefCounted

## Deterministic, seedable PRNG used for every random decision in a run.
## We keep our own implementation so a seed reproduces a run exactly,
## independent of the Godot version.

var _state: int

func _init(seed_value: int = 2099) -> void:
	_state = seed_value & 0x7fffffff
	if _state == 0:
		_state = 2099

func next() -> int:
	_state = (_state * 1103515245 + 12345) & 0x7fffffff
	return _state

func range_int(min_value: int, max_value: int) -> int:
	if max_value <= min_value:
		return min_value
	return min_value + (next() % (max_value - min_value + 1))

func pick(values: Array) -> Variant:
	if values.is_empty():
		return null
	return values[range_int(0, values.size() - 1)]

func shuffle(values: Array) -> Array:
	for i in range(values.size() - 1, 0, -1):
		var j := range_int(0, i)
		var tmp = values[i]
		values[i] = values[j]
		values[j] = tmp
	return values

func weighted_pick(entries: Array) -> Variant:
	# entries: [{ "value": ..., "weight": int }, ...]
	var total := 0
	for entry in entries:
		total += int(entry.get("weight", 1))
	if total <= 0:
		return null
	var roll := range_int(0, total - 1)
	for entry in entries:
		roll -= int(entry.get("weight", 1))
		if roll < 0:
			return entry.get("value")
	return entries[entries.size() - 1].get("value")

func get_state() -> int:
	return _state

func set_state(value: int) -> void:
	_state = value & 0x7fffffff
	if _state == 0:
		_state = 2099
