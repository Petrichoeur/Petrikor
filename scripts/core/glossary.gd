class_name Glossary
extends RefCounted

## Plain-language definitions used by tooltips and the rules screen.

const TERMS := {
	"Modèle": "Une créature sur la table : une ATQ et une VIE. Elle attaque une fois par tour et meurt à 0 VIE. Elle ne produit aucune ressource.",
	"Amélioration": "Une carte qui s'attache à un de tes Modèles pour le renforcer définitivement.",
	"Tactique": "Un effet immédiat : dégâts, bouclier, pioche. La carte part à la défausse après usage.",
	"ATQ": "Les dégâts qu'un Modèle inflige quand il attaque.",
	"VIE": "Les points de vie d'un Modèle. À 0, il est détruit.",
	"Garde": "Les Modèles adverses doivent être attaqués avant l'opérateur.",
	"Étourdir": "Un Modèle étourdi ne peut pas attaquer à son prochain tour.",
	"CPU": "Ressource joker : 1 par tour. Elle peut payer n'importe quelle carte GPU ou NPU, à 1 pour 1. Les cartes CPU ne se paient qu'avec du CPU.",
	"GPU": "Ressource principale : 3 par tour. Le GPU non dépensé reste dans ta batterie, plafond 6. Sert à payer les cartes GPU (orange).",
	"NPU": "Ressource secondaire : 1 par tour, sans report. Sert à payer les cartes NPU (cyan).",
	"Batterie": "Le GPU non dépensé est conservé d'un tour à l'autre, jusqu'à un plafond de 6.",
	"Bouclier": "Absorbe les dégâts avant l'intégrité. Il disparaît au début de ton tour.",
	"Fatigue": "Quand ta pioche est vide, chaque pioche te blesse de plus en plus.",
	"Preuves": "Les trois pièces du dossier. Elles ouvrent la session extraordinaire et la co-gouvernance (fin Stability).",
	"Empreinte": "Ce que ta run coûte à la ville : chaleur, eau, extraction. Au-delà de 50, la co-gouvernance est verrouillée.",
	"Emprise": "Ce que ta run prend aux gens : surveillance, dépendance, coercition. Au-delà de 50, la co-gouvernance est verrouillée.",
	"Intégrité": "Tes points de vie d'auditeur. À 0, la run s'arrête.",
	"FLOPs": "La monnaie du calcul, gagnée en combat et dépensée au marché.",
}

static func tooltip_for(text: String, base: String = "") -> String:
	var found: Array = []
	for term in TERMS.keys():
		if text.find(term) != -1 and not found.has(term):
			found.append(term)
	var lines: Array = []
	if not base.is_empty():
		lines.append(base)
	for term in found:
		lines.append("%s : %s" % [term, TERMS[term]])
	return "\n\n".join(lines)
