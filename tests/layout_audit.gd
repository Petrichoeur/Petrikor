extends Node

## Geometry audit: builds each screen and reports measurable layout problems
## (overflow, clipped text, zero-size controls, tiny buttons/cards).
##   godot --headless --path . res://tests/LayoutAudit.tscn

const VIEWPORT := Vector2(1280, 720)
var _audit_viewport := VIEWPORT

func _ready() -> void:
	CardDB.load_file("res://data/cards.json")
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_events("res://data/events.json")

	await _frames(1)
	await _run_suite("desktop", Vector2i(1280, 720), false)
	await _run_suite("mobile", Vector2i(1600, 720), true)
	await _run_combat_window("window_760", Vector2i(1280, 760))
	await _run_combat_window("steam_deck", Vector2i(1280, 800))
	UiTheme.force_mobile = false
	get_tree().quit()

## Taller desktop windows (1280x760 windowed, 1280x800 Steam Deck) must keep
## all five hand frames above the bottom edge. This rebuilds combat only.
func _run_combat_window(label: String, win_size: Vector2i) -> void:
	UiTheme.force_mobile = false
	_audit_viewport = Vector2(win_size)
	get_tree().root.size = win_size
	await _frames(2)
	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(2)
	main._start_run("dense")
	await _frames(2)
	var enemy: Dictionary = ContentDB.enemy("ferme_calcul")
	var combat := CombatState.new()
	combat.setup(main.run.deck, enemy, 26, 30, 4242)
	combat.resources = { "gpu": 3 }
	combat.board.clear()
	for card_id in ["dense_model_rempart_65b", "gofai_model_symbolique_v1_0_2b", "latent_model_reveur_v2_3_8b"]:
		var model := ModelInstance.create(CardInstance.create(card_id), 2)
		model.can_attack = true
		combat.board.append(model)
	combat.summon_model("enemy_ferme", "enemy")
	combat.summon_model("enemy_ver", "enemy")
	combat.hand.clear()
	for card_id in ["dense_tactic_rupture", "dense_upgrade_quantization_4bit", "dense_model_marteau_7b", "gofai_upgrade_guardrail", "dense_tactic_analyse"]:
		combat.hand.append(CardInstance.create(card_id))
	var combat_view := CombatView.new()
	combat_view.setup(combat, enemy, 2)
	main._set_screen(combat_view)
	await _frames(3)
	_audit("%s/combat" % label, main)
	main.queue_free()
	await _frames(1)

func _run_suite(label: String, win_size: Vector2i, mobile: bool) -> void:
	UiTheme.force_mobile = mobile
	_audit_viewport = Vector2(win_size)
	get_tree().root.size = win_size
	await _frames(2)

	var main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(2)
	_audit("%s/menu" % label, main)

	main._show_launch_cinematic()
	await _frames(2)
	_audit("%s/launch_video" % label, main)
	main._show_menu()
	await _frames(2)

	main._show_archetypes()
	await _frames(2)
	_audit("%s/archetype" % label, main)

	main._start_run("dense")
	await _frames(2)
	_audit("%s/intro" % label, main)

	var story_lines: Array = main._story.get("intro", {}).get("lines", [])
	if not story_lines.is_empty():
		var story := StoryView.new()
		story.setup(story_lines, "Acte I · Le pré-entraînement")
		main._set_screen(story)
		await _frames(2)
		_audit("%s/story" % label, main)
		for i in range(2):
			story._advance()
		await _frames(2)
		_audit("%s/story (hist)" % label, main)

	main.run.reachable = [main.run.map_data["rows"][0][0]["id"]]
	main._show_map()
	await _frames(2)
	_audit("%s/map" % label, main)

	var enemy: Dictionary = ContentDB.enemy("ferme_calcul")
	var combat := CombatState.new()
	combat.setup(main.run.deck, enemy, 26, 30, 4242)
	var combat_view := CombatView.new()
	combat_view.setup(combat, enemy, 1)
	main._set_screen(combat_view)
	await _frames(2)
	_audit("%s/combat (dep)" % label, main)

	combat.resources = { "gpu": 3 }
	combat.board.clear()
	for card_id in ["dense_model_rempart_65b", "gofai_model_symbolique_v1_0_2b", "latent_model_reveur_v2_3_8b"]:
		var model := ModelInstance.create(CardInstance.create(card_id), 2)
		model.can_attack = true
		combat.board.append(model)
	combat.board[0].upgrades.append(CardInstance.create("gofai_upgrade_fine_tuning_d_archive"))
	combat.board[0].recalc()
	combat.summon_model("enemy_ferme", "enemy")
	combat.summon_model("enemy_ver", "enemy")
	combat.hand.clear()
	for card_id in ["dense_tactic_rupture", "dense_upgrade_quantization_4bit", "dense_model_marteau_7b", "gofai_upgrade_guardrail", "dense_tactic_analyse"]:
		combat.hand.append(CardInstance.create(card_id))
	combat.log_message("Tour 3. La Ferme de Calcul accélère.")
	combat.log_message("Rupture jouée sur le Ventilateur.")
	combat.changed.emit()
	await _frames(2)
	_audit("%s/combat (plein)" % label, main)

	var reward := RewardView.new()
	reward.setup(main.run.reward_cards(3, true), 90, "Vous avez gagné... un peu de chaleur en moins.")
	main._set_screen(reward)
	await _frames(2)
	_audit("%s/reward" % label, main)

	main._start_shop()
	await _frames(2)
	_audit("%s/shop" % label, main)

	main._start_rest()
	await _frames(2)
	_audit("%s/rest" % label, main)

	main._show_deck()
	await _frames(2)
	_audit("%s/archive" % label, main)

	main._start_forge()
	await _frames(2)
	_audit("%s/forge (ret)" % label, main)

	var upgrade := ForgeView.new()
	upgrade.setup(main.run.collection)
	main._set_screen(upgrade)
	await _frames(2)
	_audit("%s/forge (amel)" % label, main)

	var event: Dictionary = ContentDB.events[0]
	var dialogue := DialogueView.new()
	dialogue.setup(str(event["title"]), str(event["text"]), event["choices"], str(event.get("portrait", "")))
	main._set_screen(dialogue)
	await _frames(2)
	_audit("%s/event" % label, main)

	main.run.awaiting_final_choice = true
	main.run.proofs = 3
	main.run.empreinte = 42
	main.run.emprise = 38
	main._show_final_choice()
	await _frames(2)
	_audit("%s/final_choice" % label, main)

	main._set_screen(main._ending_view("STABILITY", main.run))
	await _frames(2)
	_audit("%s/ending" % label, main)

	var rules := RulesView.new()
	rules.setup()
	main._set_screen(rules)
	await _frames(2)
	_audit("%s/rules" % label, main)

	var moe := MoeRhythmView.new()
	moe.setup(true, false)
	main._set_screen(moe)
	await _frames(2)
	_audit("%s/moe_rhythm" % label, main)

	main.queue_free()
	await _frames(1)

func _frames(count: int) -> void:
	for i in range(count):
		await get_tree().process_frame

func _audit(screen_name: String, root: Node) -> void:
	var report := { "controls": 0, "overflow": 0, "zero": 0, "clipped": 0, "tiny_button": 0, "tiny_card": 0, "low_contrast": 0, "overlap": 0 }
	var issues: Array = []
	_walk(root, screen_name, report, issues, { "in_scroll": false, "in_card": false, "in_clip": false })
	print("AUDIT %-16s controls=%d overflow=%d zero=%d clipped=%d tiny_btn=%d tiny_card=%d low_contrast=%d overlap=%d" % [
		screen_name, report["controls"], report["overflow"], report["zero"], report["clipped"], report["tiny_button"], report["tiny_card"], report["low_contrast"], report["overlap"],
	])
	for i in range(min(issues.size(), 10)):
		print("   - ", issues[i])

func _walk(node: Node, path: String, report: Dictionary, issues: Array, ctx: Dictionary) -> void:
	_check_label_overlaps(node, path, report, issues)
	for child in node.get_children():
		var child_path := path + "/" + str(child.name)
		var in_scroll: bool = ctx["in_scroll"]
		var in_card: bool = ctx["in_card"]
		var in_clip: bool = ctx.get("in_clip", false)
		if child is Control and child.visible and not child.has_meta("ui_spacer"):
			var control: Control = child
			in_clip = in_clip or control.clip_contents
			report["controls"] += 1
			in_scroll = in_scroll or control is ScrollContainer
			in_card = in_card or control is CardView
			var rect := control.get_global_rect()
			if rect.size.x <= 0.5 or rect.size.y <= 0.5:
				report["zero"] += 1
				issues.append("ZERO %s [%s] %s" % [child_path, control.get_class(), str(rect)])
			elif not in_scroll and not in_clip and (rect.position.x < -2 or rect.position.y < -2 or rect.end.x > _audit_viewport.x + 2 or rect.end.y > _audit_viewport.y + 2):
				report["overflow"] += 1
				issues.append("OVERFLOW %s [%s] %s" % [child_path, control.get_class(), str(rect)])
			if control is Label and not in_card:
				var label: Label = control
				if not label.text.is_empty():
					var minimum := label.get_minimum_size()
					if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
						if minimum.y > rect.size.y + 1.5:
							report["clipped"] += 1
							issues.append("CLIP-H %s '%s' rect=%s min=%s" % [child_path, label.text.substr(0, 32), str(rect.size), str(minimum)])
					elif not label.clip_text and minimum.x > rect.size.x + 1.5:
						report["clipped"] += 1
						issues.append("CLIP-W %s '%s' rect=%s min=%s" % [child_path, label.text.substr(0, 32), str(rect.size), str(minimum)])
			if control is Button and rect.size.y < 22:
				report["tiny_button"] += 1
				issues.append("TINY-BTN %s %s" % [child_path, str(rect.size)])
			if control is CardView and rect.size.x < 90:
				report["tiny_card"] += 1
				issues.append("TINY-CARD %s %s" % [child_path, str(rect.size)])
			if control is Label and not in_card and not (control as Label).text.is_empty():
				var ratio := _contrast_ratio(control as Label)
				if ratio > 0.0 and ratio < _contrast_threshold(control as Label):
					report["low_contrast"] += 1
					issues.append("CONTRAST %.2f %s '%s'" % [ratio, child_path, (control as Label).text.substr(0, 32)])
		_walk(child, child_path, report, issues, { "in_scroll": in_scroll, "in_card": in_card, "in_clip": in_clip })

func _check_label_overlaps(node: Node, path: String, report: Dictionary, issues: Array) -> void:
	var labels: Array = []
	for child in node.get_children():
		if child is Label and child.visible and not (child as Label).text.is_empty():
			labels.append(child)
	for i in range(labels.size()):
		for j in range(i + 1, labels.size()):
			var a: Rect2 = (labels[i] as Label).get_global_rect()
			var b: Rect2 = (labels[j] as Label).get_global_rect()
			var inter := a.intersection(b)
			if inter.size.x > 4 and inter.size.y > 4:
				var smaller: float = min(a.get_area(), b.get_area())
				if smaller > 0 and inter.get_area() / smaller > 0.35:
					report["overlap"] += 1
					issues.append("OVERLAP %s/%s '%s' <> '%s'" % [path, labels[i].name, (labels[i] as Label).text.substr(0, 16), (labels[j] as Label).text.substr(0, 16)])

func _contrast_threshold(label: Label) -> float:
	var font_size := label.get_theme_font_size("font_size")
	return 3.0 if font_size >= 18 else 4.5

func _contrast_ratio(label: Label) -> float:
	var fg := label.get_theme_color("font_color")
	var bg := UiTheme.BG
	var node := label.get_parent()
	while node != null:
		if node is PanelContainer:
			var panel_style := (node as PanelContainer).get_theme_stylebox("panel")
			if panel_style is StyleBoxFlat:
				var candidate := (panel_style as StyleBoxFlat).bg_color
				bg = _composite(candidate, bg)
				break
		elif node is Button:
			var button_style := (node as Button).get_theme_stylebox("normal")
			if button_style is StyleBoxFlat:
				var candidate := (button_style as StyleBoxFlat).bg_color
				bg = _composite(candidate, bg)
				break
		node = node.get_parent()
	fg = _composite(fg, bg)
	var l1 := _luminance(fg)
	var l2 := _luminance(bg)
	var lighter: float = max(l1, l2)
	var darker: float = min(l1, l2)
	return (lighter + 0.05) / (darker + 0.05)

func _composite(top: Color, under: Color) -> Color:
	var a := top.a
	return Color(
		top.r * a + under.r * (1.0 - a),
		top.g * a + under.g * (1.0 - a),
		top.b * a + under.b * (1.0 - a),
		1.0
	)

func _luminance(color: Color) -> float:
	var r := color.r
	var g := color.g
	var b := color.b
	if r <= 0.03928: r = r / 12.92
	else: r = pow((r + 0.055) / 1.055, 2.4)
	if g <= 0.03928: g = g / 12.92
	else: g = pow((g + 0.055) / 1.055, 2.4)
	if b <= 0.03928: b = b / 12.92
	else: b = pow((b + 0.055) / 1.055, 2.4)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b
