# PETRIKOR - Bilan de tests

## 1. Vérifications automatiques

| Vérification | Commande | Résultat |
|---|---|---|
| Moteur + UI | `make test` | **594 vérifications, 0 échec** |
| Run complète | `make smoke` | 207 cartes, deck builder, upgrade picker, run complète |
| Mise en page | `make audit` | 18 vues d'écrans (dont archétype, récit, règles et sélecteur d'amélioration) : **0 débordement, 0 texte coupé, 0 chevauchement, contraste ≥ 4,5:1** |
| Textes | `make text` | **618 chaînes (37 892 caractères), 0 erreur, 0 avertissement** |
| Équilibrage | `make balance` | combat 1 à 3,3 tours de moyenne, rampe monotone, boss acte I 8/8 pour les 4 familles (11,8–13,5 tours) |
| Captures | `make shots` | **23 captures + planche-contact** dans `docs/captures/` |

### Couverture de `make test`

- RNG déterministe et sauvegardable.
- Validation des **207 cartes** (200 jouables + 7 jetons) : 3 types, coûts GPU, familles, primitives, cibles, **200 upgrades**.
- Combat : démarrage, revenu progressif, batterie GPU, jeu de Modèle, attaque, duel de Modèles, destruction, Amélioration, Tactique ciblée, tour ennemi, cartes ennemies, Riposte, victoire/défaite, cycle de pioche, épuisement/recompilation, passifs d'archétype, decks de 20 cartes, pools verrouillés.
- Contenu : 12 ennemis, 14 événements, histoire (intro, actes II–III, 3 fins).
- Parcours : 14 couches × 3 actes, réseau expéditionnaire de 44 nœuds, 2-4 sceaux par couche, 65 % de combats, scroll/zoom vertical, convergence boss, 20 seeds, déterminisme.
- Run : decks de départ, nœuds, effets, conditions de fin, sauvegarde/relecture.
- Chaque carte jouée une fois ; chaque action ennemie résolue une fois ; fuzz ≥ 1000 actions.
- Cadres de cartes : les 15 fichiers existent ; chaque carte résout une illustration.
- Contraste : 9 couleurs × 3 fonds ≥ 4,5:1.
- Glossaire : 17 termes, reconnaissance des mots-clés.

## 2. Dernière passe — 11 décembre 2026

- **Économie GPU unique** : progression 1 → 6, batterie 6 (7 Dense), reset GOFAI, suppression NPU/CPU.
- **200 cartes** (50 par archétype) + 7 jetons, **200 upgrades** uniques, **8 sacrifices**, 4 decks de 20.
- **Collection** de départ = 20 cartes ; les cartes s'acquièrent en récompense/marché/événement et vont dans la collection ; **Deck Builder** 20 cartes.
- **Épuisement** : 10 % des PV max directs, puis recyclage/recompilation du deck.
- **Carte** : 14 couches par acte, réseau expéditionnaire organique, 44 nœuds, 65 % de combats, choix explicites, scroll/zoom vertical, ascension I–II, descente III, convergence boss.
- **Combat** : auto-attaques, ciblage des dégâts/Améliorations, modal carte complet, journal, HUD GPU, reset GOFAI visible, tutoriel 5 étapes.
- **Boutique** refondue, tutoriel menu 3 pages, **intro cinématique continue** avec vitesse, scénario bible/retournements, palette SFX.
- **VFX** : 8 animations par famille aux bords adoucis, halo d'upgrade.
- **Audits** : mise en page 0 overflow/clipped/overlap ; textes 0 erreur ; 594 tests.

## 3. Refonte de la table et du parcours

Le système précédent était illisible : huit panneaux, deux ressources abstraites, des Modèles immobiles, des fins affichées au menu. La table actuelle repose sur :

- **3 types de cartes** : Modèle (créature ATQ/VIE), Amélioration, Tactique.
- **Table de combat** : adversaire en haut avec ses Modèles, ta table au milieu, main en bas, FIN DU TOUR à droite.
- **Ressource unique GPU** : progression 1 → 6, batterie 6/7, reset GOFAI, épuisement 10 % + recompilation.
- **Cadres de cartes fournis** découpés et utilisés (15 cadres, 5 planches × 3 types).
- **Parcours en réseau expéditionnaire** de 14 couches, 44 nœuds, 2-4 sceaux par couche, 65 % de combats, arêtes courbes, scroll/zoom, convergence vers le boss ; ascension en actes I–II, descente en acte III.
- **200 cartes** (50 par famille), 200 upgrades, 8 sacrifices, 4 decks de 20 cartes, collection et Deck Builder.
- **Histoire** en trois actes (prologue, interludes, finale), 14 événements, boss final Petrikor, 3 fins.
- **Archétypes verrouillés** : récompenses et boutique limitées à la famille du run.
- **Fins retirées du menu** : elles se découvrent en jouant.
- **Tutoriel 5 étapes**, **tutoriel menu 3 pages**, **écran Règles**, **glossaire** en info-bulle.
- **godot-ai** installé et activé (`addons/godot_ai`).

## 4. Corrections

1. Cadres étirés mais régions de texte mesurées sur les images → nom et règles sur les mauvais panneaux. Régions recalculées par analyse pixel (fenêtre d'art, bandeau du nom, panneau de règles).
2. Polices fixes qui débordaient des petites cartes → mise à l'échelle par hauteur, masquage des règles en mode « table ».
3. Noms tronqués (« Continuous », « Ventilateu ») → rect plus large + ellipsis, ou nom affiché sur l'illustration.
4. Ancienne priorité de taunt retirée ; Riposte 2 vérifiée dans `attack_with` et les cartes ennemies.
5. Carte latente sans finisher → ajout de « Décodage » et ajustement du deck.
6. Parcours qui se croisait → arêtes uniquement vers l'avant.
7. Défilement du parcours qui restait en haut → suivi de la barre de défilement.
8. Portraits manquants → repli sur une plaque illustrée.
9. Illustration « upgrade/tactic » introuvable → correspondance vers les plaques existantes.

## 5. Équilibrage mesuré — refonte combat

Bot glouton déterministe, 8 seeds par cellule, decks améliorés selon l’acte. La table complète et la méthodologie sont dans `docs/COMBAT_REDESIGN.md`.

| Acte | Famille | Victoires | Tours moyens | PV restants |
|---|---|---:|---:|---:|
| I | Dense | 100 % | 8,6 | 35,1 |
| I | MoE | 100 % | 7,8 | 34,1 |
| I | Latent | 100 % | 9,1 | 36,0 |
| I | GOFAI | 100 % | 8,4 | 34,9 |
| II | Dense | 88 % | 9,7 | 29,8 |
| II | MoE | 100 % | 8,1 | 29,7 |
| II | Latent | 100 % | 10,1 | 28,7 |
| II | GOFAI | 94 % | 9,9 | 28,2 |
| III | Dense | 92 % | 9,5 | 28,0 |
| III | MoE | 100 % | 8,2 | 26,0 |
| III | Latent | 100 % | 10,5 | 25,2 |
| III | GOFAI | 100 % | 10,5 | 23,0 |

- Premier combat : **3,0–3,6 tours** (cible 2–4).
- Normaux : **7,3–8,0** en moyenne ; élites **7,5–9,8** ; boss **11,2–14,8**.
- Tour maximal moyen observé : **15** (Oracle), sous le plafond 18–20.
- Les ennemis jouent désormais des cartes : deck, main, Débit, plan annoncé de 1–2 cartes ; Riposte 2 remplace l’ancien taunt.

## 6. Limites honnêtes

- **Les images ne sont pas jugées comme un œil humain.** Ce qui est garanti est mesuré : régions de texte dans les cadres, pas de débordement, contraste, une action principale, tutoriel, règles accessibles. Les captures et la planche-contact servent à la revue humaine.
- **Illustrations** : les 200 cartes utilisent les cadres et les plaques générées ; les illustrations définitives carte par carte (et leurs versions `_up`) restent à produire. Le brief complet est dans `docs/CARDS_ART_BRIEF.md`.
- **Portraits** : certains personnages utilisent une plaque de repli.
- **Animations** : attaque, dégâts, secousse et bannières sont là ; soin, bouclier, étourdissement et pioche ne sont pas encore animés.
- **Son** : 13 effets synthétisés, pas encore de musique ni de voix.
- **Manette** : pas de support natif ; la souris et le clavier sont couverts.
- **Sauvegarde en combat** : la run se sauvegarde entre les nœuds, pas au milieu d'un combat.
- **Micro-cinématiques** : les 15 scénarios sont écrits (`docs/CINEMATICS.md`) ; les vidéos restent à produire, avec fallback image fixe.

## 7. Prochaines étapes

1. Produire les 200 illustrations définitives et leurs variantes améliorées (`docs/CARDS_ART_BRIEF.md`).
2. Générer les portraits définitifs et tourner les 15 micro-cinématiques (`docs/CINEMATICS.md`).
3. Playtests humains des actes I–III ; ajuster les derniers archétypes et le boss final.
4. Animations de soin, bouclier, étourdissement et pioche ; musique et voix.
5. Sauvegarde en combat, options, manette, accessibilité.
6. Portage Steam Deck vérifié sur matériel, puis soumission Steam.

## 8. Passe DA finale — écrans secondaires

Passe dédiée aux écrans encore hors du langage visuel commun (récompense, repos, forge/upgrade, événements, récit, fins, règles, archétype). Aucun nouvel asset, aucune dépendance ; API et signaux conservés.

- **Socle commun** : fond sombre + voile, panneaux `UiTheme.panel_style`, titres serif, overline ambre, corps sans, nombres mono, marges régulières de 20–24 px.
- **`rules_view`** : le cadre `panel_modal` du combat est remplacé par une feuille plate 960×640 ; contenu 860 px, texte plus jamais rogné, barre de défilement visible.
- **`forge_view`** : feuille pleine hauteur, grille 4/5 colonnes, 10 cartes visibles sans coupe, compteur « N cartes améliorables », petites collections centrées.
- **`ending_view`** : couleurs alignées sur la palette (`GREEN`, `AMBER`, `PURPLE`, `RED`), filet d'accent court, bouton `MENU` en capitales, interlignage du corps.
- **`reward_view`** : `+ N FLOPS`, bouton « Passer cette récompense » recentré.
- **`rest_view`** : jetons de couleur de la palette, retour visuel au survol/focus, soin annoncé à 40 % pour coller à l'effet réel.
- **`archetype_view`** : overline, aperçus 232×300, bouton Retour non étiré, textes de famille à 13 px.
- **`story_view`** : titres d'acte transmis par `main._play_story`, bouton « Passer » neutre, indice clavier complet.
- **`dialogue_view`** : portrait cerclé de l'accent du locuteur, interlignage du corps.
- **`deck_view`** (station de synthèse / archive de repli) : même fond, même en-tête, cartes 204×252.
- **Global** : barres de défilement lisibles (grabber ambre au survol), curseur main sur les boutons.

Vérifications : `make audit` sur **18 vues d'écrans** (menu, archétype, intro, récit et historique, carte, combat, récompense, marché, repos, deck, forge retrait/amélioration, événement, choix final, fin, règles), **0 overflow / 0 clipped / 0 overlap / contraste OK** ; `make smoke` OK ; `make text` **618 chaînes, 0 erreur** ; `make test` **594 vérifications, 0 échec**. Captures 1280×720 dans `docs/captures/` (menu, archétype, tutoriel, intro, récit, carte, combat, récompense, marché, repos, deck builder, forge, événement, choix final, fins, règles).
