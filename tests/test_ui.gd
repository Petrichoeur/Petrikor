extends RefCounted

## Guards the UI against dead assets, missing fonts and low contrast.

static func run(r: TestReporter) -> void:
	r.suite("Polices")
	r.check(UiTheme.sans("regular") != null, "police sans chargeable")
	r.check(UiTheme.sans("black") != null, "graisse black chargeable")
	r.check(UiTheme.mono("bold") != null, "police mono chargeable")

	r.suite("Frames de cartes")
	var families := ["base", "dense", "latent", "moe", "gofai"]
	for family in families:
		for card_type in ["model", "upgrade", "tactic"]:
			var path := "res://assets/cards/frame_%s_%s.png" % [family, card_type]
			r.check(ResourceLoader.exists(path), "frame présente: %s/%s" % [family, card_type])

	r.suite("Fonds")
	for name in ["bg_main", "bg_map", "bg_combat", "keyart_title"]:
		r.check(ResourceLoader.exists("res://assets/gen/%s.png" % name), "fond présent: %s" % name)

	r.suite("Illustrations")
	CardDB.load_file("res://data/cards.json")
	var resolved := 0
	for card in CardDB.all_cards():
		if ArtDB.card_art(str(card["id"]), str(card.get("type", "")), str(card.get("family", "neutral"))) != null:
			resolved += 1
	r.equal(resolved, CardDB.count(), "chaque carte reçoit une illustration")

	r.suite("Contraste")
	var palette := {
		"TEXT": UiTheme.TEXT, "TEXT_DIM": UiTheme.TEXT_DIM, "TEXT_MUTED": UiTheme.TEXT_MUTED,
		"CYAN": UiTheme.CYAN, "GREEN": UiTheme.GREEN, "AMBER": UiTheme.AMBER,
		"PURPLE": UiTheme.PURPLE, "RED": UiTheme.RED, "GOLD": UiTheme.GOLD,
	}
	for bg in [UiTheme.BG, UiTheme.SURFACE, UiTheme.SURFACE_2]:
		for key in palette.keys():
			var color: Color = palette[key]
			r.check(_ratio(color, bg) >= 4.5, "%s ≥ 4.5 (%.2f)" % [key, _ratio(color, bg)])

	r.suite("Glossaire")
	r.check(Glossary.TERMS.size() >= 15, "au moins 15 termes")
	var tooltip := Glossary.tooltip_for("Attache à un Modèle : +2 ATQ.", "Test")
	r.check(tooltip.find("ATQ") != -1, "le glossaire explique ATQ")
	r.check(tooltip.find("Test") == 0, "le texte de base est conservé")

static func _ratio(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	var hi: float = max(la, lb)
	var lo: float = min(la, lb)
	return (hi + 0.05) / (lo + 0.05)

static func _lum(c: Color) -> float:
	var r := c.r
	var g := c.g
	var b := c.b
	r = r / 12.92 if r <= 0.03928 else pow((r + 0.055) / 1.055, 2.4)
	g = g / 12.92 if g <= 0.03928 else pow((g + 0.055) / 1.055, 2.4)
	b = b / 12.92 if b <= 0.03928 else pow((b + 0.055) / 1.055, 2.4)
	return 0.2126 * r + 0.7152 * g + 0.0722 * b
