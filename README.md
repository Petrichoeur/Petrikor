# PETRIKOR

*L'odeur de la pluie après le calcul.*

Roguelike deckbuilder 2D sur la stack IA : tu construis un **Stack** de
Modèles, d'Améliorations et de Tactiques, tu tiens ta table avec un **revenu
progressif de GPU**, tu audites Petrikor — l'IA quasi consciente qui orchestre
tout le pays — pour le gouvernement des Six en 2099, et tu choisis l'une des
trois fins : **Doomed by AI**,
**Stability** ou **Ecologic Failure**. Le jeu s'ouvre sur une **intro
cinématique** — titre, crawl sur fond de lumières, quatre scènes illustrées,
puis un dialogue — et se joue en une **campagne de trois actes**.

## État du projet

Roguelike de cartes jouable de bout en bout :

- **3 types de cartes seulement** : Modèle (créature), Amélioration, Tactique ;
- **plateau 16:9** : un playmat par acte, main en éventail, deux rangées de Modèles ;
- **Ressource unique : GPU** — progression 1 → 6 par tour, **batterie** (6, 7 pour Dense), cartes GOFAI qui ramènent la progression à 3 ;
- **200 cartes jouables** (50 par archétype, toutes en GPU), 200 upgrades uniques et 12 ennemis ;
- **cartes jouées d’un clic** dans la main (clic droit pour l’aperçu), **Riposte 2** et les plans de cartes ennemies et tactiques de **dégâts directs à l’Opérateur** dans chaque famille ;
- **animations** : carte jouée, attaque, dégâts flottants, secousse, bannières de tour ;
- **4 archétypes verrouillés** (Dense, MoE, Latent, GOFAI), decks de départ de **20 cartes** et pools de récompense par famille ;
- **parcours en réseau expéditionnaire** de 10 couches par acte (ascension I–II, descente III), **23 nœuds, 4 embranchements, 45,5 % de combats**, scroll/zoom vertical, détours et boss ;
- **histoire en trois actes** avec dialogues, 14 événements, 3 fins, le **boss final Petrikor** et une **planche de scénario** (`docs/SCENARIO.md`) ;
- **15 micro-cinématiques** scénarisées (`docs/CINEMATICS.md`), prêtes à produire ;
- **cadres de cartes** extraits des planches fournies (`tools/extract_frames.py`) ;
- **illustrations** générées avec AGY (`tools/generate_assets.sh`) ;
- **godot-ai** installé et activé pour l'édition assistée.

## Lancer

```bash
godot --path .
```

## Tests et outils

```bash
make run       # lance le jeu
make test      # tests moteur headless
make smoke     # smoke test de l'UI + run automatisée
make audit     # audit de mise en page, contraste, chevauchement
make balance   # simulation d'équilibrage des decks de départ
make text      # audit des textes : smileys hors IA, placeholders, tics
make shots     # captures d'écran + planche-contact (nécessite X11)
make frames    # redécoupe les cadres depuis Images/basecard
make assets    # génère les illustrations manquantes avec AGY
make moe       # régénère la grille rythmique/pitch/paroles du mini-jeu MoE
make test_moe  # lance le mini-jeu rythmique Mixture of Experts
make check     # import + tests + smoke + audit + texte
```

### Mini-jeu Mixture of Experts

`make test_moe` ouvre l'épreuve rythmique de l'Acte II. On se place devant la
note avec `Q S D F` / `← →` / clic ; le tir part automatiquement. Presser
`Espace` (ou `A` manette) au bon moment gratte la note pour un bonus, un son
plus franc et un tir doré. Les params de synchro, de difficulté et les paroles
sont décrits dans `docs/MOE_RHYTHM.md`.

Dernier bilan : 1 687 vérifications moteur, 200 cartes jouables, run complète
terminée en STABILITY, audit propre sur 18 vues d’écrans, 0 erreur de texte. Détails
dans `docs/TEST_REPORT.md`. Captures et planche-contact dans `docs/captures/`.

## Documentation

- `docs/STORY_FRAME.md` : rame narrative complète, personnages, actes, retournements, fins.
- `docs/SCENARIO.md` : planche détaillée, bible, voix, guide anti-slop.
- `docs/COMBAT_REDESIGN.md` : refonte des combats, cartes ennemies, Riposte, balance.
- `docs/GAME_DESIGN.md` : règles complètes et design.
- `docs/ARCHITECTURE.md` : architecture du moteur.
- `docs/ILLUSTRATIONS.md` : direction artistique et brief de chaque carte.
- `docs/CINEMATICS.md` : 15 micro-cinématiques scénarisées (15–30 s), prêtes à tourner.
- `docs/CARD_UPGRADES.json` : les 200 améliorations uniques.
- `docs/CARDS_ART_BRIEF.md` : brief de production des 200 illustrations.
- `docs/STEAM_AND_CONSOLES.md` : portage Steam et consoles.

## Licence

Code sous MIT. Contenus sous CC BY-SA 4.0, sauf mention contraire.
