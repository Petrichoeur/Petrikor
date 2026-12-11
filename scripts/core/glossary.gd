class_name Glossary
extends RefCounted

## Plain-language definitions used by tooltips and the rules screen.

const TERMS := {
	"Modèle": "Une unité posée sur la table (ATQ et VIE). Elle attaque une fois par tour, ne produit aucune ressource et est détruite à 0 VIE.",
	"Amélioration": "Une carte qui s'équipe sur un de vos Modèles pour le renforcer définitivement pendant le combat.",
	"Tactique": "Un ordre immédiat : dégâts, Bouclier, pioche ou contrôle. Part à la défausse après résolution.",
	"Déploiement": "Effet déclenché au moment où vous posez la carte sur la table.",
	"Sacrifice": "Coût supplémentaire à payer avant de résoudre les effets de la carte.",
	"ATQ": "Les dégâts qu'un Modèle inflige lorsqu'il attaque ou riposte.",
	"VIE": "Les points de vie d'un Modèle. À 0, il est détruit.",
	"Riposte": "Quand un Modèle avec Riposte est attaqué par un Modèle, il inflige 2 dégâts supplémentaires à l'attaquant. Aucun effet ne force plus le ciblage.",
	"Étourdir": "Un Modèle étourdi ne peut pas attaquer lors de son prochain tour.",
	"Débit": "Ressource de l'adversaire. Son Débit augmente tous les deux tours et paie les cartes annoncées dans son plan.",
	"Plan adverse": "Les 1 ou 2 cartes que l'adversaire jouera à son prochain tour. Elles sont annoncées avant votre tour et peuvent être contrariées.",
	"GPU": "Ressource unique : votre revenu progresse de 1 à 6 GPU par tour. Le GPU non dépensé reste en batterie (plafond 6, 7 en Dense).",
	"Progression GPU": "Votre revenu par tour : 1, 2, 3, 4, 5, puis 6 GPU. Jouer une carte GOFAI le ramène à 3 au tour suivant.",
	"Batterie": "Le GPU non dépensé est conservé d'un tour à l'autre, jusqu'au plafond de 6 (7 en Dense).",
	"GOFAI": "Famille de contrôle : jouer une carte GOFAI ramène votre progression GPU à 3 au tour suivant. La première carte GOFAI du tour pioche 1 carte.",
	"Bouclier": "Absorbe les dégâts avant votre Intégrité. Disparaît au début de votre prochain tour.",
	"Épuisement": "Lorsque votre pioche est vide, vous perdez 10 % de votre Intégrité maximale (minimum 1), puis la défausse est recompilée.",
	"Preuves": "Les trois pièces majeures de l'audit. Elles déverrouillent la session extraordinaire et la Co-gouvernance.",
	"Empreinte": "Ce que votre enquête coûte à la ville : chaleur, eau, extraction. Au-delà de 50, la Co-gouvernance est verrouillée.",
	"Emprise": "Ce que vos méthodes coûtent aux habitants : surveillance, dépendance, coercition. Au-delà de 50, la Co-gouvernance est verrouillée.",
	"Intégrité": "Vos points de vie d'Auditeur. À 0, l'audit échoue.",
	"FLOPs": "La monnaie du calcul, gagnée en combat et dépensée au marché noir.",
}

const MATCH_ALIASES := {
	"Étourdir": ["étourdir", "étourdit", "étourdissez", "étourdi"],
	"Bouclier": ["bouclier"],
	"Intégrité": ["intégrité"],
	"Modèle": ["modèle"],
	"Riposte": ["riposte"],
	"Débit": ["débit"],
	"Plan adverse": ["plan adverse", "plan ennemi"],
	"Déploiement": ["déploiement"],
	"Sacrifice": ["sacrifice"],
	"GOFAI": ["gofai"],
	"GPU": ["gpu"],
	"ATQ": ["atq"],
	"VIE": ["vie"],
}

static func tooltip_for(text: String, base: String = "") -> String:
	var found: Array = []
	var lower := text.to_lower()
	for term in TERMS.keys():
		var matched := text.find(term) != -1
		if not matched and MATCH_ALIASES.has(term):
			for alias in MATCH_ALIASES[term]:
				if lower.find(str(alias)) != -1:
					matched = true
					break
		if matched and not found.has(term):
			found.append(term)
	var lines: Array = []
	if not base.is_empty():
		lines.append(base)
	for term in found:
		lines.append("%s : %s" % [term, TERMS[term]])
	return "\n\n".join(lines)
