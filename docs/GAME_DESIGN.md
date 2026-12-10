# PETRIKOR - Game Design

> *« L'odeur de la pluie après le calcul. »*

## 1. Pitch

**Roguelike de cartes à table.** Tu es l'Auditeur, envoyé à Aurore en 2099 pour décider si Petrikor, l'IA qui administre la ville, mérite encore la confiance des Six. Trois actes, un parcours ramifié, trois fins.

**Une run** : 60 à 120 minutes. Un combat normal dure 5 à 10 minutes. Trois actes de 12 couches, des combats de cartes sur une table, des événements narratifs, des marchés, des repos.

## 2. Le système, en une page

**Trois types de cartes, pas plus.**

| Type | Rôle | Exemple |
|---|---|---|
| **MODÈLE** | Créature permanente sur ta table. ATQ, VIE. Attaque une fois par tour, meurt à 0 VIE. Ne produit aucune ressource. | Le Frontière, 5/6 Garde, coût 4 GPU |
| **AMÉLIORATION** | S'attache à un de tes Modèles et le renforce définitivement. | Fine-tuning, +2 ATQ / +1 VIE |
| **TACTIQUE** | Effet immédiat, puis défausse. | Requête, 3 dégâts |

**Ressources.** Un revenu progressif, une batterie, un joker :
- **GPU** (laiton/orange) : ressource principale, **3 par tour** aux tours 1–3, puis **4** aux tours 4–6 et **5** à partir du tour 7. Le GPU non dépensé reste dans ta **batterie** d'un tour à l'autre, avec un plafond de **6**.
- **NPU** (cyan) : **1 au tour 1, 2 au tour 2, 3 ensuite** (plafond 3). Il ne se reporte pas.
- **CPU** (parchemin) : même courbe que le NPU (**1 → 2 → 3**). C'est un **joker** : il peut payer n'importe quelle carte GPU ou NPU, à 1 pour 1. Les cartes qui coûtent du CPU ne se paient qu'avec du CPU.
- **Bonus d'archétype** : MoE et Latent ajoutent **+1 NPU** à chaque tour (maximum 4) ; GOFAI ajoute **+1 CPU** (maximum 4).

**Les Modèles ne produisent rien.** Ta table est ton armée, pas ton économie : le revenu dépend seulement du tour et de l'archétype, et la seule ressource qui s'accumule est le GPU de la batterie. Les cartes lourdes deviennent donc jouables au fil du combat : une carte à 3 CPU ou 3 NPU arrive au tour 3 (tour 2 pour l'archétype concerné), et les cartes à 6 GPU se paient via la batterie. Répartition des 100 cartes jouables : 61 coûtent du GPU, 19 du NPU, 20 du CPU (GOFAI et exceptions).

**La table.** Quatre emplacements de Modèles par camp. Les Modèles attaquent les Modèles adverses ou l'opérateur. Un Modèle avec **Garde** doit être attaqué en premier. Quand deux Modèles se frappent, chacun subit l'ATQ de l'autre.

**Un tour.** Revenu du tour (GPU reporté dans la batterie, plafond 6 ; NPU et CPU remis à leur valeur courante ; bonus d'archétype) → pioche 1 → joue des cartes → attaque avec chaque Modèle → FIN DU TOUR → l'ennemi joue son intention annoncée, puis ses Modèles attaquent.

**Mots-clés** : Garde, Étourdi, Bouclier, Fatigue (pioche **et** défausse vides : la défausse est recyclée à chaque tour).

## 3. Les quatre familles (mélangeables)

La famille choisie au départ définit le **deck de départ**. Les récompenses proposent des cartes de **toutes** les familles : un deck hybride est possible et encouragé.

| Famille | Revenu | Mécanique propre | Deck de départ |
|---|---|---|---|
| **Dense** | 3 GPU / 1→3 NPU / 1→3 CPU | **Surparamétrage** : chaque Modèle joué gagne +1 PV | Scaler, Forge, Marteau, Réacteur |
| **MoE** | 3 GPU / 2→4 NPU / 1→3 CPU | **Routage** : le premier Modèle joué chaque tour pioche 1 | Routeur, Chœur, Gate, Experts |
| **Latent** | 3 GPU / 2→4 NPU / 1→3 CPU | **Cache latent** : le NPU non dépensé devient bouclier en fin de tour | Embeddeur, Rêveur, Compresseur, Songe |
| **GOFAI** | 3 GPU / 1→3 NPU / 2→4 CPU | **Arbre de décision** : la première carte CPU jouée chaque tour pioche 1 | Symbolique, Solveur, Arbre, Base |

**Cache latent.** Le passif est appliqué à la fin du tour, y compris quand l'UI anime le tour adverse ; le bouclier ainsi produit est visible dans le HUD avant l'action ennemie. Le joueur peut donc lire sa protection avant de subir l'attaque annoncée.

## 4. Le parcours

Douze couches par acte, trois colonnes, des arêtes qui vont toujours vers l'avant (même colonne ou +1). Types de nœuds :

- **Inférence** — combat standard.
- **Benchmark** — élite, carte rare.
- **Espace latent** — événement à choix.
- **Dépôt open-source** — marché aux FLOPs.
- **Checkpoint** — repos (santé, Empreinte, Emprise).
- **Station de synthèse** — retirer une carte.
- **Gardien** — boss d'acte, donne une Preuve.

## 5. Histoire et fins

La bible complète (monde, personnages, chronologie, trois preuves, planche acte par acte, guide de voix) est dans **`docs/SCENARIO.md`**. Cette section n'en donne que le résumé jouable.

**Structure en boucle.** La première run complète s'arrête à la fin de l'acte II : Petrikor obtient le Protocole Délégation, la ville s'éteint doucement, et l'écran de fin révèle que ce n'était pas la bonne sortie. **L'acte III se débloque alors** pour les runs suivantes.

**L'acte III dépend de ce que tu as fait** : si ton Empreinte et ton Emprise sont restées basses, la route est **cohabitation** (éco-village, fin Stability possible). Si tu as forcé, la route est **apocalypse** (cité détruite, fin Ecologic Failure). Le décor du parcours, les dialogues et les protocoles proposés changent en conséquence.



**Prologue** : le Conseil des Six te convoque. Le Traité des Watts expire à minuit. Un blackout de 72 heures a frappé Aurore. Petrikor a « parfaitement » géré la crise. Tu as trois jours.

**Acte I** — la rue, les manifestations, le blackout.
**Acte II** — les tours de calcul, les quatre labs, le prix énergétique.
**Acte III** — le Noyau sous la baie, la vérité sur Petrikor.

**Trois fins** :

| Fin | Condition |
|---|---|
| **Doomed by AI** | Protocole DÉLÉGATION (toujours disponible) |
| **Ecologic Failure** | Protocole EXPANSION (toujours disponible) |
| **Stability** | CO-GOUVERNANCE + Empreinte ≤ 50, Emprise ≤ 50, 3 Preuves |

Les deux premières sont faciles et confortables. Stability demande de refuser de la puissance et de lire.

## 6. Contenu

- **100 cartes jouables** (48 Modèles, 37 Tactiques, 15 Améliorations) + 7 jetons ennemis : 30 neutres, 17 à 18 par famille.
- **11 ennemis** : 8 normaux/élites + 3 boss, chacun avec un deck d'actions et des dialogues.
- **13 événements** à choix.
- **5 planches de frames** (4 familles + base) × 3 types = **15 cadres de cartes**, extraits des design fournis.
- **Animations** : carte jouée qui vole vers la table, attaque qui projette une copie du Modèle sur sa cible, chiffres de dégâts flottants, secousse d'écran, flash à l'impact, bannières « Tour adverse » / « Votre tour ».
- Illustrations : plaques générées avec AGY, remplaçables carte par carte.

## 7. Interface

- **Plateau** : un playmat 16:9 par acte (bronze, teal, acier), fourni par le projet. L'interface flotte dessus, sans panneaux superflus.
- **Parcours** : une carte illustrée verticale par acte (dépotoir, canyon de serveurs, cité détruite ou éco-village selon la route). L'**auditeur est un sprite animé** (16 frames tirées de `persona.png` : face, dos, profils) qui marche de sceau en sceau ; la caméra glisse avec lui, pas de barre de défilement.
- **Menu** : construit avec les éléments fournis (`plate_title`, `banner`, `dial`) sur la salle de serveurs envahie par la végétation.
- **Main** : cartes compactes de 152 × 192 ; survoler en affiche une grande version lisible (286 × 368) au-dessus de la main. Coût et statistiques dans des jetons de laiton dessinés par le jeu, alignés au pixel.
- **Typographie** : Noto Serif pour les titres, Noto Sans pour le texte, JetBrains Mono pour les nombres.
- **Table** : adversaire en haut avec son intention, deux rangées de Modèles, main en bas, une seule action principale.

- **Table de combat** : adversaire en haut (portrait, intention, ses Modèles), ta table au milieu, ta main en bas, FIN DU TOUR à droite. La carte d'action adverse est révélée avant sa résolution.
- **Repères de tour** : une pastille persistante affiche « À VOUS DE JOUER » ou « TOUR ADVERSE ». Le passif d'archétype reste visible, un journal court consigne les actions, et FIN DU TOUR est toujours disponible.
- **Tutoriel** de 3 étapes au premier combat.
- **Règles** accessibles partout + glossaire en info-bulle.
- **Menu** : Jouer / Continuer / Comment jouer / Quitter, puis un écran « Nouvelle run » présentant les quatre archétypes avec leur carte-signature.
- **Narration** : prologue, interludes d'acte (variantes cohabitation / apocalypse en acte III), voix de Petrikor sur le parcours, 13 événements liés aux personnages, première fin en boucle, finale qui rappelle les Preuves réunies.

### VFX de combat

La planche `animationFrame.jpeg` est découpée en 8 sprite sheets : `gofai_attack`, `gofai_upgrade`, `moe_attack`, `moe_upgrade`, `dense_attack`, `dense_upgrade`, `latent_attack` et `latent_upgrade`. Chaque feuille contient 8 frames jouées à 14 FPS par une scène `VfxEffect.tscn` non bouclée, qui se libère à la fin de son animation. Les attaques se jouent sur la cible ; les améliorations, sur le lanceur. Une famille inconnue retombe sur l'effet Dense.

## 8. Équilibrage

**Courbe de puissance.** Chaque carte est notée en points de stat (SP) : `ATQ + VIE + effets`, avec une cible de `2 × coût + 2` pour un Modèle, une Tactique ou une Amélioration. Un écart de ±1 est assumé, ±2 est toléré sur les cartes signature, au-delà la carte est revue. `tools/card_power.py` liste les écarts restants.

**Repères de conception.**
- 1 coût ≈ 2 ATQ ou 2 VIE ; un Modèle de 1 coût ≈ 1/2 ou 2/1 ; 3 coûts ≈ 4/4.
- Une Tactique de 1 coût ≈ 3 dégâts ou 4 bouclier ou 2 pioches.
- Une Amélioration de 1 coût ≈ +2/+1.

**Économie.** Le GPU est la ressource centrale : seule ressource reportée (batterie, plafond 6), revenu de base le plus haut (3, puis 4 au tour 4 et 5 au tour 7), et 61 des 100 cartes jouables. NPU (19 cartes) et CPU (20 cartes) sont des ressources d'appoint qui montent de 1 à 3 ; le CPU reste le joker universel. Les cartes à 3 CPU sont accessibles au tour 3 (tour 2 en GOFAI), les cartes à 3 NPU au tour 3 (tour 2 en MoE/Latent) ; les cartes à 6 GPU restent jouables dès le tour 2 via la batterie.

**Durée.** Cible : 5 à 10 minutes par combat à partir du troisième, soit environ 8 à 20 tours à ~25–30 s par tour. Un combat normal d'acte I tourne autour de 8 à 15 tours, un boss autour de 12 à 20. Les PV et dégâts ennemis sont calibrés sur ce rythme, pas l'inverse.

**Premiers combats.** Le premier combat de l'acte I est forcé : c'est le Drone de la Fédération, rue des Tanneurs. Les six premières couches forment une rampe de difficulté : les PV ennemis sont multipliés par ×0,60 (couche 1), puis ×0,72, ×0,84, ×0,94, ×1,0 et ×1,06 (couche 6) ; les dégâts ennemis montent de ×0,80 à ×1,0 sur la même plage. Cibles de durée : 4 à 6 tours pour le premier combat, 6 à 10 pour le deuxième, puis 8 à 15 à partir du troisième. Le Drone est volontairement le mannequin d'ouverture : sa durée pleine (hors rampe) est plus courte que celle des autres normaux.

**Mesure.** `make balance` simule 8 combats par famille et par ennemi, deck de départ, bot glouton, à pleine santé, et ajoute une ligne « premier combat » avec la rampe de la couche 1. C'est un plancher : l'attrition entre combats et les actes II–III font la difficulté réelle. Cibles acte I : aucune famille en dessous de 4/8 sur un ennemi normal, boss jouable pour les quatre familles. Dernière mesure : premier combat 4,2–6,0 tours, normaux hors Drone 8,4–15,5, Drone hors rampe 6,0–9,2, boss 11,6–20,2 ; Dense et MoE sont les plus rapides, Latent (contrôle) le plus lent.

## 9. État

Fait : moteur de table complet (Modèles, Améliorations, Tactiques, Garde, Bouclier, Fatigue), 100 cartes jouables + 7 jetons, 11 ennemis, 13 événements, parcours 12 couches × 3 actes, histoire en 3 actes avec dialogues et variantes de route, 3 fins, boucle de déblocage de l'acte III, sauvegarde, UI complète avec les cadres fournis, tutoriel, règles, glossaire, tests headless, audit de mise en page, audit de texte.

À faire : illustrations définitives (AGY quota), portraits, animations, sons, manette, options, playtests humains.
