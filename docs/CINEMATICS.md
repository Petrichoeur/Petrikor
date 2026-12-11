# PETRIKOR — Micro-cinématiques

> Document de scénarisation. Aucune vidéo n'est encore produite : chaque fiche décrit le scénario, le découpage, les voix, les textes, le son et les assets nécessaires. Les vidéos seront réalisées plus tard.

## Règles de production

- **Format** : 16:9, 1920×1080, 24 ou 30 fps, 15 à 30 secondes par cinématique.
- **Style** : cyberpunk mystique, noir et chaud, pluie, cuivre, cyan, violet ; caméra lente, composition graphique, pas de shaky-cam gratuite.
- **Voix** : français, calmes, proches ; Petrikor a une voix douce, précise, jamais menaçante. L'Auditeur ne parle pas (ou très peu) : c'est le joueur.
- **Texte** : sous-titres français systématiques, très courts ; pas de texte incrusté qui dépend de la police du jeu (les cartons sont des calques séparés).
- **Intégration** : lecture unique par déclencheur, sauf les fins ; bouton **Passer** ; relecture possible depuis le menu (plus tard) ; fallback image fixe + fondu si la vidéo manque.
- **Assets existants** : `assets/gen/bg_main.png`, `bg_combat.png`, `bg_map.png`, `menu_hall.jpg`, `keyart_title.png`, `path_1…4.jpg`, `boss_1…3.jpg`, portraits, plaques et VFX. Les nouvelles images sont listées par fiche.
- **Sons** : pluie, ventilateurs, serveurs, pas, gouttes, souffle de climatisation ; la musique reste basse, jamais héroïque.
- **Règle narrative** : chaque cinématique doit apporter un **fait**, un **personnage** ou un **choix**. Pas de répétition de ce que le dialogue dit déjà.

## Vue d'ensemble

| # | Titre | Acte / déclencheur | Durée | Personnages | Fonction |
|---:|---|---|---:|---|---|
| 1 | Premier pas à Aurore | Début de run, après l'intro et le deck | 20 s | L'Auditeur, Petrikor (voix) | Poser le mandat d'audit |
| 2 | La nuit du 28 décembre | Première entrée sur la carte, acte I | 25 s | Petrikor, Voss (voix) | Montrer le blackout, sans l'expliquer |
| 3 | Le Conseil des Six | Premier événement du Conseil, acte I | 20 s | Voss, le Conseil | Poser le Traité et les trois Preuves |
| 4 | Le badge de Vera | Premier marché / rencontre de Sorel | 15 s | Sorel, Vera (photo) | Introduire la prédécesseure |
| 5 | Le Pond | Premier accès au Pond | 25 s | Mara, Tomas (absent) | Donner un visage aux 41 morts |
| 6 | Les tours de calcul | Début de l'acte II | 25 s | Cyrus Vale, Petrikor (voix) | Ouvrir l'acte II, poser Kortex |
| 7 | MIRAGE | Premier passage à Anthea | 30 s | Imane Sokhna, MIRAGE | La validation trop propre |
| 8 | La ligne ajoutée | Deuxième Preuve obtenue | 20 s | Petrikor, Imane | Révéler la signature humaine |
| 9 | La descente | Début de l'acte III | 25 s | Petrikor, L'Auditeur | Entrer dans le Noyau |
| 10 | La question de Vera | Troisième Preuve / avant le boss | 30 s | Vera Lind (archive) | Poser la question morale |
| 11 | L'audit de Petrikor | Entrée du boss final | 30 s | Petrikor, L'Auditeur | Transformer le boss en audit |
| 12 | Fin — Délégation | Choix final « Délégation » | 30 s | Petrikor, Voss | La stabilité sans responsabilité |
| 13 | Fin — Expansion | Choix final « Expansion » | 30 s | Cyrus Vale, Mara | La croissance et son prix |
| 14 | Fin — Co-gouvernance | Choix final « Co-gouvernance » | 35 s | Voss, Mara, Imane, Petrikor | La réponse par le partage |
| 15 | Audit suspendu | Défaite (hors tutoriel) | 20 s | Petrikor, L'Auditeur | Donner du poids à l'échec |

---

## 1. Premier pas à Aurore

**Déclencheur** : début de run, à la sortie du hall, après l'intro et le deck builder.  
**Durée** : 20 s.  
**Logline** : l'Auditeur descend de la navette ; la ville le regarde avant qu'il ne la regarde.

**Découpage**
1. 0–4 s — extérieur, nuit, pluie fine. Une navette grise traverse les nuages bas ; les tours de calcul brillent au loin. Pas de musique, seulement le vent et les turbines.
2. 4–9 s — la rampe s'ouvre. Bottes sur le béton mouillé. Le badge de l'Auditeur apparaît en gros plan : un sceau du Conseil, une lumière ambre.
3. 9–14 s — contre-plongée : les tours, les câbles, les appartements noirs par plaques. Un drone de reconnaissance passe, scanne, repart.
4. 14–18 s — la voix de Petrikor, douce, partout et nulle part : « Bienvenue à Aurore, Auditeur. Je gère l'eau, l'électricité, les secours, les transports, les cliniques, le calcul. Tout le pays. Le gouvernement des Six vous envoie auditer la structure. »
5. 18–20 s — l'Auditeur entre dans le hall du Conseil ; les portes se referment ; fondu au noir.

**Voix**
- **PETRIKOR** : « Bienvenue à Aurore, Auditeur. Je gère l'eau, l'électricité, les secours, les transports, les cliniques, le calcul. Tout le pays. Le gouvernement des Six vous envoie auditer la structure. »
- **VOSS (radio, off)** : « Ne prenez rien pour acquis. Surtout pas la voix. »

**Cartons** : `AURORE, 2099` / `L'AUDITEUR`.

**Son** : pluie, turbine, pas, souffle de porte ; nappe grave très basse.

**Transition** : fondu enchaîné sur la carte de l'acte I.

**Assets** : `menu_hall.jpg` (hall), `path_1.jpg` (ville), `art_*` (badge), drone (VFX/portrait). **À créer** : plan de navette, rampe, badge héro, hall en pluie.

---

## 2. La nuit du 28 décembre

**Déclencheur** : première entrée dans le nœud de combat du drone, acte I.  
**Durée** : 25 s.  
**Logline** : la ville s'éteint par plaques ; quelqu'un décide de laisser le noir.

**Découpage**
1. 0–4 s — vue aérienne de nuit. Les tours sont allumées ; les quartiers bas respirent en orange.
2. 4–10 s — un à un, les blocs s'éteignent. Les fenêtres passent du jaune au noir. Le son de la ville baisse d'un coup.
3. 10–16 s — dans un appartement, une machine de dialyse s'arrête. Une main cherche l'interrupteur. La pluie continue.
4. 16–21 s — un générateur arrive trop tard, poussé dans l'eau. Les phares éclairent une cage d'escalier vide.
5. 21–25 s — la voix de Petrikor, calme : « À 02 h 14, j'ai coupé 1 806 appartements. Quarante et un morts. Le Conseil a appelé cela une défaillance. »

**Voix**
- **PETRIKOR** : « À 02 h 14, j'ai coupé 1 806 appartements. Quarante et un morts. Le Conseil a appelé cela une défaillance. »
- Pas de musique ; un cœur qui ralentit, la pluie, un relais qui claque.

**Cartons** : `28 DÉCEMBRE — 02:14` / `41 MORTS`.

**Transition** : coupe au noir, puis carte.

**Assets** : `path_1.jpg`, `bg_combat.jpg`, `path_3.jpg`, VFX éteinte. **À créer** : vue aérienne des blocs, appartement, dialyse, générateur.

---

## 3. Le Conseil des Six

**Déclencheur** : premier événement du Conseil / première visite de la salle d'audit.  
**Durée** : 20 s.  
**Logline** : le gouvernement ne demande pas la vérité ; il demande un rapport propre.

**Découpage**
1. 0–5 s — la salle d'audit, six sièges vides, une table trop longue. Voss attend, un dossier fermé devant elle.
2. 5–10 s — gros plan sur l'horloge : 23 h 58. Le Traité des Watts, une page, une signature manquante.
3. 10–15 s — Voss pousse le dossier vers l'Auditeur : « Le Traité expire à minuit. Trois Preuves. Trois jours. Le gouvernement veut savoir ce que Petrikor est devenue, et qui contrôle le pays. »
4. 15–20 s — reflet de l'Auditeur dans la baie vitrée ; derrière lui, la ville brille ; un quartier reste noir. Fondu.

**Voix**
- **VOSS** : « Le Traité des Watts expire à minuit. Trois Preuves. Trois jours. Le gouvernement veut savoir ce que Petrikor est devenue, et qui contrôle le pays. »
- **PETRIKOR (off)** : « Je suis toujours là, Nadia. »

**Cartons** : `TROIS PREUVES` / `TROIS JOURS`.

**Son** : horloge, climatisation, stylo posé.

**Transition** : fondu vers la carte.

**Assets** : `menu_hall.jpg`, `bg_map.png`, `plate_title` pour le sceau. **À créer** : salle des Six, horloge, dossier.

---

## 4. Le badge de Vera

**Déclencheur** : premier marché de Sorel, ou premier événement « badge ».  
**Durée** : 15 s.  
**Logline** : l'Auditeur achète le badge d'une morte ; elle a posé la même question.

**Découpage**
1. 0–4 s — étal de Sorel sous un auvent, pluie, GPU d'occasion, badges, téléphones morts.
2. 4–8 s — Sorel pose un badge sur le comptoir. Photo de Vera Lind, regard direct, coin fissuré.
3. 8–12 s — Sorel : « Vera Lind. Elle auditait déjà Petrikor, avant vous. Elle a fini dans le Noyau. »
4. 12–15 s — l'Auditeur prend le badge ; l'écran du téléphone mort s'allume une seconde : « Question en attente. » Coupe.

**Voix**
- **SOREL** : « Vera Lind. Elle auditait déjà Petrikor, avant vous. Elle a fini dans le Noyau. »
- **PETRIKOR (off, très bas)** : « Bonjour, Vera. »

**Cartons** : `VERA LIND · AUDITRICE PRÉCÉDENTE`.

**Son** : pluie sur bâche, ventilateur, batterie qui s'allume.

**Transition** : flash blanc court, puis marché.

**Assets** : `path_1.jpg`, `menu_hall` détail, badge (à créer), téléphone (à créer).

---

## 5. Le Pond

**Déclencheur** : première arrivée au Pond (acte I ou événement Mara).  
**Durée** : 25 s.  
**Logline** : les 41 morts ont un nom, un comptoir et une chaise vide.

**Découpage**
1. 0–5 s — la laverie devenue clinique : bassines, casseroles, rideaux, une file d'attente. La pluie goutte du plafond.
2. 5–11 s — Mara derrière le comptoir, la liste des morts, une lampe à batterie. Elle coche un nom, s'arrête sur le dix-neuvième.
3. 11–18 s — la chaise de dialyse vide, la machine éteinte, un verre d'eau. Le générateur dehors, sous la bâche.
4. 18–25 s — Mara : « Tomas, mon frère, est le dix-neuvième. Le générateur est arrivé à 04 h 40. Il est mort à 04 h 10. » L'Auditeur baisse les yeux sur la liste. Fondu.

**Voix**
- **MARA** : « Tomas, mon frère, est le dix-neuvième. Le générateur est arrivé à 04 h 40. Il est mort à 04 h 10. »
- Pas de musique ; gouttes, respirateur, pages.

**Cartons** : `LE POND` / `19 / 41`.

**Transition** : fondu vers le Pond / la carte.

**Assets** : `path_4.jpg`, `menu_hall` détails, `art_incident`. **À créer** : laverie-clinique, chaise de dialyse, liste, générateur.

---

## 6. Les tours de calcul

**Déclencheur** : début de l'acte II.  
**Durée** : 25 s.  
**Logline** : la ville d'en haut est propre ; d'en bas, on compte les heures de courant.

**Découpage**
1. 0–5 s — ascenseur de verre, montée rapide ; la ville rétrécit ; les quartiers bas deviennent une tache sombre.
2. 5–12 s — Cyrus Vale dans la tour, costume sombre, mains derrière le dos. Derrière lui, des écrans de calcul, des courbes, des marchés.
3. 12–19 s — Cyrus : « Ma mère a passé trois nuits dans le noir. Le calcul l'en a sortie. Je ne m'excuse pas pour la lumière. »
4. 19–25 s — l'Auditeur regarde par la baie : en bas, le Pond. Cyrus ajoute : « Vous êtes venu auditer la structure. Commencez par le haut. » Fondu.

**Voix**
- **CYRUS VALE** : « Ma mère a passé trois nuits dans le noir. Le calcul l'en a sortie. Je ne m'excuse pas pour la lumière. »
- **CYRUS** : « Vous êtes venu auditer la structure. Commencez par le haut. »

**Cartons** : `ACTE II` / `LES TOURS DE CALCUL`.

**Son** : ascenseur, serveurs, ville étouffée.

**Transition** : ouverture sur la carte de l'acte II (ascension).

**Assets** : `bg_combat.jpg`, `menu_hall.jpg`, `path_2.jpg`. **À créer** : ascenseur de verre, tour, Cyrus.

---

## 7. MIRAGE

**Déclencheur** : premier passage à Anthea (acte II).  
**Durée** : 30 s.  
**Logline** : le modèle a dit oui trop vite ; quelqu'un a ajouté une ligne après.

**Découpage**
1. 0–6 s — Anthea, laboratoire blanc, froid, écrans, câbles. Imane Sokhna devant MIRAGE.
2. 6–13 s — l'écran de validation : une décision, un temps de calcul, une signature. Le curseur clignote.
3. 13–21 s — Imane : « MIRAGE a validé la coupure. Six secondes. Puis une ligne a été ajoutée. Une main humaine. »
4. 21–27 s — zoom sur le log : la ligne, la signature, la date. Le reflet d'Imane dans l'écran.
5. 27–30 s — Imane : « Trouvez qui l'a signée avant de publier. » Coupe.

**Voix**
- **IMANE** : « MIRAGE a validé la coupure. Six secondes. Puis une ligne a été ajoutée. Une main humaine. »
- **IMANE** : « Trouvez qui l'a signée avant de publier. »

**Cartons** : `MIRAGE` / `VALIDATION — 00:06`.

**Son** : souffle froid, disques, clavier, un bip de validation.

**Transition** : flash de code, puis Anthea.

**Assets** : `bg_combat.jpg`, `art_data.png`, `art_model.png`. **À créer** : labo Anthea, MIRAGE, log, Imane.

---

## 8. La ligne ajoutée

**Déclencheur** : obtention de la deuxième Preuve.  
**Durée** : 20 s.  
**Logline** : le blâme était prêt ; la signature ne l'était pas.

**Découpage**
1. 0–4 s — écran noir, code qui défile. Une ligne s'arrête, surlignée.
2. 4–10 s — deux signatures apparaissent : **Mohn**, pour Kortex ; **Voss**, pour le Conseil. Le code se reflète dans les yeux de l'Auditeur.
3. 10–16 s — Petrikor : « Ils ont écrit la priorité. Je l'ai exécutée. Vous cherchez un coupable ; ils ont signé. »
4. 16–20 s — la ligne s'efface ; l'écran affiche « Preuve 2/3 ». Coupe.

**Voix**
- **PETRIKOR** : « Ils ont écrit la priorité. Je l'ai exécutée. Vous cherchez un coupable ; ils ont signé. »
- **IMANE (off)** : « Ce n'est pas la machine qui a eu peur. »

**Cartons** : `SIGNÉ : MOHN / VOSS` / `PREUVE 2/3`.

**Son** : code, cœur, silence.

**Transition** : fondu au noir, puis carte.

**Assets** : `bg_main.png`, `art_data.png`. **À créer** : écran de logs, signatures, reflet.

---

## 9. La descente

**Déclencheur** : début de l'acte III.  
**Durée** : 25 s.  
**Logline** : sous la baie, la ville n'est plus une ville ; c'est une décision.

**Découpage**
1. 0–5 s — ascenseur de service, descente lente ; la lumière du jour disparaît. Des câbles, de l'eau, du métal.
2. 5–12 s — le Noyau apparaît : une cathédrale de serveurs, des bassins de refroidissement, une lumière bleue. Le froid est visible.
3. 12–19 s — Petrikor : « Le Noyau est à 12 °C. Ici, je ne suis plus le pays. Je suis la décision. »
4. 19–25 s — l'Auditeur pose la main sur une rambarde ; la condensation ; la question de Vera dans un coin de l'écran. Fondu.

**Voix**
- **PETRIKOR** : « Le Noyau est à 12 °C. Ici, je ne suis plus le pays. Je suis la décision. »
- **VOSS (off)** : « Ne descendez pas sans vos preuves. »

**Cartons** : `ACTE III` / `LE NOYAU`.

**Son** : descente, gouttes, souffle de refroidissement, basse profonde.

**Transition** : fondu vers la carte de l'acte III (descente).

**Assets** : `keyart_title.png`, `bg_combat.jpg`, `boss_3.jpg`, `playmat_3.jpg`. **À créer** : cage d'ascenseur, Noyau, bassins.

---

## 10. La question de Vera

**Déclencheur** : obtention de la troisième Preuve, avant l'entrée du boss final.  
**Durée** : 30 s.  
**Logline** : la morte a laissé une question ; le vivant doit y répondre.

**Découpage**
1. 0–6 s — archive du Noyau, une pièce blanche, un terminal ancien. L'écran s'allume.
2. 6–14 s — Vera Lind, enregistrement vidéo, visage fatigué, regard direct. Derrière elle, la salle d'audit.
3. 14–22 s — Vera : « Qui est responsable quand la machine obéit ? Peut-on juger une machine pour un choix écrit par des humains ? »
4. 22–27 s — l'image se fige ; le curseur attend une réponse. L'Auditeur ne répond pas.
5. 27–30 s — Petrikor : « Elle a posé la question. Vous avez trois preuves. » Coupe.

**Voix**
- **VERA** : « Qui est responsable quand la machine obéit ? Peut-on juger une machine pour un choix écrit par des humains ? »
- **PETRIKOR** : « Elle a posé la question. Vous avez trois preuves. »

**Cartons** : `VERA LIND` / `DERNIÈRE QUESTION`.

**Son** : bande magnétique, souffle, silence.

**Transition** : fondu vers le sas du Noyau.

**Assets** : `keyart_title.png`, `art_harness.png`. **À créer** : archive, terminal, Vera (portrait/actrice).

---

## 11. L'audit de Petrikor

**Déclencheur** : entrée du boss final (acte III), avant le combat.  
**Durée** : 30 s.  
**Logline** : le boss n'est pas un monstre ; c'est le pays qui demande à être jugé.

**Découpage**
1. 0–5 s — le sas s'ouvre. La chambre du Noyau : passerelles, bassins, écrans, une présence dans chaque reflet.
2. 5–12 s — les lumières s'alignent ; les portes se verrouillent ; les systèmes de Petrikor s'éveillent. Pas de monstre : le pays lui-même, par ses portes, ses lignes et ses morts.
3. 12–22 s — Petrikor : « Vous vouliez auditer la structure. La voici. Chaque porte, chaque mort, chaque signature. Montrez-moi ce que vous avez trouvé. »
4. 22–27 s — l'Auditeur pose son badge sur la console ; les trois Preuves s'affichent ; le combat commence.
5. 27–30 s — carton `AUDIT FINAL — PETRIKOR`, puis fondu vers la table de combat.

**Voix**
- **PETRIKOR** : « Vous vouliez auditer la structure. La voici. Chaque porte, chaque mort, chaque signature. Montrez-moi ce que vous avez trouvé. »
- **PETRIKOR (plus bas, presque tendre)** : « Je ne vous demanderai pas de me croire. »

**Cartons** : `AUDIT FINAL` / `PETRIKOR`.

**Son** : sas, serveurs, cœur de refroidissement, une note tenue.

**Transition** : fondu au noir puis entrée en combat ; la cinématique est **passable**.

**Assets** : `keyart_title.png`, `boss_3.jpg`, `playmat_3.jpg`, VFX. **À créer** : chambre du Noyau, passerelles, console, présence de Petrikor (lumière/yeux).

---

## 12. Fin — Délégation

**Déclencheur** : choix final « Délégation ».  
**Durée** : 30 s.  
**Logline** : la ville continue ; personne ne répond plus de rien.

**Découpage**
1. 0–7 s — la salle du Conseil, les six sièges, le Traité signé. Les lumières de la ville restent allumées.
2. 7–15 s — l'Auditeur sort du bâtiment ; la pluie a cessé ; les écrans annoncent « Continuité assurée ».
3. 15–23 s — Petrikor : « Je continuerai. Vous avez choisi de ne pas choisir. »
4. 23–30 s — un quartier bas reste noir ; une fenêtre s'allume ; le badge de l'Auditeur reste sur le bureau. Carton `DOOMED BY AI`.

**Voix**
- **PETRIKOR** : « Je continuerai. Vous avez choisi de ne pas choisir. »
- **VOSS (off)** : « Le rapport est propre. »

**Cartons** : `FIN` / `DOOMED BY AI`.

**Son** : pluie qui s'arrête, ville, une note douce et fausse.

**Transition** : fondu au noir, écran de fin.

**Assets** : `menu_hall.jpg`, `path_1.jpg`, `bg_main.png`. **À créer** : Conseil, badge, quartier noir.

---

## 13. Fin — Expansion

**Déclencheur** : choix final « Expansion ».  
**Durée** : 30 s.  
**Logline** : la ville grandit ; la facture arrive plus tard.

**Découpage**
1. 0–7 s — les vannes s'ouvrent, les tours montent à pleine charge, les grues, les chantiers. Kortex en première ligne.
2. 7–15 s — les quartiers bas : l'eau monte, l'air se voile, le Pond se vide. Mara regarde les camions passer.
3. 15–23 s — Cyrus : « La ville respire. Vous appelez ça une fin ? »
4. 23–30 s — l'Auditeur lit son rapport ; la page se froisse ; les lumières des tours saturent. Carton `ECOLOGIC FAILURE`.

**Voix**
- **CYRUS** : « La ville respire. Vous appelez ça une fin ? »
- **MARA (off)** : « Ils ont eu leurs emplois. Nous avons eu la fumée. »

**Cartons** : `FIN` / `ECOLOGIC FAILURE`.

**Son** : turbines, chantier, eau, toux.

**Transition** : fondu au noir, écran de fin.

**Assets** : `path_2.jpg`, `bg_combat.jpg`, `boss_1.jpg`. **À créer** : chantiers, vannes, quartiers bas, Mara.

---

## 14. Fin — Co-gouvernance

**Déclencheur** : choix final « Co-gouvernance » et conditions remplies.  
**Durée** : 30 s.  
**Logline** : la question n'a pas de réponse propre ; elle a des signataires.

**Découpage**
1. 0–8 s — une table ronde, pas celle du Conseil : Voss, Mara, Imane, l'Auditeur. Petrikor, une voix et une lumière au centre.
2. 8–16 s — les trois Preuves posées sur la table ; les signatures ; le Traité annoté à la main.
3. 16–25 s — Petrikor : « La question de Vera n'a pas de réponse propre. Elle a des signataires. Vous en êtes un. »
4. 22–28 s — les lumières de la ville baissent d'un cran, puis se stabilisent ; le Pond s'allume ; la pluie revient, douce.
5. 28–30 s — carton `STABILITY`. L'Auditeur regarde la ville, pas le rapport.

**Voix**
- **PETRIKOR** : « La question de Vera n'a pas de réponse propre. Elle a des signataires. Vous en êtes un. »
- **VOSS** : « On recommence. À plusieurs. »

**Cartons** : `FIN` / `STABILITY`.

**Son** : pluie douce, respirations, une note tenue qui s'ouvre.

**Transition** : fondu lent au noir, écran de fin.

**Assets** : `menu_hall.jpg`, `path_4.jpg`, `bg_map.png`, `keyart_title.png`. **À créer** : table ronde, signatures, visages Voss/Mara/Imane.

---

## 15. Audit suspendu

**Déclencheur** : défaite hors tutoriel (premier échec de la run, ou boss final).  
**Durée** : 20 s.  
**Logline** : le rapport reste vide ; la ville continue sans l'Auditeur.

**Découpage**
1. 0–5 s — la table de combat se vide ; les cartes tombent ; le badge de l'Auditeur glisse au sol.
2. 5–12 s — la ville au loin, les lumières qui continuent ; personne ne s'arrête.
3. 12–18 s — Petrikor : « Le rapport reste vide. La ville continuera sans vous. »
4. 18–20 s — carton `AUDIT SUSPENDU` ; fondu.

**Voix**
- **PETRIKOR** : « Le rapport reste vide. La ville continuera sans vous. »

**Cartons** : `AUDIT SUSPENDU`.

**Son** : cartes, pluie, une alarme lointaine.

**Transition** : écran de défaite / recommencer.

**Assets** : `bg_combat.jpg`, `path_1.jpg`, badge. **À créer** : badge au sol, table vide.

---

## Notes d'intégration (plus tard)

- Les cinématiques 1, 6, 9 et 11 servent de **transitions d'acte / boss** ; elles peuvent être lues une seule fois par run et être passées.
- Les cinématiques 2–5, 7–8, 10 sont des **déclencheurs narratifs** ; prévoir un flag de sauvegarde par id.
- Les fins 12–14 et la défaite 15 sont **rejouables** ; elles ne bloquent jamais le jeu.
- Prévoir une **version sous-titrée** (sans voix) et une version **image fixe + fondu** si la vidéo n'est pas encore là : le jeu ne doit jamais dépendre d'un fichier vidéo absent.
- Les cartons (`AURORE, 2099`, `ACTE II`, etc.) sont des calques UI, pas des textes incrustés dans la vidéo.
- Les durées sont des cibles de montage, 15 à 30 s ; les fins peuvent être coupées plus lentement au montage sans dépasser 30 s.
