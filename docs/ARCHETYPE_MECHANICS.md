# Mécaniques d'archétype et de boss — PETRIKOR

Statut : implémenté dans `scripts/core/combat_state.gd`,
`scripts/core/effect_resolver.gd`, `scripts/core/card_instance.gd`,
`data/cards.json`, `data/enemies.json`, `docs/CARD_UPGRADES.json`,
`tests/test_archetype_mechanics.gd` et `tests/balance_report.gd`.
`docs/COMBAT_REDESIGN.md` reste la référence pour le deck ennemi, le Débit,
le plan annoncé et l'API séquentielle. Ce document ajoute la couche
« identité mécanique » des quatre familles et des trois boss, ainsi que la
balance courante. La table de PV de `COMBAT_REDESIGN.md` est antérieure à
cette passe ; les valeurs courantes sont dans `data/enemies.json` et en
section 7.

Aucun fichier de `scripts/ui/`, `scripts/main.gd`, `scripts/core/run_state.gd`,
des cartes moto/intro ou des assets n'a été modifié par cette passe. Les hooks
UI nécessaires sont listés en section 8.

## 1. Principes de lisibilité

- Une seule mécanique signature par famille, avec un compteur ou une action
  globale visible. Les statuts ne s'empilent pas : Fondation est une armure,
  Chaîne est un compteur, Mutation est une action, Relance est un bouton.
- Toutes les résolutions passent par `GameRng` et le même seed rejoue les
  mêmes Jets, marques et pioches.
- Les cartes existantes portent les mécaniques : aucun nouveau starter, aucun
  changement dans `RunState.STARTERS`.
- Les textes de cartes annoncent les seuils exacts. Les conditions
  `chain_at_least` et `foundation_at_least` sont les seules conditions
  ajoutées au moteur.

## 2. Dense — Fondation, la forteresse lente

### 2.1 Règles exactes

- `foundation` commence à **2** en combat Dense, vaut **0** ailleurs.
- Au début de chaque tour du joueur, à partir du tour 2, si le joueur contrôle
  **au moins 2 Modèles**, `foundation` gagne **+1**, plafond **6**.
- La Fondation est une **armure persistante** :
  - les dégâts subis par l'opérateur consomment d'abord `player_shield`
    (bouclier temporaire, remis à zéro chaque tour), puis `foundation`, puis
    l'intégrité ;
  - les dégâts `ignore_shield` (surchauffe, pénalité de GPU, sacrifice)
    traversent la Fondation ;
  - la Fondation n'est jamais soignée par les cartes de Bouclier.
- Aura de puissance : `foundation_attack_bonus() = min(2, foundation / 2)`.
  Chaque attaque d'un Modèle joueur Dense utilise
  `model_attack_power(model) = attack + bonus`. La Riposte et les échanges
  utilisent la même valeur. À 2 Fondation : +1 ATQ ; à 4 : +2 ATQ.
- Passif conservé : chaque Modèle Dense posé gagne **+1 VIE**, et la batterie
  Dense monte à **7 GPU**.

### 2.2 Payoffs « Fondation 3 »

Cinq cartes Dense utilisent la condition `foundation_at_least: 3` au lieu de
l'ancien `own_models_at_least: 3`. Leur texte a été mis à jour :

| Carte | Effet si Fondation ≥ 3 | Sinon |
|---|---|---|
| `dense_model_colosse_70b` | +2 ATQ | rien |
| `dense_model_etau_26b` | +2 ATQ à tous les Modèles | +1 ATQ à tous |
| `dense_tactic_assise` | +2 ATQ / +2 VIE à tous | +1 VIE à tous |
| `dense_tactic_dette` | 8 dégâts à l'opérateur | 5 dégâts |
| `dense_tactic_gravitation` | soigne 4 PV + 8 Bouclier | 3 Bouclier |

L'Amélioration de l'Étau (`dense_model_etau_26b+`, dans
`docs/CARD_UPGRADES.json`) suit la même règle : +3 ATQ à tous si Fondation 3,
sinon +2.

### 2.3 Boucle de jeu visée

Tour 1 : un ou deux petits Modèles. Tour 2 : la Fondation monte à 3, l'aura
donne +1 ATQ, les payoffs s'activent. Les gros coups ennemis consomment la
Fondation : le Dense perd temporairement sa puissance, puis la reconstruit en
gardant sa table. La forteresse est donc une ressource à défendre, pas un
simple bonus de PV.

## 3. MoE — Chaîne, le chaînage

### 3.1 Règles exactes

- `moe_chain` compte les cartes **MoE** jouées **consécutivement** dans le
  tour, carte en cours incluse.
- Jouer une carte d'une autre famille **remet la Chaîne à 0** et journalise
  « Chaîne rompue ».
- La Chaîne est remise à 0 au début de chaque tour du joueur.
- Paliers universels, payés **une fois par tour** :
  - **Chaîne 2** : +1 GPU remboursé ;
  - **Chaîne 3** : +2 Bouclier ;
  - **Chaîne 4** : pioche 1 carte.
- Les conditions de carte `chain_at_least` lisent désormais `moe_chain`, pas
  le total de cartes jouées. Une carte non-MoE ne peut donc plus activer un
  texte « Chaîne 2 ».
- `cards_played_this_turn` reste disponible pour les anciennes conditions et
  les tests de rythme.
- Passif Routage conservé : le premier Modèle MoE joué dans le tour pioche 1
  et rembourse 1 GPU.

### 3.2 Cartes à condition de Chaîne

- Modèles : `moe_model_aiguilleur_16x2b`, `moe_model_carrefour_8x12b`,
  `moe_model_chorale_32x4b`, `moe_model_relay_8x1b`.
- Amélioration : `moe_upgrade_chainon`.
- Tactiques : `moe_tactic_ballotage`, `moe_tactic_cascade`,
  `moe_tactic_enchaine`, `moe_tactic_recrutement`,
  `moe_tactic_vague_experte`, `moe_tactic_vote`.

### 3.3 Boucle de jeu visée

Le joueur regarde sa main et choisit l'ordre : commencer par une carte MoE
bon marché pour atteindre Chaîne 2, puis envoyer la carte conditionnelle à
Chaîne 3 avant de rompre la Chaîne avec une carte d'une autre famille. Les
paliers universels garantissent qu'une séquence reste utile même sans carte
conditionnelle en main.

## 4. Latent — Mutation, l'évolution

### 4.1 Règles exactes

- Une fois par tour, le joueur Latent peut **muter une carte Latent de sa
  main**.
- Coût : **1 GPU**. La carte doit être dans la main, de famille `latent`, et
  ne pas déjà être améliorée.
- La mutation remplace les données de l'instance par sa variante `+`
  (`CardDB.get_card(id + "+")`) :
  - elle devient permanente pour le combat ;
  - son coût GPU est réduit de **1** (minimum 0) pour le reste du combat ;
  - elle pioche **1** carte.
- `latent_mutations_this_turn` limite à 1 par tour ;
  `latent_mutations_total` compte les mutations du combat.
- L'identifiant de carte (`card_id`) ne change pas : la collection, les
  sauvegardes et les alias restent intacts. La mutation est un état de combat.
- Les effets existants d'évolution de Modèle restent :
  - `latent_tactic_evolution_ciblee` (+3/+3, attaque immédiate) ;
  - `latent_tactic_incubation` (+1/+1, 1 GPU) ;
  - `latent_tactic_metamorphose` (+4/+3, 3 GPU) ;
  - `latent_upgrade_mue` (attaque immédiate) ;
  - `latent_tactic_fusion_latente` (fusion de deux Modèles).
- Temporisation conservée : en fin de tour, le GPU non dépensé devient
  Bouclier (`apply_end_of_turn_passives`). La mutation est le cœur de
  l'archétype ; le Bouclier n'est que la soupape défensive.

### 4.2 Boucle de jeu visée

Le Latent prépare une carte en main, la mute pour la rendre moins chère et
plus forte, puis la joue dans le même tour ou le suivant. Il peut aussi
muté une carte défensive avant un tour dangereux. La limite d'une mutation
par tour évite les ouvertures infinies et garde l'action lisible.

## 5. GOFAI — Jet et Relance, le hasard maîtrisé

### 5.1 Règles exactes

- Les effets `roll` lancent un dé entre `min` et `max` avec `GameRng`.
- Le **premier Jet** d'un tour GOFAI vaut automatiquement la borne haute
  (`max`). C'est l'« axiome » de l'archétype.
- Les Jets suivants sont honnêtes. Le résultat est exposé dans
  `combat.last_roll` :
  `{ min, max, value, rolls, advantage, maxed, family }`.
- **Relance** : après le premier Jet du tour, le joueur peut armer une
  relance pour **1 GPU**, une fois par tour. Le prochain Jet lance **deux
  dés** et garde le meilleur. Si la relance est armée et qu'un Jet est lancé,
  `gofai_reroll_used` passe à `true` et le HUD peut afficher les deux dés.
  Une relance armée mais non consommée est perdue au début du tour suivant.
- La relance ne peut pas être armée avant le premier Jet (le premier Jet est
  déjà maximal). Elle est remise à zéro au début du tour.
- Passifs GOFAI conservés : la première carte GOFAI du tour pioche 1 ; jouer
  une carte GOFAI ramène la progression GPU à 5 au tour suivant ; le dessus
  de la pioche est visible ; les arbres de décision à choix restent la
  couche « tactique » du hasard.

### 5.2 Cartes à Jet

`gofai_model_alea_8b`, `gofai_upgrade_borne_sup`,
`gofai_tactic_coup_davance`, `gofai_tactic_echantillonnage`,
`gofai_tactic_estimation`, `gofai_tactic_grand_nombre`,
`gofai_tactic_intervalle`.

### 5.3 Boucle de jeu visée

Le GOFAI utilise son premier Jet comme valeur sûre, puis décide s'il paie
1 GPU pour sécuriser un Jet à forte variance (Grand nombre, Échantillonnage)
ou s'il garde son GPU pour une autre carte. La relance est une décision
prise **avant** de révéler le dé, ce qui évite une UI de réaction complexe.

## 6. Mécaniques de boss

Les trois boss utilisent le bloc `passive` de `data/enemies.json`. Le libellé
est exposé par `enemy_passive_label()` et le plan reste annoncé par
`enemy_intent`.

### 6.1 Le Sycophante — Approbation

- `passive.kind = "approval"`, `amount = 1`, `threshold = 4`, `heal = 2`,
  `shield = 2`.
- Chaque carte jouée par le joueur donne **+1 Approbation** (plafond 9).
- Au début du tour ennemi, si Approbation ≥ 4 : consomme 4, soigne 2 PV,
  gagne 2 Bouclier. Journal : « Approbation : soin 2, bouclier 2. »
- Le libellé HUD affiche `APPROBATION n/4`.
- Intégration deck : ses cartes signatures existantes (Éloge empoisonnée,
  Confession guidée) continuent de soigner et buffer. L'Approbation ajoute
  une horloge de soutien lisible, sans nouveau statut sur les Modèles.
- PV : **96**.

### 6.2 L'Oracle — Prédiction

- `passive.kind = "prediction"`, `first_shield = 2`, `break_damage = 2`,
  `break_draw = 1`, `unresolved_shield = 1`.
- Au début de chaque tour du joueur, l'Oracle **marque** la carte la plus
  chère de la main que le joueur peut payer. La marque est exposée dans
  `oracle_mark = { uid, card_id, name, cost }`.
- Si le joueur joue la carte marquée **en premier** dans le tour :
  prédiction confirmée, l'Oracle gagne **2 Bouclier**.
- Si le joueur joue une autre carte d'abord, puis la carte marquée :
  prédiction contredite, l'Oracle subit **2 dégâts directs** et le joueur
  pioche **1** carte.
- Si la carte marquée n'est pas jouée avant le tour ennemi : prédiction non
  contredite, l'Oracle gagne **1 Bouclier** et la marque expire.
- La marque est rafraîchie à chaque tour du joueur ; elle ne s'empile pas.
- Intégration deck : Prédiction parfaite et Boucle de rétroaction restent
  les signatures offensives ; la marque est la couche de lecture du joueur.
- PV : **88**.

### 6.3 Petrikor — Mémoire

- `passive.kind = "memory"`, `threshold = 3`.
- Chaque **Tactique** jouée par le joueur qui ne contient ni coût de
  sacrifice ni opération risquée donne **+1 charge de Mémoire** (plafond 3)
  et remplace la Tactique mémorisée par la dernière jouée.
- Quand la charge atteint 3, la carte virtuelle `Mémoire · <nom>` est ajoutée
  **en dernière position** du plan ennemi annoncé :
  - coût 0 Débit, `memory: true`, `card_id` de la Tactique d'origine ;
  - elle rejoue les effets de la Tactique avec la source `enemy` : les
    ciblages sont relatifs à Petrikor (ses Modèles alliés, la table du
    joueur comme cible ennemie) ;
  - elle peut être annulée par Contradiction puisqu'elle est en fin de plan ;
  - à la résolution, la Mémoire est consommée (`petrikor_memory_charge = 0`,
    `petrikor_memory = {}`, `last_replayed_card` renseigné).
- Les Tactiques avec `cost: true`, `destroy`, `merge`, `evolve`, `summon`,
  `resource`, `add_card` ou `cancel_enemy_plan` ne sont pas mémorisées. Les
  opérations autorisées sont : `damage`, `damage_all`,
  `damage_all_enemy_models`, `damage_random_enemy_model`, `heal`, `shield`,
  `draw`, `buff`, `stun`, `discard`, `roll`, `if`, `repeat`.
- Intégration deck : Audit, Pare-feu, Mémoire, Directive 7, Bascule et
  Protocole de continuité restent inchangés ; la Mémoire rejoue les outils du
  joueur, ce qui rend les grosses Tactiques à usage unique plus risquées.
- PV : **88**.

## 7. Balance finale

Sonde : bot glouton déterministe (`tests/balance_report.gd`), 8 seeds par
cellule, 50 PV joueur, decks de départ avec 0 à 20 améliorations selon l'acte.
Le bot utilise la Mutation latent, la Relance GOFAI, l'ordre MoE et les
attaques avec Fondation. `make balance` échoue si une famille ne gagne jamais
ou si la moyenne sort de la cible.

Cibles : tutoriel 2-4, normal 5-9, élite 7-11, boss 10-16, plafond 20.

| Palier | Ennemi | PV | Dense | MoE | Latent | GOFAI |
|---|---|---:|---:|---:|---:|---:|
| Tutoriel | Drone de reconnaissance | 7 | 3.5 (8/8) | 3.0 (8/8) | 3.4 (8/8) | 3.0 (8/8) |
| Normal I | Drone de la Fédération | 42 | 6.9 (8/8) | 6.5 (8/8) | 8.2 (8/8) | 6.5 (8/8) |
| Normal I | Le Modérateur | 44 | 7.6 (8/8) | 7.2 (8/8) | 8.0 (8/8) | 6.2 (8/8) |
| Normal I | Le Ver de Données | 42 | 7.8 (8/8) | 7.6 (8/8) | 8.5 (8/8) | 6.2 (8/8) |
| Normal I | La Débranchée | 44 | 8.2 (8/8) | 7.0 (8/8) | 8.8 (8/8) | 6.5 (8/8) |
| Normal I | La Rongeuse | 44 | 7.5 (8/8) | 6.9 (8/8) | 7.8 (8/8) | 6.5 (8/8) |
| Normal I | Le Collecteur | 42 | 6.5 (8/8) | 6.2 (8/8) | 6.8 (8/8) | 5.6 (8/8) |
| Normal II | L'Agent Autonome | 52 | 8.2 (8/8) | 7.4 (8/8) | 9.0 (8/8) | 6.9 (8/8) |
| Normal II | Le Benchmarkeur | 48 | 7.8 (8/8) | 7.5 (8/8) | 9.0 (8/8) | 7.1 (8/8) |
| Normal II | Le Représentant | 52 | 7.0 (8/8) | 6.4 (8/8) | 8.0 (8/8) | 6.5 (8/8) |
| Élite | La Ferme de Calcul | 42 | 10.8 (8/8) | 9.5 (8/8) | 9.5 (8/8) | 7.2 (8/8) |
| Élite | La Station de Pompage | 40 | 10.4 (8/8) | 8.5 (8/8) | 10.8 (8/8) | 7.0 (8/8) |
| Boss | Le Sycophante | 96 | 13.6 (8/8) | 15.1 (7/8) | 15.0 (8/8) | 15.0 (8/8) |
| Boss | L'Oracle | 88 | 13.5 (8/8) | 14.2 (8/8) | 15.4 (8/8) | 15.4 (8/8) |
| Boss | Petrikor | 88 | 14.8 (5/8) | 14.2 (7/8) | 15.9 (4/8) | 15.1 (6/8) |

- Premier combat : 3.0–3.5 tours.
- Normaux : 5.6–9.0 tours.
- Élites : 7.0–10.8 tours.
- Boss : 13.5–15.9 tours.
- Tour maximal moyen observé : **16** (Sycophante/MoE) ; plafond absolu 20.
- Les quatre familles gagnent au moins une fois contre chaque ennemi, y
  compris les trois boss. Les boss restent les seuls combats avec des défaites
  du bot, ce qui est voulu.

### 7.1 Itérations de balance

1. **Itération 1 — mécaniques seules.** Les quatre mécaniques et les trois
   passifs de boss sont branchés. La sonde montre Latent très lent (10–12
   tours sur les normaux), les élites trop longs (Dense 12–13) et des boss
   trop tanky (Sycophante 136 PV, défaites nombreuses).
2. **Itération 2 — soutien des boss et premiers HP.** Mutation +1 pioche,
   PV des boss réduits, Approbation passée à un seuil de 4 avec soin/bouclier
   2, Mémoire à 3 charges, PV des normaux d'acte II et des élites réduits.
3. **Itération 3 — vitesse Dense/Latent.** Fondation : +1 ATQ par 2 points
   (au lieu de 3), Mutation à 1 GPU avec réduction de coût de 1, PV de
   Sycophante et Petrikor encore réduits. Les normaux passent tous sous 9
   tours sauf le Benchmarkeur.
4. **Itération 4 — élites.** Ferme 44→42, Station 50→46, Benchmarkeur
   50→48. Il reste une cellule Latent/Station à 11,4 tours.
5. **Itération 5 — Station.** Une Écluse remplacée par un Débit, PV de la
   Station à 40, vérification finale : **toutes les cellules dans les
   cibles**, plafond 16.

Les valeurs finales sont dans `data/enemies.json`. La Station garde son
identité (Mécanicien + blindage) mais ne prolonge plus artificiellement le
combat.

## 8. Hooks UI nécessaires

Aucun fichier UI n'a été modifié. Les hooks suivants sont prêts :

### Dense
- `combat.foundation` (int), `combat.foundation_attack_bonus()` (int),
  `CombatState.FOUNDATION_MAX`.
- Badge HUD conseillé : `FONDATION 4/6 · +2 ATQ · armure 4`.
- `combat.last_archetype` peut contenir `Fondation : +1 armure` ou
  `Fondation absorbe N dégât(s)`.

### MoE
- `combat.moe_chain`, `combat.moe_chain_peak`.
- `combat.moe_chain_reward_claimed(seuil)` et
  `combat.moe_chain_next_threshold()` pour les pips 2/3/4.
- Badge conseillé : `CHAÎNE 3 · prochain palier 4`.
- `combat.last_archetype` contient `Chaîne N · ...` quand un palier tombe.

### Latent
- `combat.mutation_cost()`, `combat.mutation_available()`,
  `combat.can_mutate(inst)`, `combat.mutate_card(inst)`,
  `combat.best_mutation_candidate()`.
- `combat.latent_mutations_this_turn`, `combat.latent_mutations_total`.
- Bouton global conseillé : `MUTER · 1 GPU · 1/tour`, actif seulement si
  `mutation_available()` ; cliquer demande la carte en main (ou utilise
  `best_mutation_candidate()`).
- La carte mutée expose `CardInstance.upgraded == true`, un nom `+`, et un
  coût réduit de 1.

### GOFAI
- `combat.can_arm_gofai_reroll()`, `combat.arm_gofai_reroll()`.
- `combat.gofai_reroll_armed`, `combat.gofai_reroll_used`.
- `combat.last_roll` : `min`, `max`, `value`, `rolls`, `advantage`, `maxed`.
- Bouton conseillé : `RELANCE · 1 GPU`, actif après le premier Jet ; afficher
  les deux dés et le résultat retenu dans le log/tooltip.

### Boss
- `combat.enemy_passive_label()` est déjà consommé par `combat_view.gd` :
  `APPROBATION n/4`, `PRÉDICTION · <carte> marquée`, `MÉMOIRE n/3 · <carte>`.
- `combat.enemy_approval`, `combat.oracle_mark` (`uid`, `card_id`, `name`,
  `cost`), `combat.petrikor_memory`, `combat.petrikor_memory_charge`,
  `combat.last_replayed_card`.
- La carte virtuelle de Mémoire expose `memory: true` et
  `last_played_card["memory"]` pour un badge « MÉMOIRE ».
- L'UI peut surligner la carte marquée par l'Oracle dans la main et afficher
  « jouez une autre carte d'abord » dans son tooltip.

### Textes d'archétype
`CombatState.family_passive()` et `family_short()` sont à jour. En revanche,
`scripts/ui/archetype_view.gd` contient encore les anciennes descriptions
(Dense sans Fondation, Latent sans Mutation, GOFAI sans Relance) : ce fichier
UI n'a pas été touché et doit être mis à jour dans une passe UI dédiée.

## 9. Tests

- `tests/test_archetype_mechanics.gd` (nouveau) couvre :
  - Fondation : départ, croissance, absorption, aura d'ATQ, payoffs ;
  - Chaîne : incrément, rupture par une autre famille, reset au tour,
    paliers 2/3/4, conditions de carte ;
  - Mutation : coût, 1/tour, carte Latent uniquement, réduction de coût,
    pioche, candidat bot/UI ;
  - Relance : premier Jet maximal, armement après le premier Jet, deux dés,
    meilleur résultat, 1/tour, famille GOFAI uniquement ;
  - Approbation, Prédiction (confirmée/contredite/non contredite) et Mémoire
    (plan annoncé, rejeu, consommation, Tactiques non mémorisables) ;
  - déterminisme des Jets, de la Chaîne et de la marque de l'Oracle.
- `tests/test_archetypes.gd` a été aligné sur les nouvelles règles
  (Chaîne same-family, Fondation, Approbation à 4).
- `make test` : **2316 vérifications, 0 échec**.
- `make text` : **0 erreur, 0 avertissement** (797 chaînes).
- `make smoke` : OK (271 cartes rendues, combat et run automatique).
- `make balance` : OK, table ci-dessus, sortie 0.

## 10. Compatibilité

- Les IDs de cartes et les alias de sauvegarde sont inchangés.
- La mutation est un état de combat : elle ne modifie ni la collection ni le
  deck sauvegardé. Le `card_id` reste l'ID de base.
- Les anciens passifs `feed_on_activity`, `mechanic_guard` et `late_bloom`
  restent supportés pour les ennemis/sauvegardes existants.
- `chain_at_least` change de source (Chaîne MoE au lieu du total de cartes) :
  c'est intentionnel, et aucune carte non-MoE ne l'utilisait.
- `foundation_at_least` est une condition additive ; les cartes qui ne
  l'utilisent pas gardent `own_models_at_least`.
- `docs/COMBAT_REDESIGN.md` reste valide pour l'API `enemy_begin()` →
  `enemy_card_next()` → `enemy_attack_next()` → `enemy_end()` et pour le
  format de `enemy_intent`. Ce document est la référence pour les mécaniques
  d'archétype, les passifs de boss et la balance 2026.
