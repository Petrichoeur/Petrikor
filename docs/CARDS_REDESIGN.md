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

200 cartes joueur → **86** (Dense 22, MoE 21, Latent 21, GOFAI 22), toutes
re-spécifiées. Les 83 cartes ennemies sont conservées (les decks ennemis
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
s'allonge : **quinze couches, ~38 sceaux**, de l'entrée des quartiers
inondés jusqu'au boss du refuge. Les actes II et III gardent la carte de
dix couches — contenu dormant, en attendant d'autres systèmes de jeu.

`MapGenerator.generate(act, rng)` garde sa signature et son format de
sortie ; la géométrie reste à vrais embranchements, tronc principal doré,
brouillard à deux couches, entrée combat + événement, boss unique en
dernière couche. `MapGenerator.rows_for(act)` expose la hauteur par acte
(la vue s'en sert pour marquer la convergence avant le boss).

### Composition de l'acte I (le deckbuilder complet)

| Type | Nombre | Fenêtres de couches |
|---|---|---|
| Combat | ~21 | partout (tronc et détours) |
| Élite | 3 | ~6-7, ~9-10, ~12-13 |
| Marché | 2 | ~4-5 et ~10-11 |
| Forge | 2 | ~7-8 et ~12-13 |
| Repos | 3 | ~2-3, ~8-9, et la porte en couche 13 |
| Événement | 4 | ~1-2, ~5-6, ~9-10, ~11-12 |
| Boss | 1 | couche 15 (le Sycophante) |

La tension suit la carte : couches 2-6 rampe douce (12/20/25/34/39 PV,
dégâts réduits), couches 7-9 les habités des quartiers, couches 10-12 les
exécuteurs délégués des tours (Agent autonome, Benchmarkeur), couches
13-14 pression (+10 % PV et dégâts, annoncés honnêtement), couche 15 le
boss du refuge.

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
