# Journal des versions

## 2026-12-11 — Passe finale « Aurore »

### Économie et deckbuilding
- **GPU unique** : suppression de NPU et CPU. Progression **1 → 6** GPU par tour, batterie 6 (7 pour Dense).
- **GOFAI** : jouer une carte GOFAI ramène la progression à 3 au tour suivant (plancher d'équilibrage) ; la première carte GOFAI du tour pioche 1.
- **Archétypes verrouillés** : Dense/MoE/Latent/GOFAI ; catalogue de **50 cartes** par famille, récompenses et boutique limitées à la famille.
- **Deck de 20 cartes** ; collection de départ = 20 cartes ; les cartes s'acquièrent pendant l'aventure (récompenses, marché, événements).
- **Deck Builder** : collection → deck de 20, filtres, AUTO, aperçu plein, validation.
- **Épuisement** : pioche vide → **10 % des PV max** directs, puis recompilation de la défausse ou du deck de combat.
- **Upgrades** : une amélioration unique par carte (200), via événement/forge ; halo lumineux léger, une seule fois par copie.

### Contenu
- **200 cartes jouables** (50 par archétype) + 7 jetons ennemis : 88 Modèles, 56 Améliorations, 56 Tactiques.
- **8 cartes de sacrifice** (PV, Modèle allié, défausse, GPU, intégrité max).
- Modèles renommés en vrais noms de modèles : NestSeek v4.1 1T, Kren 8.4 36B A4B, Aurore-MoE 8x7B, etc.
- **200 upgrades** documentées, brief image complet des 200 cartes + versions `_up`.
- Scénario : Petrikor est une IA superpuissante, quasi consciente, qui orchestre tout le pays depuis Aurore ; le gouvernement des Six doute de son autonomie et mandate l'Auditeur pour auditer la structure nationale ; le boss final est **Petrikor** (le Noyau est son cœur) ; retournement de la ligne humaine dans MIRAGE, double signature Kortex/Conseil, question de Vera, 3 fins.
- **15 micro-cinématiques** scénarisées (15–35 s) dans `docs/CINEMATICS.md` : déclencheur, découpage, voix, cartons, son, assets à produire.

### Parcours
- **8 couches par acte**, arbre de décision sans croisement ; route principale + détours ; convergence vers le boss.
- **Actes I–II en ascension**, **acte III en descente** dans le Noyau ; entrée au bon bord à chaque acte.
- **Arbre tissé à trois voies** : la route principale à gauche, le carrefour au centre qui permet de changer de voie, le détour à droite. Deux à trois choix réels par couche, arêtes courbes, convergence boss. Un clic sur le sceau ou la carte y mène directement, flèches + Entrée au clavier. Carte d'acte en pleine largeur sur `bg_map.png`, sceaux étiquetés.
- **Combat** : les cartes de la main se jouent d'un clic (clic droit pour l'aperçu), plus de bouton JOUER intermédiaire. **Garde** absorbe 2 dégâts directs par Garde (max 4) et reste prioritaire. Textes de cartes repositionnés dans la plaque, fond de lisibilité, tailles de main ajustées, placeholder d'aperçu et libellés de table.

### Combat et UI
- Attaques **automatiques** des Modèles non utilisés en fin de tour ; frappe directe de l'adversaire sans défenseur.
- **Ciblage** obligatoire pour les dégâts à Modèle et les Améliorations ; plus de cible par défaut sur le Modèle le plus à gauche.
- **Clic sur une carte de la main** → elle est jouée directement ; **clic droit** ou double-clic → aperçu plein avec le texte intégral.
- Main paginée 5 cartes, aperçu plein, journal compact, HUD GPU unique, reset GOFAI visible.
- En-tête ennemi en calques (art → fond → portrait/nom/PV/intention), avatar carré recadré dans le socle.
- Boutique refondue et lisible ; tutoriel 5 étapes au premier combat + tutoriel menu 3 pages.
- VFX 8 animations/famille avec bords adoucis ; halo d'upgrade.

### Audio et technique
- Palette de 13 SFX synthétisés, normalisés, sans clipping ; limite de voix et pitch jitter.
- Tests : **521 vérifications headless**, 0 échec.
- Audits : mise en page (0 overflow/clipped/overlap), texte (0 erreur).
- Documentation : GAME_DESIGN, ARCHITECTURE, SCENARIO, TEST_REPORT, CARDS_ART_BRIEF, CARDS_NAMING_GUIDE, CARDS_POOLS_PROPOSAL, CARD_UPGRADES.
