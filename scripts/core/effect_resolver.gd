class_name EffectResolver
extends RefCounted

## Interprets the declarative effects of cards and enemy actions.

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
			if not combat.enemy_board.is_empty():
				combat.damage_model(combat.rng.pick(combat.enemy_board), int(effect.get("amount", 1)))
		"heal":
			_op_heal(effect, source, target, combat)
		"shield":
			if _side(source) == "enemy":
				combat.enemy["shield"] = int(combat.enemy.get("shield", 0)) + int(effect.get("amount", 1))
			else:
				combat.shield_player(int(effect.get("amount", 1)))
		"draw":
			combat.draw_cards(int(effect.get("amount", 1)))
		"discard":
			_op_discard(effect, combat)
		"resource":
			_op_resource(effect, combat)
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
			for i in range(count):
				combat.summon_model(str(effect.get("card", "")), _side(source))
		"add_card":
			combat.add_card_to_hand(str(effect.get("card", "")))
		"if":
			if _check(effect.get("condition", {}), source, target, combat):
				resolve(effect.get("then", []), source, target, combat)
			else:
				resolve(effect.get("else", []), source, target, combat)
		"repeat":
			for i in range(int(effect.get("times", 1))):
				if combat.ended:
					return
				resolve(effect.get("effects", []), source, target, combat)

static func _side(source) -> String:
	if source is Dictionary:
		return str(source.get("side", "player"))
	if source is ModelInstance:
		return source.owner
	return "player"

## Randomly discards from the player hand. A cost discard simply discards as
## many cards as possible when the hand is too small.
static func _op_discard(effect: Dictionary, combat) -> void:
	var amount := maxi(0, int(effect.get("amount", 1)))
	for _i in range(mini(amount, combat.hand.size())):
		var inst = combat.rng.pick(combat.hand)
		combat.hand.erase(inst)
		combat.discard_pile.append(inst)

## A negative GPU effect marked as a cost is a real payment. Missing GPU is
## converted to 2 direct damage per missing point, so the card never resolves
## its payload for free. This rule is shared by all "perds X GPU" sacrifices.
static func _op_resource(effect: Dictionary, combat) -> void:
	var resource := str(effect.get("resource", "gpu"))
	var amount := int(effect.get("amount", 1))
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

## Reduces the operator's maximum integrity. Applied to the side of the source;
## a player reduction is persisted by main.gd after the combat.
static func _op_max_hp(effect: Dictionary, source, combat) -> void:
	var amount := maxi(0, int(effect.get("amount", 0)))
	if amount <= 0:
		return
	if _side(source) == "enemy":
		combat.enemy["max_hp"] = maxi(1, int(combat.enemy.get("max_hp", 30)) - amount)
		combat.enemy["hp"] = mini(int(combat.enemy["hp"]), int(combat.enemy["max_hp"]))
		return
	combat.player_max_hp = maxi(1, combat.player_max_hp - amount)
	combat.player_hp = mini(combat.player_hp, combat.player_max_hp)

static func _models(effect: Dictionary, source, target, combat) -> Array:
	var target_kind := str(effect.get("target", "auto"))
	match target_kind:
		"enemy_model":
			if target is ModelInstance and combat.enemy_board.has(target):
				return [target]
			if not combat.enemy_board.is_empty():
				return [combat.enemy_board[0]]
			return []
		"random_enemy_model":
			if combat.enemy_board.is_empty():
				return []
			return [combat.rng.pick(combat.enemy_board)]
		"all_enemy_models":
			return combat.enemy_board.duplicate()
		"friendly_model", "self":
			if target is ModelInstance and combat.board.has(target):
				return [target]
			if source is ModelInstance and combat.board.has(source):
				return [source]
			if not combat.board.is_empty():
				return [combat.board[0]]
			return []
		"all_friendly_models":
			return combat.board.duplicate()
		"auto":
			if target is ModelInstance:
				return [target]
			if source is ModelInstance:
				return [source]
	# auto: choose the most sensible side
	if _side(source) == "enemy":
		return combat.enemy_board.duplicate()
	if combat.enemy_board.is_empty():
		return []
	return [combat.enemy_board[0]]

static func _op_damage(effect: Dictionary, target, combat, source = null) -> void:
	var amount := int(effect.get("amount", 0))
	match str(effect.get("target", "operator")):
		"operator":
			combat.damage_enemy_operator(amount)
		"enemy_model_or_operator":
			if target is StringName and target == &"enemy_operator":
				combat.damage_enemy_operator(amount)
			elif target is ModelInstance and combat.enemy_board.has(target):
				combat.damage_model(target, amount)
			elif not combat.enemy_board.is_empty():
				combat.damage_model(combat.enemy_board[0], amount)
			else:
				combat.damage_enemy_operator(amount)
		"enemy_model":
			if target is ModelInstance and combat.enemy_board.has(target):
				combat.damage_model(target, amount)
			elif not combat.enemy_board.is_empty():
				combat.damage_model(combat.enemy_board[0], amount)
			else:
				combat.damage_enemy_operator(amount)
		"any_model":
			if target is ModelInstance:
				combat.damage_model(target, amount)
			elif not combat.enemy_board.is_empty():
				combat.damage_model(combat.enemy_board[0], amount)
			else:
				combat.damage_enemy_operator(amount)
		"player":
			combat.damage_player(amount, bool(effect.get("ignore_shield", false)), _side(source) == "enemy")
		"self":
			if target != null:
				combat.damage_model(target, amount)
		_:
			combat.damage_enemy_operator(amount)

static func _op_damage_all(effect: Dictionary, combat, source) -> void:
	var amount := int(effect.get("amount", 0))
	# An enemy action hits the auditor's board; a player card hits the enemy board.
	var victims: Array = combat.board.duplicate() if _side(source) == "enemy" else combat.enemy_board.duplicate()
	for model in victims:
		combat.damage_model(model, amount)

static func _op_heal(effect: Dictionary, source, target, combat) -> void:
	var amount := int(effect.get("amount", 0))
	match str(effect.get("target", "player")):
		"self":
			if source is ModelInstance:
				combat.heal_model(source, amount)
			else:
				combat.heal_player(amount)
		"operator":
			if _side(source) == "enemy":
				combat.enemy["hp"] = min(int(combat.enemy["max_hp"]), int(combat.enemy["hp"]) + amount)
			else:
				combat.heal_player(amount)
		_:
			combat.heal_player(amount)

static func _check(condition: Dictionary, source, target, combat) -> bool:
	match str(condition.get("kind", "")):
		"enemy_models_at_least":
			return combat.enemy_board.size() >= int(condition.get("value", 1))
		"enemy_models_at_most":
			return combat.enemy_board.size() <= int(condition.get("value", 1))
		"hand_at_least":
			return combat.hand.size() >= int(condition.get("value", 1))
		"is_enemy":
			return _side(source) == "enemy"
	return false
