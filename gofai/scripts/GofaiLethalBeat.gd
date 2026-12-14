class_name GofaiLethalBeat
extends Control
## "Lethal Beat — GOFAI Edition": Sleek 4-Lane Rhythm-Pong Arcade against the CRT Mainframe.
##
## - Right side: ONLY the clean retro CRT Computer (`ExpertSystemBoss`) — zero clutter.
## - During normal sections: crisp Inference Core orbs (`planche_2`) fired on every Mapperatorinator note.
## - During the `G-O-F-A-I!` choruses: 2D ISOMETRIC extruded letter blocks (`G`, `O`, `F`, `A`, `I`)
##   glide down the lanes — smash them back into the CRT computer for glowing sparks & synth chords!
## - Elevated CRT Synthwave Art Direction: dual-layer neon lanes, moving BPM grid ticks,
##   glowing diamond receptors, soft phosphor vignette, and crisp impact spark particles.

signal level_completed(stats: Dictionary)
signal back_requested()

const VIEWPORT_SIZE := Vector2(1280.0, 720.0)
const ARENA_CENTER := Vector2(640.0, 360.0)
const LANE_Y: Array[float] = [172.0, 296.0, 424.0, 548.0]
const HIT_LINE_X := 198.0
const SPAWN_X := 995.0
const MAX_HP := 12

const PERFECT_WIN := 0.058
const SYNC_WIN := 0.120
const PASSIVE_DEFLECT_WIN := 0.045

# Exact 6 vocal "G-O-F-A-I!" call windows (for diamond receptor & golden chorus highlight)
const GOFAI_CHORUS_WINDOWS: Array = [
	[47.05, 49.00],
	[53.80, 55.05],
	[83.15, 85.10],
	[89.88, 91.15],
	[135.50, 137.45],
	[142.25, 143.55],
]
const GOFAI_LETTERS: Array[String] = ["G", "O", "F", "A", "I"]

# 21 Iconic GOFAI / Classical ML / Systems / OS visual symbols drawn crisply on large 2D isometric tiles!
const SYMBOL_POOL: Array[String] = [
	"python", "tensorflow", "pytorch", "tree", "perceptron", "heatmap",
	"c_lang", "cpp", "lisp", "clang", "gaussian", "sigmoid",
	"linux", "debian", "arch", "centos", "bash", "zsh",
	"lambda", "gate", "sklearn",
]
const SYMBOL_COLORS: Dictionary = {
	"python": Color(0.28, 0.78, 1.0),
	"tensorflow": Color(1.0, 0.56, 0.14),
	"pytorch": Color(0.98, 0.32, 0.22),
	"tree": Color(0.26, 0.98, 0.56),
	"perceptron": Color(0.32, 0.95, 0.85),
	"heatmap": Color(1.0, 0.42, 0.28),
	"c_lang": Color(0.32, 0.58, 0.98),
	"cpp": Color(0.26, 0.52, 0.98),
	"lisp": Color(0.30, 1.0, 0.62),
	"clang": Color(0.28, 0.84, 0.98),
	"gaussian": Color(0.22, 0.92, 0.96),
	"sigmoid": Color(0.42, 1.0, 0.48),
	"linux": Color(0.95, 0.82, 0.26),
	"debian": Color(0.88, 0.14, 0.36),
	"arch": Color(0.14, 0.68, 0.92),
	"centos": Color(0.62, 0.42, 0.96),
	"bash": Color(0.32, 0.98, 0.52),
	"zsh": Color(0.85, 0.42, 0.98),
	"lambda": Color(0.28, 1.0, 0.65),
	"gate": Color(0.34, 0.95, 0.72),
	"sklearn": Color(1.0, 0.62, 0.24),
}

var conductor: RhythmConductor
var sfx: GofaiSfx
var player: LogicStriker
var boss: ExpertSystemBoss
var hud: GofaiHud

var _world: Node2D
var _bg_sprite: Sprite2D
var _rhythm_canvas: RhythmArenaCanvas
var _spark_layer: SparkLayer

var _active_notes: Array[Dictionary] = []
var _returned_orbs: Array[Dictionary] = []
var _next_note_ptr: int = 0
var _letter_counter: int = 0

var hp: int = MAX_HP
var overdrive: float = 0.0
var score: int = 0
var combo: int = 0
var max_combo: int = 0
var perfects: int = 0
var syncs: int = 0
var misses: int = 0

var _shake_amount: float = 0.0
var _game_over: bool = false
var _started: bool = false
var _tier_frames: Array = []


## Crisp 2D Isometric Block displaying either:
## - Golden `G`, `O`, `F`, `A`, `I` keycap cubes on the 6 vocal chorus calls
## - Instantly recognizable GOFAI / Classical ML vector symbols:
##   Python logo, C++ badge, Decision Tree / XGBoost, Gaussian Bell Curve,
##   Logistic Sigmoid, Lambda (LISP), Logic Gate, Scikit-learn SVM classifier!
class IsoLetterBlock extends Node2D:
	var symbol_kind: String = "tree"
	var label_text: String = ""
	var accent: Color = Color(0.26, 0.98, 0.56)
	var is_gofai_letter: bool = false
	var returned: bool = false
	var _t: float = 0.0
	var _font: Font

	func setup(kind_or_letter: String, col: Color, gofai_letter: bool = false) -> void:
		is_gofai_letter = gofai_letter
		accent = col
		if gofai_letter:
			label_text = kind_or_letter
			symbol_kind = "letter"
		else:
			symbol_kind = kind_or_letter
			label_text = ""

	func _ready() -> void:
		_font = ThemeDB.fallback_font

	func _process(_delta: float) -> void:
		pass

	func _draw() -> void:
		if is_gofai_letter:
			# Golden 2D isometric extruded keycap cube for G-O-F-A-I!
			var w := 42.0
			var h := 23.0
			var d := 24.0
			var o := Vector2(0.0, -d * 0.35)
			draw_circle(o + Vector2(0.0, d * 0.75), w * 0.80, Color(accent.r, accent.g, accent.b, 0.24))
			var top_n := o + Vector2(0.0, -h)
			var top_e := o + Vector2(w, 0.0)
			var top_s := o + Vector2(0.0, h)
			var top_w := o + Vector2(-w, 0.0)
			var bot_e := top_e + Vector2(0.0, d)
			var bot_s := top_s + Vector2(0.0, d)
			var bot_w := top_w + Vector2(0.0, d)
			draw_colored_polygon(PackedVector2Array([top_w, top_s, bot_s, bot_w]), Color(0.08, 0.12, 0.16).lerp(accent, 0.34))
			draw_colored_polygon(PackedVector2Array([top_s, top_e, bot_e, bot_s]), Color(0.04, 0.07, 0.10).lerp(accent, 0.20))
			draw_colored_polygon(PackedVector2Array([top_n, top_e, top_s, top_w]), Color(0.08, 0.13, 0.18).lerp(accent, 0.44 + (0.20 if returned else 0.0)))
			var edge := Color(accent.r, accent.g, accent.b, 0.98)
			draw_polyline(PackedVector2Array([top_n, top_e, top_s, top_w, top_n]), edge, 2.6, true)
			draw_line(top_w, bot_w, Color(edge.r, edge.g, edge.b, 0.76), 1.8)
			draw_line(top_s, bot_s, Color(edge.r, edge.g, edge.b, 0.86), 1.8)
			draw_line(top_e, bot_e, Color(edge.r, edge.g, edge.b, 0.76), 1.8)
			draw_polyline(PackedVector2Array([bot_w, bot_s, bot_e]), Color(edge.r, edge.g, edge.b, 0.64), 1.8, true)
			if _font != null:
				var sz := 28
				var tw := _font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x
				var lpos := o + Vector2(-tw * 0.5, 9.5)
				draw_string(_font, lpos + Vector2(2.0, 2.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.88))
				draw_string(_font, lpos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1.0, 0.98, 0.86, 1.0))
		else:
			# Crisp glowing circular emblem medallion for all 21 CS / ML / OS icons
			var r := 33.0
			draw_circle(Vector2.ZERO, r + 6.0, Color(accent.r, accent.g, accent.b, 0.16))
			draw_circle(Vector2.ZERO, r, Color(0.06, 0.10, 0.14, 0.96).lerp(accent, 0.14 + (0.18 if returned else 0.0)))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.94), 2.8)
			draw_arc(Vector2.ZERO, r - 4.0, 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.30), 1.2)
			_draw_symbol(Vector2.ZERO)

	func _draw_symbol(c: Vector2) -> void:
		match symbol_kind:
			"python":
				var py_blue := Color(0.24, 0.66, 1.0)
				var py_gold := Color(1.0, 0.84, 0.24)
				draw_rect(Rect2(c + Vector2(-14, -11), Vector2(17, 9)), py_blue, true)
				draw_rect(Rect2(c + Vector2(-19, -5), Vector2(11, 9)), py_blue, true)
				draw_circle(c + Vector2(-8, -7.5), 1.8, Color(0.05, 0.08, 0.12))
				draw_rect(Rect2(c + Vector2(-3, 2), Vector2(17, 9)), py_gold, true)
				draw_rect(Rect2(c + Vector2(8, -4), Vector2(11, 9)), py_gold, true)
				draw_circle(c + Vector2(8, 7.5), 1.8, Color(0.05, 0.08, 0.12))
			"tensorflow":
				# Orange 3D TensorFlow T/F emblem
				var tf := Color(1.0, 0.56, 0.12)
				var tf_hi := Color(1.0, 0.78, 0.28)
				draw_rect(Rect2(c + Vector2(-18, -11), Vector2(36, 6)), tf_hi, true)
				draw_rect(Rect2(c + Vector2(-4, -5), Vector2(8, 17)), tf, true)
				draw_rect(Rect2(c + Vector2(4, 0), Vector2(11, 5)), tf_hi, true)
			"pytorch":
				# PyTorch flame ring + floating top-right spark
				var pt := Color(0.98, 0.34, 0.20)
				draw_arc(c + Vector2(0, 2), 11.5, -PI * 0.15, PI * 1.35, 24, pt, 3.6)
				draw_line(c + Vector2(-7, -7), c + Vector2(1, -14), pt, 3.4)
				draw_circle(c + Vector2(8, -8), 3.0, Color(1.0, 0.62, 0.26))
			"c_lang":
				# Classic blue C hexagon badge
				var hex := PackedVector2Array()
				for i in range(6):
					var a := PI / 6.0 + i * PI / 3.0
					hex.append(c + Vector2(cos(a) * 15.0, sin(a) * 14.0))
				draw_colored_polygon(hex, Color(0.20, 0.45, 0.88))
				draw_arc(c, 7.5, PI * 0.25, PI * 1.75, 20, Color.WHITE, 3.2)
			"cpp":
				if _font != null:
					var sz := 20
					var tw := _font.get_string_size("C++", HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x
					draw_string(_font, c + Vector2(-tw * 0.5, 7.0), "C++", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.76, 0.92, 1.0))
			"lisp":
				# LISP parentheses (λ)
				if _font != null:
					var sz := 20
					var tw := _font.get_string_size("(λ)", HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x
					draw_string(_font, c + Vector2(-tw * 0.5, 7.0), "(λ)", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.38, 1.0, 0.68))
			"clang":
				# Clang LLVM wing/shield + CL
				draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -6), c + Vector2(0, -13), c + Vector2(16, -6), c + Vector2(10, 11), c + Vector2(-10, 11)]), Color(0.14, 0.56, 0.78, 0.85))
				if _font != null:
					var sz := 16
					var tw := _font.get_string_size("CL", HORIZONTAL_ALIGNMENT_CENTER, -1, sz).x
					draw_string(_font, c + Vector2(-tw * 0.5, 6.0), "CL", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.95, 1.0, 1.0))
			"linux":
				# Tux penguin silhouette (black head/body, white belly, orange beak & feet)
				draw_circle(c + Vector2(0, -6), 7.0, Color(0.08, 0.10, 0.12))
				draw_circle(c + Vector2(0, 3), 9.5, Color(0.08, 0.10, 0.12))
				draw_circle(c + Vector2(0, 4), 6.2, Color(0.95, 0.96, 0.98))
				draw_circle(c + Vector2(-2.5, -7), 1.6, Color.WHITE)
				draw_circle(c + Vector2(2.5, -7), 1.6, Color.WHITE)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-3.5, -4), c + Vector2(3.5, -4), c + Vector2(0, -0.5)]), Color(1.0, 0.68, 0.14))
				draw_rect(Rect2(c + Vector2(-8, 10), Vector2(6, 3.5)), Color(1.0, 0.68, 0.14), true)
				draw_rect(Rect2(c + Vector2(2, 10), Vector2(6, 3.5)), Color(1.0, 0.68, 0.14), true)
			"debian":
				# Iconic red Debian swirl spiral
				var pts := PackedVector2Array()
				for i in range(26):
					var t := float(i) / 25.0
					var ang := t * PI * 3.1 - 0.8
					var rad := 2.0 + t * 12.0
					pts.append(c + Vector2(cos(ang) * rad, sin(ang) * rad))
				draw_polyline(pts, Color(0.92, 0.14, 0.36), 3.0, true)
			"arch":
				# Iconic Arch Linux cyan peak 'A'
				var arch_col := Color(0.14, 0.72, 0.96)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13), c + Vector2(14, 12), c + Vector2(5, 12), c + Vector2(0, 3), c + Vector2(-5, 12), c + Vector2(-14, 12)]), arch_col)
			"centos":
				# Iconic 4-color CentOS square mosaic
				draw_rect(Rect2(c + Vector2(-11, -11), Vector2(9, 9)), Color(0.96, 0.76, 0.18), true)
				draw_rect(Rect2(c + Vector2(2, -11), Vector2(9, 9)), Color(0.58, 0.82, 0.22), true)
				draw_rect(Rect2(c + Vector2(-11, 2), Vector2(9, 9)), Color(0.62, 0.30, 0.88), true)
				draw_rect(Rect2(c + Vector2(2, 2), Vector2(9, 9)), Color(0.96, 0.48, 0.16), true)
			"bash":
				# Terminal prompt '$_'
				draw_rect(Rect2(c + Vector2(-17, -10), Vector2(34, 20)), Color(0.06, 0.14, 0.08), true)
				draw_rect(Rect2(c + Vector2(-17, -10), Vector2(34, 20)), Color(0.32, 0.98, 0.52), false, 1.8)
				if _font != null:
					draw_string(_font, c + Vector2(-11, 6), "$_ ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.45, 1.0, 0.58))
			"zsh":
				# Zsh prompt '% >'
				draw_rect(Rect2(c + Vector2(-17, -10), Vector2(34, 20)), Color(0.12, 0.06, 0.16), true)
				draw_rect(Rect2(c + Vector2(-17, -10), Vector2(34, 20)), Color(0.88, 0.42, 1.0), false, 1.8)
				if _font != null:
					draw_string(_font, c + Vector2(-12, 6), "%>", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.65, 1.0))
			"perceptron":
				# 3 input nodes -> weighted edges -> Sigma neuron -> output arrow
				var in_ys := [-9.0, 0.0, 9.0]
				var neu := c + Vector2(4, 0)
				for iy in in_ys:
					var ip := c + Vector2(-15, iy)
					draw_line(ip, neu, Color(0.35, 0.96, 0.88, 0.85), 1.8)
					draw_circle(ip, 2.8, Color(0.32, 0.88, 1.0))
				draw_line(neu, c + Vector2(18, 0), Color(1.0, 0.82, 0.24), 2.4)
				draw_circle(neu, 6.2, Color(0.18, 0.95, 0.65))
				draw_circle(c + Vector2(18, 0), 2.6, Color(1.0, 0.82, 0.24))
			"heatmap":
				# 4x4 thermal heatmap grid (cold blue -> cyan -> yellow -> hot red)
				var palette := [
					Color(0.12, 0.24, 0.65), Color(0.18, 0.68, 0.85),
					Color(0.96, 0.84, 0.22), Color(0.96, 0.26, 0.18),
				]
				var grid := [
					[0, 1, 2, 1],
					[1, 2, 3, 2],
					[0, 1, 3, 3],
					[0, 0, 1, 2],
				]
				for r in range(4):
					for col_i in range(4):
						var rx := c.x - 14.0 + col_i * 7.2
						var ry := c.y - 11.0 + r * 5.6
						draw_rect(Rect2(Vector2(rx, ry), Vector2(6.4, 4.8)), palette[grid[r][col_i]], true)
			"gaussian":
				var pts := PackedVector2Array()
				for i in range(15):
					var x := lerpf(-20.0, 20.0, float(i) / 14.0)
					var g := exp(-(x * x) / 72.0) * 18.0
					pts.append(c + Vector2(x, 9.0 - g))
				draw_line(c + Vector2(-21, 9), c + Vector2(21, 9), Color(0.5, 0.9, 1.0, 0.45), 1.4)
				draw_line(c + Vector2(0, 9), c + Vector2(0, -10), Color(1.0, 0.85, 0.3, 0.70), 1.4)
				draw_polyline(pts, Color(0.35, 1.0, 1.0), 2.8, true)
			"sigmoid":
				var pts := PackedVector2Array()
				for i in range(15):
					var u := lerpf(-4.2, 4.2, float(i) / 14.0)
					var s := 1.0 / (1.0 + exp(-u))
					pts.append(c + Vector2(u * 4.8, 9.5 - s * 19.0))
				draw_line(c + Vector2(-20, 0), c + Vector2(20, 0), Color(1.0, 1.0, 1.0, 0.28), 1.2)
				draw_polyline(pts, Color(0.45, 1.0, 0.55), 2.8, true)
			"tree":
				var root := c + Vector2(0, -10)
				var l1 := c + Vector2(-12, 0)
				var r1 := c + Vector2(12, 0)
				var l2 := c + Vector2(-18, 9)
				var m2 := c + Vector2(-5, 9)
				var r2 := c + Vector2(15, 9)
				var ln := Color(0.35, 1.0, 0.65, 0.92)
				draw_line(root, l1, ln, 2.2)
				draw_line(root, r1, ln, 2.2)
				draw_line(l1, l2, ln, 1.8)
				draw_line(l1, m2, ln, 1.8)
				draw_line(r1, r2, ln, 1.8)
				draw_circle(root, 4.0, Color(1.0, 0.82, 0.24))
				draw_circle(l1, 3.4, Color(0.28, 1.0, 0.60))
				draw_circle(r1, 3.4, Color(0.28, 1.0, 0.60))
				draw_circle(l2, 3.0, Color(0.35, 0.92, 1.0))
				draw_circle(m2, 3.0, Color(1.0, 0.55, 0.22))
				draw_circle(r2, 3.0, Color(0.35, 0.92, 1.0))
			"lambda":
				draw_line(c + Vector2(-8, -10), c + Vector2(9, 10), Color(0.40, 1.0, 0.72), 3.4)
				draw_line(c + Vector2(0, -1), c + Vector2(-9, 10), Color(0.40, 1.0, 0.72), 3.4)
				draw_circle(c + Vector2(-8, -10), 2.4, Color(0.75, 1.0, 0.85))
			"gate":
				var col := Color(0.40, 1.0, 0.75)
				draw_line(c + Vector2(-20, -5), c + Vector2(-10, -5), col, 2.2)
				draw_line(c + Vector2(-20, 5), c + Vector2(-10, 5), col, 2.2)
				draw_line(c + Vector2(-10, -9), c + Vector2(-10, 9), col, 2.4)
				draw_line(c + Vector2(-10, -9), c + Vector2(2, -9), col, 2.4)
				draw_line(c + Vector2(-10, 9), c + Vector2(2, 9), col, 2.4)
				draw_arc(c + Vector2(2, 0), 9.0, -PI * 0.5, PI * 0.5, 16, col, 2.4)
				draw_line(c + Vector2(11, 0), c + Vector2(20, 0), col, 2.2)
			"sklearn":
				draw_line(c + Vector2(-15, 10), c + Vector2(15, -10), Color(1.0, 0.95, 0.85, 0.88), 2.4)
				draw_circle(c + Vector2(-13, -5), 3.5, Color(0.26, 0.74, 1.0))
				draw_circle(c + Vector2(-5, -8), 3.5, Color(0.26, 0.74, 1.0))
				draw_circle(c + Vector2(-10, 2), 3.0, Color(0.26, 0.74, 1.0))
				draw_circle(c + Vector2(11, 5), 3.5, Color(1.0, 0.62, 0.18))
				draw_circle(c + Vector2(5, 8), 3.5, Color(1.0, 0.62, 0.18))
				draw_circle(c + Vector2(13, -1), 3.0, Color(1.0, 0.62, 0.18))


## Sleek pixel-spark particle layer for juicy impacts on the Hit Line & CRT Computer!
class SparkLayer extends Node2D:
	var _sparks: Array[Dictionary] = []

	func burst(pos: Vector2, col: Color, count: int = 12, speed: float = 280.0) -> void:
		for i in range(count):
			var a := randf() * TAU
			var spd := randf_range(speed * 0.35, speed)
			_sparks.append({
				"pos": pos,
				"vel": Vector2.from_angle(a) * spd,
				"col": col,
				"life": randf_range(0.18, 0.38),
				"max_life": 0.38,
				"sz": randf_range(2.5, 5.5),
			})

	func _process(delta: float) -> void:
		for i in range(_sparks.size() - 1, -1, -1):
			var s: Dictionary = _sparks[i]
			s["life"] = float(s["life"]) - delta
			if float(s["life"]) <= 0.0:
				_sparks.remove_at(i)
				continue
			s["pos"] = Vector2(s["pos"]) + Vector2(s["vel"]) * delta
			s["vel"] = Vector2(s["vel"]) * (1.0 - delta * 4.5)
		queue_redraw()

	func _draw() -> void:
		for s in _sparks:
			var a := clampf(float(s["life"]) / float(s["max_life"]), 0.0, 1.0)
			var c: Color = s["col"]
			var sz := float(s["sz"]) * (0.4 + 0.6 * a)
			var p: Vector2 = s["pos"]
			draw_rect(Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(c.r, c.g, c.b, a), true)


## Elevated Retro-CRT Art Direction Canvas:
## - Soft moody vignette & subtle scanline sheen
## - Moving BPM vertical grid markers sweeping right -> left in exact tempo
## - Dual-layer neon oscilloscope rails + glowing diamond Hit Receptors
class RhythmArenaCanvas extends Node2D:
	var conductor: RhythmConductor
	var player_lane: int = 1
	var beat_pulse: float = 0.0
	var arena_flash: float = 0.0
	var flash_color: Color = Color(0.28, 1.0, 0.56)
	var kiai: bool = false
	var is_chorus: bool = false
	var lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]

	func _draw() -> void:
		var theme := Color(1.0, 0.68, 0.16) if (is_chorus or kiai) else Color(0.24, 0.98, 0.62)

		# 1) Soft dark framing bands top/bottom for sleek widescreen arcade contrast
		draw_rect(Rect2(0, 0, VIEWPORT_SIZE.x, 82), Color(0.02, 0.04, 0.05, 0.48), true)
		draw_rect(Rect2(0, 638, VIEWPORT_SIZE.x, 82), Color(0.02, 0.04, 0.05, 0.48), true)

		# 2) Subtle rhythmic arena flash on Perfect Smash / Chorus
		if arena_flash > 0.01:
			draw_rect(Rect2(Vector2.ZERO, VIEWPORT_SIZE), Color(flash_color.r, flash_color.g, flash_color.b, arena_flash * 0.13), true)

		# 3) Sweeping BPM Beat Grid Lines (visualizes the exact tempo moving toward the Hit Line!)
		if conductor != null and conductor.is_playing:
			var phase := conductor.get_beat_phase()
			var span := SPAWN_X - HIT_LINE_X
			var step_px := span / 4.0
			for k in range(5):
				var gx := HIT_LINE_X + (float(k) - phase) * step_px
				if gx >= HIT_LINE_X and gx <= SPAWN_X:
					var dist_a := clampf(1.0 - (gx - HIT_LINE_X) / span, 0.05, 1.0)
					draw_line(Vector2(gx, 118.0), Vector2(gx, 602.0), Color(theme.r, theme.g, theme.b, 0.06 + dist_a * 0.08), 1.2)

		# 4) Central oscilloscope beat ring
		draw_arc(ARENA_CENTER, 76.0 + beat_pulse * 16.0, 0.0, TAU, 48, Color(theme.r, theme.g, theme.b, 0.14 + beat_pulse * 0.35), 2.2)

		# 5) Sleek Glowing Hit Line (double-layered phosphor bar)
		draw_line(Vector2(HIT_LINE_X, 112.0), Vector2(HIT_LINE_X, 608.0), Color(theme.r, theme.g, theme.b, 0.14 + beat_pulse * 0.22), 10.0)
		draw_line(Vector2(HIT_LINE_X, 112.0), Vector2(HIT_LINE_X, 608.0), Color(theme.r, theme.g, theme.b, 0.55 + beat_pulse * 0.40), 2.5)

		# 6) 4 Dual-Layer Neon Oscilloscope Rails + Diamond/Circle Receptors
		for i in range(4):
			var ly := LANE_Y[i]
			var is_sel := (i == player_lane)
			var lf := lane_flash[i]
			var glow_a := (0.14 if is_sel else 0.04) + lf * 0.28
			var core_a := (0.48 if is_sel else 0.14) + lf * 0.48
			draw_line(Vector2(HIT_LINE_X, ly), Vector2(SPAWN_X, ly), Color(theme.r, theme.g, theme.b, glow_a), 9.0 if is_sel else 5.0)
			draw_line(Vector2(HIT_LINE_X, ly), Vector2(SPAWN_X, ly), Color(theme.r, theme.g, theme.b, core_a), 2.0 if is_sel else 1.2)

			# Crisp Hit Receptor on the Hit Line
			var pt := Vector2(HIT_LINE_X, ly)
			var r := 22.0 + beat_pulse * 2.5 + lf * 7.0
			var r_col := Color(1.0, 0.94, 0.40, 0.96) if lf > 0.2 else Color(theme.r, theme.g, theme.b, 0.90 if is_sel else 0.34)
			if is_chorus:
				# Isometric diamond receptor during G-O-F-A-I letter chorus!
				var pts := PackedVector2Array([
					pt + Vector2(0, -r * 0.85),
					pt + Vector2(r * 1.15, 0),
					pt + Vector2(0, r * 0.85),
					pt + Vector2(-r * 1.15, 0),
					pt + Vector2(0, -r * 0.85),
				])
				draw_polyline(pts, r_col, 3.2 if is_sel else 1.8, true)
			else:
				draw_arc(pt, r, 0.0, TAU, 32, r_col, 3.2 if is_sel else 1.8)
			if is_sel:
				draw_circle(pt, 5.5, Color(1.0, 0.98, 0.85, 0.85))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GofaiAssets.ensure_loaded()
	for t in range(1, 5):
		_tier_frames.append(GofaiAssets.get_frames("ball_t%d" % t, 4))

	_world = Node2D.new()
	_world.name = "ArenaWorld"
	add_child(_world)

	_bg_sprite = Sprite2D.new()
	_bg_sprite.texture = GofaiAssets.get_background()
	_bg_sprite.centered = false
	_bg_sprite.modulate = Color(0.84, 0.92, 0.90, 1.0)
	if _bg_sprite.texture != null:
		var ts := _bg_sprite.texture.get_size()
		_bg_sprite.scale = Vector2(VIEWPORT_SIZE.x / ts.x, VIEWPORT_SIZE.y / ts.y)
	_world.add_child(_bg_sprite)

	_rhythm_canvas = RhythmArenaCanvas.new()
	_world.add_child(_rhythm_canvas)

	conductor = RhythmConductor.new()
	conductor.name = "RhythmConductor"
	add_child(conductor)
	conductor.load_beatmap()
	conductor.beat_hit.connect(_on_beat_hit)
	conductor.section_changed.connect(_on_section_changed)
	conductor.track_finished.connect(_on_track_finished)
	_rhythm_canvas.conductor = conductor

	sfx = GofaiSfx.new()
	sfx.name = "GofaiSfx"
	add_child(sfx)

	player = LogicStriker.new()
	player.name = "LogicStriker"
	_world.add_child(player)

	# Clean CRT Computer ONLY on the right — HP scaled to the full track so its bar drains
	# naturally across the 3 minutes and shatters right on the finale!
	boss = ExpertSystemBoss.new()
	boss.name = "ExpertSystemBoss"
	boss.max_hp = maxi(420, int(conductor.notes.size() * 2.15))
	_world.add_child(boss)
	boss.boss_damaged.connect(_on_boss_damaged)
	boss.boss_defeated.connect(_on_boss_defeated)

	_spark_layer = SparkLayer.new()
	_world.add_child(_spark_layer)

	hud = GofaiHud.new()
	hud.name = "GofaiHud"
	add_child(hud)
	hud.setup(conductor)
	hud.replay_requested.connect(_restart_game)
	hud.menu_requested.connect(_exit_to_menu)

	_start_game()


func _exit_tree() -> void:
	if conductor != null:
		conductor.stop_track()
	GofaiAssets.clear_cache()


func _start_game() -> void:
	_clear_notes()
	hp = MAX_HP
	overdrive = 0.0
	score = 0
	combo = 0
	max_combo = 0
	perfects = 0
	syncs = 0
	misses = 0
	_next_note_ptr = 0
	_letter_counter = 0
	_shake_amount = 0.0
	_game_over = false
	_started = true

	player.set_lane(1)
	player.position = Vector2(LogicStriker.BASE_X, LANE_Y[1])

	boss.active = false
	boss.defeated = false
	boss.is_climax = false
	boss.deploy()
	hud.update_boss_bar(true, boss.hp, boss.max_hp)
	hud.hide_end_screen()
	hud.set_act_label("ACTE I — PROTOCOLE GOFAI")

	conductor.start_track()


func _restart_game() -> void:
	conductor.stop_track()
	_start_game()


func _exit_to_menu() -> void:
	conductor.stop_track()
	back_requested.emit()


func _clear_notes() -> void:
	for n in _active_notes:
		if is_instance_valid(n["node"]):
			n["node"].queue_free()
	_active_notes.clear()
	for r in _returned_orbs:
		if is_instance_valid(r["node"]):
			r["node"].queue_free()
	_returned_orbs.clear()


func _is_in_gofai_chorus(t: float) -> bool:
	for w in GOFAI_CHORUS_WINDOWS:
		if t >= float(w[0]) and t <= float(w[1]):
			return true
	return false


func _get_travel_time() -> float:
	return 1.18 if conductor.current_kiai else 1.38


func _spawn_vfx_single(tex_name: String, pos: Vector2, dur: float = 0.22, sc0: float = 0.14, sc1: float = 0.30) -> void:
	var v := ArenaEntities.GofaiVfx.new()
	v.setup_single(GofaiAssets.get_texture(tex_name), pos, dur, sc0, sc1, randf() * TAU)
	_world.add_child(v)


func _spawn_vfx_frames(prefix: String, count: int, pos: Vector2, dur: float = 0.26, sc0: float = 0.14, sc1: float = 0.34) -> void:
	var v := ArenaEntities.GofaiVfx.new()
	v.setup_frames(GofaiAssets.get_frames(prefix, count), pos, dur, sc0, sc1, 0.0)
	_world.add_child(v)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			_exit_to_menu()
			return
		if _game_over:
			if k == KEY_R or k == KEY_SPACE or k == KEY_ENTER:
				_restart_game()
			return
		if k == KEY_SPACE or k == KEY_J or k == KEY_SHIFT:
			_attempt_active_smash()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and not _game_over:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_attempt_active_smash()
			get_viewport().set_input_as_handled()


func _attempt_active_smash() -> void:
	var best_idx := -1
	var best_dt := 999.0
	for i in range(_active_notes.size()):
		var n: Dictionary = _active_notes[i]
		if n["hit"] or n["missed"]:
			continue
		if int(n["lane"]) != player.current_lane:
			continue
		var dt := absf(float(n["time"]) - conductor.song_time)
		if dt <= SYNC_WIN and dt < best_dt:
			best_dt = dt
			best_idx = i

	if best_idx >= 0:
		var is_perfect := best_dt <= PERFECT_WIN
		_hit_note(best_idx, "PERFECT" if is_perfect else "SYNC", true)
	else:
		player.trigger_smash(false)


func _hit_note(idx: int, grade: String, is_active_smash: bool) -> void:
	var n: Dictionary = _active_notes[idx]
	n["hit"] = true
	var lane := int(n["lane"])
	var is_perfect := (grade == "PERFECT")
	var is_letter := bool(n["is_letter"])
	var letter_idx := int(n["letter_idx"])
	var is_overclock := is_letter or String(n["kind"]) == "overclock" or combo >= 12
	var hit_pos := Vector2(HIT_LINE_X, LANE_Y[lane])

	if is_instance_valid(n["node"]):
		n["node"].queue_free()

	combo += 1
	max_combo = maxi(max_combo, combo)
	if combo > 0 and combo % 15 == 0 and hp < MAX_HP:
		hp = mini(MAX_HP, hp + 1)

	var spark_col := Color(1.0, 0.72, 0.18) if is_letter else (Color(0.28, 1.0, 0.62) if not is_overclock else Color(0.25, 0.92, 1.0))

	# Play chime ONLY on G-O-F-A-I letters so regular notes let the music breathe cleanly!
	if is_letter:
		sfx.play_letter(letter_idx, -4.5)

	if is_perfect:
		perfects += 1
		score += (260 + combo * 16) * (2 if is_letter else 1)
		overdrive = minf(100.0, overdrive + 8.0)
		_rhythm_canvas.arena_flash = 0.75 if is_letter else 0.35
		_rhythm_canvas.flash_color = spark_col
		_shake_amount = maxf(_shake_amount, 5.0 if is_letter else 3.0)
	else:
		syncs += 1
		score += 130 + combo * 8
		overdrive = minf(100.0, overdrive + 4.0)

	player.trigger_smash(is_perfect and is_overclock)
	_rhythm_canvas.lane_flash[lane] = 1.0
	_spark_layer.burst(hit_pos, spark_col, 14 if is_perfect else 8, 320.0 if is_perfect else 200.0)
	hud.show_judgment("OVERCLOCK" if (is_perfect and is_letter) else grade, hit_pos + Vector2(36, -24))
	_spawn_vfx_single("vfx_hit_amber" if is_letter else "vfx_hit_green", hit_pos, 0.18, 0.14, 0.28)
	if is_perfect and is_letter:
		_spawn_vfx_frames("vfx_arc", 4, hit_pos + Vector2(45, 0), 0.22, 0.14, 0.28)

	# Return the exact same 2D Isometric Code/Letter block straight back into the CRT Computer!
	var ret_tier := 4 if (is_perfect and combo >= 20) else (3 if is_overclock else (2 if is_perfect else 1))
	var tok_label := String(n.get("label", "IF"))
	_spawn_returned_projectile(hit_pos, ret_tier, is_perfect or is_active_smash, is_letter, tok_label, spark_col)


func _spawn_returned_projectile(origin: Vector2, tier: int, is_smashed: bool, is_letter: bool, tok_label: String, col: Color) -> void:
	var blk := IsoLetterBlock.new()
	blk.setup(tok_label, Color(1.0, 0.78, 0.20) if is_letter else col, is_letter)
	blk.returned = true
	blk.position = origin
	_world.add_child(blk)

	var target := boss.global_position + Vector2(-45.0, randf_range(-50.0, 50.0))
	var spd := 1480.0 if is_smashed else 1100.0
	_returned_orbs.append({
		"pos": origin,
		"vel": (target - origin).normalized() * spd,
		"node": blk,
		"is_letter": is_letter,
		"col": col,
		"dmg": 3 if (is_letter or (tier >= 3 and is_smashed)) else (2 if is_smashed else 1),
	})


func _on_note_missed(n: Dictionary) -> void:
	n["missed"] = true
	if is_instance_valid(n["node"]):
		n["node"].queue_free()
	hp = maxi(0, hp - 1)
	misses += 1
	combo = 0
	player.trigger_miss()
	conductor.trigger_miss_muffle(0.30)
	sfx.play_miss(-9.0)
	hud.show_judgment("MISS", Vector2(HIT_LINE_X + 30, LANE_Y[int(n["lane"])] - 20))
	_shake_amount = maxf(_shake_amount, 5.5)
	if hp <= 0:
		_finish_level()


func _on_beat_hit(beat_index: int) -> void:
	if _game_over:
		return
	_rhythm_canvas.beat_pulse = 1.0
	_rhythm_canvas.kiai = conductor.current_kiai
	player.pulse_on_beat()
	boss.on_beat(beat_index, conductor.current_kiai)

	if not boss.defeated and conductor.song_time >= conductor.get_last_beat_time() - conductor.beat_period * 1.5:
		boss.trigger_destruction()


func _on_section_changed(section_name: String) -> void:
	hud.set_act_label(conductor.current_section_label)
	if section_name == "ACT_4_OVERCLOCK_CLIMAX":
		boss.enter_climax_mode()
		hud.show_judgment("OVERCLOCK", ARENA_CENTER)


func _on_boss_damaged(b_hp: int, b_max: int, pos: Vector2) -> void:
	hud.update_boss_bar(true, b_hp, b_max)
	_spark_layer.burst(pos, Color(1.0, 0.55, 0.22), 8, 220.0)


func _on_boss_defeated(pos: Vector2) -> void:
	score += 5000
	hud.update_boss_bar(true, 0, boss.max_hp)
	sfx.play_explode(-3.0)
	_spark_layer.burst(pos, Color(1.0, 0.72, 0.18), 40, 420.0)
	_spawn_vfx_single("vfx_debris", pos, 0.65, 0.30, 0.72)
	_spawn_vfx_frames("vfx_wave", 4, pos, 0.60, 0.25, 0.75)
	_shake_amount = 16.0


func _on_track_finished() -> void:
	if not _game_over:
		if hp > 0 and not boss.defeated:
			boss.trigger_destruction()
		_finish_level()


func _finish_level() -> void:
	if _game_over:
		return
	_game_over = true
	conductor.stop_track()

	var total := perfects + syncs + misses
	var accuracy := 100.0 if total == 0 else ((perfects + syncs * 0.70) / float(total)) * 100.0
	var rank := "C"
	if hp > 0 and accuracy >= 88.0:
		rank = "S"
	elif hp > 0 and accuracy >= 74.0:
		rank = "A"
	elif accuracy >= 55.0:
		rank = "B"

	var stats := {
		"rank": rank,
		"score": score,
		"accuracy": accuracy,
		"max_combo": max_combo,
		"perfects": perfects,
		"syncs": syncs,
		"misses": misses,
		"hp_remaining": hp,
		"boss_defeated": boss.defeated,
	}
	hud.show_end_screen(stats)
	level_completed.emit(stats)


func _process(delta: float) -> void:
	if not _started:
		return

	var song_t := conductor.song_time
	var in_chorus := _is_in_gofai_chorus(song_t)

	_rhythm_canvas.player_lane = player.current_lane
	_rhythm_canvas.is_chorus = in_chorus
	if _rhythm_canvas.beat_pulse > 0.0:
		_rhythm_canvas.beat_pulse = maxf(0.0, _rhythm_canvas.beat_pulse - delta * 4.5)
	if _rhythm_canvas.arena_flash > 0.0:
		_rhythm_canvas.arena_flash = maxf(0.0, _rhythm_canvas.arena_flash - delta * 5.2)
	for i in range(4):
		if _rhythm_canvas.lane_flash[i] > 0.0:
			_rhythm_canvas.lane_flash[i] = maxf(0.0, _rhythm_canvas.lane_flash[i] - delta * 5.5)
	_rhythm_canvas.queue_redraw()

	if _shake_amount > 0.05:
		_world.position = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
		_shake_amount = lerpf(_shake_amount, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	else:
		_world.position = Vector2.ZERO

	if _game_over:
		return

	var travel := _get_travel_time()

	# 1) Spawn upcoming notes from the CRT Computer (2D Isometric G-O-F-A-I letters during choruses!)
	while _next_note_ptr < conductor.notes.size():
		var nd: Dictionary = conductor.notes[_next_note_ptr]
		var nt := float(nd.get("time", 0.0))
		if nt - song_t <= travel:
			var lane := clampi(int(nd.get("lane", 1)), 0, 3)
			var kind := String(nd.get("kind", "normal"))
			var kiai_flag := bool(nd.get("kiai", false))
			var letter_ch := String(nd.get("letter", ""))
			var letter_idx := int(nd.get("letter_idx", -1))
			var is_letter := not letter_ch.is_empty() and letter_idx >= 0
			var tier := 3 if kind == "overclock" else (2 if kiai_flag else 1)

			var tok_label := letter_ch
			var blk_col := Color(1.0, 0.72, 0.18)
			if not is_letter:
				tok_label = SYMBOL_POOL[_next_note_ptr % SYMBOL_POOL.size()]
				blk_col = SYMBOL_COLORS.get(tok_label, Color(0.26, 0.98, 0.58))

			var blk := IsoLetterBlock.new()
			blk.setup(tok_label, blk_col, is_letter)
			blk.position = Vector2(SPAWN_X, LANE_Y[lane])
			_world.add_child(blk)

			_active_notes.append({
				"time": nt,
				"lane": lane,
				"kind": kind,
				"kiai": kiai_flag,
				"tier": tier,
				"is_letter": is_letter,
				"letter_idx": letter_idx,
				"label": tok_label,
				"travel": travel,
				"node": blk,
				"hit": false,
				"missed": false,
			})
			_next_note_ptr += 1
		else:
			break

	# 2) Move active notes locked strictly to audio clock
	var anim_f := int(song_t * 14.0) % 4
	for i in range(_active_notes.size() - 1, -1, -1):
		var n: Dictionary = _active_notes[i]
		if n["hit"] or n["missed"]:
			_active_notes.remove_at(i)
			continue
		var dt := float(n["time"]) - song_t
		var frac := 1.0 - (dt / float(n["travel"]))
		var node: Node2D = n["node"]
		if is_instance_valid(node):
			node.position.x = lerpf(SPAWN_X, HIT_LINE_X, frac)
			node.position.y = LANE_Y[int(n["lane"])]
			if not bool(n["is_letter"]) and node is Sprite2D:
				node.rotation -= delta * 4.5
				var frames: Array = _tier_frames[clampi(int(n["tier"]) - 1, 0, 3)]
				if not frames.is_empty():
					(node as Sprite2D).texture = frames[anim_f % frames.size()]

		# Clean Pong deflection when aligned on the Hit Line -> counts as PERFECT (100% accuracy)!
		if absf(dt) <= PASSIVE_DEFLECT_WIN and int(n["lane"]) == player.current_lane:
			_hit_note(i, "PERFECT", false)
			_active_notes.remove_at(i)
			continue

		if dt < -SYNC_WIN:
			_on_note_missed(n)
			_active_notes.remove_at(i)
			if _game_over:
				return

	# 3) Move returned orbs / isometric G-O-F-A-I letters slamming back into the CRT Computer
	for i in range(_returned_orbs.size() - 1, -1, -1):
		var r: Dictionary = _returned_orbs[i]
		var pos: Vector2 = r["pos"] + r["vel"] * delta
		r["pos"] = pos
		var node: Node2D = r["node"]
		if is_instance_valid(node):
			node.position = pos
			if not bool(r["is_letter"]):
				node.rotation += delta * 12.0
		if pos.x >= boss.global_position.x - 58.0:
			if not boss.defeated:
				boss.take_damage(int(r["dmg"]), pos)
			if is_instance_valid(node):
				node.queue_free()
			_returned_orbs.remove_at(i)

	hud.update_stats(hp, MAX_HP, overdrive, score, combo, conductor.bpm, conductor.current_kiai)
