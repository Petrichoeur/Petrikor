# PETRIKOR

*L'odeur de la pluie après le calcul.*

Roguelike deckbuilder 2D sur la stack IA : tu construis un **Stack** de
Modèles, d'Améliorations et de Tactiques, tu tiens ta table avec un **revenu
progressif** (GPU, NPU, CPU en joker), tu enquêtes sur le blackout d'Aurore en 2099,
et tu choisis l'une des trois fins : **Doomed by AI**, **Stability** ou
**Ecologic Failure**. Le jeu s'ouvre sur une **intro cinématique** — titre,
crawl sur fond de lumières, quatre scènes illustrées, puis un dialogue — et se
joue en une **campagne de trois actes**.

## État du projet

Roguelike de cartes jouable de bout en bout :

- **3 types de cartes seulement** : Modèle (créature), Amélioration, Tactique ;
- **plateau 16:9** : un playmat par acte, main en éventail, deux rangées de Modèles ;
- **Revenu progressif** : CPU/NPU 1 → 2 → 3 (plafond 3), GPU 3 puis 4 au tour 4 et 5 au tour 7, **batterie GPU** (report plafonné à 6), **CPU joker** 1:1 ; chaque archétype gagne +1 de sa ressource ;
- **100 cartes jouables** et 11 ennemis ;
- **animations** : carte jouée, attaque, dégâts flottants, secousse, bannières de tour ;
- **4 archétypes mélangeables** (Dense, MoE, Latent, GOFAI) ;
- **parcours ramifié** de 12 couches par acte, personnage sprite animé et caméra qui suit ;
- **histoire en trois actes** avec dialogues, 13 événements, 3 fins, et une **planche de scénario** (`docs/SCENARIO.md`) ;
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
make check     # import + tests + smoke + audit + texte
```

Dernier bilan : 319 vérifications moteur, run complète terminée en STABILITY,
audit propre sur 13 écrans, 0 erreur de texte. Détails dans
`docs/TEST_REPORT.md`. Captures et planche-contact dans `docs/captures/`.

## Documentation

- `docs/SCENARIO.md` : planche de scénario, personnages, monde, fins, guide anti-slop.
- `docs/GAME_DESIGN.md` : règles complètes et design.
- `docs/ARCHITECTURE.md` : architecture du moteur.
- `docs/ILLUSTRATIONS.md` : direction artistique et brief de chaque carte.
- `docs/STEAM_AND_CONSOLES.md` : portage Steam et consoles.

## Licence

Code sous MIT. Contenus sous CC BY-SA 4.0, sauf mention contraire.
