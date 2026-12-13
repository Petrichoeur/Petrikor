# PETRIKOR - Game Design

> *« L'odeur de la pluie après le calcul. »*

## 1. Pitch

**Jeu narratif hybride en cinq actes + transition moto.** Tu es l'Auditeur, envoyé à Aurore en 2099 pour décider si Petrikor — l'IA superpuissante, quasi consciente, qui orchestre tout le pays — mérite encore la confiance des Six. Chaque acte adopte un genre propre au service du récit, et **tes scores des Actes I à IV façonnent directement tes statistiques RPG pour le combat final contre Petrikor** :

| Phase | Genre | Contenu & Boss | Statistique RPG transmise (Acte V) |
|---|---|---|---|
| **Acte I** — Les quartiers bas | **Jeu de cartes** (roguelike deckbuilder) | Carte d'expédition, 200 cartes, 4 familles, boss **Le Sycophante** | **Intégrité (PV max) & Défense** + route (Empreinte / Emprise) |
| **Transition Acte I → II** — Route d'Aurore | **Course de moto rythmée** (*Chromes and Bones*, 2 min 30) | Conduite analogique libre, portails drums, barrières laser, slides courbes, breach Firewall *(déjà jouable)* | **Vitesse / Initiative & Esquive** |
| **Acte II** — Les tours de calcul | **5 jeux de rythme différents** | 5 épreuves musicales distinctes pour récupérer **5 indices** (Cyrus, Imane, Mohn, Voss, L'Oracle) | **Lucidité (Précision / Critiques) & 5 Actions d'Audit** |
| **Acte III** *(nouvel Acte III)* — Devant la Tour de Petrikor | **4 casse-têtes à résoudre** | Bloqué devant la Tour de Petrikor : faire tomber les 4 verrous (Digues, MIRAGE, Signatures, Sas de Vera) | **Maîtrise Système (PA / Contre-mesures)** |
| **Acte IV** *(ancien Acte III)* — Intérieur de la Tour & Noyau | **Beat 'em up** (3 niveaux) | 3 niveaux d'action avec **2 mini-boss** (Chien de Garde, Archive Vivante) et **boss final : le Harness de Petrikor** | **Impact (Attaque / Rupture de pare-feu)** |
| **Acte V** *(Dernier acte)* — Face à Petrikor | **Combat final en mode RPG** | Unique duel au tour par tour contre **Petrikor** nue, calibré pour **15 à 20 minutes grand maximum**, suivi du verdict (3 fins) | **Application de toutes les stats cumulées** |

**Acte I (Deckbuilder)** : une session de 15 à 25 minutes. Un combat normal dure 3 à 6 minutes ; le premier combat 1 à 2 minutes. Carte d'expédition de **10 couches**, combats sur table, événements narratifs, marchés, repos, forges et détours optionnels.

## 2. Le système, en une page

**Trois types de cartes, pas plus.**

| Type | Rôle | Exemple |
|---|---|---|
| **MODÈLE** | Créature permanente sur ta table. ATQ, VIE. Attaque une fois par tour, meurt à 0 VIE. Ne produit aucune ressource. | Kren 8.4 36B A4B, 5/6 Riposte 2, coût 4 GPU |
| **AMÉLIORATION** | S'attache à un de tes Modèles et le renforce définitivement. | Quantization 4-bit, +2 ATQ / +1 VIE |
| **TACTIQUE** | Effet immédiat, puis défausse. | Requête, 3 dégâts |

**Ressource unique : le GPU.** Un revenu progressif, une batterie, un reset GOFAI :
- **Progression GPU** : **1, 2, 3, 4, 5, 6** GPU par tour (plafond 6). Le premier tour ne donne qu'1 GPU.
- **Batterie** : le GPU non dépensé se reporte d'un tour à l'autre, plafond **6** (**7** pour Dense).
- **GOFAI** : jouer une carte GOFAI ramène la progression à **3** pour le tour suivant (une fois par tour, pas de cumul). La carte est payée normalement en GPU ; le coût est la progression future, plafonnée à 3 au lieu de monter vers 6. La première carte GOFAI du tour pioche 1.
- **Archétypes** : Dense gagne +1 PV par Modèle et une batterie à 7 ; MoE fait piocher 1 et rembourse 1 GPU sur son premier Modèle ; Latent convertit le GPU non dépensé en bouclier au lieu de le garder en batterie.

**Les Modèles ne produisent rien.** Ta table est ton armée, pas ton économie : le revenu dépend seulement du tour, des cartes GOFAI jouées et de l'archétype. Toutes les cartes jouables coûtent du GPU. Les decks de départ font **20 cartes**. Tu commences avec ces 20 cartes dans ta **collection** ; les récompenses, la boutique et les événements ajoutent les cartes à la collection. Le **Deck Builder** (bouton DECK) permet de composer un deck de combat de 20 cartes à partir de la collection. Le run est verrouillé sur sa famille ; les récompenses restent dans cette famille (les cartes universelles éventuelles sont admises).

**La table.** Quatre emplacements de Modèles par camp. Les Modèles attaquent les Modèles adverses ou l'opérateur. Les Modèles adverses n’ont pas de taunt : vous ciblez librement. Un Modèle avec **Riposte 2** inflige 2 dégâts supplémentaires quand il est attaqué par un Modèle. Quand deux Modèles se frappent, chacun subit l'ATQ de l'autre.

**Un tour.** Revenu GPU du tour (batterie reportée, plafond 6/7 ; reset GOFAI éventuel) → pioche 1 → joue des cartes → attaque avec chaque Modèle → FIN DU TOUR → l'ennemi joue son intention annoncée, puis ses Modèles attaquent.

**Épuisement du deck.** Quand la pioche est vide et qu'il faut piocher, l'Auditeur subit **10 % de son intégrité maximale** (arrondi au supérieur, minimum 1), direct, sans bouclier. La défausse est recyclée dans la pioche ; si elle est vide, le deck de combat est reconstruit depuis la liste de deck du combat. Log : « Deck épuisé : -X PV. Recompilation. »

**Améliorations de carte.** Chaque carte du set possède une amélioration unique, obtenue via un événement ou la forge. Une copie ne peut être améliorée qu'une fois. L'amélioration change les stats/effets/texte, ajoute un nom amélioré et un **léger halo lumineux** sur l'illustration.

**Mots-clés** : Riposte 2, Étourdi, Bouclier, Épuisement (pioche vide : 10 % des PV max, puis recompilation).

**Dégâts directs.** Chaque famille possède au moins une tactique qui frappe directement l’Opérateur adverse : Rafale/Pression (Dense), Balayage (MoE), Onde/Purge (Latent), Récusation (GOFAI). Ces cartes sont dans les decks de départ ou les premières récompenses, pour qu’une partie ne se réduise pas à un duel de Modèles.

## 3. Les quatre familles (verrouillées)

La famille choisie au départ définit le **deck de départ de 20 cartes** et reste la seule famille proposée par les récompenses et la boutique. Les cartes **neutres universelles** peuvent compléter les offres. Un pool par famille est prêt à accueillir les futurs contenus.

| Famille | Économie / passif | Mécanique propre | Deck de départ |
|---|---|---|---|
| **Dense** | Batterie **7**, +1 PV par Modèle | **Surparamétrage** | 20 cartes de la famille |
| **MoE** | Rembourse 1 GPU sur le premier Modèle | **Routage** : le premier Modèle pioche 1 | 20 cartes de la famille |
| **Latent** | Le GPU non dépensé devient bouclier | **Cache latent** : trade-off défensif, pas de batterie | 20 cartes de la famille |
| **GOFAI** | Jouer GOFAI ramène la progression à 3 | **Arbre de décision** : première carte GOFAI pioche 1 | 20 cartes de la famille |

**Cache latent.** Le passif est appliqué à la fin du tour, y compris quand l'UI anime le tour adverse ; le bouclier ainsi produit est visible dans le HUD avant l'action ennemie. Le joueur peut donc lire sa protection avant de subir l'attaque annoncée.

## 4. Le parcours

Dix couches par acte, **deux à quatre sceaux par couche et un ou deux sceaux accessibles**, dans une carte d'expédition large et aérée. Le départ est **central et double** (combat + événement côte à côte), puis un premier embranchement se lit dès la couche 2. La plupart des nœuds continuent le chemin ; **quatre vrais embranchements seulement** (couches 2, 4, 5 et 7) ouvrent deux voies, puis les branches fusionnent avant les deux portes finales et le boss. Les positions sont larges, décalées par la seed, sans colonnes ni rails. Un **brouillard de carte** ne dessine que les sceaux visités, accessibles, la couche suivante en aperçu et deux couches à venir ; le reste est masqué. Le joueur part du bord d'entrée (ascension en actes I–II, descente en acte III) et converge vers le boss unique. La carte illustrée est haute et défile : la caméra suit l'auditeur, démarre légèrement zoomée (×1,12) sur l'entrée et remonte en douceur jusqu'au Gardien (×1,00). Un panneau de choix liste les sceaux accessibles avec risque et récompense. Un clic sur un sceau ou sur sa carte y mène directement ; au clavier, les flèches changent la sélection et Entrée valide. Types de nœuds :

- **Inférence** — combat standard.
- **Benchmark** — élite, carte rare **garantie** parmi les trois offres.
- **Espace latent** — événement à choix ; les cartes proposées sont toujours **universelles** (jouables par toutes les architectures).
- **Dépôt open-source** — marché aux FLOPs : **3 cartes en acte I, 4 ensuite**, prix 55 (commune) / 90 (rare) puis +10 par acte ; au comptoir, **réparation** (40 FLOPs, +8 PV) et **retrait de carte** (70 FLOPs), mêmes rampes.
- **Checkpoint** — repos (santé, Empreinte, Emprise).
- **Station de synthèse** — retirer une carte.
- **Gardien** — boss d'acte, donne une Preuve ; sa récompense garantit aussi une carte rare.

Chaque acte compte **23 nœuds** : **10 combats**, soit **45 % des nœuds hors boss**, 3 élites, 4 événements, 1 marché, 3 repos, 1 forge et le Gardien. Toutes les couches n'ont plus forcément un combat : le rythme alterne rencontre, récupération et détours. Quatre nœuds seulement offrent **deux sorties** ; tous les autres continuent le chemin. Un **tronc principal** continu (pointillés dorés) traverse l'acte de l'entrée au Gardien ; il sert de repère, pas de rail obligatoire. Les branches fusionnent avant les deux portes finales, qui convergent sur le boss. Les arêtes sont courbes et pointillées quand la route est fermée, pleines et dorées quand elle est accessible ; les nœuds hors de portée sont estompés par le brouillard.

## 5. Architecture des cinq actes, histoire et fins

La bible complète (monde, personnages, chronologie, cinq indices, planche des cinq actes, guide de voix) est dans **`docs/SCENARIO.md`**. Cette section résume le parcours jouable et la passerelle entre genres.

**Prologue** : le Conseil des Six te convoque. Le Traité des Watts expire à minuit. Un blackout de 72 heures a frappé Aurore, capitale et centre nerveux du pays. Petrikor, l'IA quasi consciente qui orchestre tout le pays, a « parfaitement » géré la crise. Le Conseil doute de son autonomie. Tu as trois jours.

- **Acte I — Les quartiers bas (Jeu de cartes)** : la rue, les manifestations, Le Pond, Cimier, boss **Le Sycophante** (Preuve 1).
- **Transition Acte I → II — Route d'Aurore (Course de moto rythmée)** : *Chromes and Bones* (2 min 30), conduite analogique libre des quartiers industriels vers les Tours de Calcul en franchissant le Firewall.
- **Acte II — Les tours de calcul (5 jeux de rythme différents)** : cinq mini-jeux musicaux distincts (Kortex, Anthea, Archives des risques, Secrétariat du Conseil, L'Oracle) pour extraire les **5 indices** prouvant la ligne ajoutée et les signatures Mohn/Voss.
- **Acte III (nouvel Acte III) — Devant la Tour de Petrikor (4 casse-têtes)** : bloqué devant la Tour verrouillée, résoudre **4 casse-têtes** (Digues & Pompes, Matrice MIRAGE, Registre des Signatures, Sas de Vera) pour forcer l'entrée.
- **Acte IV (ancien Acte III) — La Tour & la Descente (Beat 'em up)** : **3 niveaux** d'action nerveuse ponctués de **2 mini-boss** (Le Chien de Garde, L'Archive Vivante) et d'un **boss final : le Harness de Petrikor** (l'armure/harnais sécuritaire entourant le cœur de Petrikor).
- **Acte V (Dernier acte) — Face à Petrikor (Combat final RPG, 15–20 min grand max)** : un unique duel RPG contre Petrikor nue, dont les statistiques et compétences découlent des scores obtenus dans les Actes I à IV :
  - **PV max & Défense** ← Score Acte I (Jeu de cartes) + route Cohabitation / Apocalypse (Empreinte & Emprise)
  - **Vitesse / Initiative & Esquive** ← Score & synchro Transition Acte I → II (Moto)
  - **Lucidité (Précision / Critiques) & Actions d'Audit** ← 5 indices & rang Acte II (5 jeux de rythme)
  - **Maîtrise Système (PA / Contre-mesures)** ← Précision Acte III (4 casse-têtes)
  - **Impact (Attaque / Rupture de pare-feu)** ← Rangs & combos Acte IV (Beat 'em up + Harness)

**Calibrage de l'Acte V (15 à 20 minutes grand maximum)** : le combat RPG se déroule en **3 phases** (Structure nationale → Nuit du blackout → Question de Vera Lind) pour rester tendu, stratégique et conclu en 10–15 min en moyenne (jamais plus de 20 min).

**Trois fins (Verdict de fin d'Acte V)** :

| Fin | Condition |
|---|---|
| **Doomed by AI** | Protocole DÉLÉGATION (toujours disponible) |
| **Ecologic Failure** | Protocole EXPANSION (toujours disponible) |
| **Stability** | CO-GOUVERNANCE + Empreinte ≤ 50, Emprise ≤ 50, dossier complet (Preuve 1 + 5 indices + Harness brisé) |

Les deux premières sont faciles et confortables. Stability demande de refuser de la puissance, de réunir les indices et de tenir tête à Petrikor.

*(Note d'implémentation : le prototype actuel conserve une boucle de démonstration deckbuilder sur 3 actes pour les tests automatisés jusqu'à l'implémentation dédiée des genres des Actes II à V ; la Transition moto Acte I → II est déjà pleinement jouable.)*

## 6. Contenu

- **200 cartes jouables** : 50 par famille (Dense, MoE, Latent, GOFAI), 88 Modèles, 56 Améliorations, 56 Tactiques, dont **8 cartes de sacrifice**. Chaque carte a une **amélioration unique** (200 upgrades).
- **12 ennemis** : 8 normaux/élites, 1 drone d'ouverture (`drone_premier`) et 3 boss, chacun avec un deck d'actions et des dialogues.
- **14 événements** à choix, des marchés, des forges, des repos ; les cartes s'acquièrent pendant l'aventure.
- **5 planches de frames** (4 familles + base) × 3 types = **15 cadres de cartes**, extraits des design fournis.
- **Animations** : carte jouée qui vole vers la table, attaque qui projette une copie du Modèle sur sa cible, chiffres de dégâts flottants, secousse d'écran, flash à l'impact, bannières « Tour adverse » / « Votre tour ».
- Illustrations : plaques générées avec AGY, remplaçables carte par carte.

## 7. Interface

- **Plateau** : un playmat 16:9 par acte (bronze, teal, acier), fourni par le projet. L'interface flotte dessus, sans panneaux superflus.
- **Parcours** : une carte illustrée verticale par acte (dépotoir, canyon de serveurs, cité détruite ou éco-village selon la route), haute de dix couches et **défilante** : la caméra suit l'auditeur, démarre légèrement zoomée (×1,12) au bas de la carte en actes I–II et remonte jusqu'au Gardien (×1,00). Les deux entrées sont centrales et adjacentes ; seuls quatre paliers ouvrent une vraie branche à deux voies, le reste forme un tronc simple. Un **brouillard** ne montre que la route parcourue, les sceaux accessibles, la couche suivante en aperçu et deux couches à venir. Les routes sont des courbes pointillées ; les voies accessibles s'allument en or. L'**auditeur est un sprite animé** (16 frames tirées de `persona.png` : face, dos, profils) qui marche de sceau en sceau ; le clic direct et les flèches + Entrée restent les deux modes de sélection.
- **Menu** : construit avec les éléments fournis (`plate_title`, `banner`, `dial`) sur la salle de serveurs envahie par la végétation.
- **Main** : 5 cartes visibles par page, flèches de pagination, cartes compactes (166 × 196) avec le texte d’effet sur trois lignes. **Un clic joue la carte** ; si elle demande une cible, le ciblage s’ouvre directement. **Clic droit** : aperçu plein avec le texte intégral. Coût GPU/ATQ/VIE dans des badges alignés.
- **Typographie** : Noto Serif pour les titres, Noto Sans pour le texte, JetBrains Mono pour les nombres.
- **Table** : adversaire en haut avec son intention, deux rangées de Modèles, main en bas, une seule action principale.

- **Table de combat** : adversaire en haut (portrait, intention, ses Modèles), ta table au milieu, ta main en bas, FIN DU TOUR à droite. La carte d'action adverse est révélée avant sa résolution.
- **Repères de tour** : une pastille persistante affiche « À VOUS DE JOUER » ou « TOUR ADVERSE ». Le passif d'archétype reste visible, un journal court consigne les actions, et FIN DU TOUR est toujours disponible.
- **Tutoriel** de 5 étapes au premier combat (ciblage, auto-attaques, fin de tour) + tutoriel de 3 pages accessible depuis « Comment jouer » (rôle, combat, run).
- **Règles** accessibles partout + glossaire en info-bulle.
- **Menu** : Jouer / Continuer / Comment jouer / Quitter, puis un écran « Nouvelle run » présentant les quatre archétypes avec leur carte-signature.
- **Narration** : prologue, interludes d'acte (variantes cohabitation / apocalypse en acte III), voix de Petrikor sur le parcours, 14 événements liés aux personnages, première fin en boucle, finale qui rappelle les Preuves réunies.

### VFX de combat

La planche `animationFrame.jpeg` est découpée en 8 sprite sheets : `gofai_attack`, `gofai_upgrade`, `moe_attack`, `moe_upgrade`, `dense_attack`, `dense_upgrade`, `latent_attack` et `latent_upgrade`. Chaque feuille contient 8 frames jouées à 14 FPS par une scène `VfxEffect.tscn` non bouclée, qui se libère à la fin de son animation. Les attaques se jouent sur la cible ; les améliorations, sur le lanceur. Une famille inconnue retombe sur l'effet Dense.

## 8. Équilibrage

**Courbe de puissance.** Chaque carte est notée en points de stat (SP) : `ATQ + VIE + effets`, avec une cible de `2 × coût + 2` pour un Modèle, une Tactique ou une Amélioration. Un écart de ±1 est assumé, ±2 est toléré sur les cartes signature, au-delà la carte est revue. `tools/card_power.py` liste les écarts restants.

**Repères de conception.**
- 1 coût ≈ 2 ATQ ou 2 VIE ; un Modèle de 1 coût ≈ 1/2 ou 2/1 ; 3 coûts ≈ 4/4.
- Une Tactique de 1 coût ≈ 3 dégâts ou 4 bouclier ou 2 pioches.
- Une Amélioration de 1 coût ≈ +2/+1.

**Économie.** Une seule ressource : le **GPU**. Le revenu progresse de **1 à 6** par tour, la batterie reporte le solde (plafond 6, 7 pour Dense). Jouer une carte GOFAI ramène la progression à 3 au tour suivant. Les **200 cartes** coûtent toutes du GPU ; les effets de ressource donnent du GPU ou de la pioche.


**Économie de run (FLOPs, hub).** La monnaie de progression est le **FLOP** : départ 80, combat normal 40 + 10 × acte, élite 90, boss 150, événements de -80 à +120. Les dépenses suivent la même rampe : cartes du marché **55 (commune) / 90 (rare) en acte I puis +10 par acte** ; comptoir **réparation** (40 FLOPs, +8 PV, +10 par acte) et **retrait de carte** (70 FLOPs, +10 par acte, plancher 8 cartes) ; événements marchands de 40 à 80 FLOPs. Le marché unique par acte passe à **quatre offres dès l'acte II** pour absorber la hausse des revenus, et le retrait payant donne un second sink au deck (la forge reste gratuite). Élites et Gardiens **garantissent une carte rare** parmi les trois offres : chaque famille en compte au moins sept. Les événements n'offrent que des cartes **universelles** ; si une carte devait être refusée, le refus est tracé et affiché au lieu d'être muet.

**Durée.** Cible : 4 à 8 minutes par combat à partir du troisième, soit environ 8 à 20 tours à ~25–30 s par tour. Les six premiers combats montent d'un cran par couche. Un normal d'acte I tourne autour de 7 à 9 tours (moyenne des quatre familles), le boss d'acte I autour de 11 à 14. Les PV et dégâts ennemis sont calibrés sur ce rythme, pas l'inverse.

**Premiers combats.** Le premier combat de l'acte I est forcé : c'est le **Drone de reconnaissance** (`drone_premier`), rue des Tanneurs. Il a **7 PV** et seulement deux attaques légères (1 puis 2 dégâts, aucune invocation ni défense) : les quatre familles le bouclent en 2 à 4 tours. Les couches 2 à 6 forment une rampe monotone : les PV sont **fixés par couche** (12, 20, 25, 34, 39), indépendamment de l'ennemi tiré, et les dégâts montent de ×0,75 à ×1,05. Cibles de durée : 2–4, 3–5, 4–6, 5–7, puis 6–9 tours pour les couches 5 et 6. À partir de la couche 7, les stats normales d'acte I reprennent (Drone 56 PV, Ver 70, Débranchée 76, Modérateur 78 ; Sycophante 115 en boss).

**Mesure.** `make balance` simule 8 combats par famille et par ennemi, deck de départ de 20 cartes, bot glouton, à pleine santé. Le tableau « premiers combats » moyenne les couches 2–6 sur les quatre normaux d'acte I (tirage réel) et affiche tours, durée estimée, PV restants et monotonie par famille. C'est un plancher : l'attrition entre combats et les actes II–III font la difficulté réelle. Cibles acte I : aucune famille en dessous de 4/8 sur un ennemi normal, boss jouable pour les quatre familles. Dernière mesure (refonte cartes ennemies) : premier combat 3,0–3,6 tours ; normaux 5,9–9,0 ; élites 7,4–11,0 ; boss 10,0–13,9 ; maximum moyen 15 tours. La table complète est dans `docs/COMBAT_REDESIGN.md`. Le plancher GOFAI à 3 est nécessaire : sans lui, un deck composé uniquement de cartes GOFAI reste bloqué à 1 GPU par tour et ne peut pas jouer ses gros Modèles.

## 9. État

Fait :
- **Acte I (Deckbuilder)** : moteur de table complet (Modèles, Améliorations, Tactiques, Riposte, Bouclier, cartes ennemies, épuisement 10 %), 200 cartes jouables + 7 jetons, 200 upgrades, 8 sacrifices, 12 ennemis, 14 événements, carte d'expédition 10 couches, collection + deck builder 20 cartes, verrouillage d'archétype, sauvegarde, UI combat/boutique/carte, tutoriel, règles, glossaire, tests headless, audits de mise en page et de texte.
- **Transition Acte I → II (Course de moto rythmée)** : scène jouable complète sur *Chromes and Bones* (2 min 30, 140,52 BPM), conduite analogique libre, 30 frames de moto animées, shader autoroute `1/z`, 163 événements synchronisés au waveform, onde harmonique basse et paroles monumentales à l'horizon + bouton `TEST MOTO` au menu.
- **Bible & scénario v3.0** : architecture narrative en 5 actes spécifiée dans `docs/SCENARIO.md`, `docs/STORY_FRAME.md`, `docs/GAME_DESIGN.md` et `data/story.json`.

À faire :
- **Acte II** : les 5 jeux de rythme différents et la collecte des 5 indices.
- **Acte III** : la scène devant la Tour de Petrikor et les 4 casse-têtes de déverrouillage.
- **Acte IV** : le Beat 'em up en 3 niveaux, les 2 mini-boss (Chien de Garde, Archive Vivante) et le boss final (**le Harness de Petrikor**).
- **Acte V** : le moteur de combat final en mode RPG contre Petrikor (15–20 min max) avec conversion des scores des Actes I à IV en statistiques RPG.
- Illustrations définitives, portraits, sons, manette, options et playtests humains.
