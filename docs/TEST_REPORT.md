# PETRIKOR - Bilan de tests

## 1. Vérifications automatiques

| Vérification | Commande | Résultat |
|---|---|---|
| Moteur + UI | `make test` | **319 vérifications, 0 échec** |
| Run complète | `make smoke` | 14 écrans, 107 cartes, run terminée en **STABILITY** |
| Mise en page | `make audit` | 13 écrans : **0 débordement, 0 texte coupé, 0 chevauchement, contraste ≥ 4,5:1** |
| Textes | `make text` | **0 erreur, 0 avertissement** : aucun smiley hors IA, aucun placeholder |
| Équilibrage | `make balance` | acte I : 4 familles franchissent les combats normaux ; boss difficile (voir §4) |
| Captures | `make shots` | **19 captures + planche-contact** dans `docs/captures/` |

### Couverture de `make test`

- RNG déterministe et sauvegardable.
- Validation des 107 cartes : 3 types, coûts, familles, primitives, cibles.
- Combat : démarrage, revenu progressif, batterie GPU, jeu de Modèle, attaque, duel de Modèles, destruction, Amélioration, Tactique ciblée, tour ennemi, Garde, victoire/défaite, cycle de pioche, fatigue, passifs d'archétype.
- Contenu : 11 ennemis, 13 événements, histoire (intro, acte II, 3 fins).
- Parcours : connectivité sur 20 seeds × 3 actes, déterminisme.
- Run : decks de départ, nœuds, effets, conditions de fin, sauvegarde/relecture.
- Chaque carte jouée une fois ; chaque action ennemie résolue une fois ; fuzz ≥ 1000 actions.
- Cadres de cartes : les 15 fichiers existent ; chaque carte résout une illustration.
- Contraste : 9 couleurs × 3 fonds ≥ 4,5:1.
- Glossaire : 17 termes, reconnaissance des mots-clés.

## 2. Dernière passe : lisibilité, menu, narration

- **Police changée** : Noto Sans (grande hauteur d'x, grasse, lisible à 10–11 px) pour le texte, JetBrains Mono pour les nombres. Lato est retirée de l'UI.
- **Alignement** : coût centré dans l'orbe (fonte mono, gras), nom centré dans le bandeau, règles centrées via BBCode, texte borné au panneau du cadre.
- **Menu repensé** : les quatre assets fournis (hall, plaques, cadres de boutons, widgets) sont découpés et utilisés ; titre, « Aurore, 2099 », Jouer / Continuer / Comment jouer / Quitter, tout centré sur une colonne unique. Plus aucune mention des fins ni de lore dans le menu.
- **Écran « Nouvelle run »** : quatre archétypes, chacun avec sa carte-signature, sa description et son style de deck.
- **Narration** : intro cinématique (titre → crawl sur fond de lumières → 4 scènes illustrées → dialogue de 6 répliques), interludes de 6 répliques (5 pour les variantes d'acte III), une phrase de Petrikor sur la carte du parcours, 13 événements réécrits autour de personnages nommés, première fin en boucle, finale avec rappel des Preuves.
- **Plateau** : les playmats fournis sont intégrés, l'interface flotte dessus et la main devient un éventail de grandes cartes. Une pastille de tour persistante indique « À VOUS DE JOUER » / « TOUR ADVERSE », le passif d'archétype est visible, la carte d'action adverse est révélée avant résolution, et un journal court affiche les derniers faits.
- **Animations** : carte jouée, attaque, dégâts flottants, secousse, bannières, et VFX 8 frames par famille (attaque sur la cible, amélioration sur le lanceur).

## 3. Ce qui a été refait (passe précédente)

Le système précédent était illisible : huit panneaux, deux ressources abstraites, des « modeles » immobiles, des fins affichées au menu. Tout a été repris :

- **3 types de cartes** : Modèle (créature ATQ/VIE), Amélioration, Tactique.
- **Table de combat** : adversaire en haut avec ses Modèles, ta table au milieu, main en bas, FIN DU TOUR à droite.
- **Ressources produites par les Modèles** : plus de deck de matériel, plus de Surchauffe, plus de P/C.
- **Cadres de cartes fournis** découpés et utilisés (15 cadres, 5 planches × 3 types).
- **Parcours** diagonal à icônes vectorielles, sans croisement, avec « vous êtes ici ».
- **Histoire** en trois actes (prologue, interludes, finale) et 13 événements.
- **Archétypes mélangeables** : récompenses de toutes les familles.
- **Fins retirées du menu** : elles se découvrent en jouant.
- **Tutoriel 5 étapes**, **écran Règles**, **glossaire** en info-bulle.
- **godot-ai** installé et activé (`addons/godot_ai`).

## 4. Corrections

1. Cadres étirés mais régions de texte mesurées sur les images → nom et règles sur les mauvais panneaux. Régions recalculées par analyse pixel (fenêtre d'art, bandeau du nom, panneau de règles).
2. Polices fixes qui débordaient des petites cartes → mise à l'échelle par hauteur, masquage des règles en mode « table ».
3. Noms tronqués (« Continuous », « Ventilateu ») → rect plus large + ellipsis, ou nom affiché sur l'illustration.
4. `Garde` non appliquée à l'attaque de l'opérateur → vérifiée dans `attack_with`.
5. Carte latente sans finisher → ajout de « Décodage » et ajustement du deck.
6. Parcours qui se croisait → arêtes uniquement vers l'avant.
7. Défilement du parcours qui restait en haut → suivi de la barre de défilement.
8. Portraits manquants → repli sur une plaque illustrée.
9. Illustration « upgrade/tactic » introuvable → correspondance vers les plaques existantes.

## 5. Équilibrage mesuré (8 combats par ligne)

| Famille | 3 combats normaux | Boss Sycophante |
|---|---|---|
| Dense | 8/8 | 6/8 |
| MoE | 8/8 | 8/8 |
| Latent | 8/8 | 7/8 |
| GOFAI | 8/8 | 6/8 |

Le boss reste une marche réelle (6 à 8 victoires sur 8), les combats normaux sont franchis par les quatre familles. Le CPU joker et les 55 nouvelles cartes ont corrigé la faiblesse de Latent.

## 6. Limites honnêtes

- **Je ne juge pas une image comme un œil humain.** Ce qui est garanti est mesuré : régions de texte dans les cadres, pas de débordement, contraste, une action principale, tutoriel, règles accessibles. Les 19 captures et la planche-contact servent à ta revue.
- **Quota AGY épuisé** : 14 illustrations sur 41. Portraits en repli. `make assets` complétera.
- **Animations** : attaque, dégâts, secousse et bannières sont là ; soin, bouclier, étourdissement et pioche ne le sont pas encore.
- **Son** : dix effets originaux, pas encore de musique ni de voix.
- Pas de manette, pas de sauvegarde en combat.
- Le tutoriel ne couvre pas encore le ciblage des attaques.
- La planche de scénario est écrite ; les portraits définitifs des personnages restent à produire.

## 7. Prochaines étapes

1. Générer les portraits et les illustrations manquantes (`make assets`).
2. Playtests humains de l'acte I ; ajuster Latent.
3. Animations de soin, bouclier, étourdissement et pioche ; musique et voix.
4. Sauvegarde en combat, options, manette.
5. Remplacer les plaques génériques par des illustrations par carte.
6. Relire la planche de scénario à voix haute et tester les deux routes de l'acte III.
