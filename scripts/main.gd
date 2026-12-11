extends Control

## Application shell: owns the run, switches screens and wires the views.

const ForgeViewScript = preload("res://scripts/ui/forge_view.gd")

var run: RunState = null
var combat: CombatState = null
var _last_enemy_data: Dictionary = {}
var _shop_offers: Array = []
var _settings: Dictionary = {}
var _story: Dictionary = {}
var _deck_builder: Control = null

func _ready() -> void:
	theme = UiTheme.build_theme()
	RenderingServer.set_default_clear_color(UiTheme.BG)
	var card_errors := CardDB.load_file("res://data/cards.json")
	if not card_errors.is_empty():
		push_error("Cartes invalides: %s" % str(card_errors))
	ContentDB.load_enemies("res://data/enemies.json")
	ContentDB.load_events("res://data/events.json")
	_story = ContentDB.load_story("res://data/story.json")
	_settings = SaveManager.load_settings()
	_show_menu()

func _set_screen(view: Control) -> void:
	UiTheme.clear(self)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# ---------------------------------------------------------------------------
# Menu
# ---------------------------------------------------------------------------

func _show_menu() -> void:
	run = null
	combat = null
	var view := MenuView.new()
	view.setup(SaveManager.has_run())
	view.play_requested.connect(_show_archetypes)
	view.continue_requested.connect(_continue_run)
	view.rules_requested.connect(_show_tutorial)
	view.quit_requested.connect(func(): get_tree().quit())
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
	var enemy_data := _early_enemy(run.random_enemy(tier), tier)
	if enemy_data.is_empty():
		_finish_node()
		return
	_last_enemy_data = enemy_data
	combat = CombatState.new()
	combat.setup(run.deck, enemy_data, run.hp, run.max_hp, run.rng.next(), run.combat_profile())
	var view := CombatView.new()
	view.setup(combat, enemy_data, run.act)
	view.finished.connect(_on_combat_finished)
	_set_screen(view)
	_maybe_tutorial(view)

## Act I opens with a short, readable fight and ramps up with the floor.
## Acts II-III and the balance simulator use the raw enemy data.
func _early_enemy(source: Dictionary, tier: String) -> Dictionary:
	if source.is_empty():
		return source
	var enemy_data := source.duplicate(true)
	if run == null or run.act != 1 or tier != "normal":
		return enemy_data
	# Combat 1: a dedicated, readable tutorial opponent. Low HP and only two
	# light attacks, so every starter family closes it in 2-4 turns.
	if run.floor_index <= 1 and not ContentDB.enemy("drone_premier").is_empty():
		return ContentDB.enemy("drone_premier").duplicate(true)
	# Combats 2-6: the HP budget is set by the layer, not by the randomly
	# picked enemy, so the ramp is monotone whatever the draw. Damage rises
	# on the same layers. From layer 7 the normal act-I stats apply.
	if run.floor_index <= 6:
		var early_hp := { 2: 12, 3: 20, 4: 25, 5: 34, 6: 39 }
		var early_damage := { 2: 0.75, 3: 0.85, 4: 0.95, 5: 1.0, 6: 1.05 }
		var layer := clampi(run.floor_index, 2, 6)
		enemy_data["hp"] = int(early_hp[layer])
		_scale_damage(enemy_data.get("actions", []), float(early_damage[layer]))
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
			"text": "Un clic sur une carte la joue ; si elle demande une cible, cliquez ensuite un Modèle ou l'Opérateur. Clic droit : aperçu complet.",
		},
		{
			"rect": targets.get("end", Rect2()),
			"title": "Fin de tour",
			"text": "FIN DU TOUR reste actif même sans jouer de carte. Cliquez dessus pour résoudre les attaques.",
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
	var cards := run.reward_cards(3, true)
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
		_show_act_transition()
	else:
		_show_map()

func _show_act_transition() -> void:
	var act_data: Dictionary = _story.get("acts", {}).get(str(run.act), {})
	var act_title := str(act_data.get("title", ""))
	if run.act == 3:
		var variants: Dictionary = act_data.get("variants", {})
		var variant: Dictionary = variants.get(run.route, {})
		if not variant.is_empty():
			act_data = variant
	var lines: Array = act_data.get("lines", [])
	if lines.is_empty():
		_show_map()
		return
	_play_story(lines, func(): _show_map(), act_title)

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
	run.apply_effects(choice.get("effects", {}))
	SaveManager.save_run(run)
	_show_event_result(event, choice)

func _show_event_result(event: Dictionary, choice: Dictionary) -> void:
	var view := DialogueView.new()
	view.setup(str(event.get("title", "")), str(choice.get("result", "")), [{ "text": "Continuer" }], str(event.get("portrait", "")))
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
	for card_id in run.reward_cards(3, true):
		var data := CardDB.get_card(str(card_id))
		var price := 90 if str(data.get("rarity", "common")) == "rare" else 55
		_shop_offers.append({ "kind": "card", "id": card_id, "price": price, "sold": false })
	_shop_offers.append({ "kind": "heal", "id": "heal", "price": 40, "sold": false })
	_show_shop()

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
	run.flops -= int(offer["price"])
	offer["sold"] = true
	match str(offer.get("kind", "")):
		"card":
			run.add_card_to_collection(str(offer["id"]))
			SaveManager.save_run(run)
		"heal":
			run.hp = min(run.max_hp, run.hp + 8)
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
	var data: Dictionary = _story.get("first_ending", {})
	var text := str(data.get("text", "Le Protocole Délégation est signé. Le dossier revient sur le bureau."))
	var note := str(data.get("note", "ACTE III DÉBLOQUÉ"))
	var view := EndingView.new()
	view.setup("DOOMED BY AI", run, text, note)
	view.restart.connect(_show_menu)
	view.menu.connect(_show_menu)
	_set_screen(view)

func _show_final_choice() -> void:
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
	var view := EndingView.new()
	var epilogue := str(_story.get("endings", {}).get(ending, ""))
	view.setup(ending, state, epilogue)
	view.restart.connect(_show_menu)
	view.menu.connect(_show_menu)
	return view
