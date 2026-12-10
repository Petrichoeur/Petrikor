class_name CombatVfx
extends RefCounted

## Small facade used by combat screens: spawns a VfxEffect under any parent
## node, centres it on ``global_pos`` and starts the requested animation.

const VFX_SCENE := preload("res://scenes/VfxEffect.tscn")
const FRAME_CENTER := Vector2(128, 128)


## Returns the spawned VfxEffect, or null when no valid parent was supplied.
static func play(parent: Node, anim_name: String, global_pos: Vector2) -> VfxEffect:
	if parent == null or not is_instance_valid(parent):
		return null
	if not parent.is_inside_tree():
		push_warning("CombatVfx.play: parent is not inside the scene tree")
		return null
	var effect := VFX_SCENE.instantiate() as VfxEffect
	if effect == null:
		return null
	parent.add_child(effect)
	var half := effect.size * 0.5
	if half == Vector2.ZERO:
		half = FRAME_CENTER
	effect.global_position = global_pos - half
	effect.setup(anim_name)
	return effect
