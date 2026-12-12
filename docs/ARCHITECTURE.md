# PETRIKOR - Architecture

## 1. Vue d'ensemble

| Élément | Choix |
|---|---|
| Moteur | **Godot 4.7.2** (MIT), rendu 2D `gl_compatibility` |
| Langage | GDScript uniquement |
| Données | JSON dans `data/` |
| Addon | **godot-ai** (`addons/godot_ai`, MIT) : MCP + 46 outils d'édition pour les clients IA |
| Cadres de cartes | extraits de `Images/basecard/` par `tools/extract_frames.py` |
| Illustrations | générées par AGY (`tools/generate_assets.sh`) |
| Tests | runner headless + audit de mise en page + audit de texte + captures |

## 2. Arborescence

```
petrikor/
  project.godot
  addons/godot_ai/            # plugin activé (éditeur)
  scenes/Main.tscn
  scripts/
    main.gd                   # coquille : run, écrans, histoire
    core/
      glossary.gd             # définitions partagées
      game_rng.gd             # PRNG déterministe
      card_db.gd              # chargement + validation des 3 types
      card_instance.gd
      model_instance.gd       # créature : ATQ/VIE, upgrades
      effect_resolver.gd      # 15 primitives d'effet
      combat_state.gd         # table, tours, attaques, ennemis
      content_db.gd           # ennemis, événements, histoire
      run_state.gd            # collection, deck 20, parcours, upgrades, sauvegarde
      map_generator.gd        # parcours 10 couches, carte d'expédition large
    ui/
      ui_theme.gd             # jetons, polices, widgets
      card_view.gd            # carte avec cadre + régions mesurées, halo d'upgrade
      combat_view.gd          # table de jeu, ciblage, modal, journal
      deck_builder_view.gd    # collection → deck de 20
      forge_view.gd           # sélecteur d'amélioration
      map_view.gd             # parcours illustré, caméra et personnage animé
      story_view.gd           # dialogues scénarisés
      tutorial_overlay.gd     # visite guidée
      rules_view.gd           # règles + glossaire
      menu_view.gd, reward_view.gd, deck_view.gd, shop_view.gd,
      rest_view.gd, dialogue_view.gd, ending_view.gd
  assets/
    cards/                    # 15 cadres PNG transparents
    sfx/                      # effets sonores originaux (générés)
    persona/                  # 16 frames du personnage, extraites de persona.png
    menu/                     # plaque de titre, bannière, cadran extraits du kit fourni
    gen/                      # fonds, plaques, portraits
    fonts/                    # Lato + JetBrains Mono (OFL)
  tools/
    extract_frames.py         # découpe des planches fournies
    generate_assets.sh        # génération AGY
  data/
    cards.json                # 207 cartes (200 jouables + 7 jetons)
    enemies.json              # 12 ennemis
    events.json               # 14 événements
    story.json                # prologue, interludes, beats, fins
```

## 3. Modèle de données

### Carte
```json
{
  "id": "dense_model_kren_8_4_36b_a4b",
  "name": "Kren 8.4 36B A4B",
  "type": "model",            // model | upgrade | tactic
  "family": "dense",          // dense | moe | latent | gofai | neutral | enemy
  "rarity": "rare",
  "cost": { "resource": "gpu", "amount": 3 },
  "attack": 6,
  "health": 6,
  "keywords": ["riposte"],
  "effects": [],              // à l'arrivée
  "text": "..."
}
```
- **upgrade** : `stat_bonus: {attack, health}`, `keywords`, `effects` (à l'attache).
- **tactic** : `effects` obligatoires.

### Effets
`damage`, `damage_all`, `damage_all_enemy_models`, `damage_random_enemy_model`, `heal`, `shield`, `draw`, `resource`, `buff`, `destroy`, `stun`, `summon`, `add_card`, `discard`, `max_hp`, `if`, `repeat`.

Cibles : `operator`, `enemy_model`, `random_enemy_model`, `enemy_model_or_operator`, `any_model`, `all_enemy_models`, `friendly_model`, `all_friendly_models`, `self`, `player`, `auto`.

### Collection, deck builder, upgrades

- `RunState.collection` contient les cartes réellement possédées (20 au départ, puis les acquisitions). `RunState.deck` est le deck de combat de **20 cartes** exactement, édité via `DeckBuilderView`.
- Les récompenses, la boutique et les événements ajoutent à `collection` ; ils ne modifient pas le deck automatiquement. Le bouton DECK ouvre le deck builder depuis la carte.
- `CardDB` accepte les ids suffixés `+` : `base_id()`, `canonical_id()`, `upgrade_definition()`. `CardInstance.create("id+")` charge la base, applique l'upgrade et met `upgraded=true`.
- `docs/CARD_UPGRADES.json` contient une amélioration unique par carte ; `CardDB.load_upgrades()` les charge, avec fallback générique. Une copie améliorée ne peut pas l'être une seconde fois.
- `EffectResolver` gère `discard`, `max_hp`, et les coûts GPU négatifs (`cost: true`). Une réduction d'intégrité max est persistée par `main._on_combat_finished()`.
- Le deck épuisé inflige 10 % des PV max (direct) puis recycle la défausse ou reconstruit la liste de deck stockée au setup.

### Ennemi
```json
{
  "id": "oracle", "name": "L'Oracle", "act": 2, "tier": "boss", "hp": 60,
  "actions": [
    { "name": "Prefill", "kind": "summon", "text": "...", "effects": [{ "op": "summon", "card": "enemy_oracle" }] }
  ],
  "dialogue": { "intro": "...", "mid": "...", "defeat": "..." }
}
```
`kind` détermine la couleur de l'intention : attack, defend, buff, debuff, summon.

### Parcours d'acte

`MapGenerator.generate(act, rng)` produit un acte en **10 couches**, **2 à 4 sceaux par couche**, sans colonne d'affichage : une carte d'expédition large et aérée. La topologie est un **plan fixe et volontairement simple** (`LAYER_SIZES`, `NEXT_PLAN`) : 23 nœuds, deux entrées centrales adjacentes, deux portes finales et un Gardien. Seuls **quatre nœuds** ouvrent deux sorties (couches 2, 4, 5 et 7) ; tous les autres n'en ouvrent qu'une. Les branches fusionnent à la couche suivante, puis les deux portes convergent sur le boss. Chaque nœud reçoit un `x` large tiré de `X_PLANS` + dérive seedée, et un `y_jitter` : la carte reste haute et défilante, mais les nœuds s'étalent en largeur au lieu de former des rails. Un **brouillard** masque les nœuds au-delà de deux couches : seuls les sceaux visités, accessibles, la couche suivante en aperçu et deux couches à venir restent dessinés ; le reste n'affiche que de discrets points non révélés.

Règles de génération :
- 23 nœuds par acte : deux entrées centrales adjacentes, des couches de 2 à 3 sceaux, deux portes finales et un Gardien ;
- chaque sceau ouvre **1 ou 2 enfants** ; seuls quatre carrefours en ouvrent deux, les portes finales n'ouvrent que le boss ;
- chaque enfant reçoit au moins un parent, chaque nœud atteint le Gardien, aucun cul-de-sac ;
- **10 combats sur 22 nœuds hors boss (45 %)**, plus 3 élites, 4 événements, 1 marché, 3 repos et 1 forge ; toutes les couches n'ont plus forcément un combat ;
- les nœuds portent `type`, `variant` (patrouille/barrage pour les combats), `risk`, `reward`, `main` et `main_next` ; le tronc principal est continu de l'entrée au Gardien ;
- `map_data.direction` vaut `ascension` (actes I-II) ou `descente` (acte III). La vue place l'entrée et le boss aux extrémités correspondantes.

`RunState` conserve `map_data`, `reachable`, `visited`, `enter_node`, `complete_node` : seul le contenu de la carte change. `MapView` affiche une carte haute dans un cadre illustré. La caméra suit le marcheur : zoom de départ **×1,12** sur l'entrée, réduction douce jusqu'à **×1,00** au Gardien, défilement vertical amorti (molette et glisser restent disponibles). Après une action, la nouvelle carte reprend la caméra de la couche précédente et monte d'une couche en douceur ; un saut de plus d'une couche (chargement, capture) replace directement la caméra. Les arêtes fermées sont des **pointillés** bronze, les routes traversées des pointillés ivoire, les choix immédiats des courbes dorées pleines. Le panneau de droite garde acte, PV, Preuves, FLOPs, Empreinte/Emprise, **une ou deux cartes de choix explicites** (type + variante, risque + récompense, mention « aller ») et le détail du sceau survolé ; `_valid_reachable_ids` intersecte toujours `run.reachable` avec le `next` réel du nœud courant. Survoler un sceau ou sa carte surligne la route jusqu'à lui ; **un clic sur le sceau ou la carte lance directement le déplacement**, et au clavier les **flèches** changent la sélection puis **Entrée** valide. Le fond d'écran utilise `bg_map.png`, le centre l'art vertical `path_*`, et le header compact les plaques `plate_act` / `btn_sec_*` / `panel_tooltip` / `corner_ornament`. L'acte III est une descente ; les actes I–II sont des ascensions.

## 4. Combat

`CombatState` possède : opérateur joueur (HP, bouclier), un seul stock GPU, table (4), main (7), pioche, défausse, opérateur ennemi (HP, bouclier), table ennemie, deck d'actions, intention.

- `start_player_turn()` : untap, progression GPU **1 → 6** (batterie reportée, plafond 6, 7 pour Dense), reset à 3 au tour suivant si une carte GOFAI a été jouée, pioche 1. Aucune production de Modèle.
- `base_income_for_turn(turn, resource)`, `income_for_turn(turn, resource)`, `current_income(resource)` et `next_income(resource)` exposent la courbe au HUD. `gpu_progress` et `gofai_reset_pending` donnent l'état de progression et le reset armé.
- `play_card()` : coût GPU, modèle/upgrade/tactique, déclenchement GOFAI (pioche 1 la première fois, reset de progression).
- `attack_with(model, "operator"|"model", index)` : ciblage libre, Riposte 2, nettoyage.
- `damage_player(amount, ignore_shield, from_enemy)` : dégâts directs à l’Auditeur, bouclier seulement ; plus d’absorption par Garde.
- Le plan adverse est détaillé dans un **panneau central** (chaque carte avec coût, type, texte, Modèle/ATQ/VIE) ; aucun panneau latéral dupliqué. `enemy_begin()` prépare le plan, `enemy_card_next()` révèle/résout une carte à la fois, puis `enemy_attack_next()` et `enemy_end()`.
- L’ennemi possède un deck de cartes, une main, un Débit et un plan annoncé (`enemy_intent["cards"]`).
- `end_player_turn()` → `enemy_turn()` : intention résolue du côté ennemi, attaques ennemies, puis nouveau tour.
- `_draw_one()` : sur pioche vide, **Épuisement** : 10 % des PV max (min. 1) directs, puis recyclage de la défausse ou reconstruction du deck de combat stocké au setup. `exhaustions`, `last_exhaustion_loss`, `exhaustion_damage()` et `deck_size()` alimentent le HUD.
- `RunState.combat_profile()` : archétype passé à `setup()`.
- `RunState.family_card_pool()` / `reward_cards()` : récompenses et boutique verrouillées sur la famille du run + neutres ; les decks de départ font 20 cartes.
- `_check_end()` : opérateur à 0.

## 5. Rendu des cartes

Les cadres fournis sont des PNG transparents de tailles différentes (les variantes « amélioration » ont des modules latéraux). `CardView` les étire à la taille de la carte, puis place chaque élément selon des fractions mesurées sur les cadres :

| Élément | x | y |
|---|---|---|
| Illustration | 0.19 – 0.81 | 0.192 – 0.50 |
| Nom | 0.18 – 0.82 | 0.540 – 0.612 |
| Règles | 0.19 – 0.81 | 0.620 – 0.882 |
| Coût | 0.055 – 0.18 | 0.045 – 0.15 |
| ATQ / VIE | 0.215 / 0.66 | 0.885 – 0.957 |

Les polices sont mises à l'échelle de la hauteur de la carte (`size.y / 222`). Les cartes de table (`board: true`) masquent les règles et affichent le nom sur l'illustration, pour rester lisibles à 100 px.

## 6. Déterminisme et tests

- Tout le hasard passe par `GameRng` (état sauvegardé).
- `godot --headless --path . -s tests/run_tests.gd` : RNG, cartes, combat, parcours, sauvegarde, résolution de toutes les cartes et actions ennemies, fuzz 2000 actions, contraste, cadres, glossaire.
- `res://tests/LayoutAudit.tscn` : débordements, tailles nulles, textes coupés, contraste, chevauchements sur 18 vues d’écrans.
- `res://tests/UiSmoke.tscn` : tous les écrans + run complète.
- `res://tests/BalanceReport.tscn` : taux de victoire par famille.
- `res://tests/ScreenshotTour.tscn` : 23 captures dans `docs/captures/` (X11 requis), suivies de `tools/contact_sheet.py` pour la planche-contact.
- `tools/text_audit.py` : smileys hors IA, placeholders, tics de slop ; `make text`.

## 7. Ajouter une carte

1. Objet dans `data/cards.json` avec un `id` unique et un `type` valide.
2. Effets avec les primitives existantes.
3. `make test` joue la carte automatiquement.
4. Illustration optionnelle : `assets/art/<id>.png`.

## 8. godot-ai

Le plugin est installé dans `addons/godot_ai` et activé dans `project.godot`. Il expose un serveur MCP (via `uv`) et 46 outils d'édition : scènes, nœuds, scripts, signaux, UI, matériaux, animation, particules. Configuration côté client : panneau **Godot AI** → *Configure* (ou *Configure all*).

C'est un outil d'édition : il n'est pas nécessaire à l'exécution du jeu et n'ajoute aucune dépendance au build exporté.

**Limite constatée** : le plugin se désactive lui-même en mode headless (`MCP | plugin disabled in headless mode`). Il faut ouvrir le projet dans l'éditeur graphique et connecter un client MCP via le dock pour l'utiliser réellement.
