class_name ArchetypeView
extends Control

## "Nouvelle run" screen: four starting points, one signature card each.
## The only place where the player chooses a deck identity.

signal chosen(family: String)
signal back_requested

const FAMILIES := [
	{
		"id": "dense", "name": "Dense", "tagline": "La force brute",
		"color": "d9a441", "preview": "dense_frontier",
		"desc": "Surparamétrage : chaque Modèle que tu joues gagne +1 PV. Revenu : 3 GPU, CPU/NPU 1→3.",
		"starter": "Modèles solides · dégâts directs",
	},
	{
		"id": "moe", "name": "Mixture-of-Experts", "tagline": "Le chœur",
		"color": "b394dc", "preview": "moe_choeur",
		"desc": "Routage : le premier Modèle joué chaque tour te fait piocher 1. Revenu : +1 NPU.",
		"starter": "Pioche · puissance",
	},
	{
		"id": "latent", "name": "Latent Space", "tagline": "Le rêveur",
		"color": "6fd0c2", "preview": "latent_reveur",
		"desc": "Cache latent : le NPU non dépensé devient bouclier en fin de tour. Revenu : +1 NPU.",
		"starter": "Contrôle · bouclier",
	},
	{
		"id": "gofai", "name": "GOFAI", "tagline": "Le stratège",
		"color": "8fbf6a", "preview": "gofai_symbolique",
		"desc": "Arbre de décision : la première carte CPU jouée chaque tour pioche 1. Revenu : +1 CPU.",
		"starter": "Cartes CPU · Garde",
	},
]

func setup() -> void:
	_build()

func _build() -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 3)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UiTheme.title("Nouvelle run", 30))
	titles.add_child(UiTheme.label("Choisis ton point de départ. Les récompenses pourront ensuite mélanger les quatre styles.", 13, UiTheme.TEXT_DIM))
	head.add_child(titles)
	var back := UiTheme.ghost_button("Retour", 12)
	back.custom_minimum_size = Vector2(110, 38)
	back.pressed.connect(func(): back_requested.emit())
	head.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(row)
	for entry in FAMILIES:
		row.add_child(_family_column(entry))

func _family_column(entry: Dictionary) -> Control:
	var color := Color(str(entry["color"]))
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 8))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	title_row.add_child(UiTheme.heading(str(entry["name"]), 16, color))
	title_row.add_child(UiTheme.label(str(entry["tagline"]), 11, UiTheme.TEXT_MUTED))
	column.add_child(title_row)

	var desc := UiTheme.wrapped(str(entry["desc"]), 12, UiTheme.TEXT_DIM, 230)
	desc.custom_minimum_size = Vector2(230, 56)
	column.add_child(desc)

	var preview_row := HBoxContainer.new()
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(preview_row)
	var inst := CardInstance.create(str(entry["preview"]))
	var card := CardView.new()
	card.setup(inst, { "size": Vector2(206, 266), "full": true, "interactive": false })
	preview_row.add_child(card)

	column.add_child(UiTheme.label(str(entry["starter"]), 11, UiTheme.TEXT_MUTED))
	column.add_child(UiTheme.vspacer())
	var choose := UiTheme.primary_button("Choisir", 13)
	choose.custom_minimum_size = Vector2(0, 44)
	choose.add_theme_color_override("font_color", UiTheme.BG)
	choose.pressed.connect(func(): chosen.emit(str(entry["id"])))
	column.add_child(choose)
	return frame
