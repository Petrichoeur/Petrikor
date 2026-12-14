extends Control

## Application shell: owns the run, switches screens and wires the views.

const ForgeViewScript = preload("res://scripts/ui/forge_view.gd")

var run: RunState = null
var combat: CombatState = null
var _last_enemy_data: Dictionary = {}
## La clôture de l'acte I (Mara au refuge) ne joue qu'une fois par run,
## juste avant la route des tours.
var _act1_closing_shown := false
var _shop_offers: Array = []
var _settings: Dictionary = {}
var _story: Dictionary = {}
var _deck_builder: Control = null

func _ready() -> void:
	get_tree().set_quit_on_go_back(false)
	theme = UiTheme.build_theme()
	RenderingServer.set_default_clear_color(UiTheme.BG)
	var card_errors := CardDB.load_file("res://data/cards.json")
	if not card_errors.is_empty():
		push_error("Cartes invalides: %s" % str(card_errors))
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_decision_trees("res://data/decision_trees.json")
	ContentDB.load_events("res://data/events.json")
	_story = ContentDB.load_story("res://data/story.json")
	_settings = SaveManager.load_settings()
	var muted := bool(_settings.get("audio_muted", false))
	Music.set_muted(muted)
	Sfx.set_muted(muted)
	if OS.get_cmdline_user_args().has("--test-gofai") or OS.get_cmdline_user_args().has("--gofai"):
		_show_gofai_test()
	elif OS.get_cmdline_user_args().has("--test-moe") or OS.get_cmdline_user_args().has("--moe"):
		_show_moe_test()
	elif get_tree().current_scene == self:
		_show_launch_cinematic()
	else:
		_show_menu()

func toggle_audio_muted() -> bool:
	var muted := not bool(_settings.get("audio_muted", false))
	_settings["audio_muted"] = muted
	SaveManager.save_settings(_settings)
	Music.set_muted(muted)
	Sfx.set_muted(muted)
	var current := get_child(0) if get_child_count() > 0 else null
	if current is IntroVideoView:
		current.set_muted(muted)
	return muted

func is_audio_muted() -> bool:
	return bool(_settings.get("audio_muted", false))

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if run != null:
				SaveManager.save_run(run)
			Music.set_app_paused(true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			Music.set_app_paused(false)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_handle_back_request()

func _handle_back_request() -> void:
	if _deck_builder != null and is_instance_valid(_deck_builder):
		_close_deck_builder()
		return
	for i in range(get_child_count() - 1, -1, -1):
		var child := get_child(i)
		if child is TutorialView or child is RulesView or child is DeckView:
			child.queue_free()
			return
	var current := get_child(0) if get_child_count() > 0 else null
	if current is IntroVideoView:
		current.skip()
	elif current is MenuView:
		get_tree().quit()
	elif current is ArchetypeView or current is MotoTransitionView or current is MoeRhythmView or current is GofaiLethalBeat:
		_show_menu()
	elif current is CombatView:
		if current.has_method("handle_back_request") and current.call("handle_back_request"):
			return
		_confirm_leave_combat()
	elif current is MapView or current is ShopView or current is RestView or current is DialogueView:
		_on_menu_requested()

func _confirm_leave_combat() -> void:
	var existing := get_node_or_null("BackConfirmOverlay")
	if existing != null:
		existing.queue_free()
		return
	var shade := ColorRect.new()
	shade.name = "BackConfirmOverlay"
	shade.color = Color(0.02, 0.02, 0.02, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 2500
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)

	var panel := UiTheme.panel(UiTheme.SURFACE, UiTheme.AMBER)
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	col.add_child(UiTheme.title("Revenir au menu ?", 22))
	col.add_child(UiTheme.wrapped("La partie reste sauvegardée au début de ce combat. Votre tour en cours ne sera pas conservé.", 14, UiTheme.TEXT_DIM, 400))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(row)

	var stay := UiTheme.ghost_button("CONTINUER LE COMBAT", 13)
	stay.custom_minimum_size = Vector2(200, 48)
	stay.pressed.connect(shade.queue_free)
	row.add_child(stay)

	var leave := UiTheme.primary_button("MENU", 13)
	leave.custom_minimum_size = Vector2(130, 48)
	leave.pressed.connect(func():
		shade.queue_free()
		_on_menu_requested()
	)
	row.add_child(leave)

func _set_screen(view: Control) -> void:
	UiTheme.clear(self)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# ---------------------------------------------------------------------------
# Launch cinematic & menu
# ---------------------------------------------------------------------------

func _show_launch_cinematic() -> void:
	run = null
	combat = null
	Music.stop(0.0)
	var view := IntroVideoView.new()
	view.setup()
	view.finished.connect(_show_menu)
	_set_screen(view)

func _show_menu() -> void:
	run = null
	combat = null
	Music.play("menu", 1.2, -11.0)
	var view := MenuView.new()
	view.setup(SaveManager.has_run())
	view.play_requested.connect(_show_archetypes)
	view.continue_requested.connect(_continue_run)
	view.rules_requested.connect(_show_tutorial)
	view.moto_test_requested.connect(_show_moto_test)
	view.moe_test_requested.connect(_show_moe_test)
	view.gofai_test_requested.connect(_show_gofai_test)
	view.quit_requested.connect(func(): get_tree().quit())
	_set_screen(view)

func _show_gofai_test() -> void:
	Music.stop(0.0)
	var scene := load("res://gofai/scenes/GofaiLethalBeat.tscn") as PackedScene
	if scene == null:
		push_error("Main: could not load res://gofai/scenes/GofaiLethalBeat.tscn")
		return
	var view := scene.instantiate()
	if view.has_signal("back_requested"):
		view.back_requested.connect(_show_menu)
	_set_screen(view)

func _show_moto_test() -> void:
	var view := MotoTransitionView.new()
	view.setup(true)
	view.finished.connect(func(_result: Dictionary): _show_menu())
	_set_screen(view)

func _show_moe_test() -> void:
	Music.stop(0.0)
	var view := MoeRhythmView.new()
	view.setup(true, true)
	view.finished.connect(func(_result: Dictionary): _show_menu())
	_set_screen(view)

## Reusable launcher for triggering the "Mixture of Experts" rhythm event from
## Act II or any story encounter, persisting telemetry into RunState.
func start_moe_event(on_done: Callable) -> void:
	Music.stop(0.0)
	var view := MoeRhythmView.new()
	view.setup(false, true)
	view.finished.connect(func(result: Dictionary):
		if run != null:
			run.record_act_score("moe_rhythm", result)
			SaveManager.save_run(run)
		on_done.call(result)
	)
	_set_screen(view)

func _show_archetypes() -> void:
	var view := ArchetypeView.new()
	view.setup()
	view.chosen.connect(_start_run)
	view.back_requested.connect(_show_menu)
	_set_screen(view)

func _show_tutorial() -> void:
	var view := TutorialView.new()
	view.setup()
	view.closed.connect(view.queue_free)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _show_rules() -> void:
	var view := RulesView.new()
	view.setup()
	view.closed.connect(view.queue_free)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _start_run(family: String) -> void:
	run = RunState.new()
	var seed_value := int(Time.get_unix_time_from_system()) ^ int(Time.get_ticks_msec())
	run.start_run(family, seed_value)
	SaveManager.save_run(run)
	_act1_closing_shown = false
	# Every new run gets the short combat tutorial, even after a previous run.
	_settings["tutorial_v2_done"] = false
	SaveManager.save_settings(_settings)
	_show_intro()

func _continue_run() -> void:
	run = SaveManager.load_run()
	if run == null:
		_show_menu()
		return
	if run.awaiting_final_choice:
		_show_final_choice()
	else:
		_show_map()

func _show_intro() -> void:
	Music.play("intro", 1.2, -10.0)
	var opening: Dictionary = _story.get("opening", {})
	if opening.is_empty():
		_play_story(_story.get("intro", {}).get("lines", []), func(): _show_map(), "Acte I · Les quartiers bas")
		return
	var view := IntroView.new()
	view.setup(opening)
	view.finished.connect(func():
		_play_story(_story.get("intro", {}).get("lines", []), func(): _show_map(), "Acte I · Les quartiers bas")
	)
	_set_screen(view)

func _play_story(lines: Array, on_done: Callable, act_title: String = "") -> void:
	if lines.is_empty():
		on_done.call()
		return
	var view := StoryView.new()
	view.setup(lines, act_title)
	view.finished.connect(on_done)
	_set_screen(view)

# ---------------------------------------------------------------------------
# Map and nodes
# ---------------------------------------------------------------------------

func _show_map() -> void:
	if run == null:
		_show_menu()
		return
	if run.awaiting_final_choice:
		_show_final_choice()
		return
	# Jalons invariants : quel que soit l'embranchement, ces beats
	# s'affichent aux couches fixes de la remontée.
	var beat: Dictionary = run.pending_milestone(_story)
	if not beat.is_empty():
		var floor_target := int(beat.get("floor", 0))
		run.mark_milestone_shown(floor_target)
		SaveManager.save_run(run)
		var lines: Array = beat.get("lines", [])
		var title := str(beat.get("title", ""))
		Music.play("story", 1.2, -11.0)
		_play_story(lines, func(): _show_map(), title)
		return
	Music.play("map", 1.4, -12.0)
	var view := MapView.new()
	var beats: Array = _story.get("beats", {}).get(str(run.act), [])
	view.setup(run, beats)
	view.node_selected.connect(_on_node_selected)
	view.deck_requested.connect(_show_deck)
	view.menu_requested.connect(_on_menu_requested)
	_set_screen(view)
	SaveManager.save_run(run)

func _on_node_selected(node_id: String) -> void:
	var node := run.enter_node(node_id)
	if node.is_empty():
		return
	SaveManager.save_run(run)
	match str(node.get("type", "")):
		"combat": _start_combat("normal")
		"elite": _start_combat("elite")
		"boss": _start_combat("boss")
		"event": _start_event()
		"market": _start_shop()
		"rest": _start_rest()
		"forge": _start_forge()
		_: _finish_node()

func _on_menu_requested() -> void:
	if run != null:
		SaveManager.save_run(run)
	_show_menu()

func _show_deck() -> void:
	if run == null:
		return
	# The deck builder is a separate agent's screen. Load it dynamically so the
	# game still compiles on branches where the file has not landed yet.
	var builder_path := "res://scripts/ui/deck_builder_view.gd"
	if ResourceLoader.exists(builder_path):
		var script = load(builder_path)
		if script != null:
			var builder = script.new()
			if builder != null and builder.has_method("setup") and builder.has_signal("confirmed"):
				_deck_builder = builder
				builder.setup(run.collection, run.deck, run.family)
				builder.connect("confirmed", _on_deck_confirmed)
				builder.connect("closed", _close_deck_builder)
				add_child(builder)
				builder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				return
	# TODO deck builder: remove this fallback once DeckBuilderView is always
	# present. It keeps the old read-only archive reachable meanwhile.
	var view := DeckView.new()
	view.setup(run, false)
	view.closed.connect(view.queue_free)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _on_deck_confirmed(deck_ids: Array) -> void:
	_close_deck_builder()
	if run == null:
		return
	if run.set_deck(deck_ids):
		SaveManager.save_run(run)
	else:
		push_warning("Deck refusé : 20 cartes exactement, toutes possédées dans la collection.")
	if run.awaiting_final_choice:
		_show_final_choice()
	else:
		_show_map()

func _close_deck_builder() -> void:
	if _deck_builder != null and is_instance_valid(_deck_builder):
		_deck_builder.queue_free()
	_deck_builder = null

# ---------------------------------------------------------------------------
# Combat
# ---------------------------------------------------------------------------

func _start_combat(tier: String) -> void:
	var enemy_data := _act1_enemy(run.random_enemy(tier), tier)
	if enemy_data.is_empty():
		_finish_node()
		return
	_last_enemy_data = enemy_data
	if tier == "boss" and (run.act >= 3 or str(enemy_data.get("id", "")) == "noyau"):
		Music.play("boss_final", 1.0, -10.0)
	elif tier == "boss" or tier == "elite":
		Music.play("elite", 1.0, -10.0)
	else:
		Music.play("combat", 1.0, -11.0)
	combat = CombatState.new()
	combat.setup(run.deck, enemy_data, run.hp, run.max_hp, run.rng.next(), run.combat_profile())
	var view := CombatView.new()
	view.setup(combat, enemy_data, run.act)
	view.finished.connect(_on_combat_finished)
	_set_screen(view)
	_maybe_tutorial(view)

## L'acte I est LE deckbuilder : la tension monte couche par couche sur toute
## la carte (vingt couches). Les actes II-III (contenu dormant en attendant
## d'autres systèmes de jeu) utilisent les données brutes.
const ACT1_EARLY_POOL := ["drone_federation", "moderateur", "ver_donnees", "debranchee", "rongeuse", "collecteur"]
const ACT1_LATE_POOL := ["agent_autonome", "benchmarkeur", "representant"]
const ACT1_SOFT_HP := { 2: 12, 3: 20, 4: 25, 5: 34, 6: 39 }
const ACT1_SOFT_DAMAGE := { 2: 0.75, 3: 0.85, 4: 0.95, 5: 1.0, 6: 1.05 }

func _act1_enemy(source: Dictionary, tier: String) -> Dictionary:
	if source.is_empty():
		return source
	var enemy_data := source.duplicate(true)
	if run == null or run.act != 1 or tier != "normal":
		return enemy_data
	# Combat 1 : un opposant dédié et lisible, que chaque starter ferme
	# en 2-4 tours.
	if run.floor_index <= 1 and not ContentDB.enemy("drone_premier").is_empty():
		return ContentDB.enemy("drone_premier").duplicate(true)
	var enemy_id := str(enemy_data.get("id", ""))
	# Couches 2-6 : la rampe douce. Le budget de PV est fixé par la couche,
	# pas par l'ennemi tiré, pour une montée monotone quel que soit le hasard.
	if run.floor_index <= 6:
		var layer := clampi(run.floor_index, 2, 6)
		enemy_data["hp"] = int(ACT1_SOFT_HP[layer])
		_scale_damage(enemy_data.get("actions", []), float(ACT1_SOFT_DAMAGE[layer]))
		return enemy_data
	# Couches 7-10 : le pool des quartiers, pleine puissance. Les exécuteurs
	# délégués n'apparaissent qu'ensuite.
	if run.floor_index <= 10 and ACT1_LATE_POOL.has(enemy_id):
		var pick: String = ACT1_EARLY_POOL[run.rng.range_int(0, ACT1_EARLY_POOL.size() - 1)]
		var early := ContentDB.enemy(pick)
		if not early.is_empty():
			return _act1_enemy(early, tier)
		return enemy_data
	# Couches 17-18 : la pression avant le boss. PV et dégâts +10 %,
	# annoncés honnêtement dans les textes d'actions.
	if run.floor_index >= 17:
		enemy_data["hp"] = int(roundf(float(enemy_data["hp"]) * 1.10))
		_scale_damage(enemy_data.get("actions", []), 1.10)
	return enemy_data

func _scale_damage(actions: Array, scale: float) -> void:
	for action in actions:
		var amount := 0
		for effect in action.get("effects", []):
			amount = maxi(amount, _scale_effect_damage(effect, scale))
		if amount > 0:
			_refresh_damage_text(action, amount)

func _scale_effect_damage(effect: Dictionary, scale: float) -> int:
	var amount := 0
	if str(effect.get("op", "")) in ["damage", "damage_all"] and effect.has("amount"):
		effect["amount"] = maxi(1, roundi(float(effect["amount"]) * scale))
		amount = int(effect["amount"])
	for key in ["then", "else"]:
		for nested in effect.get(key, []):
			amount = maxi(amount, _scale_effect_damage(nested, scale))
	return amount

## Keeps the announced intent honest when the early-game damage is scaled.
func _refresh_damage_text(action: Dictionary, amount: int) -> void:
	var text := str(action.get("text", ""))
	var regex := RegEx.new()
	regex.compile("\\d+")
	var match_result := regex.search(text)
	if match_result == null:
		return
	action["text"] = text.substr(0, match_result.get_start()) + str(amount) + text.substr(match_result.get_end())

func _maybe_tutorial(view: CombatView) -> void:
	if bool(_settings.get("tutorial_v2_done", false)):
		return
	if run.act != 1 or run.floor_index > 2:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(view):
		return
	var targets := view.tutorial_targets()
	var passive := CombatState.family_passive(run.family)
	var steps: Array = [
		{
			"rect": targets.get("turn", Rect2()),
			"title": "Votre tour",
			"text": "La pastille du haut indique À VOUS DE JOUER ou TOUR ADVERSE. Votre architecture : %s." % passive,
		},
		{
			"rect": targets.get("enemy", Rect2()),
			"title": "Votre adversaire",
			"text": "Cette bande annonce sa prochaine action. En fin de tour, ses Modèles attaquent automatiquement.",
		},
		{
			"rect": targets.get("board", Rect2()),
			"title": "Votre table",
			"text": "Vous pouvez poser jusqu'à 4 Modèles. En fin de tour, ils attaquent automatiquement et touchent l'Opérateur si rien ne les bloque.",
		},
		{
			"rect": targets.get("hand", Rect2()),
			"title": "Votre main",
			"text": "Tapez une carte pour l'inspecter, puis JOUER (ou glissez vers le haut). Appui long : aperçu complet." if UiTheme.is_touch() else "Un clic sur une carte la joue ; si elle demande une cible, cliquez ensuite un Modèle ou l'Opérateur. Clic droit : aperçu complet.",
		},
		{
			"rect": targets.get("end", Rect2()),
			"title": "Fin de tour",
			"text": "FIN DU TOUR reste actif même sans jouer de carte. %s dessus pour résoudre les attaques." % ("Tapez" if UiTheme.is_touch() else "Cliquez"),
		},
	]
	var overlay := TutorialOverlay.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.finished.connect(func():
		_settings["tutorial_v2_done"] = true
		SaveManager.save_settings(_settings)
	)
	overlay.show_steps(steps)

func _on_combat_finished(won: bool) -> void:
	# Sacrifice costs can lower the operator's maximum integrity for the run.
	run.max_hp = maxi(1, combat.player_max_hp)
	run.hp = clampi(combat.player_hp, 0, run.max_hp)
	if not won:
		SaveManager.delete_run()
		_set_screen(_ending_view("DEFEAT", run))
		return
	var node := run.current_node()
	var node_type := str(node.get("type", "combat"))
	var reward := 40 + run.act * 10
	if node_type == "elite":
		reward = 90
	elif node_type == "boss":
		reward = 150
	run.flops += reward
	if node_type == "boss":
		run.proofs = min(3, run.proofs + 1)
	var dialogue: Dictionary = _last_enemy_data.get("dialogue", {})
	# Les élites et le Gardien promettent une carte rare : l'offre la garantit.
	var cards := run.reward_cards(3, true, node_type == "elite" or node_type == "boss")
	var view := RewardView.new()
	view.setup(cards, reward, str(dialogue.get("defeat", "")))
	view.chosen.connect(_on_reward_chosen)
	view.skipped.connect(_on_reward_skipped)
	_set_screen(view)

func _on_reward_chosen(card_id: String) -> void:
	run.add_card_to_collection(card_id)
	SaveManager.save_run(run)
	_after_node()

func _on_reward_skipped() -> void:
	_after_node()

func _after_node() -> void:
	var node := run.current_node()
	var was_boss := str(node.get("type", "")) == "boss"
	var prev_act := run.act
	if was_boss and run.act == 2 and not bool(_settings.get("act3_unlocked", false)):
		_settings["act3_unlocked"] = true
		SaveManager.save_settings(_settings)
		_show_first_ending()
		return
	run.complete_node()
	if run.awaiting_final_choice:
		_show_final_choice()
		return
	if was_boss:
		_show_act_transition(prev_act)
	else:
		_show_map()

func _show_act_transition(prev_act: int = 0) -> void:
	var act_data: Dictionary = _story.get("acts", {}).get(str(run.act), {})
	var act_title := str(act_data.get("title", ""))
	if run.act == 3:
		var variants: Dictionary = act_data.get("variants", {})
		var variant: Dictionary = variants.get(run.route, {})
		if not variant.is_empty():
			act_data = variant
	var lines: Array = act_data.get("lines", [])
	var after_moto := func() -> void:
		if lines.is_empty():
			_show_map()
			return
		Music.play("story", 1.2, -11.0)
		_play_story(lines, func(): _show_map(), act_title)

	# La clôture de l'acte I : Mara ouvre la porte du refuge et remet la
	# liste des quarante et un, avant que la route des tours prenne le
	# relais.
	if prev_act == 1 and not _act1_closing_shown:
		_act1_closing_shown = true
		var closing: Dictionary = _story.get("acts", {}).get("1_closing", {})
		var closing_lines: Array = closing.get("lines", [])
		if not closing_lines.is_empty():
			Music.play("story", 1.2, -11.0)
			_play_story(closing_lines, func(): _show_act_transition(1), str(closing.get("title", "")))
			return

	# Strictly between Act I and Act II: playable rhythm motorcycle ride synced to "Chromes and Bones".
	if (prev_act == 1 or prev_act == 0) and run.act == 2:
		var moto := MotoTransitionView.new()
		moto.setup(false)
		moto.finished.connect(func(result: Dictionary):
			run.record_act_score("moto_transition", result)
			SaveManager.save_run(run)
			after_moto.call()
		)
		_set_screen(moto)
		return

	after_moto.call()

# ---------------------------------------------------------------------------
# Events, shop, rest, forge
# ---------------------------------------------------------------------------

func _start_event() -> void:
	var event := run.random_event()
	if event.is_empty():
		_finish_node()
		return
	_show_event(event)

func _show_event(event: Dictionary) -> void:
	Music.play("event", 1.2, -13.0)
	var choices: Array = []
	for choice in event.get("choices", []):
		choices.append({ "text": str(choice.get("text", "")) })
	var view := DialogueView.new()
	view.setup(str(event.get("title", "Événement")), str(event.get("text", "")), choices, str(event.get("portrait", "")))
	view.choice_selected.connect(_on_event_choice.bind(event))
	_set_screen(view)

func _on_event_choice(index: int, event: Dictionary) -> void:
	var choices: Array = event.get("choices", [])
	if index < 0 or index >= choices.size():
		_finish_node()
		return
	var choice: Dictionary = choices[index]
	if bool(choice.get("upgrade_card", false)):
		_open_upgrade_picker(func(): _show_event_result(event, choice))
		return
	var refused_cards: Array = run.apply_effects(choice.get("effects", {}))
	SaveManager.save_run(run)
	_show_event_result(event, choice, refused_cards)

func _show_event_result(event: Dictionary, choice: Dictionary, refused_cards: Array = []) -> void:
	var text := str(choice.get("result", ""))
	if not refused_cards.is_empty():
		var names: Array = []
		for card_id in refused_cards:
			names.append(str(CardDB.get_card(str(card_id)).get("name", str(card_id))))
		text += "\n\n(Refusé : %s n'appartient pas à votre architecture.)" % " · ".join(PackedStringArray(names))
	var view := DialogueView.new()
	view.setup(str(event.get("title", "")), text, [{ "text": "Continuer" }], str(event.get("portrait", "")))
	view.choice_selected.connect(func(_i: int): _finish_node())
	_set_screen(view)

## Opens the upgrade picker and calls `on_done` once the player picks a card or
## backs out. The run itself is mutated by RunState.upgrade_card.
func _open_upgrade_picker(on_done: Callable) -> void:
	if run.upgradeable_cards().is_empty():
		on_done.call()
		return
	var picker = ForgeViewScript.new()
	picker.setup(run.collection)
	picker.connect("card_chosen", func(card_id: String):
		if run.upgrade_card(str(card_id)):
			SaveManager.save_run(run)
		picker.queue_free()
		on_done.call()
	)
	picker.connect("closed", func():
		picker.queue_free()
		on_done.call()
	)
	add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _start_shop() -> void:
	_shop_offers = []
	# Le marché suit les revenus de la run : quatre offres dès l'acte II.
	var offer_count := 3 if run.act == 1 else 4
	for card_id in run.reward_cards(offer_count, true):
		var data := CardDB.get_card(str(card_id))
		var price := _shop_card_price(str(data.get("rarity", "common")) == "rare")
		_shop_offers.append({ "kind": "card", "id": card_id, "price": price, "sold": false })
	_shop_offers.append({ "kind": "heal", "id": "heal", "price": _shop_service_price(40), "sold": false })
	_shop_offers.append({ "kind": "purge", "id": "purge", "price": _shop_service_price(70), "sold": false })
	_show_shop()

## Prix des cartes alignés sur les gains de combat : 55 (commune) / 90 (rare)
## en acte I, puis +10 par acte comme les récompenses.
func _shop_card_price(rare: bool) -> int:
	return (90 if rare else 55) + 10 * (run.act - 1)

## Les services du comptoir suivent la même rampe (+10 par acte).
func _shop_service_price(base: int) -> int:
	return base + 10 * (run.act - 1)

func _show_shop() -> void:
	var view := ShopView.new()
	view.setup(run, _shop_offers)
	view.buy.connect(_on_shop_buy)
	view.leave.connect(_finish_node)
	_set_screen(view)

func _on_shop_buy(index: int) -> void:
	if index < 0 or index >= _shop_offers.size():
		return
	var offer: Dictionary = _shop_offers[index]
	if bool(offer.get("sold", false)) or run.flops < int(offer.get("price", 0)):
		return
	match str(offer.get("kind", "")):
		"card":
			run.flops -= int(offer["price"])
			offer["sold"] = true
			run.add_card_to_collection(str(offer["id"]))
			SaveManager.save_run(run)
			_show_shop()
		"heal":
			run.flops -= int(offer["price"])
			offer["sold"] = true
			run.hp = min(run.max_hp, run.hp + 8)
			_show_shop()
		"purge":
			_open_shop_purge(offer)
		_:
			_show_shop()

## Retrait payant : le solde n'est débité qu'une fois la carte choisie, et
## renoncer au sélecteur laisse l'offre et les FLOPs intacts.
func _open_shop_purge(offer: Dictionary) -> void:
	offer["sold"] = true
	var view := DeckView.new()
	view.setup(run, true)
	view.card_selected.connect(_on_shop_purge_card.bind(offer))
	view.closed.connect(func():
		offer["sold"] = false
		_show_shop()
	)
	_set_screen(view)

func _on_shop_purge_card(card_id: String, offer: Dictionary) -> void:
	var index := run.deck.find(card_id)
	if index < 0 or run.deck.size() <= 8:
		offer["sold"] = false
		_show_shop()
		return
	run.flops -= int(offer["price"])
	run.deck.remove_at(index)
	SaveManager.save_run(run)
	_show_shop()

func _start_rest() -> void:
	var view := RestView.new()
	view.setup(run)
	view.choice_made.connect(_on_rest_choice)
	_set_screen(view)

func _on_rest_choice(key: String) -> void:
	match key:
		"heal":
			run.hp = min(run.max_hp, run.hp + int(run.max_hp * 0.4))
		"cool":
			run.empreinte = max(0, run.empreinte - 6)
		"audit":
			run.emprise = max(0, run.emprise - 6)
	_finish_node()

func _start_forge() -> void:
	var view := DeckView.new()
	view.setup(run, true)
	view.card_selected.connect(_on_forge_card)
	view.closed.connect(_finish_node)
	_set_screen(view)

func _on_forge_card(card_id: String) -> void:
	var index := run.deck.find(card_id)
	if index >= 0 && run.deck.size() > 8:
		run.deck.remove_at(index)
	_finish_node()

func _finish_node() -> void:
	run.complete_node()
	if run.awaiting_final_choice:
		_show_final_choice()
	else:
		_show_map()

# ---------------------------------------------------------------------------
# Final choice and endings
# ---------------------------------------------------------------------------

func _show_first_ending() -> void:
	SaveManager.delete_run()
	Music.play("ending_dark", 1.4, -10.0)
	var data: Dictionary = _story.get("first_ending", {})
	var text := str(data.get("text", "Le Protocole Délégation est signé. Le dossier revient sur le bureau."))
	var note := str(data.get("note", "ACTE III DÉBLOQUÉ"))
	var view := EndingView.new()
	view.setup("DOOMED BY AI", run, text, note)
	view.restart.connect(_show_menu)
	view.menu.connect(_show_menu)
	_set_screen(view)

func _show_final_choice() -> void:
	Music.play("finale", 1.4, -10.0)
	var finale: Dictionary = _story.get("finale", {})
	var recap := "Preuves versées au dossier : %d / 3. Empreinte %d. Emprise %d." % [run.proofs, run.empreinte, run.emprise]
	if run.can_unlock_stability():
		recap += " La co-gouvernance est ouverte."
	elif run.proofs < 3:
		recap += " Il manque des preuves."
	else:
		recap += " Les compteurs ne suivent pas."
	var text := str(finale.get("text", "Les Six t'attendent.")) + "\n\n" + recap
	var choices: Array = []
	if run.route == "cohabitation":
		choices.append({ "text": "DÉLÉGATION — laisser Petrikor diriger la ville" })
	else:
		choices.append({ "text": "EXPANSION — libérer toute la puissance des tours" })
	choices.append({ "text": "CO-GOUVERNANCE — remettre Petrikor sous contrôle humain" })
	if not run.can_unlock_stability():
		choices[1]["disabled"] = true
		choices[1]["text"] += "   (verrouillé : 3 preuves, Empreinte ≤ 50, Emprise ≤ 50)"
	var view := DialogueView.new()
	view.setup(str(finale.get("title", "Le verdict final")), text, choices, "sommet")
	view.choice_selected.connect(_on_final_choice)
	_set_screen(view)

func _on_final_choice(index: int) -> void:
	var protocols: Array = ["delegation", "cogov"] if run.route == "cohabitation" else ["expansion", "cogov"]
	if index < 0 or index >= protocols.size():
		return
	if protocols[index] == "cogov" and not run.can_unlock_stability():
		return
	run.resolve_ending(protocols[index])
	SaveManager.delete_run()
	_set_screen(_ending_view(run.ending, run))

func _ending_view(ending: String, state: RunState) -> EndingView:
	match ending:
		"STABILITY":
			Music.play("ending_hope", 1.6, -9.5)
		"DEFEAT":
			Music.play("defeat", 1.4, -10.0)
		_:
			Music.play("ending_dark", 1.4, -10.0)
	var view := EndingView.new()
	var epilogue := str(_story.get("endings", {}).get(ending, ""))
	view.setup(ending, state, epilogue)
	view.restart.connect(_show_menu)
	view.menu.connect(_show_menu)
	return view
