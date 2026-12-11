class_name EffectResolver
extends RefCounted

## Interprets the declarative effects of cards and enemy action-cards.
## Targets are relative to the source: an enemy action that says
## "enemy_model" hits the player's Models, while the same wording on a player
## card hits the enemy's Models.

static func resolve(effects: Array, source, target, combat) -> void:
	if effects == null:
		return
	for effect in effects:
		if combat.ended:
			return
		if effect is Dictionary:
			resolve_one(effect, source, target, combat)

static func resolve_one(effect: Dictionary, source, target, combat) -> void:
	var kind := str(effect.get("op", ""))
	match kind:
		"damage":
			_op_damage(effect, target, combat, source)
		"damage_all", "damage_all_enemy_models":
			_op_damage_all(effect, combat, source)
		"damage_random_enemy_model":
			var hostile := _hostile_models(source, combat)
			if not hostile.is_empty():
				combat.damage_model(combat.rng.pick(hostile), int(effect.get("amount", 1)))
		"heal":
			_op_heal(effect, source, target, combat)
		"shield":
			if _is_enemy(source):
				combat.enemy["shield"] = int(combat.enemy.get("shield", 0)) + int(effect.get("amount", 1))
			else:
				combat.shield_player(int(effect.get("amount", 1)))
		"draw":
			if _is_enemy(source):
				combat.draw_enemy_cards(int(effect.get("amount", 1)))
			else:
				combat.draw_cards(int(effect.get("amount", 1)))
		"discard":
			_op_discard(effect, source, combat)
		"resource":
			_op_resource(effect, source, combat)
		"max_hp":
			_op_max_hp(effect, source, combat)
		"buff":
			var models := _models(effect, source, target, combat)
			for model in models:
				combat.buff_model(model, int(effect.get("attack", 0)), int(effect.get("health", 0)))
		"destroy":
			var doomed := _models(effect, source, target, combat)
			if not doomed.is_empty():
				doomed[0].health = 0
				if doomed[0].owner == "player":
					combat._cleanup_player_board()
				else:
					combat._cleanup_board(combat.enemy_board)
		"stun":
			var stunned := _models(effect, source, target, combat)
			if not stunned.is_empty():
				combat.stun_model(stunned[0])
		"summon":
			var count := int(effect.get("count", 1))
			for _i in range(count):
				combat.summon_model(str(effect.get("card", "")), _side(source))
		"add_card":
			if not _is_enemy(source):
				combat.add_card_to_hand(str(effect.get("card", "")))
		"cancel_enemy_plan":
			combat.cancel_enemy_plan(int(effect.get("amount", 1)))
		"if":
			if _check(effect.get("condition", {}), source, target, combat):
				resolve(effect.get("then", []), source, target, combat)
			else:
				resolve(effect.get("else", []), source, target, combat)
		"repeat":
			for _i in range(int(effect.get("times", 1))):
				if combat.ended:
					return
				resolve(effect.get("effects", []), source, target, combat)

static func _side(source) -> String:
	if source is Dictionary:
		return str(source.get("side", "player"))
	if source is ModelInstance:
		return source.owner
	return "player"

static func _is_enemy(source) -> bool:
	return _side(source) == "enemy"

static func _friendly_models(source, combat) -> Array:
	return combat.enemy_board if _is_enemy(source) else combat.board

static func _hostile_models(source, combat) -> Array:
	return combat.board if _is_enemy(source) else combat.enemy_board

static func _damage_opponent_operator(source, combat, amount: int) -> void:
	if _is_enemy(source):
		combat.damage_player(amount, false, true)
	else:
		combat.damage_enemy_operator(amount)

static func _heal_friendly_operator(source, combat, amount: int) -> void:
	if _is_enemy(source):
		combat.enemy["hp"] = mini(int(combat.enemy["max_hp"]), int(combat.enemy["hp"]) + amount)
	else:
		combat.heal_player(amount)

## Randomly discards from the targeted hand. A player cost discard defaults to
## the player's own hand; an enemy action must explicitly target "player" to
## make the Auditeur discard.
static func _op_discard(effect: Dictionary, source, combat) -> void:
	var amount := maxi(0, int(effect.get("amount", 1)))
	var target := str(effect.get("target", ""))
	var victim: Array
	var discard: Array
	if target == "player" or (target.is_empty() and not _is_enemy(source)):
		victim = combat.hand
		discard = combat.discard_pile
	elif target == "enemy":
		victim = combat.enemy.get("hand", [])
		discard = combat.enemy.get("discard", [])
	else:
		victim = combat.enemy.get("hand", [])
		discard = combat.enemy.get("discard", [])
	for _i in range(mini(amount, victim.size())):
		var inst = combat.rng.pick(victim)
		victim.erase(inst)
		discard.append(inst)

## A negative GPU effect marked as a cost is a real payment. Missing GPU is
## converted to 2 direct damage per missing point, so the card never resolves
## its payload for free. This rule is shared by all "perds X GPU" sacrifices.
static func _op_resource(effect: Dictionary, source, combat) -> void:
	var resource := str(effect.get("resource", "gpu"))
	var amount := int(effect.get("amount", 1))
	if _is_enemy(source):
		if resource == "flow":
			combat.gain_enemy_flow(amount)
		return
	if amount >= 0 or not bool(effect.get("cost", false)):
		combat.gain_resource(resource, amount)
		return
	var owed := -amount
	var have := int(combat.resources.get(resource, 0))
	if have >= owed:
		combat.gain_resource(resource, -owed)
		return
	combat.gain_resource(resource, -have)
	var missing := owed - have
	combat.damage_player(missing * 2, true)

## Reduces the source side's maximum integrity. Applied to the side of the
## source; a player reduction is persisted by main.gd after the combat.
static func _op_max_hp(effect: Dictionary, source, combat) -> void:
	var amount := maxi(0, int(effect.get("amount", 0)))
	if amount <= 0:
		return
	if _is_enemy(source):
		combat.enemy["max_hp"] = maxi(1, int(combat.enemy.get("max_hp", 30)) - amount)
		combat.enemy["hp"] = mini(int(combat.enemy["hp"]), int(combat.enemy["max_hp"]))
		return
	combat.player_max_hp = maxi(1, combat.player_max_hp - amount)
	combat.player_hp = mini(combat.player_hp, combat.player_max_hp)

static func _models(effect: Dictionary, source, target, combat) -> Array:
	var target_kind := str(effect.get("target", "auto"))
	var friendly := _friendly_models(source, combat)
	var hostile := _hostile_models(source, combat)
	match target_kind:
		"enemy_model":
			if target is ModelInstance and hostile.has(target):
				return [target]
			if not hostile.is_empty():
				return [hostile[0]]
			return []
		"random_enemy_model":
			if hostile.is_empty():
				return []
			return [combat.rng.pick(hostile)]
		"all_enemy_models":
			return hostile.duplicate()
		"friendly_model", "self":
			if target is ModelInstance and friendly.has(target):
				return [target]
			if source is ModelInstance and friendly.has(source):
				return [source]
			if not friendly.is_empty():
				return [friendly[0]]
			return []
		"all_friendly_models":
			return friendly.duplicate()
		"any_model":
			if target is ModelInstance and (combat.board.has(target) or combat.enemy_board.has(target)):
				return [target]
			if not hostile.is_empty():
				return [hostile[0]]
			return []
		"player":
			return [combat.board[0]] if not combat.board.is_empty() else []
		"operator":
			return []
		"auto":
			if target is ModelInstance:
				return [target]
			if source is ModelInstance:
				return [source]
			if not friendly.is_empty():
				return friendly.duplicate()
	return []

static func _op_damage(effect: Dictionary, target, combat, source = null) -> void:
	var amount := int(effect.get("amount", 0))
	var friendly := _friendly_models(source, combat)
	var hostile := _hostile_models(source, combat)
	match str(effect.get("target", "operator")):
		"operator":
			_damage_opponent_operator(source, combat, amount)
		"enemy_model_or_operator":
			if target is StringName and target == &"enemy_operator":
				_damage_opponent_operator(source, combat, amount)
			elif target is ModelInstance and hostile.has(target):
				combat.damage_model(target, amount)
			elif not hostile.is_empty():
				combat.damage_model(hostile[0], amount)
			else:
				_damage_opponent_operator(source, combat, amount)
		"enemy_model":
			if target is ModelInstance and hostile.has(target):
				combat.damage_model(target, amount)
			elif not hostile.is_empty():
				combat.damage_model(hostile[0], amount)
			else:
				_damage_opponent_operator(source, combat, amount)
		"any_model":
			if target is ModelInstance and (combat.board.has(target) or combat.enemy_board.has(target)):
				combat.damage_model(target, amount)
			elif not hostile.is_empty():
				combat.damage_model(hostile[0], amount)
			else:
				_damage_opponent_operator(source, combat, amount)
		"player":
			combat.damage_player(amount, bool(effect.get("ignore_shield", false)), _is_enemy(source))
		"self":
			if source is ModelInstance and friendly.has(source):
				combat.damage_model(source, amount)
			elif target is ModelInstance and friendly.has(target):
				combat.damage_model(target, amount)
			elif not friendly.is_empty():
				combat.damage_model(friendly[0], amount)
		_:
			_damage_opponent_operator(source, combat, amount)

static func _op_damage_all(effect: Dictionary, combat, source) -> void:
	var amount := int(effect.get("amount", 0))
	# An enemy action hits the auditor's board; a player card hits the enemy board.
	var victims: Array = _hostile_models(source, combat).duplicate()
	for model in victims:
		combat.damage_model(model, amount)

static func _op_heal(effect: Dictionary, source, target, combat) -> void:
	var amount := int(effect.get("amount", 0))
	match str(effect.get("target", "player")):
		"self":
			if source is ModelInstance:
				combat.heal_model(source, amount)
			elif target is ModelInstance:
				combat.heal_model(target, amount)
			else:
				_heal_friendly_operator(source, combat, amount)
		"operator":
			_heal_friendly_operator(source, combat, amount)
		"player":
			combat.heal_player(amount)
		_:
			_heal_friendly_operator(source, combat, amount)

static func _check(condition: Dictionary, source, target, combat) -> bool:
	var friendly := _friendly_models(source, combat)
	var hostile := _hostile_models(source, combat)
	match str(condition.get("kind", "")):
		"enemy_models_at_least":
			return hostile.size() >= int(condition.get("value", 1))
		"enemy_models_at_most":
			return hostile.size() <= int(condition.get("value", 1))
		"own_models_at_least":
			return friendly.size() >= int(condition.get("value", 1))
		"own_models_at_most":
			return friendly.size() <= int(condition.get("value", 1))
		"player_models_at_least":
			return combat.board.size() >= int(condition.get("value", 1))
		"player_models_at_most":
			return combat.board.size() <= int(condition.get("value", 1))
		"hand_at_least":
			var hand_size: int = (combat.enemy.get("hand", []) as Array).size() if _is_enemy(source) else combat.hand.size()
			return hand_size >= int(condition.get("value", 1))
		"player_hand_at_least":
			return combat.hand.size() >= int(condition.get("value", 1))
		"is_enemy":
			return _is_enemy(source)
	return false
