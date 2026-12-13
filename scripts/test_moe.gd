extends Control

## Direct standalone entry point for testing the Mixture of Experts rhythm event:
##   godot --path . res://scenes/TestMoe.tscn
##   make test_moe

func _ready() -> void:
	theme = UiTheme.build_theme()
	RenderingServer.set_default_clear_color(Color(0.03, 0.04, 0.07))
	var settings := SaveManager.load_settings()
	var muted := bool(settings.get("audio_muted", false))
	Music.set_muted(muted)
	Sfx.set_muted(muted)

	var view := MoeRhythmView.new()
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.setup(true, true)
	view.finished.connect(func(result: Dictionary):
		print("TEST_MOE RESULT: ", JSON.stringify(result))
		get_tree().quit()
	)
