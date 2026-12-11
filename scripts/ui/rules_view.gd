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
		"body": "1. Tu gagnes 1 GPU au tour 1, 2 au tour 2, puis 3, 4, 5 et 6 (plafond 6, 7 en Dense). Le GPU non dépensé reste dans ta batterie.\n2. Tu pioches une carte. Ton deck de combat fait 20 cartes.\n3. Tu joues des cartes. Les cartes de dégâts te demandent de choisir une cible ; les Améliorations demandent un Modèle allié.\n4. Tu cliques FIN DU TOUR : tes Modèles qui n'ont pas attaqué frappent automatiquement (ou l'adversaire si aucun Modèle ne les bloque), puis l'ennemi joue l'action annoncée et ses Modèles attaquent.\n\nQuand la pioche est épuisée : tu subis 10 % de tes PV max et le deck est recompilé dans la pioche.\n\nTu commences avec 4 cartes en main. La main est limitée à 7.",
	},
	{
		"title": "Les trois types de cartes",
		"body": "MODÈLE : une créature. Elle a une ATQ et une VIE. Quatre Modèles maximum sur ta table.\n\nAMÉLIORATION : s'attache à un de tes Modèles. +ATQ, +VIE, Garde, etc. Elle reste pour tout le combat.\n\nTACTIQUE : un effet immédiat. Dégâts, bouclier, pioche, invoquer. La carte part ensuite à la défausse.",
	},
	{
		"title": "Les ressources",
		"body": "Une seule ressource : le GPU (orange).\nSa progression monte de 1 à 6 par tour : 1, 2, 3, 4, 5, 6. Le GPU non dépensé reste dans ta batterie d'un tour à l'autre, plafond 6 (7 en Dense).\n\nGOFAI : jouer une carte de cette famille ramène la progression à 3 au tour suivant. La première carte GOFAI du tour pioche 1. C'est le prix de sa puissance : elle ne montera plus vers 6 tant que tu joues GOFAI.\n\nLe chiffre en haut à gauche d'une carte est son coût en GPU. Tes Modèles ne produisent aucune ressource.",
	},
	{
		"title": "Améliorer une carte",
		"body": "Certains événements et la forge permettent d'améliorer une carte de ta collection, une seule fois par carte. Choisis la carte : elle gagne des stats/effets supérieurs, un nom amélioré et un léger halo lumineux sur son illustration. Une carte déjà améliorée ne peut plus l'être.",
	},
	{
		"title": "Attaquer",
		"body": "Clique un de tes Modèles : il est sélectionné. Clique ensuite un Modèle adverse, ou le bouton ATTAQUER L'OPÉRATEUR. Tu peux aussi laisser faire : en fin de tour, les Modèles qui n'ont pas attaqué frappent automatiquement. S'il n'y a aucun Modèle adverse pour les bloquer, ils touchent directement l'adversaire.\n\nLes Modèles adverses avec Garde doivent être attaqués en premier. Quand deux Modèles se frappent, chacun subit l'ATQ de l'autre. Un Modèle à 0 VIE est détruit.",
	},
	{
		"title": "Mélanger les archétypes",
		"body": "Tu choisis une famille au départ et tu y restes : Dense, MoE, Latent ou GOFAI. Les récompenses, le marché et les événements ne proposent que ta famille (et quelques cartes neutres).\n\nChaque famille a un catalogue d'environ 50 cartes. Tu commences avec un deck de 20 cartes et tu acquiers les autres pendant l'aventure ; ouvre DECK pour composer ton deck de 20 à partir de ta collection.\n\nChaque carte peut être améliorée une seule fois, via un événement ou la forge.",
	},
]

func setup() -> void:
	_build()

func _build() -> void:
	UiTheme.clear(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiTheme.background("res://assets/gen/bg_main.png"))
	var veil := ColorRect.new()
	veil.color = Color(UiTheme.BG.r, UiTheme.BG.g, UiTheme.BG.b, 0.42)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(960, 640)
	center.add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	column.add_child(head)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.add_child(UiTheme.overline("Manuel de l'auditeur", UiTheme.AMBER))
	titles.add_child(UiTheme.title("Règles", 28))
	titles.add_child(UiTheme.label("Tout ce qu'il faut savoir pour jouer, sans jargon inutile.", 13, UiTheme.TEXT_DIM))
	head.add_child(titles)
	head.add_child(UiTheme.spacer())
	var close := UiTheme.ghost_button("FERMER", 12)
	close.custom_minimum_size = Vector2(110, 38)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func(): closed.emit())
	head.add_child(close)
	column.add_child(UiTheme.divider())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	content.custom_minimum_size = Vector2(860, 0)
	scroll.add_child(content)

	for section in SECTIONS:
		content.add_child(_section(str(section["title"]), str(section["body"])))
	content.add_child(_section("Mots-clés", _glossary_text()))
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, 8)
	content.add_child(tail)

func _section(title_text: String, body: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiTheme.heading(title_text, 18, UiTheme.AMBER))
	var label := UiTheme.wrapped(body, 14, UiTheme.TEXT)
	label.custom_minimum_size = Vector2(850, 0)
	label.add_theme_constant_override("line_spacing", 4)
	box.add_child(label)
	box.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	return box

func _glossary_text() -> String:
	var lines: Array = []
	for term in Glossary.TERMS.keys():
		lines.append("%s — %s" % [term, Glossary.TERMS[term]])
	return "\n\n".join(lines)
