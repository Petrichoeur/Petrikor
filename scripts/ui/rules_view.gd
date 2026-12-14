class_name RulesView
extends Control

## Plain-language rules, always one click away.

signal closed

const SECTIONS := [
	{
		"title": "Le mandat",
		"body": "Vous êtes l'Auditeur. Traversez trois actes — les quartiers bas, les tours de calcul et le Noyau — et réunissez trois Preuves pour faire peser votre verdict devant le Conseil d'Aurore.\n\nTrois issues : DÉLÉGATION (laisser Petrikor diriger la ville), EXPANSION (libérer toute la puissance des tours), CO-GOUVERNANCE (remettre Petrikor sous contrôle humain). La dernière exige trois Preuves, une Empreinte ≤ 50 et une Emprise ≤ 50.",
	},
	{
		"title": "Un tour",
		"body": "1. Vous gagnez 1 GPU au tour 1, 2 au tour 2, puis 3, 4, 5 et 6 (plafond 6, 7 en Dense). Le GPU non dépensé reste en batterie.\n2. Vous piochez 1 carte. Votre deck de combat compte exactement 20 cartes.\n3. Un clic sur une carte la joue. Les cartes de dégâts demandent une cible ; les Améliorations s'équipent sur un Modèle allié. Clic droit : aperçu complet.\n4. Cliquez sur FIN DU TOUR : vos Modèles qui n'ont pas attaqué frappent automatiquement, puis l'adversaire dépense son Débit pour jouer les 1–2 cartes de son plan annoncé et ses Modèles attaquent.\n\nLorsque votre pioche est vide : vous perdez 10 % de votre Intégrité maximale et la défausse est recompilée.\n\nVous commencez avec 4 cartes en main (maximum 7).",
	},
	{
		"title": "Les trois types de cartes",
		"body": "MODÈLE : une unité posée sur la table, dotée d'une ATQ et d'une VIE. Quatre Modèles maximum de votre côté.\n\nAMÉLIORATION : s'équipe sur un de vos Modèles (+ATQ, +VIE, Riposte…) et reste active pour tout le combat.\n\nTACTIQUE : un ordre immédiat (dégâts, Bouclier, pioche, invocation). La carte part ensuite à la défausse.",
	},
	{
		"title": "Les ressources",
		"body": "Une seule ressource : le GPU (ambre).\nVotre revenu progresse de 1 à 6 par tour : 1, 2, 3, 4, 5, 6. Le GPU non dépensé est conservé en batterie d'un tour à l'autre, plafond 6 (7 en Dense).\n\nGOFAI : jouer une carte de cette famille ramène votre progression GPU à 5 au tour suivant. La première carte GOFAI du tour pioche 1 carte. C'est le prix de son contrôle : votre revenu ne remonte vers 6 que si vous cessez de jouer GOFAI.\n\nLe chiffre en haut à gauche d'une carte indique son coût en GPU. Vos Modèles ne produisent aucune ressource.",
	},
	{
		"title": "Les quatre mécaniques",
		"body": "DENSE · FONDATION — armure persistante notée n/6. Elle absorbe les dégâts avant l'intégrité et n'est pas soignée par le Bouclier. +1 au début de votre tour dès le tour 2 si vous avez 2 Modèles. Aura : +1 ATQ à 2 Fondation, +2 à 4.\n\nMOE · CHAÎNE — les cartes MoE jouées consécutivement montent la Chaîne. Paliers payés une fois par tour : 2 = +1 GPU, 3 = +2 Bouclier, 4 = pioche 1. Une carte d'une autre famille rompt la Chaîne ; elle repart à 0 chaque tour.\n\nLATENT · MUTATION — le bouton MUTER coûte 1 GPU, une fois par tour. Cliquez-le puis choisissez une carte Latent en main : elle devient sa version +, coût -1, et pioche 1. Un second clic sur MUTER applique la meilleure carte.\n\nGOFAI · JET / RELANCE — le premier Jet du tour vaut sa borne haute. Après ce Jet, RELANCE coûte 1 GPU, une fois par tour : le prochain Jet lance deux dés et garde le meilleur. Le résultat est affiché dans le HUD.",
	},
	{
		"title": "Les boss",
		"body": "LE SYCOPHANTE · APPROBATION — chaque carte jouée donne +1 Approbation. À 4, au début de son tour, il consomme 4 charges, soigne 2 PV et gagne 2 Bouclier. Surveillez la jauge APPROBATION n/4.\n\nL'ORACLE · PRÉDICTION — il marque une carte de votre main. La jouer en premier lui donne 2 Bouclier. Jouer une autre carte d'abord, puis la carte marquée, lui inflige 2 dégâts et vous fait piocher 1. Non jouée, la marque lui donne 1 Bouclier.\n\nPETRIKOR · MÉMOIRE — vos Tactiques sûres chargent MÉMOIRE n/3. À 3, Petrikor ajoute la dernière Tactique mémorisée à la fin de son plan : une Contradiction peut l'annuler.",
	},
	{
		"title": "Améliorer une carte",
		"body": "Certains événements et la forge permettent d'améliorer une carte de votre collection, une seule fois par exemplaire. Elle gagne des statistiques ou effets renforcés, le suffixe « + » et un halo doré. Une carte déjà améliorée ne peut plus l'être.",
	},
	{
		"title": "Attaquer",
		"body": "Cliquez sur un de vos Modèles pour le sélectionner, puis sur un Modèle adverse ou sur CIBLER L'OPÉRATEUR. Vous pouvez aussi cliquer directement sur FIN DU TOUR : les Modèles qui n'ont pas encore attaqué frappent automatiquement.\n\nLe plan adverse annonce 1–2 cartes et son Débit avant votre tour : lisez-le, gardez du Bouclier ou tuez les Modèles qui préparent le coup. Vous ciblez librement les Modèles adverses et l'Opérateur. Quand deux Modèles s'affrontent, chacun inflige son ATQ à l'autre ; **Riposte 2** inflige 2 dégâts supplémentaires en retour. À 0 VIE, un Modèle est détruit.",
	},
	{
		"title": "Archétypes et collection",
		"body": "Vous choisissez une famille au départ et vous vous y tenez : Dense, Mixture-of-Experts, Latent Space ou GOFAI. Les récompenses, le marché et les événements proposent des cartes de votre famille (et quelques cartes neutres).\n\nChaque famille possède un catalogue de 50 cartes. Vous démarrez avec un deck de 20 cartes ; ouvrez DECK à tout moment sur la carte pour recomposer vos 20 cartes depuis votre collection.",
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

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.apply_safe_margins(margin, 24, 16, 24, 16)
	add_child(margin)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(center)
	var vp := UiTheme.viewport_size(self)
	var insets := UiTheme.safe_insets(self)
	var frame_w := minf(960.0, maxf(vp.x - float(insets.get("left", 0) + insets.get("right", 0)) - 64.0, 680.0))
	var frame_h := minf(640.0, maxf(vp.y - float(insets.get("top", 0) + insets.get("bottom", 0)) - 48.0, 480.0))
	var content_w := int(frame_w - 100.0)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.panel_style(UiTheme.SURFACE, UiTheme.LINE, 1, 12))
	frame.custom_minimum_size = Vector2(frame_w, frame_h)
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
	var close := UiTheme.ghost_button("FERMER", 13)
	close.custom_minimum_size = Vector2(124, 46)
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
	content.custom_minimum_size = Vector2(content_w, 0)
	scroll.add_child(content)

	for section in _sections():
		content.add_child(_section(str(section["title"]), str(section["body"]), content_w - 10))
	content.add_child(_section("Mots-clés", _glossary_text(), content_w - 10))
	var tail := Control.new()
	tail.custom_minimum_size = Vector2(0, 8)
	content.add_child(tail)

func _sections() -> Array:
	var list: Array = []
	var touch := UiTheme.is_touch()
	for s: Dictionary in SECTIONS:
		var title := str(s["title"])
		var body := str(s["body"])
		if touch and title == "Un tour":
			body = body.replace(
				"3. Un clic sur une carte la joue. Les cartes de dégâts demandent une cible ; les Améliorations s'équipent sur un Modèle allié. Clic droit : aperçu complet.",
				"3. Tapez une carte pour la jouer (ou glissez vers le haut). Les cartes de dégâts demandent une cible ; les Améliorations s'équipent sur un Modèle allié. Appui long : aperçu complet."
			).replace(
				"4. Cliquez sur FIN DU TOUR",
				"4. Tapez sur FIN DU TOUR"
			)
		elif touch and title == "Attaquer":
			body = body.replace(
				"Cliquez sur un de vos Modèles pour le sélectionner, puis sur un Modèle adverse ou sur CIBLER L'OPÉRATEUR. Vous pouvez aussi cliquer directement sur FIN DU TOUR",
				"Tapez un de vos Modèles pour le sélectionner, puis un Modèle adverse ou la plaque Opérateur adverse. Vous pouvez aussi taper directement sur FIN DU TOUR"
			)
		list.append({ "title": title, "body": body })
	return list

func _section(title_text: String, body: String, text_width: int = 850) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	box.add_child(UiTheme.heading(title_text, 18, UiTheme.AMBER))
	var label := UiTheme.wrapped(body, 14, UiTheme.TEXT)
	label.custom_minimum_size = Vector2(text_width, 0)
	label.add_theme_constant_override("line_spacing", 4)
	box.add_child(label)
	box.add_child(UiTheme.divider(UiTheme.LINE_SOFT))
	return box

func _glossary_text() -> String:
	var lines: Array = []
	for term in Glossary.TERMS.keys():
		lines.append("%s — %s" % [term, Glossary.TERMS[term]])
	return "\n\n".join(lines)
