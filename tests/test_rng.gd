extends RefCounted

const GameRngScript = preload("res://scripts/core/game_rng.gd")

static func run(r: TestReporter) -> void:
	r.suite("RNG déterministe")
	var a = GameRngScript.new(42)
	var b = GameRngScript.new(42)
	r.equal(a.next(), b.next(), "même seed = même séquence")
	r.equal(a.next(), b.next(), "deuxième tirage identique")

	var c = GameRngScript.new(42)
	var arr := [1, 2, 3, 4, 5]
	c.shuffle(arr)
	r.equal(arr.size(), 5, "shuffle conserve la taille")
	var sorted_copy := arr.duplicate()
	sorted_copy.sort()
	r.equal(sorted_copy, [1, 2, 3, 4, 5], "shuffle conserve les éléments")

	var d = GameRngScript.new(7)
	var counts := {"a": 0, "b": 0}
	for i in range(200):
		var choice = d.weighted_pick([
			{"value": "a", "weight": 3},
			{"value": "b", "weight": 1},
		])
		counts[choice] += 1
	r.check(counts["a"] > counts["b"], "weighted_pick respecte les poids")

	var e = GameRngScript.new(99)
	var f = GameRngScript.new(99)
	r.equal(e.range_int(0, 1000), f.range_int(0, 1000), "range_int est déterministe")
