# Refonte du combat — cartes ennemies, Riposte et rythme

Statut : implémenté dans `scripts/core/combat_state.gd`, `effect_resolver.gd`,
`model_instance.gd`, `data/cards.json`, `data/enemies.json`,
`docs/CARD_UPGRADES.json`, `tests/test_combat.gd`,
`tests/test_combat_redesign.gd` et `tests/balance_report.gd`.
Les fichiers UI n'ont pas été modifiés : la section « Impact UI » liste
précisément ce qu'il reste à adapter.

## 1. Ancien système vs nouveau

| Sujet | Ancien | Nouveau |
|---|---|---|
| Ennemi | Une « intention » scriptée, répétée en boucle | Un deck, une main, un Débit, une pioche et une défausse |
| Cartes ennemies | 1 action par tour, souvent sans ciblage réel | 1 à 2 cartes distinctes par tour, annoncées avant le tour du joueur |
| Économie ennemie | Aucune | Débit qui monte tous les deux tours, plafonné par palier |
| Lisibilité | Nom + texte d'une action | Plan complet : cartes, coûts, Débit disponible, effets |
| Réponse du joueur | Attendre et subir | Lire le plan, tuer les Modèles, shield, burst, ou annuler une carte |
| Garde | Taunt + absorption de dégâts directs | Supprimé ; remplacé par Riposte 2, qui ne force aucun ciblage |
| Combat de Modèles | Le joueur ne pouvait frapper que les Gardes | Ciblage libre ; les Modèles ennemis attaquent la table du joueur |
| Rythme | Attrition plate, combats parfois très longs | Pics de tension, cibles de tours par palier, horloge anti-interminable |
| Premier combat | 3-4 tours mais sans vraie décision | 3-4 tours, deck tutoriel ordonné, une carte par tour |

## 2. Règles du nouveau combat

### 2.1 Tour du joueur (inchangé sur l'économie)

- GPU unique, progression 1→6, batterie 6 (7 en Dense), reset GOFAI à 3.
- Main de départ : 4 cartes + 1 pioche au tour 1.
- Un Modèle attaque une fois par tour ; il peut cibler librement un Modèle
  ennemi ou l'opérateur ennemi. Aucun taunt.
- Les Modèles posés ce tour ne peuvent pas attaquer (sauf carte le permettant).
- Étourdir un Modèle le prive de son prochain tour, puis le stun est consommé.

### 2.2 Tour de l'ennemi

L'ennemi est un vrai joueur de cartes :

1. **Deck** : construit depuis `data/enemies.json`. Chaque action est une carte
   avec `id`, `name`, `kind`, `cost`, `copies`, `text`, `effects` et
   éventuellement `signature: true`.
2. **Main** : main d'ouverture de 3 à 5 cartes selon l'ennemi, limite 7.
3. **Débit** : budget par tour. Il augmente de 1 tous les deux tours :
   `flow + (tour_ennemi - 1) / 2`, plafonné par `flow_cap`.
4. **Plan annoncé** : à la fin du tour ennemi, l'IA choisit 1 ou 2 cartes
   **distinctes** dans sa main, dans la limite du Débit du tour suivant. Le plan
   est stocké dans `enemy_intent` et reste visible pendant tout le tour du
   joueur. Il n'est pas re-tiré au moment de la résolution.
5. **Résolution** : à la fin du tour du joueur, `enemy_begin()` dépense le
   Débit, résout les cartes du plan, puis les Modèles ennemis attaquent.
6. **Pioche** : l'ennemi pioche 1 carte après son tour, puis annonce le plan
   suivant. Quand sa pioche est vide, sa défausse est recyclée (sans pénalité).

Une carte ennemie ciblant `enemy_model` blesse la table **du joueur** : les
cibles sont relatives à la source. C'est le correctif majeur de
`EffectResolver` ; auparavant plusieurs actions ennemies se blessaient elles-mêmes.

### 2.3 Riposte (remplace Garde)

- Un Modèle avec `riposte` inflige **2 dégâts supplémentaires** lorsqu'il est
  attaqué par un Modèle. Il riposte même s'il meurt dans l'échange.
- Riposte ne s'applique pas aux cartes Tactique ni aux dégâts directs à
  l'opérateur : il n'y a plus d'absorption automatique des dégâts.
- Aucun Modèle ne force le ciblage. `enemy_guards()` est conservé pour l'UI et
  renvoie toujours `[]`.

### 2.4 Horloge anti-interminable

À partir du tour 16, le nœud surchauffe au début de chaque tour du joueur :
les deux opérateurs perdent un pourcentage croissant de leur intégrité
maximale, en ignorant le Bouclier (`10 %`, puis `20 %`, `30 %`, …).
Cela garantit qu'aucun combat ne s'éternise ; le plus long combat moyen mesuré
par la sonde est de 15 tours.

## 3. Structure de données ennemie

### 3.1 Carte d'action ennemie (`data/enemies.json`)

```json
{
  "id": "noyau_audit",
  "name": "Audit",
  "kind": "attack",
  "cost": 2,
  "copies": 3,
  "signature": false,
  "text": "Inflige 7 dégâts à l'Auditeur.",
  "effects": [{ "op": "damage", "amount": 7, "target": "player" }]
}
```

- `cost` est payé en **Débit**, pas en GPU.
- `copies` construit le deck (2 par défaut).
- `signature: true` marque les cartes de boss ; l'IA leur donne un léger bonus
  de priorité, et elles sont mises en avant dans le plan.
- Les conditions disponibles incluent `own_models_at_most`,
  `own_models_at_least`, `player_models_at_least`, `player_models_at_most`,
  `hand_at_least`, `player_hand_at_least`.

### 3.2 État `enemy`

```gdscript
enemy = {
  "id", "name", "hp", "max_hp", "shield",
  "deck",        # deck complet (liste de cartes, doublons inclus)
  "draw_pile",   # pioche restante
  "hand",        # main courante
  "discard",     # défausse
  "flow",        # Débit du tour en cours / annoncé
  "flow_cap",
  "flow_next",   # Débit du prochain tour ennemi
  "turns_taken",
  "played_total",
  "last_played", # cartes réellement résolues au dernier tour
  "intent_index", "ordered"
}
```

`enemy["deck"]` reste le deck complet pour l'UI ; utiliser
`enemy_draw_pile_size()` pour le nombre de cartes restantes.

### 3.3 Plan annoncé `enemy_intent`

```gdscript
enemy_intent = {
  "name": "Audit + Pare-feu",
  "kind": "attack",             # attaque > summon > debuff > defend > buff
  "text": "Inflige 7 dégâts ... Inflige 4 dégâts ...",
  "effects": [ ... ],           # concaténation, compatible avec l'UI actuelle
  "cards": [                    # 1 ou 2 cartes complètes
    { "id", "name", "kind", "cost", "signature", "text", "effects", "hand_uid" }
  ],
  "cards_count": 2,
  "flow": 4, "cost": 4, "remaining": 0,
  "turn": 3
}
```

- `enemy_intent["cards"]` est la structure à afficher pour lire les cartes.
- `enemy_intent["effects"]` reste disponible pour l'ancien panneau d'intention
  et pour `_effects_have_op`.
- `cancel_enemy_plan(1)` retire la dernière carte du plan ; la carte annulée
  reste dans la main ennemie et pourra revenir au tour suivant.

### 3.4 Exemple de tour lisible

Tour 3 contre le Drone de la Fédération :

```text
Plan adverse : Semonce + Marquage      Débit 3/4      Coût 3
  Semonce  (1 Débit) : 2 dégâts à l'Auditeur.
  Marquage (2 Débit) : 2 dégâts à tous vos Modèles.
```

Le joueur peut tuer le Drone, garder du Bouclier, ou jouer une carte qui
annule la seconde carte. S'il termine son tour, l'ennemi paie 3 Débit, résout
Semonce puis Marquage, puis son Drone attaque (1 dégât). Il pioche ensuite et
annonce le tour suivant.

## 4. Roster ennemi

Tous les ennemis existants (12 + le tutoriel) ont un deck. `flow` est le Débit
du tour 1, `cap` le plafond.

| Acte | Ennemi | Palier | PV | Débit | Cap | Deck | Signatures |
|---|---|---|---|---|---|---|---|
| 1 | Drone de reconnaissance | tutoriel | 7 | 1 | 2 | 6 | — |
| 1 | Drone de la Fédération | normal | 44 | 2 | 4 | 9 | — |
| 1 | Le Modérateur | normal | 48 | 2 | 4 | 11 | — |
| 1 | Le Ver de Données | normal | 50 | 2 | 4 | 11 | — |
| 1 | La Débranchée | normal | 42 | 2 | 4 | 10 | — |
| 1 | Le Sycophante | boss | 92 | 3 | 5 | 11 | Éloge empoisonnée, Confession guidée |
| 2 | L'Agent Autonome | normal | 48 | 2 | 5 | 12 | Exécution parallèle |
| 2 | Le Benchmarkeur | normal | 52 | 2 | 5 | 12 | Score final |
| 2 | La Ferme de Calcul | élite | 42 | 3 | 6 | 12 | Surchauffe des cuves, Battement industriel |
| 2 | L'Oracle | boss | 82 | 3 | 6 | 11 | Prédiction parfaite, Boucle de rétroaction |
| 3 | Le Cerbère du Noyau | normal | 40 | 3 | 6 | 10 | Charge du périmètre |
| 3 | L'Archive Vivante | normal | 40 | 3 | 6 | 11 | Rature, Copie conforme |
| 3 | Petrikor | boss | 84 | 4 | 7 | 14 | Directive 7, Bascule, Protocole de continuité |

Les PV des normaux d'acte III sont volontairement bas : leur difficulté vient
des cartes (Riposte, Bouclier, soins, invocations), pas d'une barre de PV
interminable. Les boss ont des decks plus gros et un Débit supérieur.

Identités de jeu perceptibles :

- **Dense / industriel** : Drone de la Fédération, Ferme de Calcul, Cerbère,
  Petrikor — corps, Bouclier, Riposte, invocations et grosses cartes de dégâts.
- **MoE / largeur** : Agent Autonome, Benchmarkeur, Oracle — outils variés,
  invocations, pioche et cartes à effets multiples.
- **Latent / conversion** : Ver de Données, Archive Vivante — soins, Siphon,
  régénération et temporisation.
- **GOFAI / contrôle** : Modérateur, Sycophante — stun, défausse, plans et
  signatures ; le joueur GOFAI répond avec Contradiction.

## 5. Suppression de Garde et rework

- **Mécanique supprimée** : le taunt (« doit être attaqué en premier ») et
  l'absorption de 2 dégâts directs par Garde vivant (max 4) ont disparu de
  `CombatState`, `EffectResolver`, `ModelInstance`, du glossaire et des tests.
- **39 cartes** portaient le mot-clé : 28 Modèles joueur, 10 Améliorations et
  1 jeton ennemi. Elles ont toutes été converties en **Riposte 2** (texte,
  mot-clé et définitions d'amélioration cohérentes).
- Cartes renommées :
  - `gofai_upgrade_garde_statique` → `gofai_upgrade_protocole_statique`
    (« Protocole statique »)
  - `gofai_upgrade_contrat_de_garde` → `gofai_upgrade_contrat_de_riposte`
    (« Contrat de riposte »)
  - `enemy_garde` → `enemy_cerbere` (« Cerbère de ronde »)
- Les anciens IDs restent chargeables via `legacy` (tableau accepté par
  `CardDB`) et `canonical_id`. Les sauvegardes existantes ne perdent pas leurs
  cartes.
- L'id interne de l'ennemi `chien_garde` est conservé **uniquement** pour le
  mapping de portrait `ArtDB` (fichier UI hors périmètre) ; son nom affiché est
  « Le Cerbère du Noyau » et aucune de ses actions ne mentionne Garde.
- **Contradiction** (GOFAI, 1 GPU) devient la réponse explicite au plan :
  « Annule la dernière carte du plan ennemi. Gagnez 2 Bouclier. » Son
  amélioration annule une carte, pioche 1 et gagne 3 Bouclier.
- Le mot-clé `garde` n'existe plus dans les données, les modèles, la résolution
  ni les statuts. Le test `Refonte : données assainies` vérifie qu'aucun nom,
  texte ou mot-clé de carte / action ennemie ne le contient.

## 6. Impact UI (fichiers non modifiés)

### `scripts/ui/combat_view.gd`

Repères actuels (les lignes bougent avec les autres agents ; se fier aux
symboles) :

- **`_board_side_label("VOTRE TABLE", ...)`** et le tooltip d'Intégrité :
  remplacer « la Garde protège l'opérateur » par « Riposte 2 : +2 dégâts en
  retour quand ce Modèle est attaqué ».
- **`_snapshot_state()`** (clés `garde`, lignes ~893-915) : remplacer la clé
  `garde` par `riposte` et enregistrer aussi `stunned`. Le suffixe de diff
  « (Garde) » devient « (Riposte 2) ».
- **`_attack_enemy_model()`** et `_auto_attack_end_of_turn()` : remplacer
  `guard_mark`/`has_keyword("garde")` par `riposte_mark`/`riposte`.
- **`_selection_hint()` / message « Un Modèle adverse possède Garde »** :
  supprimer ce bloc ; l'opérateur est toujours ciblable. Ajouter un
  avertissement « Riposte 2 » sur les Modèles qui le portent.
- **`_player_guard()`** : n'est plus un taunt mais un aperçu de la cible du
  prochain Modèle ennemi. Renommer les variables locales (`guard_rect`,
  `player_guard`) en `target_rect`, `preview_target`.
- **Panneau d'intention** (`_intent_inline`, `_reveal_enemy_action`, lignes
  ~726-735 et ~946-964) : afficher `combat.enemy_intent["cards"]` (1 ou 2
  mini-cartes) avec nom, coût en Débit, type et texte. Afficher aussi `flow`,
  `cost` et `remaining`, par exemple « Débit 3/4 · Coût 3 ». Les champs
  `name`/`text` restent un résumé compatible pour l'ancien panneau.
- **`_on_end_turn()` / `_reveal_enemy_action`** : `enemy_begin()` résout les
  deux cartes du plan d'un coup. Pour une animation carte par carte, révéler
  d'abord `enemy_intent["cards"]`, puis appeler `enemy_begin()` ; une API
  séquentielle pourra être ajoutée plus tard sans changer le moteur.
- **`_auto_attack_end_of_turn`** : `enemy_guards()` renvoie toujours `[]` ;
  choisir une cible réelle (Modèle le plus menaçant ou opérateur) au lieu de
  « premier Modèle ». Tenir compte de Riposte dans l'aperçu de dégâts.
- **Badge de statut de l'opérateur** (`guard_count`, « GARDE −X ») : supprimer
  l'absorption ; éventuellement afficher « RIPOSTE 2 » par Modèle.
- **Bouton CIBLER L'OPÉRATEUR** : disponible dès que
  `enemy_guards().is_empty()` (toujours vrai), donc plus aucune restriction.

### `scripts/ui/card_view.gd`

- **`_status_color()` / `_status_tip()`** : remplacer l'entrée `GARDE` par
  `RIPOSTE` (« +2 dégâts en retour quand attaqué »).
- **`_refresh_statuses()`** : `model.has_keyword("garde")` →
  `model.has_keyword("riposte")`.
- **`show_model()`** : afficher `Riposte` dans la liste des mots-clés du
  Modèle (et `Étourdi` si `model.stunned`).

### `scripts/ui/rules_view.gd`

- **Bloc « AMÉLIORATION »** : remplacer « +ATQ, +VIE, Garde… » par
  « +ATQ, +VIE, Riposte… ».
- **Bloc « Les Modèles adverses dotés de Garde… »** : réécrire : les Modèles
  ennemis attaquent la table du joueur ; pas de taunt ; les Modèles peuvent
  cibler librement ; Riposte 2 ; le plan adverse et le Débit sont annoncés.

### `scripts/ui/glossary.gd`

Déjà mis à jour dans le périmètre core : `Riposte`, `Débit`, `Plan adverse`
remplacent `Garde`. L'UI n'a rien à faire si elle utilise `Glossary`.

### `scripts/main.gd`

Aucun changement obligatoire : l'API `enemy_intent`, `enemy_turn`,
`enemy_begin`, `enemy_attack_next` et `enemy_end` est conservée. Les champs
supplémentaires sont additifs.

## 7. Balance

Sonde : bot glouton déterministe, 8 seeds par cellule, decks de départ
améliorés selon l'acte (acte I base, acte II 10 améliorations, acte III 20),
50 PV joueur, 25 s/tour estimées. `make balance` (aucun échec, 416 combats).

| Acte | Ennemi | Palier | PV | Dense | MoE | Latent | GOFAI | Moy. | Victoires |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Drone de la Fédération | normal | 44 | 7.8 | 6.8 | 7.6 | 8.0 | 7.5 | 32/32 |
| 1 | Le Modérateur | normal | 48 | 7.5 | 7.0 | 8.4 | 7.5 | 7.6 | 32/32 |
| 1 | Le Ver de Données | normal | 50 | 8.1 | 7.2 | 8.1 | 7.8 | 7.8 | 32/32 |
| 1 | La Débranchée | normal | 42 | 7.1 | 7.0 | 8.2 | 7.2 | 7.4 | 32/32 |
| 1 | Le Sycophante | boss | 92 | 12.5 | 11.2 | 13.2 | 11.4 | 12.1 | 32/32 |
| 2 | L'Agent Autonome | normal | 48 | 7.4 | 6.4 | 8.4 | 8.1 | 7.6 | 32/32 |
| 2 | Le Benchmarkeur | normal | 52 | 7.1 | 6.6 | 7.9 | 7.5 | 7.3 | 32/32 |
| 2 | La Ferme de Calcul | élite | 42 | 9.6 | 7.5 | 9.1 | 9.8 | 9.0 | 32/32 |
| 2 | L'Oracle | boss | 82 | 14.8 | 11.9 | 14.9 | 14.1 | 13.9 | 26/32 |
| 3 | Le Cerbère du Noyau | normal | 40 | 7.5 | 6.8 | 8.4 | 8.2 | 7.7 | 32/32 |
| 3 | L'Archive Vivante | normal | 40 | 8.2 | 6.5 | 8.8 | 8.4 | 8.0 | 32/32 |
| 3 | Petrikor | boss | 84 | 12.9 | 11.2 | 14.2 | 14.8 | 13.3 | 30/32 |

Synthèse acte × famille :

| Acte | Famille | Victoires | Tours | PV restants |
|---|---|---|---|---|
| 1 | Dense | 100 % | 8.6 | 35.1 |
| 1 | MoE | 100 % | 7.8 | 34.1 |
| 1 | Latent | 100 % | 9.1 | 36.0 |
| 1 | GOFAI | 100 % | 8.4 | 34.9 |
| 2 | Dense | 88 % | 9.7 | 29.8 |
| 2 | MoE | 100 % | 8.1 | 29.7 |
| 2 | Latent | 100 % | 10.1 | 28.7 |
| 2 | GOFAI | 94 % | 9.9 | 28.2 |
| 3 | Dense | 92 % | 9.5 | 28.0 |
| 3 | MoE | 100 % | 8.2 | 26.0 |
| 3 | Latent | 100 % | 10.5 | 25.2 |
| 3 | GOFAI | 100 % | 10.5 | 23.0 |

Premier combat (drone de reconnaissance) : 3.0-3.6 tours selon la famille,
cible 2-4, OK.

Lecture :

- Les normaux tournent autour de **7-8 tours** en moyenne (quelques cellules
  Latent/GOFAI à 8.1-8.8, soit +1 tour maximum : la moyenne reste dans la cible
  4-8 et le bot glouton est volontairement peu optimal).
- Les élites sont à **7.5-9.8**, cible 6-10.
- Les boss sont à **11.2-14.8**, cible 9-15.
- Maximum moyen observé : **15 tours** (Oracle), donc sous le plafond 18-20.
- Les PV restants en acte II-III (23-30) créent des pics de tension ; les
  premiers normaux restent plus indulgents (apprentissage).

## 8. Tests

- `make test` : **594 vérifications, 0 échec**.
- `make text` : **0 erreur, 0 avertissement**.
- `make smoke` : OK (207 cartes rendues, combat et run automatique).
- `make balance` : OK (table ci-dessus).

Nouveaux tests (`tests/test_combat_redesign.gd`) :

- absence de l'ancien mot-clé dans les cartes/actions ;
- deck, main, Débit et plan annoncé ;
- 1-2 cartes jouées, identiques au plan ;
- signatures de boss jouées ;
- ciblage relatif à la source (dégâts aux Modèles du joueur, buffs alliés,
  défausse du joueur) ;
- Modèles ennemis qui attaquent la table et Riposte ;
- invocation sans attaque immédiate ;
- annulation de plan par Contradiction ;
- absence d'absorption automatique, stun qui dure un tour ;
- déterminisme, Débit du tutoriel et du boss final ;
- horloge anti-interminable (combat bloqué terminé en ≤ 20 tours).

## 9. Compatibilité et limites

- Sauvegardes : les anciens IDs de cartes sont résolus par `legacy`
  (`CardDB` accepte maintenant une liste d'aliases). Le starter GOFAI utilise
  `gofai_upgrade_protocole_statique`.
- L'id interne `chien_garde` et les aliases `*_garde_*` restent des chaînes de
  compatibilité, pas des mécaniques. L'UI peut les ignorer.
- L'UI actuelle affiche le plan comme une seule carte résumée et résout les
  deux cartes d'un coup. La structure `enemy_intent["cards"]` est prête pour un
  affichage à deux cartes et une animation séquentielle.
- Le bot de balance est glouton : il surestime parfois les archétypes
  défensifs et sous-utilise le passif Latent. Les chiffres servent de garde-fou
  de rythme, pas de prédiction exacte du winrate humain.
