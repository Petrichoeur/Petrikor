class_name TestReporter
extends RefCounted

var checks: int = 0
var failures: int = 0
var _suite: String = ""

func suite(name: String) -> void:
	_suite = name
	print("▶ ", name)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("  ✗ [%s] %s" % [_suite, message])

func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (attendu: %s, obtenu: %s)" % [message, str(expected), str(actual)])

func not_null(value: Variant, message: String) -> void:
	check(value != null, message)

func summary() -> String:
	var status := "OK" if failures == 0 else "ÉCHEC"
	return "%s - %d vérifications, %d échec(s)" % [status, checks, failures]

func print_summary() -> void:
	var line := summary()
	if failures == 0:
		print("✔ ", line)
	else:
		printerr("✘ ", line)
