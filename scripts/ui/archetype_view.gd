class_name ArchetypeView
extends Control

## "Nouvelle run" screen: four starting points, one signature card each.
## The only place where the player chooses a deck identity.

signal chosen(family: String)
signal back_requested

const FAMILIES := [
	{
		"id": "dense", "name": "Dense", "tagline": "La force brute",
		"color": "d9a441", "preview": "dense_model_kren_8_4_36b_a4b",
		"desc": "Fondation : armure 2→6. +1/tour dès le tour 2 avec 2 Modèles ; +1 ATQ à 2, +2 à 4. Modèles posés +1 VIE, batterie 7 GPU.",
		"tags": ["FONDATION", "ARMURE", "ATQ +"],
		"forces": "Fondation-armure 0-6 · +2 ATQ à 4 · batterie 7 GPU · gros corps",
		"faiblesses": "Démarrage lent · Fondation consommée par les gros coups · peu de cartes à 1-2 GPU",
		"starter": "Modèles massifs · frappes directes",
	},
	{
		"id": "moe", "name": "Mixture-of-Experts", "tagline": "Le chœur",
		"color": "b394dc", "preview": "moe_model_aurore_moe_8x7b",
		"desc": "Routage : premier Modèle du tour, pioche 1 et +1 GPU. Chaîne : cartes MoE d'affilée ; 2 : +1 GPU, 3 : +2 Bouclier, 4 : pioche 1.",
		"tags": ["CHAÎNE", "ROUTAGE", "TEMPO"],
		"forces": "Chaîne 2/3/4 rentable · meilleure pioche · table large",
		"faiblesses": "Corps fragiles · Chaîne remise à 0 au tour et rompue par une autre famille",
		"starter": "Pioche · tempo · essaims",
	},
	{
		"id": "latent", "name": "Latent Space", "tagline": "L'écho",
		"color": "6fd0c2", "preview": "latent_model_mirage_v1_3_13b",
		"desc": "Cache latent : GPU non dépensé → Bouclier. Mutation : 1 GPU, 1/tour, une carte Latent en main devient + (coût -1, pioche 1).",
		"tags": ["MUTATION", "BOUCLIER", "CONTRÔLE"],
		"forces": "Mutation 1/tour · coût -1 · Bouclier automatique · contrôle",
		"faiblesses": "Dégâts bruts plus faibles · une seule mutation par tour · victoires lentes",
		"starter": "Contrôle · Bouclier · étourdissement",
	},
	{
		"id": "gofai", "name": "GOFAI", "tagline": "L'archive",
		"color": "8fbf6a", "preview": "gofai_model_arbre_pi_13b",
		"desc": "Arbre : première carte GOFAI pioche 1 ; jouer GOFAI ramène la progression GPU à 5. Premier Jet = borne haute ; Relance 1 GPU, deux dés.",
		"tags": ["JET", "RELANCE", "ARBRE"],
		"forces": "1er Jet maximal · Relance 1 GPU · arbres de décision · annulation de plan",
		"faiblesses": "Progression GPU ramenée à 5 · relance une fois par tour · prix sur certaines cartes",
		"starter": "Contrôle · règles strictes · défense",
	},
]

func setup() -> void:
	_build()

func _build() -> void:
	UiTheme.clear(self)
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := 30 if UiTheme.is_mobile() else 40
	UiTheme.apply_safe_margins(margin, side, 22, side, 20)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UiTheme.overline("Point de départ", UiTheme.AMBER))
	titles.add_child(UiTheme.title("Nouvelle run", 26))
	titles.add_child(UiTheme.label("Choisissez votre architecture d'audit. Vos récompenses resteront dans cette famille.", 12, UiTheme.TEXT_DIM))
	head.add_child(titles)
	var back := UiTheme.ghost_button("Retour", 13)
	back.custom_minimum_size = Vector2(124, 46)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	column.add_theme_constant_override("separation", 7)
	frame.add_child(column)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	title_row.add_child(UiTheme.heading(str(entry["name"]), 15, color))
	title_row.add_child(UiTheme.label(str(entry["tagline"]), 10, UiTheme.TEXT_MUTED))
	column.add_child(title_row)

	var desc := UiTheme.wrapped(str(entry["desc"]), 11, UiTheme.TEXT_DIM, 210)
	desc.custom_minimum_size = Vector2(210, 56)
	column.add_child(desc)

	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 4)
	for raw_tag in entry.get("tags", []):
		var tag := UiTheme.badge(str(raw_tag), color, 8)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tags.add_child(tag)
	column.add_child(tags)

	# Forces et faiblesses : le joueur sait exactement ce qu'il choisit.
	var trade_row := HBoxContainer.new()
	trade_row.add_theme_constant_override("separation", 8)
	trade_row.custom_minimum_size = Vector2(210, 0)
	var trade_col := VBoxContainer.new()
	trade_col.add_theme_constant_override("separation", 2)
	trade_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_row.add_child(trade_col)
	var forces_row := HBoxContainer.new()
	forces_row.add_theme_constant_override("separation", 5)
	forces_row.add_child(UiTheme.overline("FORCES", UiTheme.GREEN))
	var forces_text := UiTheme.wrapped(str(entry["forces"]), 10, UiTheme.TEXT_DIM, 170)
	forces_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	forces_text.custom_minimum_size = Vector2(170, 0)
	forces_row.add_child(forces_text)
	trade_col.add_child(forces_row)
	var faib_row := HBoxContainer.new()
	faib_row.add_theme_constant_override("separation", 5)
	faib_row.add_child(UiTheme.overline("FAIBLESSES", UiTheme.RED))
	var faib_text := UiTheme.wrapped(str(entry["faiblesses"]), 10, UiTheme.TEXT_MUTED, 160)
	faib_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	faib_text.custom_minimum_size = Vector2(160, 0)
	faib_row.add_child(faib_text)
	trade_col.add_child(faib_row)
	column.add_child(trade_row)

	var preview_row := HBoxContainer.new()
	preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(preview_row)
	var inst := CardInstance.create(str(entry["preview"]))
	var card := CardView.new()
	card.setup(inst, { "size": Vector2(190, 246), "full": true, "interactive": false })
	preview_row.add_child(card)

	var starter := UiTheme.label(str(entry["starter"]), 10, UiTheme.TEXT_MUTED)
	starter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(starter)
	column.add_child(UiTheme.vspacer())
	var choose := UiTheme.primary_button("Choisir", 13)
	choose.custom_minimum_size = Vector2(0, 42)
	choose.pressed.connect(func(): chosen.emit(str(entry["id"])))
	column.add_child(choose)
	return frame
