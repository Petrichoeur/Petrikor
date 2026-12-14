class_name GofaiHud
extends CanvasLayer
## Minimalist, zero-clutter Retro-CRT HUD using `planche_8`:
## - Top-left: Segmented HP bar + Overdrive bar (shows when SPACE can grow your paddle)
## - Top-center: Act name + Boss HP bar (Act 3-4)
## - Top-right: SCORE + COMBO + BPM
## - Center-left: Crisp PERFECT / SYNC / MISS / OVERCLOCK badge pop-ups
## - Clean End Screen (Rank S/A/B/C, Accuracy, Max Combo, Replay / Menu)

signal replay_requested()
signal menu_requested()

var _hp_segments: Array[ColorRect] = []
var _od_segments: Array[ColorRect] = []
var _led_sprite: TextureRect

var _score_label: Label
var _combo_label: Label
var _bpm_label: Label
var _act_label: Label
var _boss_bar_box: Control
var _boss_bar_fill: ColorRect
var _boss_bar_label: Label

var _popup_sprite: TextureRect
var _popup_tween: Tween

var _end_overlay: Control
var _end_rank_label: Label
var _end_stats_label: Label

var _badge_textures: Dictionary = {}


func setup(_conductor: RhythmConductor) -> void:
	pass


func _ready() -> void:
	layer = 10
	_badge_textures = {
		"PERFECT": GofaiAssets.get_texture("badge_perfect"),
		"SYNC": GofaiAssets.get_texture("badge_sync"),
		"MISS": GofaiAssets.get_texture("badge_miss"),
		"OVERCLOCK": GofaiAssets.get_texture("badge_overclock"),
	}

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_left(root)
	_build_top_right(root)
	_build_act_and_boss_banner(root)
	_build_popup(root)
	_build_end_overlay(root)


func _make_tex_rect(sprite_name: String, pos: Vector2, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = GofaiAssets.get_texture(sprite_name)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.position = pos
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _make_label(text: String, font_size: int, col: Color, pos: Vector2, sz: Vector2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.size = sz
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _build_top_left(parent: Control) -> void:
	var hp_frame := _make_tex_rect("hud_hp_bar", Vector2(18, 10), Vector2(236, 44))
	parent.add_child(hp_frame)

	for i in range(10):
		var seg := ColorRect.new()
		seg.position = Vector2(33 + i * 15.4, 21)
		seg.size = Vector2(12.0, 21)
		seg.color = Color(0.24, 1.0, 0.48, 0.88)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(seg)
		_hp_segments.append(seg)

	var od_frame := _make_tex_rect("hud_overdrive_bar", Vector2(18, 56), Vector2(236, 44))
	parent.add_child(od_frame)

	for i in range(10):
		var seg := ColorRect.new()
		seg.position = Vector2(33 + i * 15.4, 67)
		seg.size = Vector2(12.0, 21)
		seg.color = Color(1.0, 0.68, 0.14, 0.0)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(seg)
		_od_segments.append(seg)

	_led_sprite = _make_tex_rect("hud_led_green", Vector2(260, 16), Vector2(28, 28))
	parent.add_child(_led_sprite)


func _build_top_right(parent: Control) -> void:
	var score_frame := _make_tex_rect("hud_score_frame", Vector2(1082, 8), Vector2(180, 54))
	parent.add_child(score_frame)
	_score_label = _make_label("000000", 20, Color(0.32, 1.0, 0.58), Vector2(1092, 27), Vector2(160, 28))
	parent.add_child(_score_label)

	var combo_frame := _make_tex_rect("hud_combo_frame", Vector2(1082, 64), Vector2(180, 54))
	parent.add_child(combo_frame)
	_combo_label = _make_label("0x", 20, Color(1.0, 0.78, 0.22), Vector2(1092, 83), Vector2(160, 28))
	parent.add_child(_combo_label)

	var bpm_badge := _make_tex_rect("badge_bpm", Vector2(986, 12), Vector2(88, 36))
	parent.add_child(bpm_badge)
	_bpm_label = _make_label("110", 14, Color(0.78, 0.96, 1.0), Vector2(986, 46), Vector2(88, 20))
	parent.add_child(_bpm_label)


func _build_act_and_boss_banner(parent: Control) -> void:
	_act_label = _make_label("ACTE I — DUEL SYMBOLIQUE", 15, Color(0.45, 1.0, 0.65), Vector2(360, 10), Vector2(560, 24))
	parent.add_child(_act_label)

	_boss_bar_box = Control.new()
	_boss_bar_box.position = Vector2(410, 38)
	_boss_bar_box.size = Vector2(460, 20)
	_boss_bar_box.visible = false
	_boss_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_boss_bar_box)

	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.10, 0.12, 0.85)
	bg.size = Vector2(460, 14)
	bg.position = Vector2(0, 4)
	_boss_bar_box.add_child(bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.color = Color(1.0, 0.25, 0.22, 0.92)
	_boss_bar_fill.size = Vector2(456, 10)
	_boss_bar_fill.position = Vector2(2, 6)
	_boss_bar_box.add_child(_boss_bar_fill)

	_boss_bar_label = _make_label("LE SYSTÈME EXPERT", 11, Color(1.0, 0.85, 0.78), Vector2(0, -11), Vector2(460, 16))
	_boss_bar_box.add_child(_boss_bar_label)


func _build_popup(parent: Control) -> void:
	# Static judgment badge tucked cleanly in the top bar next to BPM/Score (never blocks lanes!)
	_popup_sprite = TextureRect.new()
	_popup_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_popup_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_popup_sprite.position = Vector2(834, 14)
	_popup_sprite.size = Vector2(142, 36)
	_popup_sprite.pivot_offset = Vector2(71, 18)
	_popup_sprite.visible = false
	_popup_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(_popup_sprite)


func _build_end_overlay(parent: Control) -> void:
	_end_overlay = Control.new()
	_end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	parent.add_child(_end_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.86)
	_end_overlay.add_child(dim)

	var panel := Panel.new()
	panel.position = Vector2(360, 140)
	panel.size = Vector2(560, 440)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.11, 0.09, 0.96)
	style.border_color = Color(0.26, 0.95, 0.54, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", style)
	_end_overlay.add_child(panel)

	var title := _make_label("LETHAL BEAT — GOFAI EDITION", 24, Color(0.32, 1.0, 0.58), Vector2(20, 22), Vector2(520, 36))
	panel.add_child(title)

	_end_rank_label = _make_label("RANG S", 54, Color(1.0, 0.78, 0.20), Vector2(20, 68), Vector2(520, 74))
	panel.add_child(_end_rank_label)

	_end_stats_label = _make_label("", 18, Color(0.86, 0.96, 0.90), Vector2(40, 152), Vector2(480, 185))
	panel.add_child(_end_stats_label)

	var replay_btn := Button.new()
	replay_btn.text = "REJOUER"
	replay_btn.position = Vector2(95, 360)
	replay_btn.size = Vector2(165, 48)
	replay_btn.add_theme_font_size_override("font_size", 18)
	replay_btn.pressed.connect(func(): replay_requested.emit())
	panel.add_child(replay_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU PRINCIPAL"
	menu_btn.position = Vector2(295, 360)
	menu_btn.size = Vector2(175, 48)
	menu_btn.add_theme_font_size_override("font_size", 18)
	menu_btn.pressed.connect(func(): menu_requested.emit())
	panel.add_child(menu_btn)


func update_stats(hp: int, max_hp: int, overdrive: float, score: int, combo: int, bpm_val: float, kiai: bool) -> void:
	var hp_filled := int(round((float(hp) / float(maxi(1, max_hp))) * 10.0))
	for i in range(_hp_segments.size()):
		_hp_segments[i].color = Color(0.24, 1.0, 0.48, 0.92) if i < hp_filled else Color(0.10, 0.16, 0.12, 0.75)

	var od_filled := int(round(clampf(overdrive / 100.0, 0.0, 1.0) * 10.0))
	for i in range(_od_segments.size()):
		_od_segments[i].color = Color(1.0, 0.68, 0.14, 0.94) if i < od_filled else Color(0.16, 0.12, 0.08, 0.70)

	_score_label.text = "%06d" % score
	_combo_label.text = "%dx" % combo
	_bpm_label.text = "%d BPM" % int(round(bpm_val))
	_led_sprite.texture = GofaiAssets.get_texture("hud_led_red" if kiai else "hud_led_green")


func set_act_label(text: String) -> void:
	_act_label.text = text
	var tw := create_tween()
	_act_label.modulate = Color(1.4, 1.4, 0.6, 1.0)
	tw.tween_property(_act_label, "modulate", Color.WHITE, 0.55)


func update_boss_bar(visible_flag: bool, hp: int, max_hp: int) -> void:
	_boss_bar_box.visible = visible_flag
	if visible_flag:
		var ratio := clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
		_boss_bar_fill.size.x = 456.0 * ratio
		_boss_bar_label.text = "LE SYSTÈME EXPERT — %d%%" % int(round(ratio * 100.0))


func show_judgment(grade: String, _at_pos: Vector2 = Vector2.ZERO) -> void:
	# Static badge in top bar (never pops over the playfield); skip noisy SYNC popups
	if grade == "SYNC":
		return
	var tex: Texture2D = _badge_textures.get(grade, null)
	if tex == null:
		return
	_popup_sprite.texture = tex
	_popup_sprite.visible = true
	_popup_sprite.scale = Vector2.ONE
	_popup_sprite.modulate = Color.WHITE
	if _popup_tween != null and _popup_tween.is_running():
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_interval(0.35)
	_popup_tween.tween_property(_popup_sprite, "modulate:a", 0.0, 0.18)
	_popup_tween.tween_callback(func(): _popup_sprite.visible = false)


func show_end_screen(stats: Dictionary) -> void:
	_end_overlay.visible = true
	var rank := String(stats.get("rank", "B"))
	_end_rank_label.text = "RANG %s" % rank
	match rank:
		"S": _end_rank_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.18))
		"A": _end_rank_label.add_theme_color_override("font_color", Color(0.28, 1.0, 0.58))
		"B": _end_rank_label.add_theme_color_override("font_color", Color(0.25, 0.88, 1.0))
		_: _end_rank_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.35))

	var boss_txt := "DÉTRUIT" if bool(stats.get("boss_defeated", false)) else "SURVÉCU"
	_end_stats_label.text = (
		"SCORE FINAL : %d\n" % int(stats.get("score", 0))
		+ "PRÉCISION RYTHMIQUE : %.1f%%\n" % float(stats.get("accuracy", 0.0))
		+ "COMBO MAX : %dx\n" % int(stats.get("max_combo", 0))
		+ "PERFECT : %d  ·  SYNC : %d  ·  MISS : %d\n" % [
			int(stats.get("perfects", 0)),
			int(stats.get("syncs", 0)),
			int(stats.get("misses", 0)),
		]
		+ "SYSTÈME EXPERT : %s" % boss_txt
	)


func hide_end_screen() -> void:
	_end_overlay.visible = false
