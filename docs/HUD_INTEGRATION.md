# PETRIKOR — Intégration HUD aux assets

> Essai ciblé, **non commité / non poussé**.  
> Rollback : `git checkout 3f115a6 -- scripts/ui/combat_view.gd` (les autres fichiers restent intacts).

## Avant / après

![Avant / après le HUD](captures/hud_integration/comparaison_hud.png)

| Avant — HUD posé sur un fond plat | Essai — cadre d’asset + face sombre intégrée |
|---|---|
| ![Avant](captures/hud_integration/avant_combat.png) | ![Après](captures/hud_integration/apres_combat.png) |

## Intention

- Le cadre `hud_bar_player` / `hud_bar_turn` est de nouveau visible sur toute la barre, pas seulement aux extrémités.
- Les informations Intégrité, GPU, pioche/défausse, tour et passif sont posées sur une **face sombre insérée dans le cadre**, avec un filet intérieur discret.
- Les ressources ne flottent plus directement sur l’art : le cadre reste visible autour, l’intérieur est lisible.
- Le reste du combat conserve la version validée : main complète, plan adverse au centre, `PASSER/CONTINUER`, Riposte.

## Vérifications

- `make test` : **1 687 vérifications, 0 échec**
- `make audit` : combat desktop à **0 débordement / texte coupé / chevauchement**
- `make text` : 0 erreur
- `make smoke` : OK

## Décision

- **Valider** : je commit cette intégration HUD et je pousse.
- **Refuser** : je restaure `combat_view.gd` depuis `3f115a6`, sans toucher au reste.
