class_name VfxEffect
extends Control

## One-shot combat VFX built from the eight 2048x256 sprite sheets.
##
## The scene is intentionally self-contained: it loads its SpriteFrames from
## ``assets/vfx/``, plays the requested animation once and frees itself on
## ``animation_finished``. It never intercepts the mouse and stays above the
## combat table thanks to a high z_index.

const ANIMATION_NAMES: Array[String] = [
	"gofai_attack",
	"gofai_upgrade",
	"moe_attack",
	"moe_upgrade",
	"dense_attack",
	"dense_upgrade",
	"latent_attack",
	"latent_upgrade",
]
const SHEET_DIR := "res://assets/vfx/"
const FRAME_SIZE := 256
const FRAME_COUNT := 8
const FRAME_FPS := 14.0
const FALLBACK_ATTACK := "dense_attack"
const FALLBACK_UPGRADE := "dense_upgrade"

@export_range(0.5, 1.5, 0.01) var effect_scale := 0.95
@export var z_layer := 200

var _requested_animation := "gofai_attack"
var _instance_frames: SpriteFrames

@onready var sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = z_layer
	pivot_offset = size * 0.5
	scale = Vector2(effect_scale, effect_scale)
	if sprite == null:
		return
	sprite.sprite_frames = _frames()
	sprite.centered = true
	if not sprite.animation_finished.is_connected(_on_animation_finished):
		sprite.animation_finished.connect(_on_animation_finished)
	_play(_requested_animation)


## Plays ``anim_name`` once. Unknown families fall back to dense_attack or
## dense_upgrade depending on the requested variant.
func setup(anim_name: String) -> void:
	_requested_animation = resolve_animation(anim_name)
	if is_inside_tree() and sprite != null:
		_play(_requested_animation)


static func resolve_animation(anim_name: String) -> String:
	var key := anim_name.strip_edges().to_lower()
	if key in ANIMATION_NAMES:
		return key
	var wants_upgrade := key.contains("upgrade") or key.ends_with("_up") or key.contains("buff")
	return FALLBACK_UPGRADE if wants_upgrade else FALLBACK_ATTACK


func _frames() -> SpriteFrames:
	if _instance_frames != null:
		return _instance_frames
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for animation in ANIMATION_NAMES:
		frames.add_animation(animation)
		frames.set_animation_speed(animation, FRAME_FPS)
		frames.set_animation_loop(animation, false)
		var path := SHEET_DIR + animation + ".png"
		var texture: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if texture == null:
			push_warning("VfxEffect: sprite sheet missing: " + path)
			continue
		for index in FRAME_COUNT:
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(index * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
			frames.add_frame(animation, atlas)
	_instance_frames = frames
	return _instance_frames


func _play(anim_name: String) -> void:
	var resolved := resolve_animation(anim_name)
	var frames := _frames()
	if not frames.has_animation(resolved) or frames.get_frame_count(resolved) == 0:
		resolved = FALLBACK_ATTACK
	if not frames.has_animation(resolved) or frames.get_frame_count(resolved) == 0:
		queue_free()
		return
	sprite.sprite_frames = frames
	sprite.animation = resolved
	sprite.frame = 0
	sprite.play(resolved)


func _on_animation_finished() -> void:
	queue_free()
