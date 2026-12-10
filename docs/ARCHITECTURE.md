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
      run_state.gd            # deck, parcours, compteurs, sauvegarde
      map_generator.gd        # parcours 12 couches sans croisement
    ui/
      ui_theme.gd             # jetons, polices, widgets
      card_view.gd            # carte avec cadre + régions mesurées
      combat_view.gd          # table de jeu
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
    cards.json                # 51 cartes
    enemies.json              # 11 ennemis
    events.json               # 13 événements
    story.json                # prologue, interludes, beats, fins
```

## 3. Modèle de données

### Carte
```json
{
  "id": "dense_frontier",
  "name": "Le Frontière",
  "type": "model",            // model | upgrade | tactic
  "family": "dense",          // dense | moe | latent | gofai | neutral | enemy
  "rarity": "rare",
  "cost": { "resource": "gpu", "amount": 3 },
  "attack": 6,
  "health": 6,
  "keywords": ["garde"],
  "effects": [],              // à l'arrivée
  "text": "..."
}
```
- **upgrade** : `stat_bonus: {attack, health}`, `keywords`, `effects` (à l'attache).
- **tactic** : `effects` obligatoires.

### Effets
`damage`, `damage_all`, `damage_all_enemy_models`, `damage_random_enemy_model`, `heal`, `shield`, `draw`, `resource`, `buff`, `destroy`, `stun`, `summon`, `add_card`, `if`, `repeat`.

Cibles : `operator`, `enemy_model`, `random_enemy_model`, `all_enemy_models`, `friendly_model`, `all_friendly_models`, `self`, `player`, `auto`.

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

## 4. Combat

`CombatState` possède : opérateur joueur (HP, bouclier), ressources, table (4), main (7), pioche, défausse, opérateur ennemi (HP, bouclier), table ennemie, deck d'actions, intention.

- `start_player_turn()` : untap, revenu progressif (CPU/NPU : 1, 2, 3 puis plafond 3 ; GPU : 3, puis 4 au tour 4 et 5 au tour 7, report du solde de la batterie plafonné à 6), bonus d'archétype (+1 CPU GOFAI, +1 NPU MoE/Latent), pioche 1. Aucune production de Modèle.
- `base_income_for_turn(turn, resource)`, `income_for_turn(turn, resource)` et `current_income(resource)` exposent la courbe au HUD (bonus d'archétype inclus pour les deux derniers).
- `play_card()` : coût, modèle/upgrade/tactique.
- `attack_with(model, "operator"|"model", index)` : Garde, riposte, nettoyage.
- `end_player_turn()` → `enemy_turn()` : intention résolue du côté ennemi, attaques ennemies, puis nouveau tour.
- `_draw_one()` : recycle la défausse dans la pioche ; la Fatigue ne frappe que si les deux piles sont vides.
- `RunState.combat_profile()` : archétype (mécanique propre) + bonus de revenu passé à `setup()`.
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
- `res://tests/LayoutAudit.tscn` : débordements, tailles nulles, textes coupés, contraste, chevauchements sur 13 écrans.
- `res://tests/UiSmoke.tscn` : tous les écrans + run complète.
- `res://tests/BalanceReport.tscn` : taux de victoire par famille.
- `res://tests/ScreenshotTour.tscn` : 19 captures dans `docs/captures/` (X11 requis), suivies de `tools/contact_sheet.py` pour la planche-contact.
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
