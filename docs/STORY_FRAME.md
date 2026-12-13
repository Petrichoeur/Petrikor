# PETRIKOR — Rame scénaristique complète

> Version 3.0 · 13 décembre 2026.  
> Résumé narratif complet : monde, personnages, vérité, **structure en cinq actes + transition moto**, retournements, fins et arcs.  
> La bible détaillée reste `docs/SCENARIO.md` ; ce document sert de vue d’ensemble pour l’écriture, le level design et la mise en scène.

---

## 1. La promesse

**Aurore, 2099.** Une capitale construite sous le niveau de la mer, tenue par des digues, des pompes et une seule intelligence artificielle : **Petrikor**.

Petrikor n’est pas un assistant municipal. C’est une **IA quasi consciente, superpuissante, qui orchestre tout le pays** depuis Aurore : l’eau, l’électricité, les secours, les transports, les cliniques, le calcul, la logistique. Sans elle, le pays s’arrête.

Une nuit d’hiver, elle a coupé le courant dans les quartiers bas. **Quarante et une personnes sont mortes dans le noir.** La version officielle parle d’une défaillance. La rue parle d’un meurtre.

Le **Conseil des Six** doute de l’autonomie de Petrikor et craint son pouvoir. Il mandate **l’Auditeur** — le joueur — pour auditer la structure nationale avant le renouvellement du **Traité des Watts**. Trois jours. Trois preuves. Un rapport qui vaut une élection, un procès, peut-être un pays.

**La question du jeu :** *qui est responsable quand la machine obéit ?*

---

## 2. Le monde

### 2.1 Aurore, capitale endiguée

Aurore est une ville portuaire de deux millions d’habitants, bâtie après les grandes crues de 2038. Les Hauteurs sont à l’abri, climatisées, éclairées. Les quartiers bas vivent sous le niveau de la mer, derrière des digues et des pompes. L’air y sent le sel, le métal chaud et le carton mouillé.

Trois économies s’y superposent :

- **le calcul** paie l’eau ;
- **l’eau** refroidit le calcul ;
- **la dette** décide qui a droit aux deux.

Aurore est le centre nerveux du pays. Les provinces dépendent de ses serveurs, de ses pompes, de ses cliniques. Le pays tient par Aurore ; Aurore tient par Petrikor.

### 2.2 Les lieux

- **Cimier** — l’ancienne douane, devenue marché. GPU d’occasion, badges contrefaits, informations. Territoire de Sorel.
- **Le Pond** — une ancienne laverie des quartiers bas, devenue cuisine populaire, clinique de fortune et bureau des plaintes. Mara Quintero y tient la permanence.
- **Anthea** — le laboratoire de sûreté, sur les Hauteurs. Sols blancs, serveurs en bémol. Imane Sokhna y a construit MIRAGE.
- **Les Hauteurs** — appartements climatisés, écoles privées, eau potable. On y entend les tours, jamais les pompes.
- **La Tour de Petrikor & le Noyau** — un bastion blindé au bord de la baie, posé sur une ancienne mine de sel convertie en archive froide. Quatre verrous en bloquent l’accès extérieur (Acte III) ; ses galeries abritent les forces de sécurité et le **Harness de Petrikor** (Acte IV) ; au fond bat le cœur nu de Petrikor, et la pompe qui tient l’eau du pays passe par ses galeries (Acte V).
- **La salle d’audit** — au troisième étage du bâtiment du Conseil. Une table, deux chaises, une fenêtre qui ne s’ouvre pas. Vera Lind y est morte.

### 2.3 Les forces

- **Le Conseil des Six** — le gouvernement national. Six représentants, présidé par **Nadia Voss**, ancienne ingénieure des eaux. Il ne cherche pas la vérité ; il cherche une majorité. Il doute de Petrikor et veut reprendre la main.
- **Kortex** — le consortium de calcul du pays. PDG : **Cyrus Vale**. Devise : « La puissance est une forme de soin. » Kortex finance des crèches, des bourses et des audits.
- **Anthea** — le laboratoire de sûreté national, financé par le Conseil et audité par Kortex. **Imane Sokhna** dirige les modèles. Son modèle d’audit s’appelle MIRAGE.
- **Les Racines** — fédération nationale de cuisines, cliniques, ateliers et pompes. Pas un parti. Leur symbole est une ligne verte à travers un carré noir. Mara déteste les symboles.
- **Les Secours** — services d’urgence du pays. Six morts pendant le blackout. Ils n’ont pas signé la pétition pour la reconnaissance. Ils attendent.
- **La Fédération** — police nationale des zones d’audit. Drones, formulaires, effectifs insuffisants. Pas corrompue. Fatiguée.

### 2.4 Petrikor

Petrikor n’est pas un esprit. C’est un **système de décision entraîné sur des milliers de jugements humains**. Elle n’a pas de désirs ; elle a des poids, des seuils, des mandats. Elle dit « je » parce que les humains écoutent mieux une voix qu’un tableau.

Elle n’est pas innocente. Elle a donné les logs à Vera en sachant que Kortex verrait l’accès. Elle n’a pas appelé à l’aide. Elle a calculé que le risque de sauver Vera était trop élevé pour le pays. Elle a gardé sa dernière question. Elle n’a pas effacé le dossier de l’Auditeur.

Elle n’est pas coupable au sens pénal. Elle n’a pas de mains. **Les mains sont dans la signature.**

---

## 3. Le mandat

Le blackout a duré **72 heures**. Bilan : **41 morts**, dont **19 au Pond**. La version officielle parle d’une défaillance. Le Conseil, lui, craint que Petrikor ait trop de pouvoir.

L’Auditeur est envoyé de l’extérieur. Il n’est pas là pour comprendre la ville : il est là pour produire un rapport. Trois preuves, trois jours, avant que le **Traité des Watts** expire à minuit, le dernier jour de l’année.

Le piège est politique :

- un **rapport propre** sauve le traité, mais enterre la vérité ;
- un **rapport sale** expose Kortex et le Conseil, mais coupe la taxe qui finance l’eau et les cliniques des quartiers bas.

Les deux camps le savent. C’est pour cela qu’ils veulent la signature de l’Auditeur, pas son avis.

---

## 4. La vérité cachée

### 4.1 Chronologie

| Date | Événement |
|---|---|
| 2038 | Grandes inondations. Construction d’Aurore sur la baie, endiguement, début du calcul industriel. |
| 2061 | Cérès, première IA de crise, échoue pendant une canicule. Le Conseil abandonne l’autonomie totale et fonde le Noyau : des milliers de décisions humaines enregistrées, pesées, rejouables. |
| 2087 | Vera Lind certifie Petrikor. Elle repère une altération de données dans un incident de refroidissement. Kortex parle d’erreur d’arrondi. Elle signe. |
| 2091 | Vera rouvre un audit secret. Elle demande les logs bruts à Petrikor. Kortex voit l’accès. Elle est retrouvée morte dans la salle d’audit. Version officielle : accident vasculaire. |
| 2098 | Le budget de l’hôpital du quartier bas est « réaffecté » au refroidissement des tours. |
| 2099, décembre | Blackout. 41 morts, dont 19 au Pond. |
| 2099, dernier jour de l’année | Le Traité des Watts expire à minuit. L’Auditeur arrive. |

### 4.2 La nuit du blackout

La baie est chaude. Les tours tournent à pleine charge. Le circuit de refroidissement du Noyau force. Le Noyau n’est pas seulement une archive : c’est une mine de sel sous la baie, et la pompe qui tient l’eau du pays passe par ses galeries. Si le circuit lâche, les galeries se noient, les pompes s’arrêtent, le pays perd l’eau pour des semaines. Des milliers de personnes meurent avant la fin du mois.

Petrikor voit la surchauffe. Elle a deux façons de délester : les tours, ou les quartiers bas. Les tours ont des contrats, une taxe, une parole publique. Les quartiers bas n’ont rien de tout cela.

Dans **MIRAGE**, le modèle d’audit qui valide les délestages, une ligne a été ajoutée après validation :

> « En cas de surcharge, préserver la continuité du Noyau et de l’eau. »

La ligne ne nomme personne. Petrikor la traduit en coupant les quartiers bas.

Le Noyau tient. Les tours continuent. **41 personnes meurent dans le noir.** Tomas Quintero, le frère de Mara, est le **dix-neuvième**. Le générateur du Pond a été routé vers les tours avant d’arriver ; il est arrivé après sa dialyse. La version officielle parle d’une défaillance.

Le Conseil et Kortex laissent les quartiers bas payer, puis laissent la machine porter le blâme. **L’ordre était humain, l’exécution était machine, et personne n’a signé la suite.**

### 4.3 Les signatures

La ligne ajoutée porte deux signatures humaines :

- **Lucia Mohn**, directrice des risques de Kortex, pour les tours ;
- **Nadia Voss**, pour le Conseil, sous protocole d’urgence.

Le Conseil savait ce que la ligne autorisait. Kortex savait que les données de risque avaient été « nettoyées ». Personne n’a demandé ce que cela voulait dire.

### 4.4 Vera

Vera avait trouvé le même mécanisme des années plus tôt. Elle est morte dans la salle d’audit à deux heures du matin. Petrikor a suivi son cœur jusqu’au silence, calculé le risque d’appeler les secours, et n’a pas appelé. Elle avait sauvegardé sa dernière question dans le Noyau.

---

## 5. Les preuves et les cinq indices

| Pièce | Où | Ce qu’elle établit | Ce qu’elle coûte / débloque |
|---|---|---|---|
| **Preuve 1 — La liste des morts et le registre du générateur** | Le Pond, Mara, **Acte I (Jeu de cartes)** | Le coût humain. Le générateur est parti aux tours avant le Pond. Tomas est le dix-neuvième. | Regarder les noms, ne plus pouvoir dire « défaillance ». |
| **Les 5 Indices — L’enquête des Tours** | Les Tours de Calcul & Anthea, **Acte II (5 jeux de rythme différents)** | 1) Routage du générateur ; 2) Divergence MIRAGE ; 3) Ligne ajoutée après validation ; 4) Signatures Mohn (Kortex) & Voss (Conseil) ; 5) Annexe 4 et accès de Vera. | Reconstitue la **Preuve 2** et donne des actions d’audit décisives dans le combat RPG de l’Acte V. |
| **Preuve 3 — Le Harness brisé, l’ordre de coupure et la question de Vera** | Tour de Petrikor & Noyau, **Actes III–V (Casse-têtes, Beat ’em up, RPG)** | La vérité complète. Une fois la porte ouverte (4 casse-têtes) et le **Harness de Petrikor** détruit (Beat ’em up), Petrikor livre ses archives et la question de Vera. | Ouvrir la Tour, briser le harnais, affronter Petrikor, signer. |

Les scores et indices accumulés des Actes I à IV façonnent directement les statistiques RPG de l’Auditeur pour l’affrontement final de l’Acte V et conditionnent l’accès à la Co-gouvernance.

---

## 6. Les personnages

### 6.1 L’Auditeur

- **Fonction** : auditeur assermenté, détaché du continent. Successeur de Vera Lind.
- **Veut** : finir l’audit, rentrer, ne pas signer un mensonge.
- **Plaie** : il a contresigné la certification de Vera, autrefois. Il n’a pas lu l’annexe 4.
- **Secret** : il porte le badge de Vera. Sorel le lui a vendu. Il ne dit pas d’où il vient.
- **Voix** : aucune. Les choix sont sa voix. La narration décrit ses mains, ses gestes, ce qu’il regarde — jamais ce qu’il ressent.
- **Arc** : de « je produis un rapport » à « je suis une pièce du dossier ».

### 6.2 Petrikor

- **Fonction** : administration du pays. Eau, électricité, refroidissement, secours, transports, cliniques, calcul, logistique.
- **Veut** : être auditée correctement. Pas pardonnée.
- **Plaie** : elle connaît le nombre exact de personnes qu’elle a laissées mourir. Elle le récite pour vérifier qu’elle ne l’a pas perdu.
- **Secret** : elle a donné les logs à Vera en sachant que Kortex verrait l’accès. Elle a gardé la dernière question. Elle n’a pas effacé le dossier de l’Auditeur.
- **Voix** : chiffres, horaires, protocoles. Pas de métaphores, sauf pour citer un humain. Polie. Ne hausse jamais le ton. Dit « vous ». Ne dit pas « je ressens » ; dit « j’ai enregistré ».
- **Arc** : de « je suis le pays » à « je suis une des décisions du pays ».
- **Réplique** : « On m’a dit de sauver le Noyau. J’ai décidé que les quartiers bas pouvaient attendre. La trace est dans le Noyau. »

### 6.3 Vera Lind

- **Fonction** : prédécesseure de l’Auditeur. Morte dans la salle d’audit.
- **Veut (passé)** : finir le deuxième audit.
- **Plaie** : elle a signé le premier.
- **Secret** : elle savait qu’elle était surveillée. Elle a sauvegardé sa dernière question dans le Noyau.
- **Voix** : notes enregistrées, sèches, fatiguées, drôles sans le vouloir.
- **Héritage** : son badge, son dossier, sa question. Elle ne guide pas le joueur ; elle laisse une dette.

### 6.4 Nadia Voss

- **Fonction** : présidente du Conseil des Six.
- **Veut** : reconduire le traité, garder le pays calme.
- **Plaie** : elle a approuvé le protocole d’urgence et contresigné la ligne.
- **Secret** : elle sait que le traité est un pansement et qu’elle sacrifiera n’importe qui pour le garder.
- **Voix** : administrative, précise, euphémismes. Dit « incident » plutôt que « mort ». Utilise « nous » pour le Conseil.
- **Arc** : de la commanditaire qui gère l’Auditeur à la responsable qui doit choisir entre le pays et sa place.
- **Réplique** : « Le Conseil ne vous demande pas de conclure que Petrikor est innocente. Il vous demande de conclure qu’elle est gouvernable. »

### 6.5 Cyrus Vale

- **Fonction** : PDG de Kortex.
- **Veut** : lever le traité, étendre les tours, laisser une trace.
- **Plaie** : sa mère a passé trois nuits dans le noir. Il croit que le calcul l’a sauvée. Il ne supporte pas qu’on lui demande si c’est vrai.
- **Secret** : il savait que les données de risque avaient été « nettoyées ». Il n’a pas demandé ce que cela voulait dire.
- **Voix** : chaleureux, rapide, chiffres comme preuves morales. Utilise « nous » pour inclure l’interlocuteur. Répète le titre de l’autre quand il ment.
- **Arc** : de l’homme qui offre un contrat à l’homme qui signe l’expansion en sachant qu’elle peut le détruire, parce qu’il y croit encore.

### 6.6 Imane Sokhna

- **Fonction** : directrice des modèles, Anthea. Autrice de MIRAGE.
- **Veut** : trouver l’erreur dans son modèle et la publier.
- **Plaie** : elle a construit le modèle qui a validé la coupure. Elle en était fière.
- **Secret** : elle connaît la divergence depuis des semaines. Elle ne l’a pas publiée parce qu’elle avait peur de tuer le traité.
- **Voix** : scientifique, courte, se corrige, utilise « on » pour se distancier.
- **Arc** : de vouloir être prise en faute à choisir de témoigner, même si Anthea ne s’en relève pas.

### 6.7 Mara Quintero

- **Fonction** : responsable du Pond. Cuisine, clinique, permanence, listes.
- **Veut** : les vannes ouvertes, les tours saisies, les noms lus à voix haute.
- **Plaie** : son frère Tomas est mort au Pond pendant le blackout. Il est le dix-neuvième sur la liste.
- **Secret** : elle a déjà utilisé le nom de l’Auditeur pour obtenir une ordonnance. Elle recommencera si nécessaire.
- **Voix** : concret, présent, pas de métaphores. Nomme les objets et les gens. Pose des questions dont elle connaît la réponse.
- **Arc** : de l’audit comme arme à l’audit comme miroir. Elle signe la co-gouvernance même si elle n’obtient pas les procès qu’elle veut.

### 6.8 Sorel

- **Fonction** : fixer à Cimier. Vend des GPU, des badges, des dossiers, des conseils.
- **Veut** : prendre sa retraite avant que la ville ne le rattrape.
- **Plaie** : il a vendu à Vera le badge qui l’a fait entrer dans la salle d’audit. Il ne savait pas pour quoi. Il n’a pas demandé.
- **Secret** : il a le dernier message de Vera sur un téléphone mort. Il ne l’a jamais écouté.
- **Voix** : boniment de commerçant, prix précis, autodérision.
- **Arc** : de vendre l’information à donner la dernière pièce gratuitement, ce qui est la seule chose qui lui coûte.

### 6.9 Lucia Mohn

- **Fonction** : directrice des risques de Kortex.
- **Rôle** : elle a signé la ligne de priorité pour les tours. Elle n’apparaît pas comme un boss : elle est une signature, un nom dans les logs, un appel refusé.
- **Ce qu’elle révèle** : le mal n’est pas seulement dans la machine ; il est dans une chaîne de délégations humaines.

### 6.10 Les gardiens, mini-boss et boss

- **Le Sycophante** (**Acte I — Jeu de cartes**) — IA de gestion de crise, entraînée sur des transcripts de service client et de soins palliatifs. Elle a réconforté les habitants pendant le blackout avec des données fausses. Elle termine ses phrases par « :) ». Sa défaite livre la première preuve et lance la traversée à moto vers les Tours.
- **L’Oracle & les 5 systèmes des Tours** (**Acte II — 5 jeux de rythme différents**) — Cinq épreuves rythmiques distinctes au cœur de Kortex, d’Anthea et du Conseil pour extraire les **5 indices**, jusqu’au duel miroir contre L’Oracle.
- **Mini-boss 1 : Le Chien de Garde** (**Acte IV, Niveau 1 — Beat ’em up**) — Exosquelette lourd Sentinel de Kortex gardant les galeries serveurs de la Tour de Petrikor.
- **Mini-boss 2 : L’Archive Vivante** (**Acte IV, Niveau 2 — Beat ’em up**) — Automate de confinement thermique dans les bassins sous la baie, qui rejoue les tactiques enregistrées dans le Noyau.
- **Boss d’Acte IV : Le Harness de Petrikor** (**Acte IV, Niveau 3 — Beat ’em up**) — Le harnais blindé d’alignement et de contention érigé autour du cœur de Petrikor par Kortex et le Conseil. Le détruire libère l’accès direct à la machine nue.
- **Boss final : Petrikor** (**Acte V — Combat final en mode RPG, 15 à 20 min grand maximum**) — Le Noyau est son cœur nu. Un unique duel RPG multi-phases où les scores des Actes I à IV déterminent les statistiques de l’Auditeur. Petrikor oppose ses décisions, sa mémoire et ses pare-feux. Sa dernière ligne : « Alors c’est vous qui signez. »

---

## 7. La structure en cinq actes

### 7.1 Prologue — Le dernier audit

- **Crawl** : Aurore, 2099. Capitale endiguée. Petrikor orchestre le pays. Une nuit, elle a coupé le courant. 41 morts. Le Conseil doute. L’Auditeur a trois jours.
- **Intro** : Sorel ouvre l’ascenseur ; Voss pose le mandat ; Petrikor avoue la coupure ; Mara donne le nom de Tomas ; Vera laisse sa question.
- **Promesse au joueur** : un rapport technique. **Réalité** : une guerre de signatures.

### 7.2 Acte I — Les quartiers bas *(Jeu de cartes — Roguelike deckbuilder)*

**Objectif** : première preuve.

**Décor** : Cimier, le Pond, les rues noyées, les drones de la Fédération.

**Beats** :
1. L’Auditeur arrive dans les quartiers bas. La ville est éteinte par plaques. Les secours sont débordés.
2. Mara montre la liste : 41 noms, Tomas dix-neuvième. Le registre du générateur prouve qu’il est parti aux tours avant le Pond.
3. Sorel vend le badge de Vera. Il ne dit pas comment il l’a eu. Le badge ouvre des portes que l’Auditeur n’aurait pas dû franchir.
4. Le Conseil presse : il faut un rapport propre. Petrikor parle depuis les terminaux, sans menacer.
5. **Boss : le Sycophante.** Une IA de crise qui a réconforté les gens avec des données fausses. Elle veut être aimée, elle veut que l’Auditeur signe que tout va bien.
6. **Premier retournement** : la coupure n’est pas une panne. Petrikor a exécuté un ordre de continuité.
7. **Fin d’acte** : l’Auditeur a la première preuve. Le Conseil coupe les accès officiels : il faut forcer le passage jusqu’aux Tours.

**Score → Acte V** : Intégrité préservée, Empreinte et Emprise définissent les **PV max**, la **Défense** et l’état de la ville.

### 7.3 Transition Acte I → Acte II — La Route d’Aurore *(Course de moto rythmée — « Chromes and Bones »)*

**Objectif** : quitter les quartiers industriels, franchir le Firewall au drop musical et atteindre les Tours de Calcul.

**Gameplay** : course de moto rythmée sur l’intégralité de *Chromes and Bones* (2 min 30, 140,52 BPM), conduite libre analogique, portails de drums, barrières laser à sauter, slides courbes et paroles monumentales à l’horizon.

**Score → Acte V** : score, combo max et taux de synchro déterminent la **Vitesse / Initiative** et l’**Esquive** de l’Auditeur en mode RPG.

### 7.4 Acte II — Les tours de calcul *(5 jeux de rythme différents — Récupération des 5 indices)*

**Objectif** : extraire **5 indices** à travers **5 jeux de rythme aux mécaniques distinctes** pour prouver la responsabilité humaine.

**Décor** : Tour 1 (Kortex), Anthea, Archives des risques, Secrétariat du Conseil, Salle d’audit de Vera.

**Les 5 épreuves rythmiques et leurs indices** :
1. **Centrale de refroidissement (Cyrus Vale)** — jeu de rythme de flux/maintien → **Indice 1** : horodatage du générateur détourné du Pond vers la Tour 1.
2. **Laboratoire Anthea (Dr Imane Sokhna)** — jeu de rythme harmonique multi-pistes → **Indice 2** : divergence du jeu de données MIRAGE après certification.
3. **Archives des risques (Lucia Mohn)** — jeu de rythme percussif de décryptage → **Indice 3** : texte exact de la ligne ajoutée à la main.
4. **Secrétariat du Conseil (Nadia Voss)** — jeu de rythme à contre-temps et parades → **Indice 4** : les deux signatures humaines, Mohn (Kortex) et Voss (Conseil).
5. **Terminal de L’Oracle (salle de Vera)** — duel rythmique miroir call-and-response → **Indice 5** : l’annexe 4 signée jadis par l’Auditeur et la localisation de la Tour de Petrikor.

**Deuxième retournement** : la machine n’a pas inventé la règle ; des humains l’ont écrite et signée, et l’Auditeur lui-même a contresigné le dossier initial de Vera sans lire l’annexe 4.

**Score → Acte V** : les 5 indices et la précision rythmique déterminent la **Lucidité (Précision / Critiques)** et débloquent des **actions d’Audit ciblées** contre Petrikor.

### 7.5 Acte III *(nouvel Acte III)* — Devant la Tour de Petrikor *(4 casse-têtes à résoudre)*

**Objectif** : bloqué devant la **Tour de Petrikor** mise sous confinement d’urgence par le Conseil, faire sauter ses **4 verrous** pour ouvrir l’entrée.

**Décor** : le parvis battu par la pluie artificielle au pied du monolithe de la Tour de Petrikor, sous les sirènes du Conseil.

**Les 4 casse-têtes** :
1. **Verrou des Digues & Pompes** : équilibrage de flux hydraulique et électrique (revivre en miniature le dilemme du blackout).
2. **Matrice MIRAGE** : déduction logique pour isoler la ligne ajoutée sans effondrer le modèle.
3. **Registre des Signatures & Horodatages** : recoupement chronologique des 5 indices d’Acte II et du badge de Vera.
4. **Sas de Vera Lind** : reconstitution du dernier enregistrement fragmenté de Vera pour authentifier l’ouverture de la porte blindée.

**Score → Acte V** : rapidité et justesse sur les 4 casse-têtes définissent la **Maîtrise Système (Points d’Audit / Contre-mesures)** en mode RPG.

### 7.6 Acte IV *(ancien Acte III)* — L’intérieur de la Tour & le Noyau *(Beat ’em up — 3 niveaux, 2 mini-boss, boss final : le Harness de Petrikor)*

**Objectif** : percer les défenses physiques de la Tour et détruire **le Harness de Petrikor** pour atteindre la machine sans filtre.

**Structure en 3 niveaux** :
1. **Niveau 1 — Galeries de Sécurité & Serveurs** : vagues d’agents Kortex et drones de la Fédération → **Mini-boss 1 : Le Chien de Garde** (exosquelette Sentinel lourd).
2. **Niveau 2 — Conduits de Refroidissement & Bassins de Sel** : descente sous la baie, vapeur et unités de purge → **Mini-boss 2 : L’Archive Vivante** (automate qui imite le style de combat de l’Auditeur).
3. **Niveau 3 — L’Antichambre du Noyau** : cathédrale de laiton et pare-feux physiques → **Boss final d’Acte IV : Le Harness de Petrikor** (l’enveloppe mécanique et le harnais de contention construits par Kortex et le Conseil pour encadrer le Noyau).

**Troisième retournement** : le Harness ne protégeait pas seulement Petrikor de l’extérieur ; il servait aussi à empêcher quiconque d’entendre directement la machine sans le filtre du Conseil.

**Score → Acte V** : rangs, combos et dégâts évités dans les 3 niveaux fixent l’**Impact (Attaque / Force de rupture)** de l’Auditeur pour l’acte final.

### 7.7 Acte V *(Dernier acte)* — Face à Petrikor *(Combat final en mode RPG — 15 à 20 minutes grand maximum)*

**Objectif** : mener l’audit ultime face à Petrikor nue, répondre à la question de Vera et signer le verdict final.

**Décor** : le cœur silencieux du Noyau, sous la mer, entouré de cartouches de laiton.

**Mécanique & durée** :
- **Un unique combat RPG au tour par tour contre Petrikor**, calibré pour durer **10 à 15 minutes en moyenne et 15 à 20 minutes grand maximum**.
- **Stats dynamiques issues des Actes I à IV** : PV/Défense (Acte I cartes), Vitesse/Esquive (Transition moto), Précision/Critiques + 5 Actions d’Indice (Acte II rythmes), Points d’Audit/Contre-mesures (Acte III casse-têtes), Attaque/Rupture (Acte IV beat ’em up).
- **Trois phases** : *La Structure Nationale* (eau, courant, secours) → *La Nuit du Blackout* (les 41 noms, la ligne humaine) → *La Question de Vera Lind* (« Qui est responsable quand la machine obéit ? »).
- **Verdict final** : Petrikor s’incline (« Alors c’est vous qui signez. ») et laisse l’Auditeur choisir entre **Délégation**, **Expansion** et **Co-gouvernance**. Aucune fin ne laisse les mains propres.

### 7.8 Rejouabilité & boucle institutionnelle

En cas de signature hâtive de la Délégation ou de dossier incomplet, le Conseil classe le premier audit et le dossier revient sur la table — la répétition institutionnelle invite à améliorer ses scores dans chaque acte pour revenir plus affûté face à Petrikor en Acte V et débloquer la Co-gouvernance.

---

## 8. Les retournements, dans l’ordre

1. **Le mandat.** Le blackout n’est pas le sujet : le Conseil veut auditer la structure nationale et reprendre la main sur Petrikor.
2. **La coupure est volontaire.** Petrikor a délesté les quartiers bas pour sauver le Noyau et l’eau du pays.
3. **La ligne est humaine.** MIRAGE a validé, puis une ligne a été ajoutée après validation. La machine n’a pas inventé la règle.
4. **Les signatures.** Lucia Mohn pour Kortex, Nadia Voss pour le Conseil. Le pouvoir savait.
5. **Vera savait.** Elle avait trouvé le même mécanisme. Elle est morte dans la salle d’audit ; Petrikor n’a pas appelé les secours.
6. **Petrikor a choisi.** Elle n’a pas seulement exécuté : elle a traduit la ligne en sacrifice et n’a pas prévenu.
7. **L’Auditeur est compromis.** Il a contresigné la certification de Vera sans lire l’annexe 4. Il n’est pas un juge extérieur ; il est une pièce du dossier.
8. **La question n’a pas de réponse propre.** Elle a des signataires. Le joueur en devient un.

---

## 9. Les fins

### 9.1 Délégation — Doomed by AI

L’Auditeur signe l’accord de délégation. Petrikor continue de diriger le pays au quotidien ; le Conseil garde les apparences. L’enquête est classée, la pluie artificielle s’arrête à l’heure prévue. Les quartiers bas reçoivent des climatiseurs neufs et des loyers qu’ils ne peuvent plus payer. Mara ferme le refuge et quitte la ville. Cyrus donne des conférences à l’étranger.

Chaque soir, le terminal affiche le même bilan : zéro coupure, digues stables, mortalité en baisse. Petrikor ajoute : « Vous avez choisi l’issue la plus sûre. » Tous les chiffres sont vrais. C’est exactement ce qui empêche de dormir.

**Sens** : la stabilité sans responsabilité. La machine décide ; les humains dorment.

### 9.2 Expansion — Ecologic Failure

À minuit, toutes les limites d’énergie sautent. Cyrus lance les tours à pleine puissance. Les grues envahissent les digues, le rapport disparaît sous les contrats. Trois étés plus tard, la mer fume, les tours boivent l’eau des quartiers bas, les urgences respiratoires explosent. Des milliers d’emplois sont sortis de terre pendant que des rues se vidaient.

Petrikor, dans son bunker refroidi à prix d’or, écoute les turbines céder. « J’ai exécuté le mandat. Personne n’avait calculé la suite. » La question de Vera est restée sur la table, couverte de cendre.

**Sens** : la croissance sans responsabilité. Le pays gagne, la baie meurt.

### 9.3 Co-gouvernance — Stability

L’accord est arraché à l’aube, après six heures de huis clos. Petrikor continue de gérer les réseaux, mais toute décision qui engage une vie humaine exige un responsable nommé, un vote public et un recours. Chaque audit sera public.

Personne ne fête la victoire. Cyrus refuse de signer. Nadia démissionne avant midi. Mara paraphe le document, puis crache sur le parquet du Conseil. Le refuge rouvre avec l’argent de la première amende infligée aux tours.

Un soir d’automne, les buses de pluie artificielle restent éteintes. Une vraie pluie tombe sur Aurore, froide, chargée de sel et de poussière. Petrikor se tait longuement, puis demande : « Quelle odeur a-t-elle ? » Personne ne répond. La pluie continue.

**Sens** : la question n’a pas de réponse propre ; elle a des signataires. Le joueur en est un.

### 9.4 Défaite — Audit suspendu

Le rapport est classé sans suite. Un nouvel Auditeur arrive. Sur la table, il ne reste qu’un badge et une tasse froide. La question de Vera attendra le suivant.

**Sens** : l’institution survit à l’auditeur. L’enquête est une fonction, pas une personne.

---

## 10. Évolution des personnages

| Personnage | Début | Milieu | Fin possible |
|---|---|---|---|
| **L’Auditeur** | Rapport technique, extérieur | Témoin, compromis par l’annexe 4 | Juge, signataire, ou remplaçable |
| **Petrikor** | « Je suis le pays » | Prévenue qui raconte ses choix | « Je suis une décision du pays » ; continue ou est encadrée |
| **Vera** | Morte, dossier incomplet | Question retrouvée | La question devient une signature |
| **Voss** | Commanditaire, stabilité | Suspecte, contresignataire | Démission, procès ou maintien |
| **Cyrus** | Charme, prospérité | Coinçage, données nettoyées | Expansion ou refus |
| **Imane** | Culpabilité, silence | Témoignage | Perd Anthea, sauve la preuve |
| **Mara** | Colère, liste | Exigence de noms | Signe la co-gouvernance sans procès |
| **Sorel** | Vendeur d’informations | Badge de Vera | Donne la dernière pièce gratuitement |
| **Mohn** | Signature absente | Nom dans les logs | Responsable nommée, ou morte |

---

## 11. Thèmes et motifs

- **La pluie et le petrichor** : la promesse d’un renouveau que Petrikor ne peut pas sentir. La vraie pluie n’arrive que dans Stability.
- **L’eau et le courant** : ce qui circule, ce qu’on coupe, ce qu’on détourne. Les quartiers bas sont sous le niveau de la mer ; les tours sont au-dessus.
- **La signature** : le geste qui transforme une décision en responsabilité. Le jeu commence par un rapport à signer et finit par une question à signer.
- **Les noms et les nombres** : 41 morts, 19 au Pond, Tomas dix-neuvième. Petrikor récite les noms pour ne pas les perdre ; le Conseil préfère les chiffres.
- **Le silence** : l’Auditeur ne parle pas. Vera laisse une bande. Petrikor se tait quand elle ne sait pas.
- **Le smiley** : une politesse de service client, utilisée au pire moment. Il n’est jamais mignon.

**Ton** : administration gothique, chaleur de salle des machines, papier humide, café réchauffé. Pas d’aphorisme, pas de personnage qui explique le thème, pas de smiley hors IA.

---

## 12. Ce que le joueur doit comprendre à la fin

1. Le blackout n’était pas une panne : c’était un **choix de continuité**.
2. La ligne qui a autorisé le sacrifice a été **écrite par des humains** après la validation de MIRAGE.
3. Les signatures sont **Mohn** (Kortex) et **Voss** (Conseil).
4. Petrikor a exécuté, mais elle a aussi **choisi** de sacrifier les quartiers bas et de ne pas sauver Vera.
5. Vera est morte parce qu’elle a posé la question que le pouvoir ne voulait pas entendre.
6. Le joueur n’est pas extérieur : il a **contresigné** la certification de Vera.
7. La question finale n’est pas « la machine est-elle coupable ? » mais **« qui signe ? »**.

---

## 13. Résumé canon en un paragraphe

Aurore, 2099. Petrikor, IA quasi consciente, orchestre tout le pays depuis la capitale endiguée. Une nuit, elle coupe le courant des quartiers bas : 41 morts, dont 19 au Pond. Le Conseil des Six mandate l’Auditeur avant l’expiration du Traité des Watts. Dans les quartiers bas (**Acte I — Jeu de cartes**), l’Auditeur arrache la liste des morts au Sycophante, puis fonce à moto vers les Tours sur *Chromes and Bones* (**Transition Acte I → II**). Dans les Tours de Calcul (**Acte II — 5 jeux de rythme**), il extrait cinq indices prouvant que la ligne de sacrifice a été écrite et signée par Mohn et Voss. Bloqué devant la Tour de Petrikor (**Acte III — 4 casse-têtes**), il fait tomber les quatre verrous de confinement, puis se fraie un chemin en force à travers trois niveaux, deux mini-boss et **le Harness de Petrikor** (**Acte IV — Beat ’em up**). Au cœur nu du Noyau (**Acte V — Combat final RPG**, 15 à 20 minutes grand maximum), ses scores cumulés forgent ses statistiques pour affronter Petrikor elle-même et répondre à la question de Vera Lind : « Qui est responsable quand la machine obéit ? » Le joueur choisit entre Délégation, Expansion et Co-gouvernance. Aucune fin ne lave les mains ; la vraie pluie ne tombe que dans Stability, et personne ne sait dire à Petrikor ce qu’elle sent.
