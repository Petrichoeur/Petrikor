class_name RulesView
extends Control

## Plain-language rules, always one click away.

signal closed

const SECTIONS := [
	{
		"title": "Le but",
		"body": "Tu es l'Auditeur. Traverse trois actes, affronte les Opérateurs et les modèles qui gardent les tours, et réunis trois Preuves pour que ton rapport pèse au Conseil.\n\nTrois sorties : DÉLÉGATION (confier les clés à Petrikor), EXPANSION (lever le Traité des Watts), CO-GOUVERNANCE (partager le pouvoir). La dernière exige trois Preuves, une Empreinte ≤ 50 et une Emprise ≤ 50.",
	},
	{
		"title": "Un tour",
		"body": "1. Tu gagnes un revenu qui monte avec les tours : GPU 3 (puis 4 au tour 4, 5 au tour 7), NPU et CPU 1 puis 2 puis 3. Le GPU non dépensé reste dans ta batterie, dans la limite de 6.\n2. Tu pioches une carte.\n3. Tu joues des cartes. Les cartes de dégâts te demandent de choisir une cible.\n4. Tu cliques FIN DU TOUR : tes Modèles qui n'ont pas attaqué frappent automatiquement (ou l'adversaire si aucun Modèle ne les bloque), puis l'ennemi joue l'action annoncée et ses Modèles attaquent.\n\nTu commences avec 4 cartes en main. La main est limitée à 7.",
	},
	{
		"title": "Les trois types de cartes",
		"body": "MODÈLE : une créature. Elle a une ATQ et une VIE. Quatre Modèles maximum sur ta table.\n\nAMÉLIORATION : s'attache à un de tes Modèles. +ATQ, +VIE, Garde, etc. Elle reste pour tout le combat.\n\nTACTIQUE : un effet immédiat. Dégâts, bouclier, pioche, invoquer. La carte part ensuite à la défausse.",
	},
	{
		"title": "Les ressources",
		"body": "Trois ressources, reconnaissables à leur couleur :\nGPU (orange) — la ressource principale. 3 par tour, puis 4 au tour 4 et 5 au tour 7. Le GPU non dépensé reste dans ta batterie d'un tour à l'autre, plafond 6.\nNPU (cyan) — 1 par tour, puis 2, puis 3 (plafond 3). Il ne se reporte pas.\nCPU (gris) — 1 par tour, puis 2, puis 3 (plafond 3). C'est un joker : il peut payer n'importe quelle carte GPU ou NPU, à 1 pour 1. Les cartes CPU ne se paient qu'avec du CPU.\n\nLes cartes à 3 CPU deviennent donc jouables au tour 3 (tour 2 en GOFAI), et les cartes à 3 NPU au tour 3 (tour 2 en MoE/Latent).\n\nLe chiffre en haut à gauche d'une carte est son coût, dans la ressource de sa couleur. Tes Modèles ne produisent aucune ressource.",
	},
	{
		"title": "Attaquer",
		"body": "Clique un de tes Modèles : il est sélectionné. Clique ensuite un Modèle adverse, ou le bouton ATTAQUER L'OPÉRATEUR. Tu peux aussi laisser faire : en fin de tour, les Modèles qui n'ont pas attaqué frappent automatiquement. S'il n'y a aucun Modèle adverse pour les bloquer, ils touchent directement l'adversaire.\n\nLes Modèles adverses avec Garde doivent être attaqués en premier. Quand deux Modèles se frappent, chacun subit l'ATQ de l'autre. Un Modèle à 0 VIE est détruit.",
	},
	{
		"title": "Mélanger les archétypes",
		"body": "Ta famille de départ définit ton deck initial, pas ta limite. Les récompenses peuvent proposer des cartes de toutes les familles : Dense (gros GPU), MoE (flexible), Latent (NPU et pioche), GOFAI (défense et cartes). Tu peux bâtir un deck hybride.",
	},
]

func setup() -> void:
	_build()

func _build() -> void:
	UiTheme.clear(self)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.04, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := CombatUi.panel("panel_modal", Vector4(62, 54, 62, 54), Vector4(80, 62, 80, 62))
	frame.custom_minimum_size = Vector2(900, 640)
	center.add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	column.add_child(head)
	head.add_child(CombatUi.icon("btn_rules", Vector2(30, 30)))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiTheme.title("Règles", 28))
	titles.add_child(UiTheme.label("Tout ce qu'il faut savoir pour jouer, sans jargon inutile.", 13, UiTheme.TEXT_DIM))
	head.add_child(titles)
	head.add_child(UiTheme.spacer())
	var close := UiTheme.ghost_button("FERMER", 12)
	close.custom_minimum_size = Vector2(110, 38)
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	column.add_child(UiTheme.divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content.custom_minimum_size = Vector2(840, 0)
	scroll.add_child(content)

	for section in SECTIONS:
		content.add_child(_section(str(section["title"]), str(section["body"])))
	content.add_child(_section("Mots-clés", _glossary_text()))

func _section(title_text: String, body: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.add_child(UiTheme.heading(title_text, 18, UiTheme.AMBER))
	var label := UiTheme.wrapped(body, 14, UiTheme.TEXT)
	label.custom_minimum_size = Vector2(830, 0)
	box.add_child(label)
	box.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	return box

func _glossary_text() -> String:
	var lines: Array = []
	for term in Glossary.TERMS.keys():
		lines.append("%s — %s" % [term, Glossary.TERMS[term]])
	return "\n\n".join(lines)
