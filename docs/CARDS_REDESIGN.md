# Refonte du catalogue et de l'équilibrage — 2026

Statut : implémenté dans `data/cards.json`, `data/enemies.json`,
`scripts/core/run_state.gd`, `docs/CARD_UPGRADES.json` et `tools/card_power.py`.
Outil de vérification : `make balance` (bot glouton, 8 seeds × 4 familles).

## 1. Diagnostic

Le catalogue de 200 cartes joueur était un moule : 4 familles × (22 modèles,
14 améliorations, 14 tactiques), rempli mécaniquement. Conséquences mesurées :

- **30 modèles sans texte ni effet** (vanilla pur) et des doublons statiques
  au sein d'une même famille (ex. quatre modèles MoE coût 4 à 5/5 identiques,
  quatre modèles GOFAI coût 2 à 2/4 Riposte identiques).
- **11 incohérences texte/effet** côté joueur et **9 côté ennemi** : la carte
  annonce une valeur, l'effet en résout une autre (ex. `Rupture` « 6 dégâts »
  → 8 résolus). La promesse de lisibilité du plan adverse était rompue.
- **Aucune menace** : `make balance` donnait 100 % de victoires sur les trois
  actes avec 35+ PV restants sur 50. Les PV d'ennemis d'acte III (30–40)
  étaient inférieurs à ceux d'acte I (44–50).

## 2. Principes retenus

1. **Un texte = un effet.** Toute valeur affichée correspond exactement à
   l'effet résolu, y compris dans les plans adverses. C'est auditable par
   script (`tools/card_power.py --check-texts`) et garanti par la
   génération des cartes ennemies depuis `data/enemies.json`
   (`tools/curate_cards.py`), qui met fin à la double maintenance.
2. **Courbe de stats unique.** Un Modèle vaut `2 × coût + 2` points
   (ATQ + VIE). Modificateurs : effet léger (ping ≤ 2, pioche 1, bouclier ≤ 3)
   −1 ; Riposte −1 ; effet fort (AoE, buff global, destruction, pioche ≥ 2)
   −2. Dense +1 (Surparamétrage), GOFAI +1 (compense la remise de la
   progression GPU à 4). MoE et Latent sont sur la baseline, mais leurs
   passifs économiques compensent.
3. **Zéro doublon de rôle.** Deux cartes d'une même famille ne partagent
   jamais à la fois coût, stats et effet. Chaque carte a un rôle nommé
   (early trade, mur, moteur, finisher, removal…).
4. **Menace par acte.** Les ennemis ont des PV lissés par palier et un
   Débit plus agressif ; la pression de dégâts par tour monte avec l'acte.
   Cibles du bot : acte I ~95 %, acte II ~85–95 %, boss final ~70–85 %,
   PV restants resserrés.
5. **Une identité par famille**, lisible sur chaque carte :

| Famille | Signature | Courbe | Style de jeu |
|---|---|---|---|
| Dense (Surparamétrage) | les plus gros corps, batterie 7 GPU | +1 pt | Tempo lourd, burst direct |
| MoE (Routage) | largeur, pioche, effets « tous vos Modèles » | 0 | Board large, value |
| Latent (Cache) | bouclier, étourdissement, GPU non dépensé → Bouclier | 0 | Contrôle, temporisation |
| GOFAI (Arbre de décision) | burst, sacrifices, contre-jeu sur le plan adverse | +1 pt | Risque/récompense |

## 3. Curation du catalogue

200 cartes joueur → **86**, puis extension à **118** (Dense 31, MoE 29,
Latent 29, GOFAI 29) pour nourrir un acte I long : chaque famille gagne
huit rôles manquants (mur à 1 GPU, machines à piocher, contrôles ciblés,
burst conditionnel lisible). Un deck de 20 cartes ne porte jamais plus de
**2 exemplaires** d'une même carte (`RunState.DECK_COPIES_LIMIT`,
vérifié par le deck builder). Les 83 cartes ennemies sont conservées (les decks ennemis
s'y réfèrent), avec des stats de jetons légèrement rehaussées pour rendre
les boards adverses menaçants.

Chaque carte retirée disparaît des pools de récompense (`family_card_pool`
lit le catalogue) ; les ids conservés par les événements, l'histoire, les
tests et la vitrine d'archétype (`archetype_view.gd`) ont été vérifiés.

## 4. Ennemis

PV lissés par palier (le tutoriel et la rampe précoce de `main.gd` —
12/20/25/34/39 PV aux couches 2–6 — sont inchangés) :

| Acte | Ennemi | Avant | Après | Débit avant → après |
|---|---|---:|---:|---|
| 1 | Drone de reconnaissance (tuto) | 7 | 7 | 1/2 |
| 1 | Drone de la Fédération | 44 | 42 | 2/4 → 2/5 |
| 1 | Le Modérateur | 44 | 44 | 2/4 → 2/5 |
| 1 | Le Ver de Données | 50 | 42 | 2/4 → 2/5 |
| 1 | La Débranchée | 42 | 44 | 2/4 → 2/5 |
| 1 | Le Sycophante (boss) | 92 | 92 | 3/5 → 3/6 |
| 2 | L'Agent Autonome | 48 | 58 | 2/5 → 3/6 |
| 2 | Le Benchmarkeur | 52 | 55 | 2/5 → 3/6 |
| 2 | La Ferme de Calcul (élite) | 48 | 56 | 3/6 → 3/7 |
| 2 | L'Oracle (boss) | 84 | 96 | 3/6 → 4/7 |
| 3 | Le Cerbère du Noyau | 40 | 52 | 3/6 → 4/7 |
| 3 | L'Archive Vivante | 30 | 50 | 3/6 → 4/7 |
| 3 | Petrikor (boss) | 84 | 108 | 4/7 → 4/8 |

Chaque ennemi garde son gimmick lisible (Modérateur = contrôle/défausse,
Ver = soin parasitaire, Débranchée = anti-Modèles, Sycophante = tempo + soin,
Benchmarkeur = évaluation + soin, Ferme = swarm + AoE, Oracle = reflets,
Cerbère = riposte défensive, Archive = suppression, Petrikor = tout) et ses
textes d'actions sont réalignés sur les effets exacts.

### Rencontres de l'acte I (passe de qualité 2026)

Le deckbuilder traverse désormais **neuf ennemis normaux, deux élites et un
boss**. Quatre rencontres nouvelles, générées par le même pipeline
(`data/enemies.json` → cartes ennemies) :

| Ennemi | Zone | PV | Gimmick |
|---|---|---:|---|
| La Rongeuse | quartiers (7-9) | 44 | parasite des câbles : nichées de Rongeuses (1/3) et soins |
| Le Collecteur | quartiers (7-9) | 42 | huissier de crise : défausse ciblée + prélèvements |
| Le Représentant | délégation (10-12) | 56 | lobbyiste des tours : buffs, Experts invités, filibuster |
| La Station de Pompage | élite (10-14) | 60 | le cœur de la digue : écluses, vannes de Mécaniciens, centrifugeuse |

La tension par nœud (`main.gd::_act1_enemy`) les répartit : couches 2-6
rampe douce (PV imposés par la couche), 7-9 le pool des quartiers (six
variétés), 10-12 les délégations des tours (trois variétés), 13-14
pression (+10 % PV et dégâts) puis le boss du refuge. Les libellés de
variantes suivent la remontée : palplanches et pompages sous la ligne de
flottaison, rondes et guetteurs dans les quartiers, convocations et clauses
chez les délégations, écluses et vannes sur la digue.

### Clôture de l'acte I

La victoire sur le Sycophante débouche sur **la scène du refuge**
(`story.json → acts["1_closing"]`) : Mara y remet la liste des quarante et
un, Petrikor répond depuis les haut-parleurs du refuge, avant la route des
tours (mini-jeu moto). Elle ne joue qu'une fois par run
(`main.gd::_act1_closing_shown`).

## 5. Decks de départ

Les quatre starters (`RunState.STARTERS`) sont recomposés : 20 cartes,
10 modèles + 4 améliorations + 6 tactiques, courbe de coût équilibrée,
plus aucune triple copie redondante (l'ancien GOFAI jouait 3 × Heuristique).

## 6. Garde-fous

- `tools/card_power.py` corrigé : filtre par `family == "enemy"` (et non par
  préfixe d'id), valorisation des pioches/invocations multipliée par le
  montant, Riposte prise en compte, et un mode `--check-texts` qui détecte
  les annonces mensongères.
- `make balance` reste l'arbitre de pacing ; les cibles de tours par palier
  sont inchangées (tutoriel 2-4, normal 5-9, élite 7-11, boss 10-16).

## 7. Plateau (carte d'expédition)

Statut : implémenté dans `scripts/core/map_generator.gd` (longueur et
répartition par acte) et `scripts/ui/map_view.gd` (libellés élite/boss
honnêtes). Le deckbuilder vit désormais ENTIÈREMENT dans l'acte I, qui
s'allonge : **vingt couches, 44 sceaux**, de l'entrée des quartiers
inondés jusqu'au boss du refuge — **20 combats seulement**, la longueur
vient des détours, pas du grinding. Les actes II et III gardent la carte de
dix couches — contenu dormant, en attendant d'autres systèmes de jeu.

`MapGenerator.generate(act, rng)` garde sa signature et son format de
sortie ; la géométrie reste à vrais embranchements, tronc principal doré,
brouillard à deux couches, entrée combat + événement, boss unique en
dernière couche. `MapGenerator.rows_for(act)` expose la hauteur par acte
(la vue s'en sert pour marquer la convergence avant le boss).

### Composition de l'acte I (le deckbuilder complet)

| Type | Nombre | Fenêtres de couches |
|---|---|---|
| Combat | 20 | partout (tronc et détours) |
| Élite | 5 | ~5-6, ~9-10, ~12-14, ~15-16, ~17-18 |
| Marché | 3 | ~4-5, ~10-11, ~14-15 |
| Forge | 3 | ~7-8, ~12-14, ~16-17 |
| Repos | 5 | ~2-3, ~8-9, ~13-15, ~16-17, ~17-18 (la porte) |
| Événement | 6 | ~1-2, ~5-6, ~9-10, ~11-12, ~14-15, ~16-17 |
| Boss | 1 | couche 20 (le Sycophante) |

La couche 13 est une **porte charnière** à sceau unique : le tronc se
resserre, toutes les routes se rejoignent un instant avant de se rouvrir.
Casse le rythme et rend la silhouette lisible d'un coup d'œil.

La tension suit la carte : couches 2-6 rampe douce (12/20/25/34/39 PV,
dégâts réduits), couches 7-10 les habités des quartiers, couches 11-14 les
exécuteurs délégués des tours (Agent autonome, Benchmarkeur, Représentant),
couches 17-18 pression (+10 % PV et dégâts, annoncés honnêtement),
couche 20 le boss du refuge.

### Actes II-III (dormants)

Dix couches, composition différenciée conservée (élites précoces en II,
assaut en III, repos-porte avant chaque boss). Ils ne mènent plus
l'expérience cartes : ils attendent leurs propres systèmes de jeu.

## 8. Hub et économie de run

Statut : implémenté dans `data/events.json`, `scripts/main.gd`,
`scripts/ui/shop_view.gd` et `scripts/core/run_state.gd`
(`reward_cards` / `apply_effects` uniquement). Les vues gardent leur API ;
`reward_cards(count, rare_allowed)` devient
`reward_cards(count, rare_allowed, guarantee_rare := false)`.

### Diagnostic

1. **Événements qui volaient le joueur.** `marche_sorel` vendait
   `dense_model_monolithe_1_8t` (famille dense) et `tribunal` offrait
   `latent_model_nocturne_40b` (famille latent) ; `data_center_errant`
   avait le même défaut silencieux avec `gofai_model_rempart_d_archive_65b`.
   Hors de la famille de la run, `apply_effects` refusait la carte : les
   FLOPs (ou les PV) étaient dépensés sans rien en retour.
2. **Économie sous-tendue.** Une run rapporte ~500-740 FLOPs par acte
   (combat 40 + 10 × acte, élite 90, boss 150) pour un seul marché de
   trois cartes (55/90) et un soin à 40 : la monnaie s'accumulait sans
   sink.
3. **Promesse de rareté non tenue.** Le nœud élite promettait une carte
   rare (`map_view` : « Gain : carte rare + FLOPs ») mais
   `reward_cards(3, true)` ne garantissait rien.
4. **Refus muet.** `apply_effects` ignorait le `false` de
   `add_card_to_collection` sans trace.

### Événements : cartes universelles uniquement

Les trois cartes verrouillées sont remplacées par des cartes universelles
(`universal: true`, jouables par les quatre architectures), en conservant
structure (ids, 3 choix, effets) et cohérence narrative :

| Événement | Avant (verrouillée) | Après (universelle) | Histoire conservée |
|---|---|---|---|
| `marche_sorel` | `dense_model_monolithe_1_8t` (dense, rare) | `moe_model_essaim_8x3b` | « modèle tombé du camion » : le libellé ne promet plus une rare, et la fausse phrase « le conseil est le plus cher » (il coûtait 40) disparaît |
| `tribunal` | `latent_model_nocturne_40b` (latent, rare) | `dense_tactic_cache` | le programme condamné vous confie sa parade : « dire moins, encaisser mieux » (Cache = 6 Bouclier) |
| `data_center_errant` | `gofai_model_rempart_d_archive_65b` (gofai, rare) | `moe_tactic_recrutement` | les riverains qui vous soutiennent vous transmettent leur règle : « on tient mieux à plusieurs » (Recrutement = 2 invocations) |

Un garde-fous de test vérifie désormais que **toute** carte offerte par un
événement est universelle, pour les 14 événements.

### Marché : offres et prix alignés sur les revenus

| Poste | Avant | Après |
|---|---|---|
| Offres de cartes | 3 (tous actes) | **3 en acte I, 4 dès l'acte II** |
| Carte commune | 55 | 55 + 10 × (acte − 1) → 55 / 65 / 75 |
| Carte rare | 90 | 90 + 10 × (acte − 1) → 90 / 100 / 110 |
| Réparation (comptoir) | 40 FLOPs, +8 PV | 40 + 10 × (acte − 1) FLOPs, +8 PV |
| **Retrait de carte** (comptoir) | — | **70 + 10 × (acte − 1) FLOPs** |

Capacité d'absorption du marché : ~240 FLOPs en acte I, ~380 en acte II,
~450 en acte III (cartes + services), contre ~200 avant. Le retrait payant
donne un second sink au deck — la forge reste gratuite — et le comptoir
tient enfin sa promesse affichée (« répare votre Intégrité et allège votre
deck »). Le retrait n'est **débité qu'une fois la carte choisie** :
renoncer au sélecteur laisse l'offre et les FLOPs intacts ; le plancher
de 8 cartes est signalé dans la vue.

`shop_view.gd` suit le nombre d'offres dynamiquement : les présentoirs
gardent trois grandes cartes (268 × 300) en acte I et passent à quatre
cartes compactes (196 × 219) calculées sur la largeur virtuelle
disponible, en conservant prix, motifs « Rare »/« VENDU » et raisons de
refus.

### Rareté garantie (élites et Gardien)

`reward_cards(3, true, true)` garantit qu'au moins une des trois offres
est `rarity == "rare"` quand le pool en contient : sinon, la dernière
offre est échangée contre une rare tirée du pool verrouillé de la
famille. Chaque famille en compte au moins sept (dense 9, moe 7,
latent 8, gofai 9), donc l'échange réussit toujours en pratique. Le label
du plateau (« carte rare ») est maintenant honnête.

### Refus tracés

`apply_effects` retourne la liste des ids refusés et pousse un
`push_warning` par carte hors famille ; `main.gd` ajoute au texte de
résultat de l'événement « (Refusé : … n'appartient pas à votre
architecture.) » sans changer l'API des vues. Les événements corrigés ne
devraient plus jamais l'afficher — c'est un filet de sécurité.

### Validation

`godot --headless --path . -s tests/run_tests.gd` : suite « Hub :
événements et rareté garantie » ajoutée (cartes universelles des 14
événements, refus remonté à l'appelant, rare garantie sur 12 tirages ×
4 familles), 1823 vérifications, 0 échec. Puis
`godot --headless --path . res://tests/UiSmoke.tscn` (« UI SMOKE: OK »),
dont la run automatisée traverse le marché enrichi et les événements
corrigés.

### Libellés honnêtes

`main.gd` garantit désormais une carte rare sur les trois offres des
élites et des boss ; la carte ne promet donc que cela :

- élite : « Élite · carte rare garantie. », gain « carte rare garantie +
  FLOPs » ;
- boss : « Boss · Preuve + carte rare. », gain « une Preuve + carte rare ».

Validation : `godot --headless --path . -s tests/run_tests.gd`
(structure de carte vérifiée sur 20 seeds × 3 actes, 1621 vérifications)
puis `godot --headless --path . res://tests/UiSmoke.tscn` (run
automatique complète sur la nouvelle carte).

## 9. HUD de combat (règles de composition)

Le HUD de combat suit une grille stricte, vérifiée par l'audit de layout :

- **Deux plaques forgées** (`hud_bar_player`, `hud_bar_turn`) en 9-slice natif :
  l'ornement garde ses proportions, seul le centre s'étire. L'art reste
  visible — il est le cadre, jamais masqué par un aplat.
- **Grille 3 × 3** dans la plaque de gauche : chaque colonne (intégrité, GPU,
  piles) a une ligne libellé (16 px), une ligne valeur (58 px) et une ligne
  repère (16 px). Les hauteurs sont imposées, donc les colonnes s'alignent
  quelle que soit la taille des chiffres.
- **Écrin de valeur** : fond sombre quasi opaque, cerclage de la couleur de
  l'information, chiffre blanc cassé `fff9ec` à 42 px (31 px de hauteur de
  glyphe réelle). Contraste mesuré 13–18:1 ; le seuil « excellent » est 7:1.
- **Une couleur par information** : vert = intégrité, or = GPU, rouge = PV
  adverse, cyan = pioche, violet = défausse. Le blanc est réservé aux valeurs.
- **Aucun texte permanent non essentiel** : pas de revenu affiché (infobulle
  sur le bloc GPU), pas de rappel de passif d'archétype, pas de badge
  Riposte, pas de journal de combat. L'essentiel seulement.
- **Contour sombre sur tous les glyphes** (3 à 5 px selon la taille) : c'est
  lui qui rend le texte lisible sur le métal, pas un voile sur l'art.

Vérification : `make audit` (0 débordement, 0 chevauchement, 0 contraste
faible sur combat desktop/mobile/Steam Deck) et captures dans
`docs/captures/`.

## 10. Pistes suivantes

- Appliquer la même grille aux écrans hors combat (boutique, récompense,
  carte) pour homogénéiser la mise en page.
- Actes II et III : systèmes de jeu dédiés (la carte à dix couches est
  dormante et correcte en attendant).
- Différencier les récompenses par zone de l'acte I (élites de digue →
  cartes défensives, quartiers → cartes de valeur).

## 11. L'arbre de décision, pour de vrai (GOFAI)

Les cartes-décision GOFAI portent un champ `modes` : **deux branches
libellées, et le joueur choisit** au moment de jouer. Un panneau
« ARBRE DE DÉCISION » s'ouvre, chaque branche affiche son texte exact,
rien n'est payé avant le choix, ANNULER referme sans coût.

| Carte | Coût | Branche A | Branche B |
|---|---|---|---|
| Bifurcation | 1 | Piochez 1 carte | Gagnez 4 Bouclier |
| Dilemme | 2 | +2 ATQ à tous vos Modèles | Piochez 2 cartes |
| Contre-audit | 2 | Infligez 5 dégâts à l'Opérateur | Gagnez 8 Bouclier |
| Dualité | 3 | Infligez 4 dégâts aux Modèles ennemis | Soignez 6 PV |

La mécanique du moteur : `CombatState.play_card(inst, target, mode_index)`
résout `modes[mode_index].effects` ; sans index (bots, replays), la branche
1 s'applique — les données garantissent qu'elle est toujours un choix
honnête. L'auditeur de textes vérifie chaque branche indépendamment, et
les tests jouent chaque branche de chaque carte.

## 12. Carte d'expédition : nettoyage StS

- **Colonnes nettes** : deux voies à 0.38/0.62, trois voies à
  0.26/0.50/0.74 — plus d'éventails extrêmes de 0.10 à 0.90, la
  silhouette se lit comme une colonne d'embranchements.
- **Rail de choix allégé** : une seule ligne d'information par nœud
  (nom + bénéfice), sans doublon de risque ni bouton « ALLER ».
- La porte charnière, le brouillard à deux couches et le tronc doré
  restent.

## 13. Carte : la table gravée

La planche peinte (luminance mesurée 86–147, bruit ~35) rendait la carte
comme une illustration claire, pas comme un objet de jeu. Traitement
« table gravée » :

- **Planche laquée sombre** : le fond passe sous un modulate chaud sombre
  (×0,46) et un voile profond (0,55) — luminance mesurée en capture :
  ~72 → **27**, le bruit visuel disparaît avec elle.
- **Filet gravé** : double règle dorée en encadrement, traits de coin,
  bandeaux d'assombrissement haut/bas pour asseoir la vignette —
  dessinés sous les routes, au-dessus de la planche.
- Les sceaux vectoriels (épées, étoile, œil, pièce, tente, marteau,
  couronne), le tronc doré et le brouillard à deux couches restent :
  ils ressortent désormais sur un champ calme, façon Inscryption.

## 14. Arbres de décision préfabriqués (plus de tirage à la volée)

Dix arbres sont **écrits une fois** dans `data/decision_trees.json`, jamais
générés. Chaque carte-décision GOFAI référence l'un d'eux (`tree: "id"`) :
dix arbres, dix cartes. Un arbre = **deux étages de deux choix**, donc
quatre feuilles.

Le joueur voit l'énoncé de l'étage, choisit, puis l'étage suivant
s'affiche ; le chemin accumulé sélectionne la feuille. ANNULER au premier
étage ne coûte rien. Les bots et les rejoueries empruntent le chemin
[0,0] par défaut.

**Équilibrage par construction** : dans chaque arbre, les quatre
feuilles ont la même puissance (1 dégât = 1 SP, 2 bouclier = 1 SP,
1 pioche = 2 SP, 1 soin = 1 SP, étourdissement = 2,5 SP). Écart最大
autorisé : 1 SP ; mesuré : 0 pour neuf arbres, 1 pour `restriction`.
`tools/curate_cards.py::validate_trees` vérifie l'existence des dix
arbres, leur structure et leur équilibre à chaque régénération.

Les tests jouent **les quatre chemins de chaque carte** (2169 vérifications),
et une suite dédiée contrôle les dix arbres et leurs deux étages.


## 15. Mécaniques visibles, cadence fluide, jauges qui servent

**Cadence adverse type Hearthstone** : chaque étape du tour adverse
s'écoule en **0,7 s** (0,3 s après un premier clic), contre 2 s avant.
Le clic et Entrée restent prioritaires, et un clic accélère tout le reste
du tour.

**Les passifs d'archétype s'affichent à l'instant où ils agissent** :
- Surparamétrage (Dense) : un float **« +1 VIE »** sur chaque Modèle posé ;
- Routage (MoE) : toast **« ROUTAGE · PIOCHE 1 · +1 GPU »** au premier
  Modèle du tour ;
- Cache latent : toast **« CACHE LATENT · +N BOUCLIER »** en fin de tour ;
- Arbre de décision : toast au déclenchement, arbres préfabriqués en jeu.

**Empreinte et Emprise servent en combat** (seuils à 50, gagnés par les
événements) :
- Empreinte ≥ 50 : **main de départ +1 carte** (« LA VILLE VEILLE ») ;
- Emprise ≥ 50 : **+1 GPU au premier tour** (« EMPRISE · +1 GPU »).

Les deux jauges sont affichées en permanence dans l'en-tête de la carte
d'expédition, avec infobulle expliquant le seuil. `RunState.combat_profile()`
porte les perks, `CombatState` les applique (profil : `extra_start_hand`,
`gpu_turn_one_bonus`).

**Boutique** : comptoir en deux étages (grille 2×2) dès quatre offres,
padding du panneau services réduit — l'audit de layout ne signale plus
**aucun débordement sur les 42 écrans testés**.

## 16. IA adverse, dynamique et jalons invariants

**L'ennemi joue mieux** :
- **Combo létal** : si deux cartes d'attaque tuent l'Auditeur ce tour, le
  plan les réserve (vérifié par sonde : deux frappes de 4 contre 6 PV →
  plan = Frappe B + Frappe A).
- **Menace lue** : la table adverse télégraphie ses dégâts ; quand
  l'opérateur est menacé, soin et bouclier passent devant le rush.
- **Pas de suicide** : un Modèle ne se jette plus sur une Riposte qui le
  tue sans tuer sa cible.
- **Étourdissement chirurgical** : le ciblage auto vise le Modèle le
  plus dangereux, plus le premier venu.
- **Les élites et boss accélèrent** : dès le cinquième tour, leur plan
  peut porter trois cartes (toujours annoncé, toujours lisible).

**Durée cible ~1 heure** : un chemin moyen traverse 12,4 combats,
1,35 élite, le boss, 3,5 repos, 2,3 événements et les quatre jalons
(mesuré sur 20 seeds). À ~25 s par tour complet, l'acte I se joue en
55-65 minutes.

**Jalons narratifs invariants** (`story.json → act1_milestones`) : quel
que soit l'embranchement, quatre beats tombent aux couches 5, 10, 15 et
19 — les digues, les bureaux d'en bas, la ligne de Vera, la dernière
marche. Ils se jouent une fois par run (`RunState.milestones_shown`,
persisté en sauvegarde) et s'affichent en pleine carte, avant le retour
au plateau.

## 17. Signatures d'archétype et passifs de boss (implémenté)

Quatre mécaniques signature, une par archétype, toutes annoncées
honnêtement et vérifiées par le contrôleur de textes :

- **Dense · Fondation** : l'effet ne s'applique qu'avec ≥3 Modèles en jeu.
  Plus deux champs de croissance — `growth` (gain chaque tour) et la
  condition « PV perdus » (payoff du setup lent). 8 cartes nouvelles
  (Contrefort, Colosse, Fournaise, Mastodonte, Assise, Poids du passé,
  Dette, Gravitation).
- **MoE · Chaîne** : l'effet se déclenche si la carte est la N-ième jouée
  ce tour. Compteur visible dans le HUD (« CHAÎNE ×N »). 8 cartes
  (Relais, Aiguilleur, Enchaîné, Ballotage, Vague experte, Cascade,
  Maillon, Chorale) + 3 existantes passées à la Chaîne.
- **Latent · Évolution** : op `evolve` (paye des GPU, +ATQ/+VIE
  permanents, attaque immédiate) et op `merge` (fusion de deux Modèles).
  Champs `hatch` : des Modèles entrent en dormance et éclosent au tour
  suivant. 8 cartes (Évolution ciblée, Incubation, Métamorphose, Fusion
  latente, Chrysalide, Cocon, Rêve éveillé, Mue).
- **GOFAI · Jet** : op `roll` (Jet X-Y) — le premier Jet du tour vaut
  toujours la borne haute ; condition `top_card_family_is` : le dessus
  de pioche est visible en permanence (« JET MAX · ⟨nom⟩ »). 8 cartes
  (Estimation, Échantillonnage, Grand nombre, Intervalle, Hypothèse
  nulle, Preuve a priori, Aléa, Borne sup).

**Passifs de boss/élite** (bloc `passive` dans `data/enemies.json`,
aucun check d'id dans le code) :
- **Sycophante · IL SE NOURRIT** : +1 PV (et max) par carte jouée par
  l'Auditeur. Contre-jeu : fermer vite.
- **Ferme de Calcul · CUVES CHAUDES** : dès le tour 6, ses invocations
  arrivent +1/+1. Contre-jeu : presser le rythme.
- **Station de Pompage · VEILLE MÉCANIQUE** : +2 Bouclier/tour tant
  qu'un Mécanicien vit. Contre-jeu : tuer les Mécaniciens d'abord.

**Itérations d'équilibrage (5)** :
1. Sycophante 144 → 136 PV (PV restants au boss : 0,4-10,5 → 2,7-14,9) ;
2. `GOFAI_RESET_FLOOR` 4 → 5 (GOFAI au boss : 0,4 → 4,4 PV restants) ;
3. Ferme de Calcul 56 → 52 PV (dense : 14,6 → 14,0 tours, OK) ;
4. Non-régression : couches 2-14 toutes à 8/8, aucun étage n'a bougé ;
5. Gel sur 16 seeds : dense 12/16, moe 14/16, latent 14/16, gofai 15/16
   au boss — toutes dans la cible 5-8/8, tours 10-17.

Validations : 2 232 vérifications (30 nouvelles sur les signatures),
`make audit` 42 écrans sans défaut, smoke complet, `curate_cards --check`
verts. Le catalogue atteint **158 cartes joueur**.
