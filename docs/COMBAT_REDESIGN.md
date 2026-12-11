# Refonte du combat — decks de cartes ennemis, Riposte et rythme

Statut : implémenté dans `scripts/core/combat_state.gd`,
`scripts/core/effect_resolver.gd`, `scripts/core/model_instance.gd`,
`data/cards.json`, `data/enemies.json`, `docs/CARD_UPGRADES.json`,
`tests/test_combat.gd`, `tests/test_combat_redesign.gd` et
`tests/balance_report.gd`.
Les fichiers UI et map n'ont pas été modifiés : la section « Impact UI »
donne l'ordre d'appel exact et les champs à consommer.

## 1. Ancien système vs nouveau

| Sujet | Ancien | Nouveau |
|---|---|---|
| Ennemi | Une intention scriptée, une action par tour | Un deck réel de 12–20 cartes, main, pioche, défausse et Débit |
| Cartes ennemies | Actions/effets sans vraies cartes Modèle | 15 cartes Modèle, 63 Tactiques, 5 Améliorations dans `cards.json` |
| Table ennemie | Invocations conditionnelles cachées | Les cartes Modèle sont annoncées, posées, ciblables et attaquent au tour suivant |
| Résolution | `enemy_begin()` résolvait tout le plan d'un coup | `enemy_begin()` prépare, `enemy_card_next()` résout une carte à la fois |
| Lisibilité | Nom + texte d'une action | Plan complet + carte jouée + `PASSER/CONTINUER` entre chaque étape |
| Économie ennemie | Aucune | Débit qui monte tous les deux tours, plafonné par palier |
| Garde | Taunt + absorption de dégâts | Supprimé ; Riposte 2, sans taunt ni absorption |
| Combat de Modèles | Le joueur ne pouvait frapper que les Gardes | Ciblage libre ; les Modèles ennemis attaquent la table du joueur |
| Rythme | Attrition plate, combats trop longs/courts | Cibles par palier + horloge anti-interminable |

## 2. Règles du joueur (inchangées sur l'économie)

- GPU unique, progression 1→6, batterie 6 (7 en Dense), reset GOFAI à 3.
- Main de départ : 4 cartes + 1 pioche au tour 1.
- Un Modèle attaque une fois par tour ; il peut cibler librement un Modèle
  ennemi ou l'opérateur ennemi. Aucun taunt.
- Les Modèles posés ce tour ne peuvent pas attaquer.
- Étourdir un Modèle le prive de son prochain tour, puis le stun est consommé.

## 3. Deck ennemi réel

### 3.1 Cartes dans `data/cards.json`

Chaque carte ennemie est une vraie carte `family: "enemy"` :

```json
{
  "id": "enemy_sentinelle_model",
  "name": "Sentinelle du périmètre",
  "type": "model",
  "family": "enemy",
  "cost": { "resource": "gpu", "amount": 0 },
  "debit": 2,
  "kind": "summon",
  "attack": 1,
  "health": 5,
  "keywords": ["riposte"],
  "text": "Modèle 1/5. Riposte 2.",
  "effects": [],
  "rarity": "common"
}
```

- `debit` est le coût réel payé par l'ennemi. `cost` reste à 0 GPU : ces cartes
  ne sont jamais jouables par le joueur.
- `type` : `model`, `tactic` ou `upgrade`.
- `kind` : `summon`, `attack`, `defend`, `buff` ou `debuff` pour l'icône du plan.
- `signature: true` marque les cartes de boss.
- `stat_bonus` et `keywords` portent les Améliorations ennemies.
- Aucun nouvel asset : `ArtDB.card_art()` retombe sur les cadres/arts existants
  via `card_id`/`art_id`.

### 3.2 Composition du pool ennemi

- **15 cartes Modèle** : les 7 jetons existants (`enemy_drone`, `enemy_ver`,
  `enemy_ferme`, `enemy_sycophante`, `enemy_oracle`, `enemy_noyau`,
  `enemy_cerbere`) + 8 nouveaux Modèles (Modérateur, Militante, Agent, Banc
  d'évaluation, Gardien d'archive, Sentinelle, Expert, Golem).
- **5 Améliorations** : Blindage, Armement lourd, Protocole de riposte,
  Directive de servo, Essaim coordonné.
- **63 Tactiques** : les actions nommées existantes converties en cartes
  (Semonce, Marquage, Bannissement, Siphon, Audit, Directive 7, etc.).
- **200 cartes joueur conservées** ; les 83 cartes ennemies s'ajoutent au
  catalogue et restent exclues des récompenses (`RunState` filtre
  `family == "enemy"`).

### 3.3 Decks explicites

`data/enemies.json` contient un tableau `"deck"` de 12 à 20 IDs de cartes :

```json
"deck": [
  "enemy_cerbere", "enemy_cerbere", "enemy_sentinelle_model",
  "cerbere_morsure", "cerbere_aboiement", "cerbere_consigne",
  "enemy_upgrade_protocole", "cerbere_charge"
]
```

| Acte | Ennemi | Palier | PV | Deck | Modèles | Signatures | Débit |
|---|---|---|---|---|---|---|---|
| 1 | Drone de reconnaissance | tutoriel | 7 | 14 | 2 | — | 1/2 |
| 1 | Drone de la Fédération | normal | 44 | 15 | 6 | — | 2/4 |
| 1 | Le Modérateur | normal | 44 | 15 | 3 | — | 2/4 |
| 1 | Le Ver de Données | normal | 50 | 14 | 4 | — | 2/4 |
| 1 | La Débranchée | normal | 42 | 14 | 3 | — | 2/4 |
| 1 | Le Sycophante | boss | 92 | 16 | 5 | 2 | 3/5 |
| 2 | L'Agent Autonome | normal | 48 | 16 | 5 | 1 | 2/5 |
| 2 | Le Benchmarkeur | normal | 52 | 16 | 3 | 1 | 2/5 |
| 2 | La Ferme de Calcul | élite | 48 | 19 | 6 | 3 | 3/6 |
| 2 | L'Oracle | boss | 84 | 19 | 4 | 2 | 3/6 |
| 3 | Le Cerbère du Noyau | normal | 40 | 17 | 6 | 1 | 3/6 |
| 3 | L'Archive Vivante | normal | 30 | 18 | 5 | 2 | 3/6 |
| 3 | Petrikor | boss | 84 | 20 | 6 | 3 | 4/7 |

Le deck est mélangé avec le RNG seedé (le tutoriel `drone_premier` reste
ordonné). L'ennemi ouvre avec 3 à 5 cartes (`hand_size`), pioche 1 carte après
son tour, recycle sa défausse quand sa pioche est vide et ne subit pas la
pénalité d'épuisement du joueur.

### 3.4 Plan annoncé

À la fin de son tour, l'IA choisit 1 ou 2 cartes **distinctes** dans sa main
selon le Débit du tour suivant. Le plan est figé dans `enemy_intent` et reste
visible pendant tout le tour du joueur. L'IA évite de planifier un Modèle si la
table ennemie est pleine, et une Amélioration s'il n'y a aucun Modèle.

`enemy_intent` expose :

```gdscript
{
  "name": "Ventilateur + Décision",
  "kind": "summon",            # attaque > summon > debuff > defend > buff
  "text": "Modèle 2/3... Soigne 5 PV...",
  "effects": [ ... ],          # concaténation compatible avec l'ancien panneau
  "cards": [                   # 1 ou 2 cartes complètes, dans l'ordre de jeu
    {
      "id", "card_id", "name", "type", "kind", "cost", "debit",
      "text", "effects", "attack", "health", "keywords", "signature",
      "family", "art_id", "hand_uid"
    }
  ],
  "cards_count": 2,
  "types": ["model", "tactic"],
  "has_model": true,
  "model_count": 1,
  "flow": 4, "cost": 4, "remaining": 0,
  "turn": 3
}
```

`has_model`/`model_count` permettent à l'UI de dire « un Modèle arrive » sans
parser les effets. Chaque carte garde `type`, `attack`, `health` et `card_id`
pour l'affichage et l'art fallback.

## 4. API séquentielle exacte

L'UI ne doit plus appeler `enemy_begin()` puis directement
`enemy_attack_next()`. Séquence officielle :

```gdscript
combat.enemy_begin()                 # prépare le plan, ne résout AUCUNE carte
# afficher combat.enemy_intent, attendre PASSER/CONTINUER

while combat.enemy_card_next():
    # combat.last_played_card = la carte qui vient d'être résolue
    # afficher nom/type/coût/texte/art, attendre PASSER/CONTINUER
    pass

while combat.enemy_attack_next():
    # combat.last_hit = l'attaque d'un Modèle ennemi
    # afficher l'attaque, attendre PASSER/CONTINUER
    pass

combat.enemy_end()                   # pioche, annonce le plan suivant, tour joueur
```

Méthodes et champs :

- `enemy_begin()` : remet `last_played_card = {}`, `_enemy_plan_index = 0`,
  active les Modèles ennemis existants et annonce le plan. **Ne résout rien.**
- `enemy_card_next() -> bool` : résout exactement une carte. Retourne `true`
  tant qu'une carte a été traitée, `false` quand le plan est épuisé.
- `last_played_card` : carte résolue, avec au minimum
  `id`, `card_id`, `name`, `type`, `kind`, `cost`, `text`, `effects`,
  `family`, `art_id` ; pour un Modèle aussi `attack`, `health`, `keywords`.
  Contient `index` et `cards_total`.
- `enemy_cards_total()`, `enemy_cards_remaining()`,
  `enemy_cards_resolved()` : progression du plan.
- `enemy_attack_next() -> bool` : une attaque de Modèle ennemi à la fois,
  `last_hit` contient `attacker`, `target`, `damage`, `retaliation`, `riposte`.
- `enemy_end()` : pioche 1, incrémente le tour ennemi, calcule le plan suivant,
  puis `start_player_turn()`.
- `enemy_turn()` : raccourci automatique (utilisé par `end_player_turn()`, le
  bot de balance et les tests) qui enchaîne `enemy_begin()` →
  toutes les `enemy_card_next()` → toutes les `enemy_attack_next()` →
  `enemy_end()`.

Les anciennes méthodes existent toujours. `enemy_begin()` change de sémantique
(préparation au lieu de résolution totale) : l'UI actuelle doit être adaptée à
la boucle ci-dessus. `enemy_turn()` reste le point d'entrée « tout résoudre »
pour les appelants non interactifs.

## 5. Exemple de tour avec un Modèle

Tour 3 contre Petrikor, plan annoncé pendant le tour du joueur :

```text
Plan adverse : Ventilateur + Décision       Débit 5/7      Coût 4
  Ventilateur (3 Débit) : Modèle 2/3. Turbine de refroidissement.
  Décision    (1 Débit) : Soigne 5 PV.
```

1. Le joueur lit les deux cartes et peut tuer les Modèles existants, garder du
   Bouclier ou jouer Contradiction pour annuler la dernière carte.
2. Il clique `CONTINUER` : `enemy_card_next()` pose le Ventilateur sur la table
   ennemie. Le Modèle est visible, ciblable, mais `can_attack == false`.
3. Nouveau `CONTINUER` : `enemy_card_next()` résout Décision et soigne
   l'opérateur ennemi.
4. `enemy_card_next()` renvoie `false`. L'UI passe aux attaques :
   les Modèles ennemis déjà présents attaquent via `enemy_attack_next()`.
5. `enemy_end()` : l'ennemi pioche, annonce le prochain plan et le tour joueur
   revient. Le Ventilateur pourra attaquer au tour ennemi suivant.

Le premier tour du Drone de la Fédération est encore plus lisible : le plan
annonce `Drone de la Fédération` (Modèle 1/2, 2 Débit), la carte est révélée,
puis le Drone est posé et attend un tour avant d'attaquer.

## 6. Cartes ajoutées / modifiées

- 7 anciens jetons ennemis deviennent de vraies cartes Modèle avec `debit`,
  `kind: "summon"` et texte « Modèle X/Y ».
- 8 nouveaux Modèles :
  - Modérateur de conformité 2/4, 3 Débit, étourdit un Modèle.
  - Militante débranchée 3/3, 3 Débit, 2 dégâts à un Modèle.
  - Agent d'exécution 3/4, 4 Débit, 2 Bouclier.
  - Banc d'évaluation 2/4, 3 Débit, pioche 1.
  - Gardien d'archive 2/5, 4 Débit, soigne 2.
  - Sentinelle du périmètre 1/5, 2 Débit, Riposte 2.
  - Expert routé 2/2, 1 Débit.
  - Golem de serving 4/6, 5 Débit, 2 Bouclier.
- 5 Améliorations : Blindage (+3 VIE), Armement lourd (+2 ATQ), Protocole de
  riposte (+2 VIE, Riposte 2), Directive de servo (+1/+2), Essaim coordonné
  (+1/+1).
- 63 Tactiques : toutes les actions nommées existantes sont devenues des cartes
  (`federation_semonce`, `moderateur_sanction`, `noyau_directive`, etc.),
  avec `signature: true` pour les cartes de boss.
- Les actions de `data/enemies.json` restent comme overrides de mise à l'échelle
  précoce (`main.gd`) ; le deck réel est la liste `"deck"`.

## 7. Riposte (remplace Garde)

- Un Modèle avec `riposte` inflige **2 dégâts supplémentaires** lorsqu'il est
  attaqué par un Modèle. Il riposte même s'il meurt dans l'échange.
- Riposte ne s'applique pas aux Tactiques ni aux dégâts directs à l'opérateur.
- Aucun Modèle ne force le ciblage. `enemy_guards()` est conservé pour l'UI et
  renvoie toujours `[]`.
- 39 cartes joueur/utilisateurs de l'ancien mot-clé sont passées à Riposte 2 ;
  `Garde` n'existe plus dans les données, les modèles, la résolution ou les
  statuts. Les anciens IDs restent des aliases de sauvegarde.

## 8. Balance finale

Sonde : bot glouton déterministe, 8 seeds par cellule, decks de départ améliorés
selon l'acte (acte I base, acte II 10 améliorations, acte III 20), 50 PV joueur.
`make balance` : 416 combats, aucun échec. Cibles : tutoriel 2–4, normal 5–9,
élite 7–11, boss 10–16, plafond 20.

| Acte | Ennemi | Palier | PV | Dense | MoE | Latent | GOFAI | Moy. | Victoires |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Drone de la Fédération | normal | 44 | 7.9 | 7.4 | 8.1 | 7.6 | 7.8 | 32/32 |
| 1 | Le Modérateur | normal | 44 | 8.0 | 8.0 | 9.0 | 8.4 | 8.3 | 32/32 |
| 1 | Le Ver de Données | normal | 50 | 7.9 | 7.4 | 8.9 | 8.0 | 8.1 | 32/32 |
| 1 | La Débranchée | normal | 42 | 8.0 | 7.1 | 8.6 | 8.9 | 8.2 | 32/32 |
| 1 | Le Sycophante | boss | 92 | 13.1 | 12.0 | 13.9 | 12.4 | 12.8 | 32/32 |
| 2 | L'Agent Autonome | normal | 48 | 7.6 | 6.4 | 7.8 | 7.9 | 7.4 | 32/32 |
| 2 | Le Benchmarkeur | normal | 52 | 7.0 | 6.9 | 7.8 | 8.2 | 7.5 | 32/32 |
| 2 | La Ferme de Calcul | élite | 48 | 8.6 | 7.4 | 9.1 | 11.0 | 9.0 | 32/32 |
| 2 | L'Oracle | boss | 84 | 10.9 | 10.0 | 11.4 | 10.8 | 10.8 | 32/32 |
| 3 | Le Cerbère du Noyau | normal | 40 | 7.2 | 6.8 | 8.1 | 8.4 | 7.6 | 32/32 |
| 3 | L'Archive Vivante | normal | 30 | 7.1 | 5.9 | 7.6 | 8.9 | 7.4 | 32/32 |
| 3 | Petrikor | boss | 84 | 13.0 | 12.4 | 13.6 | 14.1 | 13.3 | 31/32 |

- Premier combat : 3.0–3.6 tours.
- Normaux : 5.9–9.0 tours.
- Élite : 7.4–11.0 tours.
- Boss : 10.0–13.9 tours.
- Maximum moyen observé : **15 tours** (Petrikor), plafond OK.
- 4 familles viables ; les PV des normaux d'acte III sont bas car leurs decks
  contiennent des Modèles défensifs, des soins et des Ripostes.

## 9. Tests

- `tests/test_combat_redesign.gd` couvre :
  - 12–20 cartes par deck, toutes les cartes existent et sont `family=enemy` ;
  - présence de cartes Modèle dans chaque deck ;
  - plan annoncé avec `has_model`, `model_count`, `type` ;
  - `enemy_begin()` ne résout rien, `enemy_card_next()` résout une seule carte ;
  - `last_played_card` expose id/name/type/coût/texte/effets/card_id/art_id ;
  - Modèle posé sur la table ennemie, invocation différée, ciblable par le
    joueur, attaque au tour suivant ;
  - Amélioration ennemie attachée et stats augmentées ;
  - signatures de boss, ciblage relatif à la source, Riposte, stun, horloge
    anti-interminable, déterminisme.
- `make test` : **1678 vérifications, 0 échec**.
- `make text` : **0 erreur, 0 avertissement** (770 chaînes auditées).
- `make smoke` : OK, 283 cartes rendues, combat et run automatique.
- `make balance` : OK, table ci-dessus.

## 10. Impact UI restant

### Séquence à implémenter

Remplacer la boucle actuelle de `combat_view.gd` (`enemy_begin()` puis
`enemy_attack_next()`) par :

```gdscript
combat.enemy_begin()
# afficher le plan, attendre PASSER/CONTINUER
while combat.enemy_card_next():
    # afficher combat.last_played_card
    # attendre PASSER/CONTINUER
while combat.enemy_attack_next():
    # afficher combat.last_hit
    # attendre PASSER/CONTINUER
combat.enemy_end()
```

- `enemy_begin()` ne produit plus d'effet de carte : ne pas diffuser l'état
  comme si les cartes étaient déjà jouées.
- Chaque `enemy_card_next()` émet `changed` et renseigne `last_played_card`.
- Les cartes Modèle doivent être révélées comme les autres, puis la table
  ennemie doit être reconstruite (`enemy_board`).
- Les attaques restent séparées : `enemy_attack_next()` puis `enemy_end()`.

### Champs à consommer

- Plan : `enemy_intent["cards"]`, `types`, `has_model`, `model_count`, `flow`,
  `cost`, `remaining`.
- Carte jouée : `last_played_card` (`type`, `card_id`, `art_id`, `name`,
  `cost`, `text`, `attack`, `health`, `keywords`).
- Attaque : `last_hit` (`attacker`, `target`, `damage`, `retaliation`,
  `riposte`).
- Progression : `enemy_cards_total()`, `enemy_cards_remaining()`,
  `enemy_cards_resolved()`.
- État ennemi : `enemy["hand"]`, `enemy["draw_pile"]`, `enemy["discard"]`,
  `enemy["last_played"]`, `enemy["played_total"]`.
- `enemy_guards()` renvoie `[]` ; l'opérateur est toujours ciblable.
- `_player_guard()` n'est plus un taunt mais l'aperçu de la cible du prochain
  Modèle ennemi.

### Fichiers UI à adapter

- `scripts/ui/combat_view.gd` :
  - `_on_end_turn()` / boucle ennemie : ajouter la boucle `enemy_card_next()` et
    les pauses `PASSER/CONTINUER` avant chaque carte et avant chaque attaque.
  - Panneau d'intention : afficher les 1–2 cartes de `enemy_intent["cards"]`,
    avec type, coût en Débit, ATQ/VIE pour les Modèles, badge « Modèle ».
  - `_snapshot_state()` : clé `garde` → `riposte`, ajouter `stunned`.
  - `_attack_enemy_model()` / `_auto_attack_end_of_turn()` : suffixe Riposte,
    ciblage libre.
  - Supprimer le message/badge Garde.
- `scripts/ui/card_view.gd` : `GARDE` → `RIPOSTE`, afficher Riposte/Étourdi.
- `scripts/ui/rules_view.gd` : textes Garde et ancienne résolution à réécrire.
- `scripts/main.gd` : aucun changement obligatoire ; `enemy_turn()` reste
  disponible pour les appels non interactifs.

## 11. Compatibilité et limites

- `enemy_intent` reste compatible (`name`, `kind`, `text`, `effects`, `cards`,
  `flow`, `cost`) ; les nouveaux champs sont additifs.
- `enemy["deck"]` est le deck complet ; `enemy["draw_pile"]` la pioche restante.
- Les anciens IDs `*_garde_*` restent des aliases de sauvegarde ; l'id interne
  `chien_garde` reste pour le portrait `ArtDB`. Aucune mécanique Garde.
- `enemy_turn()` résout tout le plan pour le bot et les tests non interactifs ;
  l'UI doit utiliser l'API séquentielle.
- Le bot de balance est glouton : il surestime parfois les archétypes défensifs
  et sous-utilise le passif Latent. Les chiffres servent de garde-fou de rythme.
