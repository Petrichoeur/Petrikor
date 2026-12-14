extends SceneTree

## Headless test entry point:
##   godot --headless --path . -s tests/run_tests.gd

const TestReporterScript = preload("res://tests/reporter.gd")

const SUITES := [
	preload("res://tests/test_rng.gd"),
	preload("res://tests/test_combat.gd"),
	preload("res://tests/test_combat_redesign.gd"),
	preload("res://tests/test_archetype_mechanics.gd"),
	preload("res://tests/test_archetypes.gd"),
	preload("res://tests/test_run.gd"),
	preload("res://tests/test_cards.gd"),
	preload("res://tests/test_ui.gd"),
]

func _initialize() -> void:
	var reporter = TestReporterScript.new()
	for suite in SUITES:
		suite.run(reporter)
	reporter.print_summary()
	quit(0 if reporter.failures == 0 else 1)
