# PETRIKOR — Brief d'illustration des cartes

> Refonte des noms, des pools et des images. Ce document remplace les plaques `art_plate_1` à `art_plate_8` : chaque carte a un nom de fichier propre, une description de base et une description améliorée. Les fichiers `data/` ne sont pas modifiés.

## 0. Mode d'emploi

**Périmètre.** 200 cartes jouables : 50 par famille, réparties en 22 Modèles, 14 Améliorations et 14 Tactiques. Chaque carte possède une amélioration unique, soit 200 illustrations de base et 200 illustrations améliorées.

**Spécifications image.** PNG 1600 × 900 px, 16:9, sRGB, fond opaque. Aucun texte, aucun logo, aucun cadre, aucune interface dans l'image : le jeu dessine la carte. Le sujet reste dans les 80 % centraux. Le bas de l'image (15 %) reste calme pour le bandeau de nom.

**Style commun.** Encre et néon sur fond noir profond, formes nettes, halo discret, motifs de circuits, lumière rasante. Ambiance cyberpunk et mystique, sans visage réel ni marque réelle. Les palettes de famille sont détaillées dans `docs/CARDS_NAMING_GUIDE.md`.

**Nommage.** `{famille}_{type}_{slug}.png`, en snake_case, sans accent. La version améliorée ajoute `_up` : `dense_model_nestseek_v4_1_1t.png` et `dense_model_nestseek_v4_1_1t_up.png`. Les ids des cartes suivent exactement le même radical, ce qui rend le lien carte-fichier vérifiable.

**Cadrage.** Quatre notes standard :

- `P` — Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- `O` — Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- `L` — Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- `S` — Scène · action lisible au centre · zone sûre 80 % · bords libres

**Halo des versions améliorées.** Chaque illustration `_up` reçoit un halo lumineux très léger, doré pour Dense et GOFAI, cyan pour MoE et Latent. Le halo reste périphérique : il ne masque ni le sujet, ni les détails, ni la zone de sécurité. La description améliorée ci-dessous est la variation à peindre ; le halo est un traitement de post-production, pas un nouveau sujet.

**Une seule amélioration par carte.** Les visuels `_up` correspondent à l'amélioration unique décrite dans `docs/CARD_UPGRADES.json`. Une carte ne peut être améliorée qu'une fois par instance ; il n'existe pas de version `_up2`.

---

## Dense — 50 cartes

Kortex, calcul industriel, laiton et ambre.

### Modèles (22)

#### dense_model_vela_3b · Vela 3B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 2/1 · **Mots-clés** : —
- **Règle** : À l'arrivée : 1 dégât à un Modèle ennemi.
- **Visuel** : Un cube de calcul compact aux arêtes vives, posé sur une grille de serveurs ; une seule LED ambre pulse à son sommet. Poussière en suspension, halo orange.
- **Fichier** : `dense_model_vela_3b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Vela 3B+** — Même sujet, avec une veine de cuivre incandescente ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_vela_3b_up.png`

#### dense_model_vela_7b · Vela 7B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Deux cubes de calcul empilés, reliés par un câble de cuivre incandescent, dans un couloir de baie vitrée. Lumière rasante ambre, reflets de chaleur.
- **Fichier** : `dense_model_vela_7b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Vela 7B+** — Même sujet, avec une veine de cuivre incandescente ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_vela_7b_up.png`

#### dense_model_vela_13b · Vela 13B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un cube de calcul fendu en trois lames parallèles, chacune projetant une ombre différente sur un sol de basalte. Palette ambre et noir, brume légère.
- **Fichier** : `dense_model_vela_13b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Vela 13B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_vela_13b_up.png`

#### dense_model_kren_8_4_8b · Kren 8.4 8B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 4/2 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un châssis de serveur trapu à quatre pattes magnétiques, comme un buffle de métal, dans un hangar de calcul. Poussière ocre, éclairage industriel.
- **Fichier** : `dense_model_kren_8_4_8b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Kren 8.4 8B+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_kren_8_4_8b_up.png`

#### dense_model_kren_8_4_36b_a4b · Kren 8.4 36B A4B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 4/4 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une tour de calcul octogonale, ceinturée de quatre anneaux de laiton, au centre d'une fosse de refroidissement. Vapeur orange, perspective monumentale.
- **Fichier** : `dense_model_kren_8_4_36b_a4b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Kren 8.4 36B A4B+** — Même sujet, avec un anneau de laiton gravé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_kren_8_4_36b_a4b_up.png`

#### dense_model_kren_8_4_70b · Kren 8.4 70B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un colosse de serveurs à dos de dissipateurs, gravissant une rampe de béton, des câbles traînant comme des racines. Plan large, chaleur visible.
- **Fichier** : `dense_model_kren_8_4_70b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Kren 8.4 70B+** — Même sujet, avec un anneau de laiton gravé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_kren_8_4_70b_up.png`

#### dense_model_nestseek_v4_1_180b · NestSeek v4.1 180B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un monolithe noir aux veines de laiton, posé seul dans une plaine de serveurs éteints ; une lentille ambre s'ouvre à mi-hauteur. Composition symétrique, halo discret.
- **Fichier** : `dense_model_nestseek_v4_1_180b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **NestSeek v4.1 180B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_nestseek_v4_1_180b_up.png`

#### dense_model_nestseek_v4_1_1t · NestSeek v4.1 1T
- **Type** : Modèle · **Famille** : Dense · **Coût** : 6 GPU · **Rareté** : rare · **ATQ/VIE** : 7/7 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un cube monumental suspendu au-dessus d'une mer de circuits, retenu par quatre câbles de cuivre ; des éclairs orange courent à sa surface. Plan très large, échelle écrasante.
- **Fichier** : `dense_model_nestseek_v4_1_1t.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **NestSeek v4.1 1T+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_nestseek_v4_1_1t_up.png`

#### dense_model_nestseek_v3_2_70b · NestSeek v3.2 70B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un monolithe incliné, à demi enfoui dans le sable noir d'une plage de calcul, une fissure lumineuse traversant son flanc. Lumière froide sur pierre chaude.
- **Fichier** : `dense_model_nestseek_v3_2_70b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **NestSeek v3.2 70B+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_nestseek_v3_2_70b_up.png`

#### dense_model_orion_70b · Orion 70B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une statue de serveur à tête de chasseur, arc de câbles tendu, debout devant un ciel de particules ambre. Silhouette héroïque, contre-jour.
- **Fichier** : `dense_model_orion_70b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Orion 70B+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_orion_70b_up.png`

#### dense_model_orion_180b · Orion 180B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un chasseur de calcul aux épaules couvertes de radiateurs, marchant dans une forêt de pylônes. Brume orange, pas lourds, éclats de verre.
- **Fichier** : `dense_model_orion_180b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Orion 180B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_orion_180b_up.png`

#### dense_model_orion_405b · Orion 405B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 6 GPU · **Rareté** : rare · **ATQ/VIE** : 7/7 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un colosse à tête de constellation, chaque étoile étant une LED ambre, les pieds dans un lac de lave de refroidissement. Plan large, mythologique et industriel.
- **Fichier** : `dense_model_orion_405b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Orion 405B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_orion_405b_up.png`

#### dense_model_aurore_1_24b · Aurore-1 24B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/5 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Une sphère de calcul cuivrée, posée sur un toit de la ville basse, reflétant les néons des quartiers inondés. Ambiance de pluie, halo ambre.
- **Fichier** : `dense_model_aurore_1_24b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Aurore-1 24B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_aurore_1_24b_up.png`

#### dense_model_aurore_2_72b · Aurore-2 72B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 5/7 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une sphère de calcul fendue en deux hémisphères, reliée par un pont de lumière, au-dessus d'une digue. Palette ambre et bleu nocturne.
- **Fichier** : `dense_model_aurore_2_72b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Aurore-2 72B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_aurore_2_72b_up.png`

#### dense_model_bastion_9b · Bastion 9B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un cube de calcul bas et large, hérissé de plaques de blindage, devant une porte de dépôt. Lumière de projecteur, poussière de ciment.
- **Fichier** : `dense_model_bastion_9b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Bastion 9B+** — Même sujet, avec un anneau de laiton gravé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_bastion_9b_up.png`

#### dense_model_bastion_34b · Bastion 34B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une forteresse de serveurs à quatre étages, chaque fenêtre une fente ambre, entourée de fils barbelés de fibre optique. Plan large, ambiance de siège.
- **Fichier** : `dense_model_bastion_34b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Bastion 34B+** — Même sujet, avec une veine de cuivre incandescente ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_bastion_34b_up.png`

#### dense_model_fonte_12b · Fonte 12B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : 1 dégât à tous les Modèles ennemis.
- **Visuel** : Une gueule de four de calcul, métal encore rouge, des lingots de données coulant sur un rail. Chaleur tangible, étincelles.
- **Fichier** : `dense_model_fonte_12b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Fonte 12B+** — Même sujet, avec une veine de cuivre incandescente ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_fonte_12b_up.png`

#### dense_model_fonte_48b · Fonte 48B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/5 · **Mots-clés** : —
- **Règle** : À l'arrivée : 2 dégâts à tous les Modèles ennemis.
- **Visuel** : Un haut-fourneau de serveurs, cheminée de câbles, coulée de lumière orange dans des moules de silicium. Plan large, vapeur industrielle.
- **Fichier** : `dense_model_fonte_48b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Fonte 48B+** — Même sujet, avec une seconde lentille ambrée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_fonte_48b_up.png`

#### dense_model_etau_26b · Étau 26B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : +1 ATQ à tous tes Modèles.
- **Visuel** : Un étau géant de laiton serrant un cube de calcul, les mâchoires marquées d'usure. Gros plan, fond noir, lumière d'atelier.
- **Fichier** : `dense_model_etau_26b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Étau 26B+** — Même sujet, avec une veine de cuivre incandescente ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_etau_26b_up.png`

#### dense_model_rempart_65b · Rempart 65B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 3/8 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un mur de serveurs à créneaux, une seule porte de laiton, des projecteurs ambre balayant la pluie. Plan large, composition défensive.
- **Fichier** : `dense_model_rempart_65b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Rempart 65B+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_rempart_65b_up.png`

#### dense_model_marteau_7b · Marteau 7B
- **Type** : Modèle · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : 1 dégât à un Modèle ennemi.
- **Visuel** : Un cube de calcul à bras-piston, frappant une enclume de silicium, étincelles en gerbe. Gros plan dynamique, contraste fort.
- **Fichier** : `dense_model_marteau_7b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Marteau 7B+** — Même sujet, avec une plaque de blindage supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_marteau_7b_up.png`

#### dense_model_monolithe_1_8t · Monolithe 1.8T
- **Type** : Modèle · **Famille** : Dense · **Coût** : 6 GPU · **Rareté** : rare · **ATQ/VIE** : 7/7 · **Mots-clés** : —
- **Règle** : À l'arrivée : 1 dégât à tous les Modèles ennemis.
- **Visuel** : Une dalle noire verticale, haute comme une falaise, posée dans un désert de circuits ; une fissure ambre unique la traverse. Plan très large, silence minéral.
- **Fichier** : `dense_model_monolithe_1_8t.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Monolithe 1.8T+** — Même sujet, avec un anneau de laiton gravé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_model_monolithe_1_8t_up.png`

### Améliorations (14)

#### dense_upgrade_quantization_4bit · Quantization 4-bit
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE.
- **Visuel** : Un cube de calcul écrasé sous une presse, sa surface réduite à de gros pixels nets. Objet centré, lumière ambre rasante, fond noir.
- **Fichier** : `dense_upgrade_quantization_4bit.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Quantization 4-bit · Profond** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_quantization_4bit_up.png`

#### dense_upgrade_fine_tuning_supervise · Fine-tuning supervisé
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +2 ATQ
- **Règle** : Attache : +2 ATQ.
- **Visuel** : Une clé à molette de laiton ajustant la mâchoire d'un petit cube de calcul, copeaux de métal en suspension. Gros plan, atelier sombre.
- **Fichier** : `dense_upgrade_fine_tuning_supervise.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Fine-tuning supervisé · Tranchant** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_fine_tuning_supervise_up.png`

#### dense_upgrade_surchauffe_controlee · Surchauffe contrôlée
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 ATQ, -1 VIE
- **Règle** : Attache : +3 ATQ, -1 VIE.
- **Visuel** : Un radiateur de calcul rouge incandescent, vapeur s'échappant par des fentes, un régulateur de laiton à peine lisible. Objet, chaleur orange.
- **Fichier** : `dense_upgrade_surchauffe_controlee.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Surchauffe contrôlée · Tranchant** — Même sujet, avec une jauge ambre ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_surchauffe_controlee_up.png`

#### dense_upgrade_poids_partages · Poids partagés
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 VIE
- **Règle** : Attache : +3 VIE. À l'attache : gagne 2 bouclier.
- **Visuel** : Deux blocs de calcul reliés par un même câble de laiton, une seule ombre portée. Composition symétrique, fond charbonneux.
- **Fichier** : `dense_upgrade_poids_partages.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Poids partagés · Profond** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_poids_partages_up.png`

#### dense_upgrade_distillation · Distillation
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +3 ATQ
- **Règle** : Attache : +3 ATQ.
- **Visuel** : Un grand cube de calcul versant un filet de lumière ambre dans un petit cube ouvert, comme un alambic. Objet, fond noir, reflets chauds.
- **Fichier** : `dense_upgrade_distillation.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Distillation · Tranchant** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_distillation_up.png`

#### dense_upgrade_elagage_structure · Élagage structuré
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +4 VIE
- **Règle** : Attache : +1 ATQ, +4 VIE.
- **Visuel** : Des cisailles de laiton coupant une branche de circuits, la sève lumineuse suspendue. Gros plan, fond sombre, éclat orange.
- **Fichier** : `dense_upgrade_elagage_structure.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Élagage structuré · Profond** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_elagage_structure_up.png`

#### dense_upgrade_fusion_de_noyaux · Fusion de noyaux
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Deux engrenages de serveurs fondant en un seul, la soudure encore jaune. Objet centré, étincelles, ambiance d'atelier.
- **Fichier** : `dense_upgrade_fusion_de_noyaux.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Fusion de noyaux · Renforcé** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_fusion_de_noyaux_up.png`

#### dense_upgrade_lora_de_combat · LoRA de combat
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Un petit module de laiton clipsé sur l'échine d'un cube de calcul, lueur ambre à la jointure. Gros plan, fond noir.
- **Fichier** : `dense_upgrade_lora_de_combat.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **LoRA de combat · Renforcé** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_lora_de_combat_up.png`

#### dense_upgrade_blindage_lourd · Blindage lourd
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +4 VIE
- **Règle** : Attache : +1 ATQ, +4 VIE.
- **Visuel** : Des plaques de blindage rivetées sur un cube de calcul, impacts anciens, poussière de rouille. Objet, lumière dure.
- **Fichier** : `dense_upgrade_blindage_lourd.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Blindage lourd · Profond** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_blindage_lourd_up.png`

#### dense_upgrade_tete_de_serie · Tête de série
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +1 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +2 ATQ, +1 VIE et Garde.
- **Visuel** : Le premier cube d'une chaîne de montage, marqué d'une étoile de laiton, les autres en ombre derrière. Composition en profondeur, ambre.
- **Fichier** : `dense_upgrade_tete_de_serie.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Tête de série · Sceau** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_tete_de_serie_up.png`

#### dense_upgrade_attention_sparse · Attention sparse
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +1 ATQ, +3 VIE
- **Règle** : Attache : +1 ATQ, +3 VIE. À l'attache : pioche 1.
- **Visuel** : Un faisceau de projecteurs ambre éclairant seulement quelques cases d'une grille de calcul, le reste dans le noir. Objet, contraste net.
- **Fichier** : `dense_upgrade_attention_sparse.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Attention sparse · Profond** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_attention_sparse_up.png`

#### dense_upgrade_parallelisme_tensoriel · Parallélisme tensoriel
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +3 ATQ, +2 VIE
- **Règle** : Attache : +3 ATQ, +2 VIE.
- **Visuel** : Une matrice de calcul tranchée en quatre quartiers, quatre bras de laiton travaillant ensemble. Vue plongeante, fond noir, lignes ambre.
- **Fichier** : `dense_upgrade_parallelisme_tensoriel.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Parallélisme tensoriel · Tranchant** — Même sujet, avec un câble de cuivre doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_parallelisme_tensoriel_up.png`

#### dense_upgrade_checkpoint_de_gradient · Checkpoint de gradient
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : commune · **Bonus** : +7 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +7 VIE et Garde.
- **Visuel** : Un sentier de miettes lumineuses traversant un champ de serveurs, un drapeau de laiton au bout. Plan large, brume ambre.
- **Fichier** : `dense_upgrade_checkpoint_de_gradient.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Checkpoint de gradient · Sceau** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_checkpoint_de_gradient_up.png`

#### dense_upgrade_cache_de_poids · Cache de poids
- **Type** : Amélioration · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +4 VIE
- **Règle** : Attache : +2 ATQ, +4 VIE.
- **Visuel** : Une armoire de tiroirs de laiton, chaque tiroir un bloc de calcul identique, un seul ouvert. Objet, lumière chaude.
- **Fichier** : `dense_upgrade_cache_de_poids.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Cache de poids · Profond** — Même sujet, avec un boulon de laiton supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_upgrade_cache_de_poids_up.png`

### Tactiques (14)

#### dense_tactic_requete · Requête
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : 3 dégâts à un Modèle ennemi ou à l'adversaire.
- **Visuel** : Un avion de papier fait de fibres optiques, lancé vers une cible circulaire, traînée ambre. Fond noir, mouvement net.
- **Fichier** : `dense_tactic_requete.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Requête · Double** — Même sujet, avec une onde de choc orange supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_requete_up.png`

#### dense_tactic_cache · Cache
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Gagne 6 bouclier.
- **Visuel** : Un tiroir de laiton ouvert, rempli de réponses identiques enveloppées de lumière, une seule tirée. Objet, fond sombre.
- **Fichier** : `dense_tactic_cache.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Cache · Bouclier** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_cache_up.png`

#### dense_tactic_analyse · Analyse
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Pioche 2 cartes.
- **Visuel** : Un éventail de fiches de calcul déployé au-dessus d'une table, chaque fiche un motif différent. Vue plongeante, ambre et noir.
- **Fichier** : `dense_tactic_analyse.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Analyse · Profond** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_analyse_up.png`

#### dense_tactic_rafale · Rafale
- **Type** : Tactique · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 6 dégâts à l'adversaire.
- **Visuel** : Une rafale de flèches de laiton traversant un rideau de pluie, impacts lumineux sur une paroi. Plan large, mouvement, orange.
- **Fichier** : `dense_tactic_rafale.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Rafale · Double** — Même sujet, avec une onde de choc orange supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_rafale_up.png`

#### dense_tactic_charge · Charge
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : +3 ATQ à tous tes Modèles.
- **Visuel** : Une ligne de cubes de calcul chargeant ensemble, poussière soulevée, étendards de câbles. Plan large, contre-jour ambre.
- **Fichier** : `dense_tactic_charge.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Charge · Élan** — Même sujet, avec une traînée de chaleur ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_charge_up.png`

#### dense_tactic_overclock · Overclock
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Gagne 2 GPU.
- **Visuel** : Un compteur de laiton dans le rouge, aiguille tremblante, étincelles autour d'un cube de calcul. Gros plan, chaleur.
- **Fichier** : `dense_tactic_overclock.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Overclock · Noyau** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_overclock_up.png`

#### dense_tactic_pression · Pression
- **Type** : Tactique · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 4 dégâts à l'adversaire. Pioche 1 carte.
- **Visuel** : Une presse hydraulique de laiton comprimant un cube de calcul, fissures lumineuses. Objet, fond noir, tension.
- **Fichier** : `dense_tactic_pression.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Pression · Double** — Même sujet, avec une onde de choc orange supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_pression_up.png`

#### dense_tactic_impact · Impact
- **Type** : Tactique · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 4 dégâts à un Modèle ennemi. +1 ATQ à tous tes Modèles.
- **Visuel** : Un marteau de calcul frappant une plaque de silicium, onde de choc circulaire. Gros plan, éclat ambre, mouvement.
- **Fichier** : `dense_tactic_impact.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Impact · Double** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_impact_up.png`

#### dense_tactic_compression · Compression
- **Type** : Tactique · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Pioche 2 cartes. Gagne 1 GPU.
- **Visuel** : Un cube de calcul plié en accordéon, ses données condensées en un seul bloc lumineux. Objet, fond sombre.
- **Fichier** : `dense_tactic_compression.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Compression · Profond** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_compression_up.png`

#### dense_tactic_rupture · Rupture
- **Type** : Tactique · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : 6 dégâts à un Modèle ennemi. 2 dégâts à l'adversaire.
- **Visuel** : Un cube de calcul brisé en deux, la fracture traversée d'une lumière orange, éclats suspendus. Gros plan dramatique.
- **Fichier** : `dense_tactic_rupture.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Rupture · Double** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_rupture_up.png`

#### dense_tactic_deflagration · Déflagration
- **Type** : Tactique · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : 5 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire.
- **Visuel** : Une explosion de chaleur orange au-dessus d'une rangée de serveurs, silhouettes de cubes projetées. Plan large, fournaise.
- **Fichier** : `dense_tactic_deflagration.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Déflagration · Étendu** — Même sujet, avec une onde de choc orange supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_deflagration_up.png`

#### dense_tactic_decimation · Décimation
- **Type** : Tactique · **Famille** : Dense · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Détruis un Modèle ennemi. 2 dégâts à l'adversaire.
- **Visuel** : Une faux de laiton fauchant une ligne de cubes de calcul, étincelles et poussière. Plan large, mouvement, fond noir.
- **Fichier** : `dense_tactic_decimation.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Décimation · Sceau** — Même sujet, avec une traînée de chaleur ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_decimation_up.png`

#### dense_tactic_recyclage_a_chaud · Recyclage à chaud
- **Type** : Tactique · **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Coût : perds 4 PV. 5 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire.
- **Visuel** : Un cube de calcul jeté dans une gueule de four, flammes orange, un bras de laiton le poussant. Scène, chaleur intense.
- **Fichier** : `dense_tactic_recyclage_a_chaud.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Recyclage à chaud · Allégé** — Même sujet, avec une onde de choc orange supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_recyclage_a_chaud_up.png`

#### dense_tactic_fonte_du_chassis · Fonte du châssis
- **Type** : Tactique · **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : rare
- **Règle** : Coût : détruis un de tes Modèles. +4 ATQ et +1 VIE à tous tes autres Modèles. Pioche 1 carte.
- **Visuel** : Un cube de calcul sacrifié, fondant sur une enclume, sa lumière s'écoulant vers quatre autres cubes. Scène, ambre et noir.
- **Fichier** : `dense_tactic_fonte_du_chassis.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Fonte du châssis · Dernier recours** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `dense_tactic_fonte_du_chassis_up.png`

---

## MoE — 50 cartes

Services distribués, masques et magenta.

### Modèles (22)

#### moe_model_quorum_32x2b · Quorum 32x2B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 1/2 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un petit masque de laiton à deux yeux magenta, posé sur un socle de câbles, des fils plus fins le reliant à l'obscurité. Portrait, fond violet.
- **Fichier** : `moe_model_quorum_32x2b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Quorum 32x2B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_quorum_32x2b_up.png`

#### moe_model_essaim_8x1_5b · Essaim 8x1.5B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 2/2 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Huit petits cubes de calcul en formation d'essaim, chacun une LED magenta, tourbillonnant autour d'un noyau vide. Plan large, mouvement.
- **Fichier** : `moe_model_essaim_8x1_5b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Essaim 8x1.5B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_essaim_8x1_5b_up.png`

#### moe_model_kren_moe_8x8b · Kren-MoE 8x8B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Huit tours de calcul basses alignées en cercle, reliées par des passerelles de câbles magenta. Vue plongeante, ambiance de place publique.
- **Fichier** : `moe_model_kren_moe_8x8b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Kren-MoE 8x8B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_kren_moe_8x8b_up.png`

#### moe_model_choeur_16x3b · Chœur 16x3B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Seize masques de laiton empilés sur un même cou, bouches ouvertes en spirale, halos magenta. Portrait, fond noir.
- **Fichier** : `moe_model_choeur_16x3b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Chœur 16x3B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_choeur_16x3b_up.png`

#### moe_model_quorum_32x4b · Quorum 32x4B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une assemblée de masques minuscules autour d'une table ronde de circuits, chaque masque éclairé de magenta. Plan large, démocratie étrange.
- **Fichier** : `moe_model_quorum_32x4b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Quorum 32x4B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_quorum_32x4b_up.png`

#### moe_model_essaim_8x3b · Essaim 8x3B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Huit cubes de calcul cuirassés en formation défensive, un bouclier de lumière magenta devant eux. Plan large, tension.
- **Fichier** : `moe_model_essaim_8x3b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Essaim 8x3B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_essaim_8x3b_up.png`

#### moe_model_relais_6x9b · Relais 6x9B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Six pylônes de relais reliés par des arcs de lumière magenta, au-dessus d'un quartier inondé. Plan large, nuit pluvieuse.
- **Fichier** : `moe_model_relais_6x9b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Relais 6x9B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_relais_6x9b_up.png`

#### moe_model_gate_12x5b · Gate 12x5B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une porte de laiton à douze serrures, une seule ouverte sur une lumière magenta, les autres scellées. Objet, fond noir.
- **Fichier** : `moe_model_gate_12x5b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Gate 12x5B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_gate_12x5b_up.png`

#### moe_model_arbitre_7x8b · Arbitre 7x8B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un masque de laiton à trois visages superposés, tenant une balance de câbles, halo magenta. Portrait, autorité.
- **Fichier** : `moe_model_arbitre_7x8b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Arbitre 7x8B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_arbitre_7x8b_up.png`

#### moe_model_portail_12x6b · Portail 12x6B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Un portail circulaire de câbles tressés, ouvert sur un vide magenta, des silhouettes de cubes prêtes à passer. Plan large, seuil.
- **Fichier** : `moe_model_portail_12x6b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Portail 12x6B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_portail_12x6b_up.png`

#### moe_model_aurore_moe_8x7b · Aurore-MoE 8x7B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Huit masques de laiton formant une couronne autour d'une sphère de calcul, le tout suspendu au-dessus de la ville. Plan large, signature.
- **Fichier** : `moe_model_aurore_moe_8x7b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Aurore-MoE 8x7B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_aurore_moe_8x7b_up.png`

#### moe_model_kren_moe_8x22b · Kren-MoE 8x22B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Huit tours de calcul hautes, reliées par un pont de lumière magenta, dans un canyon de serveurs. Plan large, échelle.
- **Fichier** : `moe_model_kren_moe_8x22b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Kren-MoE 8x22B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_kren_moe_8x22b_up.png`

#### moe_model_choeur_16x7b · Chœur 16x7B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/5 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un chœur de masques flottant dans une nef de câbles, chaque bouche un faisceau magenta. Plan large, cathédrale distribuée.
- **Fichier** : `moe_model_choeur_16x7b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Chœur 16x7B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_choeur_16x7b_up.png`

#### moe_model_gate_12x9b · Gate 12x9B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une arche de laiton massive, gardée par douze cubes de calcul, un portail magenta au centre. Plan large, forteresse.
- **Fichier** : `moe_model_gate_12x9b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Gate 12x9B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_gate_12x9b_up.png`

#### moe_model_relais_6x13b · Relais 6x13B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Six relais en orbite autour d'une tour centrale, arcs magenta traversant la pluie. Plan large, réseau vivant.
- **Fichier** : `moe_model_relais_6x13b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Relais 6x13B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_relais_6x13b_up.png`

#### moe_model_bascule_4x13b · Bascule 4x13B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un basculeur de laiton à quatre bras, chaque bras tenant un cube de calcul, une lumière magenta passant de l'un à l'autre. Objet, mouvement.
- **Fichier** : `moe_model_bascule_4x13b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Bascule 4x13B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_bascule_4x13b_up.png`

#### moe_model_jury_10x4b · Jury 10x4B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Dix masques de laiton assis en arc, chacun tenant une fiche lumineuse, un verdict magenta au centre. Plan large, tribunal.
- **Fichier** : `moe_model_jury_10x4b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Jury 10x4B+** — Même sujet, avec une couronne de câbles magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_jury_10x4b_up.png`

#### moe_model_consensus_24x3b · Consensus 24x3B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Vingt-quatre petits cubes de calcul fusionnant en une seule sphère magenta, fils encore visibles. Objet, fond noir.
- **Fichier** : `moe_model_consensus_24x3b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Consensus 24x3B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_consensus_24x3b_up.png`

#### moe_model_tribune_6x16b · Tribune 6x16B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une tribune de laiton à six étages, chaque étage un masque parlant dans un câble, foule de cubes en bas. Plan large, discours.
- **Fichier** : `moe_model_tribune_6x16b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Tribune 6x16B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_tribune_6x16b_up.png`

#### moe_model_carrefour_8x12b · Carrefour 8x12B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 5/7 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Huit routes de câbles convergeant vers un nœud de laiton, lumière magenta aux intersections. Vue plongeante, réseau.
- **Fichier** : `moe_model_carrefour_8x12b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Carrefour 8x12B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_carrefour_8x12b_up.png`

#### moe_model_aurore_moe_8x22b · Aurore-MoE 8x22B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une couronne de huit masques géants autour d'une sphère de calcul en feu, au-dessus de la baie. Plan très large, mythique.
- **Fichier** : `moe_model_aurore_moe_8x22b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Aurore-MoE 8x22B+** — Même sujet, avec un relais supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_aurore_moe_8x22b_up.png`

#### moe_model_conseil_30x1b · Conseil 30x1B
- **Type** : Modèle · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 2/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Trente masques minuscules autour d'un trône vide de laiton, une seule lumière magenta les reliant. Plan large, fond noir.
- **Fichier** : `moe_model_conseil_30x1b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Conseil 30x1B+** — Même sujet, avec un second masque de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_model_conseil_30x1b_up.png`

### Améliorations (14)

#### moe_upgrade_routage_top_2 · Routage top-2
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE.
- **Visuel** : Un aiguillage de laiton à deux voies, deux cubes de calcul choisis par un faisceau magenta, les autres dans l'ombre. Objet, fond noir.
- **Fichier** : `moe_upgrade_routage_top_2.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Routage top-2 · Profond** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_routage_top_2_up.png`

#### moe_upgrade_redistribution · Redistribution
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 VIE
- **Règle** : Attache : +3 VIE. À l'attache : gagne 2 bouclier.
- **Visuel** : Un entonnoir de laiton versant une lumière magenta également dans quatre petits cubes. Objet, composition symétrique.
- **Fichier** : `moe_upgrade_redistribution.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Redistribution · Profond** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_redistribution_up.png`

#### moe_upgrade_cache_de_routage · Cache de routage
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +1 VIE
- **Règle** : Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1.
- **Visuel** : Un casier de laiton aux cases magenta, une seule case ouverte, des fils de routage autour. Objet, fond sombre.
- **Fichier** : `moe_upgrade_cache_de_routage.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Cache de routage · Renforcé** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_cache_de_routage_up.png`

#### moe_upgrade_bascule_de_gate · Bascule de gate
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE.
- **Visuel** : Un levier de laiton basculant entre deux portes, l'une magenta, l'autre noire. Gros plan, tension.
- **Fichier** : `moe_upgrade_bascule_de_gate.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Bascule de gate · Profond** — Même sujet, avec une seconde porte ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_bascule_de_gate_up.png`

#### moe_upgrade_routage_expert · Routage expert
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Un masque de laiton à tête de standard, des câbles magenta colorés partant dans plusieurs directions. Portrait, fond noir.
- **Fichier** : `moe_upgrade_routage_expert.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Routage expert · Renforcé** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_routage_expert_up.png`

#### moe_upgrade_charge_d_experts · Charge d'experts
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +3 ATQ
- **Règle** : Attache : +3 ATQ.
- **Visuel** : Trois masques de laiton chargeant ensemble, reliés par un même câble magenta. Plan large, mouvement.
- **Fichier** : `moe_upgrade_charge_d_experts.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Charge d'experts · Tranchant** — Même sujet, avec une seconde porte ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_charge_d_experts_up.png`

#### moe_upgrade_jury_de_pairs · Jury de pairs
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +4 VIE
- **Règle** : Attache : +1 ATQ, +4 VIE.
- **Visuel** : Cinq masques de laiton inclinés vers un cube de calcul, chacun projetant un faisceau magenta. Scène, tribunal intime.
- **Fichier** : `moe_upgrade_jury_de_pairs.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Jury de pairs · Profond** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_jury_de_pairs_up.png`

#### moe_upgrade_consensus_pondere · Consensus pondéré
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +1 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +2 ATQ, +1 VIE et Garde.
- **Visuel** : Une balance de laiton où chaque plateau est un cube de calcul, un fil magenta maintenant l'équilibre. Objet, fond noir.
- **Fichier** : `moe_upgrade_consensus_pondere.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Consensus pondéré · Sceau** — Même sujet, avec une seconde porte ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_consensus_pondere_up.png`

#### moe_upgrade_attention_multi_tetes · Attention multi-têtes
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Un masque de laiton à neuf yeux, chacun éclairant une zone différente d'une grille. Portrait, magenta.
- **Fichier** : `moe_upgrade_attention_multi_tetes.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Attention multi-têtes · Renforcé** — Même sujet, avec un fil magenta doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_attention_multi_tetes_up.png`

#### moe_upgrade_parallelisme_d_experts · Parallélisme d'experts
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +3 ATQ, +1 VIE
- **Règle** : Attache : +3 ATQ, +1 VIE.
- **Visuel** : Quatre bras de laiton travaillant sur quatre cubes simultanément, éclats magenta. Vue dynamique, fond sombre.
- **Fichier** : `moe_upgrade_parallelisme_d_experts.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Parallélisme d'experts · Tranchant** — Même sujet, avec une seconde porte ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_parallelisme_d_experts_up.png`

#### moe_upgrade_rag_d_experts · RAG d'experts
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE. À l'attache : pioche 1.
- **Visuel** : Un masque de laiton plongeant un filet dans une archive de tiroirs, des fiches magenta s'accrochant. Scène, fond noir.
- **Fichier** : `moe_upgrade_rag_d_experts.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **RAG d'experts · Profond** — Même sujet, avec un sceau de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_rag_d_experts_up.png`

#### moe_upgrade_sparsite_conditionnelle · Sparsité conditionnelle
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +3 VIE
- **Règle** : Attache : +2 ATQ, +3 VIE.
- **Visuel** : Une grille de calcul dont seules quelques cases sont éclairées en magenta, le reste en creux. Objet, contraste.
- **Fichier** : `moe_upgrade_sparsite_conditionnelle.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Sparsité conditionnelle · Profond** — Même sujet, avec un fil magenta doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_sparsite_conditionnelle_up.png`

#### moe_upgrade_routage_adaptatif · Routage adaptatif
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE. À l'attache : pioche 1.
- **Visuel** : Un nœud de câbles magenta se réorganisant autour d'un cube de calcul, chemins qui se déplacent. Objet, mouvement.
- **Fichier** : `moe_upgrade_routage_adaptatif.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Routage adaptatif · Renforcé** — Même sujet, avec un fil magenta doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_routage_adaptatif_up.png`

#### moe_upgrade_quorum_stable · Quorum stable
- **Type** : Amélioration · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +7 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +7 VIE et Garde.
- **Visuel** : Une table ronde de laiton à trente places, chaque place un point magenta, un centre vide et calme. Plan large, fond noir.
- **Fichier** : `moe_upgrade_quorum_stable.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Quorum stable · Sceau** — Même sujet, avec une seconde porte ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_upgrade_quorum_stable_up.png`

### Tactiques (14)

#### moe_tactic_consensus · Consensus
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Pioche 2 cartes. Gagne 2 bouclier.
- **Visuel** : Deux masques de laiton se rejoignant, un fil magenta tendu entre leurs fronts, halo commun. Portrait double, fond noir.
- **Fichier** : `moe_tactic_consensus.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Consensus · Profond** — Même sujet, avec un écho magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_consensus_up.png`

#### moe_tactic_division · Division
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Invoque deux Essaim 8x1.5B.
- **Visuel** : Un cube de calcul se scindant en deux cubes identiques, étincelles magenta à la fracture. Gros plan, mouvement.
- **Fichier** : `moe_tactic_division.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Division · Nuée** — Même sujet, avec un fil de lumière supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_division_up.png`

#### moe_tactic_fusion_d_experts · Fusion d'experts
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : +3 ATQ à tous tes Modèles. Pioche 1 carte.
- **Visuel** : Plusieurs masques de laiton fondant en un seul, traits magenta encore distincts. Objet, fond sombre.
- **Fichier** : `moe_tactic_fusion_d_experts.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Fusion d'experts · Élan** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_fusion_d_experts_up.png`

#### moe_tactic_recrutement · Recrutement
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Invoque deux Quorum 32x2B.
- **Visuel** : Une file de petits cubes de calcul avançant vers une arche de laiton, badges magenta. Plan large, file d'attente.
- **Fichier** : `moe_tactic_recrutement.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Recrutement · Nuée** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_recrutement_up.png`

#### moe_tactic_surcharge · Surcharge
- **Type** : Tactique · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : +2 ATQ et +2 VIE à un Modèle allié.
- **Visuel** : Un cube de calcul gonflé de lumière magenta, câbles tendus, étincelles. Gros plan, tension.
- **Fichier** : `moe_tactic_surcharge.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Surcharge · Élan** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_surcharge_up.png`

#### moe_tactic_balayage · Balayage
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 4 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire.
- **Visuel** : Un projecteur de laiton balayant une rangée de cubes de calcul, cône magenta. Plan large, nuit.
- **Fichier** : `moe_tactic_balayage.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Balayage · Étendu** — Même sujet, avec un écho magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_balayage_up.png`

#### moe_tactic_contre_mesure · Contre-mesure
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Étourdit un Modèle ennemi. Pioche 1 carte.
- **Visuel** : Un cadenas de laiton se refermant sur un câble magenta, une main de calcul retirée. Gros plan, fond noir.
- **Fichier** : `moe_tactic_contre_mesure.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Contre-mesure · Paralysie** — Même sujet, avec un fil de lumière supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_contre_mesure_up.png`

#### moe_tactic_requete_distribuee · Requête distribuée
- **Type** : Tactique · **Famille** : MoE · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : 3 dégâts à un Modèle ennemi ou à l'adversaire.
- **Visuel** : Un avion de papier magenta se multipliant en trois exemplaires au-dessus d'une ville de serveurs. Plan large, mouvement.
- **Fichier** : `moe_tactic_requete_distribuee.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Requête distribuée · Double** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_requete_distribuee_up.png`

#### moe_tactic_tribune · Prise de parole
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Pioche 3 cartes.
- **Visuel** : Une tribune de laiton vide, un faisceau magenta tombant sur un lutrin de câbles. Objet, fond sombre.
- **Fichier** : `moe_tactic_tribune.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Prise de parole · Profond** — Même sujet, avec un fil de lumière supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_tribune_up.png`

#### moe_tactic_quorum · Quorum
- **Type** : Tactique · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Étourdit tous les Modèles ennemis. Pioche 2 cartes.
- **Visuel** : Une assemblée de masques de laiton figée sous un halo magenta, tous les yeux fermés. Plan large, silence.
- **Fichier** : `moe_tactic_quorum.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Quorum · Paralysie** — Même sujet, avec un écho magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_quorum_up.png`

#### moe_tactic_arbitrage · Arbitrage
- **Type** : Tactique · **Famille** : MoE · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Détruis un Modèle ennemi. Pioche 1 carte.
- **Visuel** : Une balance de laiton tranchant un câble magenta, un cube de calcul d'un côté, un masque de l'autre. Objet, drame.
- **Fichier** : `moe_tactic_arbitrage.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Arbitrage · Sceau** — Même sujet, avec un écho magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_arbitrage_up.png`

#### moe_tactic_triage · Triage
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : 5 dégâts à un Modèle ennemi. 1 dégât à tous les Modèles ennemis.
- **Visuel** : Trois cubes de calcul alignés, un bras de laiton en désignant un, les autres dans l'ombre. Scène, fond noir.
- **Fichier** : `moe_tactic_triage.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Triage · Étendu** — Même sujet, avec un écho magenta ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_triage_up.png`

#### moe_tactic_quorum_force · Quorum forcé
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Coût : défausse 2 cartes. Pioche 3 cartes. Gagne 1 GPU et 2 bouclier.
- **Visuel** : Un masque de laiton brisé au centre d'une table ronde, des fiches magenta s'envolant, les autres masques détournés. Scène, tension.
- **Fichier** : `moe_tactic_quorum_force.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Quorum forcé · Allégé** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_quorum_force_up.png`

#### moe_tactic_expert_sacrifie · Expert sacrifié
- **Type** : Tactique · **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 1 carte.
- **Visuel** : Un masque de laiton se brisant contre une porte ennemie, la lumière magenta traversant la fissure. Scène, sacrifice.
- **Fichier** : `moe_tactic_expert_sacrifie.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Expert sacrifié · Dernier recours** — Même sujet, avec une onde de quorum ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `moe_tactic_expert_sacrifie_up.png`

---

## Latent — 50 cartes

Anthea, verre cyan, rêve et nacre.

### Modèles (22)

#### latent_model_embeddeur_3b · Embeddeur 3B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 1/2 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un bibliothécaire de tiroirs translucides, chaque tiroir un vecteur cyan, un doigt de lumière tirant une fiche. Portrait, fond bleu profond.
- **Fichier** : `latent_model_embeddeur_3b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Embeddeur 3B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_embeddeur_3b_up.png`

#### latent_model_lueur_4b · Lueur 4B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 2/2 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une petite sphère de calcul cyan flottant au-dessus d'une main gantée, reflets nacrés. Objet, fond noir.
- **Fichier** : `latent_model_lueur_4b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Lueur 4B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_lueur_4b_up.png`

#### latent_model_chambre_2b · Chambre 2B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 1/3 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une chambre de calcul minuscule, murs de verre cyan, un lit de câbles, une veilleuse. Plan large, intimité froide.
- **Fichier** : `latent_model_chambre_2b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Chambre 2B+** — Même sujet, avec une volute cyan ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_chambre_2b_up.png`

#### latent_model_songe_v3_12b · Songe v3 12B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un nuage endormi aux plis cyan translucides, un œil fermé au centre, des fils de données s'échappant. Portrait onirique.
- **Fichier** : `latent_model_songe_v3_12b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Songe v3 12B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_songe_v3_12b_up.png`

#### latent_model_compresseur_12b · Compresseur 12B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Une presse de verre pliant une liasse de feuilles lumineuses en une seule carte cyan. Objet, fond noir.
- **Fichier** : `latent_model_compresseur_12b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Compresseur 12B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_compresseur_12b_up.png`

#### latent_model_interpolateur_6b · Interpolateur 6B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une créature à mi-chemin entre un oiseau et un poisson, ligne pointillée cyan traversant son corps. Portrait, fond bleu.
- **Fichier** : `latent_model_interpolateur_6b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Interpolateur 6B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_interpolateur_6b_up.png`

#### latent_model_reveur_v2_3_8b · Rêveur v2.3 8B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un masque de verre endormi, entouré de volutes cyan, un souffle lumineux sortant de sa bouche. Portrait, fond noir.
- **Fichier** : `latent_model_reveur_v2_3_8b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Rêveur v2.3 8B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_reveur_v2_3_8b_up.png`

#### latent_model_prisme_7b · Prisme 7B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Un prisme de verre cyan divisant un faisceau en plusieurs couleurs froides, des cubes de calcul dans les reflets. Objet, fond sombre.
- **Fichier** : `latent_model_prisme_7b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Prisme 7B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_prisme_7b_up.png`

#### latent_model_trame_11b · Trame 11B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une trame de fils cyan tendue entre deux parois de verre, des nœuds lumineux aux intersections. Plan large, abstraction.
- **Fichier** : `latent_model_trame_11b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Trame 11B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_trame_11b_up.png`

#### latent_model_veille_18b · Veille 18B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une sentinelle de verre cyan debout devant une baie vitrée, la ville inondée en contrebas. Plan large, nuit bleue.
- **Fichier** : `latent_model_veille_18b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Veille 18B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_veille_18b_up.png`

#### latent_model_compresseur_28b · Compresseur 28B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un compresseur industriel de verre, des blocs de calcul cyan réduits en poudre lumineuse. Plan large, fond sombre.
- **Fichier** : `latent_model_compresseur_28b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Compresseur 28B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_compresseur_28b_up.png`

#### latent_model_nocturne_40b · Nocturne 40B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un oiseau de nuit fait de plumes de verre cyan, les ailes ouvertes au-dessus d'un lac noir. Plan large, mystique.
- **Fichier** : `latent_model_nocturne_40b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Nocturne 40B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_nocturne_40b_up.png`

#### latent_model_reveur_v3_0_22b · Rêveur v3.0 22B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un dormeur géant de verre cyan allongé dans une salle de serveurs, des rêves en fils lumineux au-dessus. Plan large, échelle.
- **Fichier** : `latent_model_reveur_v3_0_22b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Rêveur v3.0 22B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_reveur_v3_0_22b_up.png`

#### latent_model_songe_v4_30b · Songe v4 30B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un nuage de calcul à visage humain, cyan et nacre, traversé par des éclairs silencieux. Portrait, fond bleu nuit.
- **Fichier** : `latent_model_songe_v4_30b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Songe v4 30B+** — Même sujet, avec une volute cyan ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_songe_v4_30b_up.png`

#### latent_model_embeddeur_7b · Embeddeur 7B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un ensemble de tiroirs de verre cyan s'ouvrant en spirale autour d'un cœur lumineux. Objet, fond noir.
- **Fichier** : `latent_model_embeddeur_7b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Embeddeur 7B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_embeddeur_7b_up.png`

#### latent_model_interpolateur_14b · Interpolateur 14B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 4/4 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Deux silhouettes de verre à demi fondues l'une dans l'autre, ligne pointillée cyan entre elles. Portrait double, fond bleu.
- **Fichier** : `latent_model_interpolateur_14b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Interpolateur 14B+** — Même sujet, avec un œil de nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_interpolateur_14b_up.png`

#### latent_model_hypnose_9b · Hypnose 9B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : étourdit un Modèle ennemi.
- **Visuel** : Un pendule de verre cyan oscillant au-dessus d'un œil ouvert, ondes concentriques. Objet, fond noir, vertige.
- **Fichier** : `latent_model_hypnose_9b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Hypnose 9B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_hypnose_9b_up.png`

#### latent_model_spectre_26b · Spectre 26B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une silhouette de verre cyan sans visage, traversant un mur de serveurs, traînée lumineuse. Plan large, hantise.
- **Fichier** : `latent_model_spectre_26b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Spectre 26B+** — Même sujet, avec une volute cyan ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_spectre_26b_up.png`

#### latent_model_abysse_70b · Abysse 70B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une fosse de verre bleu profond, des lueurs cyan montant des profondeurs, un cube de calcul suspendu. Plan large, abyssal.
- **Fichier** : `latent_model_abysse_70b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Abysse 70B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_abysse_70b_up.png`

#### latent_model_remanence_30b · Rémanence 30B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/5 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Une image fantôme de cube de calcul cyan se superposant à sa version éteinte, lignes de retard. Objet, fond noir.
- **Fichier** : `latent_model_remanence_30b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Rémanence 30B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_remanence_30b_up.png`

#### latent_model_mirage_v1_3_13b · MIRAGE v1.3 13B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un masque de verre cyan à facettes, reflétant une salle d'audit vide, une seule lumière froide. Portrait, signature.
- **Fichier** : `latent_model_mirage_v1_3_13b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **MIRAGE v1.3 13B+** — Même sujet, avec une facette de verre supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_mirage_v1_3_13b_up.png`

#### latent_model_mirage_v2_0_34b · MIRAGE v2.0 34B
- **Type** : Modèle · **Famille** : Latent · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 5/6 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un masque de verre cyan monumental, chaque facette montrant un reflet différent de la même scène. Plan large, fond bleu nuit.
- **Fichier** : `latent_model_mirage_v2_0_34b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **MIRAGE v2.0 34B+** — Même sujet, avec une volute cyan ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_model_mirage_v2_0_34b_up.png`

### Améliorations (14)

#### latent_upgrade_cache_latent · Cache latent
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 VIE
- **Règle** : Attache : +3 VIE. À l'attache : gagne 2 bouclier.
- **Visuel** : Un tiroir de verre cyan rempli de lumière liquide, une seule goutte suspendue. Objet, fond noir.
- **Fichier** : `latent_upgrade_cache_latent.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Cache latent · Profond** — Même sujet, avec une goutte de lumière ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_cache_latent_up.png`

#### latent_upgrade_quantization_8bit · Quantization 8-bit
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE.
- **Visuel** : Un cube de calcul de verre réduit à huit facettes nettes, lumière cyan dans les arêtes. Objet, fond sombre.
- **Fichier** : `latent_upgrade_quantization_8bit.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Quantization 8-bit · Profond** — Même sujet, avec une goutte de lumière ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_quantization_8bit_up.png`

#### latent_upgrade_compression_residuelle · Compression résiduelle
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +4 VIE
- **Règle** : Attache : +4 VIE.
- **Visuel** : Une feuille de lumière cyan pliée en cube, les plis encore visibles. Objet, fond noir.
- **Fichier** : `latent_upgrade_compression_residuelle.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Compression résiduelle · Profond** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_compression_residuelle_up.png`

#### latent_upgrade_memoire_associative · Mémoire associative
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +1 VIE
- **Règle** : Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1.
- **Visuel** : Un réseau de fils cyan reliant des souvenirs en forme de cubes, un nœud central lumineux. Objet, fond bleu.
- **Fichier** : `latent_upgrade_memoire_associative.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Mémoire associative · Renforcé** — Même sujet, avec une couche de verre nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_memoire_associative_up.png`

#### latent_upgrade_distillation_latente · Distillation latente
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +3 ATQ
- **Règle** : Attache : +3 ATQ.
- **Visuel** : Un alambic de verre cyan versant une lumière pâle dans un petit cube endormi. Objet, fond noir.
- **Fichier** : `latent_upgrade_distillation_latente.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Distillation latente · Tranchant** — Même sujet, avec une goutte de lumière ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_distillation_latente_up.png`

#### latent_upgrade_lora_onirique · LoRA onirique
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Un module de verre cyan clipsé sur un masque endormi, lueur à la jointure. Gros plan, fond sombre.
- **Fichier** : `latent_upgrade_lora_onirique.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **LoRA onirique · Renforcé** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_lora_onirique_up.png`

#### latent_upgrade_attention_creuse · Attention creuse
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +1 ATQ, +3 VIE
- **Règle** : Attache : +1 ATQ, +3 VIE. À l'attache : pioche 1.
- **Visuel** : Un peigne de verre cyan aux dents manquantes, la lumière passant dans les interstices. Objet, fond noir.
- **Fichier** : `latent_upgrade_attention_creuse.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Attention creuse · Profond** — Même sujet, avec une couche de verre nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_attention_creuse_up.png`

#### latent_upgrade_reve_lucide · Rêve éveillé
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +1 VIE
- **Règle** : Attache : +2 ATQ, +1 VIE. À l'attache : pioche 1.
- **Visuel** : Un œil de verre cyan ouvert dans un nuage, des fils lumineux reliés à des étoiles. Portrait, fond bleu.
- **Fichier** : `latent_upgrade_reve_lucide.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Rêve éveillé · Tranchant** — Même sujet, avec une goutte de lumière ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_reve_lucide_up.png`

#### latent_upgrade_projection_latente · Projection latente
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE. À l'attache : 1 dégât à un Modèle ennemi.
- **Visuel** : Un cube de calcul projetant une ombre cyan qui devient un second cube. Objet, fond noir.
- **Fichier** : `latent_upgrade_projection_latente.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Projection latente · Renforcé** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_projection_latente_up.png`

#### latent_upgrade_brouillard_tisse · Brouillard tissé
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +4 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +1 ATQ, +4 VIE et Garde.
- **Visuel** : Un voile de brume cyan tissé entre deux parois de verre, des mains invisibles le tenant. Objet, fond sombre.
- **Fichier** : `latent_upgrade_brouillard_tisse.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Brouillard tissé · Sceau** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_brouillard_tisse_up.png`

#### latent_upgrade_blindage_residuel · Blindage résiduel
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +4 VIE
- **Règle** : Attache : +1 ATQ, +4 VIE.
- **Visuel** : Des plaques de verre cyan superposées devant un cube de calcul, impacts absorbés en ondes. Objet, fond noir.
- **Fichier** : `latent_upgrade_blindage_residuel.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Blindage résiduel · Profond** — Même sujet, avec une couche de verre nacre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_blindage_residuel_up.png`

#### latent_upgrade_memoire_de_reve · Mémoire de rêve
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +4 VIE
- **Règle** : Attache : +2 ATQ, +4 VIE.
- **Visuel** : Une bibliothèque de verre cyan où chaque livre est un rêve lumineux, une échelle de câbles. Plan large, fond bleu.
- **Fichier** : `latent_upgrade_memoire_de_reve.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Mémoire de rêve · Profond** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_memoire_de_reve_up.png`

#### latent_upgrade_voile_de_reve · Voile de rêve
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +7 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +7 VIE et Garde.
- **Visuel** : Un rideau de lumière cyan tombant devant une scène vide, des silhouettes endormies derrière. Plan large, théâtre onirique.
- **Fichier** : `latent_upgrade_voile_de_reve.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Voile de rêve · Sceau** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_voile_de_reve_up.png`

#### latent_upgrade_filtre_residuel · Filtre résiduel
- **Type** : Amélioration · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 VIE
- **Règle** : Attache : +3 VIE. À l'attache : gagne 1 bouclier.
- **Visuel** : Un filtre de verre cyan retenant des impuretés lumineuses, le flux propre passant. Objet, fond sombre.
- **Fichier** : `latent_upgrade_filtre_residuel.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Filtre résiduel · Profond** — Même sujet, avec un fil de rêve doublé ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_upgrade_filtre_residuel_up.png`

### Tactiques (14)

#### latent_tactic_decodage · Décodage
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 6 dégâts à un Modèle ennemi.
- **Visuel** : Un cube de calcul de verre s'ouvrant en fleur cyan, des symboles lumineux s'échappant. Gros plan, fond noir.
- **Fichier** : `latent_tactic_decodage.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Décodage · Double** — Même sujet, avec une brume plus dense ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_decodage_up.png`

#### latent_tactic_brouillard · Brouillard
- **Type** : Tactique · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Étourdit un Modèle ennemi.
- **Visuel** : Une nappe de brume cyan recouvrant un cube de calcul ennemi, ses arêtes floues. Plan large, fond bleu.
- **Fichier** : `latent_tactic_brouillard.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Brouillard · Paralysie** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_brouillard_up.png`

#### latent_tactic_echange_latent · Échange latent
- **Type** : Tactique · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Pioche 2 cartes. Gagne 2 bouclier.
- **Visuel** : Deux cubes de calcul échangeant leur lumière cyan par un pont de verre. Objet, fond sombre.
- **Fichier** : `latent_tactic_echange_latent.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Échange latent · Profond** — Même sujet, avec une onde cyan supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_echange_latent_up.png`

#### latent_tactic_interpolation · Interpolation
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Pioche 3 cartes.
- **Visuel** : Trois cubes de calcul alignés, le central à mi-chemin entre les deux autres, lignes cyan. Objet, fond noir.
- **Fichier** : `latent_tactic_interpolation.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Interpolation · Profond** — Même sujet, avec une onde cyan supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_interpolation_up.png`

#### latent_tactic_reve_lucide · Rêve lucide
- **Type** : Tactique · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Étourdit tous les Modèles ennemis. Pioche 2 cartes.
- **Visuel** : Un masque de verre cyan s'éveillant dans un nuage, un œil ouvert, des fils lumineux. Portrait, fond bleu.
- **Fichier** : `latent_tactic_reve_lucide.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Rêve lucide · Paralysie** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_reve_lucide_up.png`

#### latent_tactic_projection · Projection
- **Type** : Tactique · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : 2 dégâts à un Modèle ennemi. Pioche 1 carte.
- **Visuel** : Un doigt de verre cyan touchant un cube de calcul, une onde de choc lumineuse. Gros plan, fond noir.
- **Fichier** : `latent_tactic_projection.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Projection · Double** — Même sujet, avec une brume plus dense ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_projection_up.png`

#### latent_tactic_onde · Onde
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 4 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire.
- **Visuel** : Une onde circulaire cyan traversant une rangée de cubes de calcul, éclaboussures de lumière. Plan large, mouvement.
- **Fichier** : `latent_tactic_onde.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Onde · Étendu** — Même sujet, avec une brume plus dense ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_onde_up.png`

#### latent_tactic_filtre · Filtre
- **Type** : Tactique · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Gagne 3 bouclier. Pioche 1 carte.
- **Visuel** : Un tamis de verre cyan retenant des éclats sombres, la lumière propre passant. Objet, fond bleu.
- **Fichier** : `latent_tactic_filtre.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Filtre · Profond** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_filtre_up.png`

#### latent_tactic_purge · Purge
- **Type** : Tactique · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Détruis un Modèle ennemi. 2 dégâts à l'adversaire.
- **Visuel** : Un cube de calcul ennemi se dissolvant en brume cyan, une main de verre retirée. Scène, fond noir.
- **Fichier** : `latent_tactic_purge.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Purge · Sceau** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_purge_up.png`

#### latent_tactic_verrou · Verrou
- **Type** : Tactique · **Famille** : Latent · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Étourdit un Modèle ennemi.
- **Visuel** : Un cadenas de verre cyan se refermant sur un câble, ondes de blocage. Gros plan, fond sombre.
- **Fichier** : `latent_tactic_verrou.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Verrou · Paralysie** — Même sujet, avec une onde cyan supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_verrou_up.png`

#### latent_tactic_recuperation · Récupération
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Gagne 6 bouclier. Pioche 1 carte.
- **Visuel** : Une main de verre cyan recueillant des gouttes de lumière dans un bol, cube de calcul apaisé. Objet, fond noir.
- **Fichier** : `latent_tactic_recuperation.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Récupération · Bouclier** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_recuperation_up.png`

#### latent_tactic_songe_amer · Songe amer
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Coût : perds 5 PV. Pioche 3 cartes. Gagne 4 bouclier.
- **Visuel** : Un masque de verre cyan buvant une coupe de lumière sombre, des fils de rêve se brisant. Portrait, sacrifice.
- **Fichier** : `latent_tactic_songe_amer.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Songe amer · Allégé** — Même sujet, avec une onde cyan supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_songe_amer_up.png`

#### latent_tactic_compression_fatale · Compression fatale
- **Type** : Tactique · **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Coût : perds 2 GPU. 6 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire.
- **Visuel** : Un cube de calcul de verre broyé, une explosion cyan contenue dans une sphère, éclats suspendus. Scène, tension.
- **Fichier** : `latent_tactic_compression_fatale.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Compression fatale · Allégé** — Même sujet, avec un éclat de verre ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_compression_fatale_up.png`

#### latent_tactic_decalage · Décalage
- **Type** : Tactique · **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : 4 dégâts à un Modèle ennemi. 1 dégât à tous les Modèles ennemis.
- **Visuel** : Deux cubes de calcul décalés dans l'espace, une ligne cyan reliant leurs positions impossibles. Objet, fond noir.
- **Fichier** : `latent_tactic_decalage.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Décalage · Étendu** — Même sujet, avec une brume plus dense ; la lumière est plus dense et le contour gagne un liseré. Halo cyan très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `latent_tactic_decalage_up.png`

---

## GOFAI — 50 cartes

Archives, bois, laiton et vert.

### Modèles (22)

#### gofai_model_symbolique_v1_0_2b · Symbolique v1.0 2B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 1/2 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un petit automate de bois à règles de laiton, poitrine en échiquier, une clé dans le dos. Portrait, fond vert sombre.
- **Fichier** : `gofai_model_symbolique_v1_0_2b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Symbolique v1.0 2B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_symbolique_v1_0_2b_up.png`

#### gofai_model_heuristique_3b · Heuristique 3B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 2/2 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Une figure à tête de boussole, deux chemins de laiton devant elle, un seul éclairé de vert. Portrait, fond noir.
- **Fichier** : `gofai_model_heuristique_3b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Heuristique 3B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_heuristique_3b_up.png`

#### gofai_model_solveur_7b · Solveur 7B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 2/2 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Une araignée de laiton à loupe, suspendue au-dessus d'un arbre de décision gravé dans le bois. Objet, fond vert.
- **Fichier** : `gofai_model_solveur_7b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Solveur 7B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_solveur_7b_up.png`

#### gofai_model_index_2b · Index 2B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **ATQ/VIE** : 1/2 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un index de bibliothèque en bois, des fiches de laiton dépassant, une seule tirée. Objet, fond sombre.
- **Fichier** : `gofai_model_index_2b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Index 2B+** — Même sujet, avec un sceau de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_index_2b_up.png`

#### gofai_model_axiome_4b · Axiome 4B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un cube de pierre verte gravé de lignes géométriques, posé sur un socle de laiton. Objet, fond noir.
- **Fichier** : `gofai_model_axiome_4b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Axiome 4B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_axiome_4b_up.png`

#### gofai_model_base_0_5b · Base-0 5B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 3/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : gagne 2 bouclier.
- **Visuel** : Une pierre de fondation aux salles creusées, veines de vert lumineux, des racines de câbles. Plan large, fond sombre.
- **Fichier** : `gofai_model_base_0_5b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Base-0 5B+** — Même sujet, avec un sceau de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_base_0_5b_up.png`

#### gofai_model_arbre_pi_13b · Arbre-π 13B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un arbre de laiton dont les branches sont des organigrammes, feuilles de parchemin, lumière verte. Plan large, fond noir.
- **Fichier** : `gofai_model_arbre_pi_13b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Arbre-π 13B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_arbre_pi_13b_up.png`

#### gofai_model_procureur_9b · Procureur 9B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un automate de bois en robe de laiton, un codex ouvert dans les mains, visage lisse. Portrait, fond vert.
- **Fichier** : `gofai_model_procureur_9b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Procureur 9B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_procureur_9b_up.png`

#### gofai_model_planificateur_17b · Planificateur 17B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Une table de bois couverte de cartes et d'épingles de laiton, un automate penché dessus. Plan large, fond sombre.
- **Fichier** : `gofai_model_planificateur_17b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Planificateur 17B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_planificateur_17b_up.png`

#### gofai_model_syllogisme_8b · Syllogisme 8B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **ATQ/VIE** : 2/3 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Deux engrenages de laiton et un troisième plus petit, reliés par des tiges, lumière verte. Objet, fond noir.
- **Fichier** : `gofai_model_syllogisme_8b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Syllogisme 8B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_syllogisme_8b_up.png`

#### gofai_model_automate_11b · Automate 11B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 2/5 · **Mots-clés** : —
- **Règle** : À l'arrivée : 2 dégâts à tous les Modèles ennemis.
- **Visuel** : Un automate de bois à quatre bras, chacun tenant un outil de calcul, étincelles vertes. Plan large, atelier.
- **Fichier** : `gofai_model_automate_11b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Automate 11B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_automate_11b_up.png`

#### gofai_model_sentinelle_3b · Sentinelle 3B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : commune · **ATQ/VIE** : 3/4 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un garde de bois et de laiton, hallebarde de câbles, immobile devant une porte d'archive. Portrait, fond vert.
- **Fichier** : `gofai_model_sentinelle_3b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Sentinelle 3B+** — Même sujet, avec un sceau de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_sentinelle_3b_up.png`

#### gofai_model_registre_6b · Registre 6B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 2/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un grand livre de laiton ouvert sur un lutrin de bois, pages vierges lumineuses, plume de câble. Objet, fond sombre.
- **Fichier** : `gofai_model_registre_6b.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Registre 6B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_registre_6b_up.png`

#### gofai_model_base_1_17b · Base-1 17B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une fondation de pierre verte à plusieurs niveaux, des escaliers de laiton descendant dans le noir. Plan large, architecture.
- **Fichier** : `gofai_model_base_1_17b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Base-1 17B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_base_1_17b_up.png`

#### gofai_model_arbre_pi_34b · Arbre-π 34B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un arbre monumental de laiton, branches-organigrammes portant des cubes de calcul, racines de câbles. Plan très large, fond noir.
- **Fichier** : `gofai_model_arbre_pi_34b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Arbre-π 34B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_arbre_pi_34b_up.png`

#### gofai_model_procureur_27b · Procureur 27B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un automate de bois géant, robe de laiton, tenant une balance et un codex, halo vert. Plan large, autorité.
- **Fichier** : `gofai_model_procureur_27b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Procureur 27B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_procureur_27b_up.png`

#### gofai_model_automate_24b · Automate 24B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/6 · **Mots-clés** : —
- **Règle** : À l'arrivée : 1 dégât à tous les Modèles ennemis.
- **Visuel** : Un atelier de plusieurs automates de bois travaillant en chaîne, étincelles vertes, poussière. Plan large, industrie ancienne.
- **Fichier** : `gofai_model_automate_24b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Automate 24B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_automate_24b_up.png`

#### gofai_model_memoire_de_fer_24b · Mémoire-de-fer 24B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 5/5 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Une bibliothèque de laiton aux rayons verrouillés, un seul livre ouvert, lumière verte. Plan large, fond sombre.
- **Fichier** : `gofai_model_memoire_de_fer_24b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Mémoire-de-fer 24B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_memoire_de_fer_24b_up.png`

#### gofai_model_theoreme_31b · Théorème 31B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 6/6 · **Mots-clés** : —
- **Règle** : Aucun effet.
- **Visuel** : Un monument de pierre verte en forme de triangle, gravé de lignes géométriques, halo de laiton. Plan large, fond noir.
- **Fichier** : `gofai_model_theoreme_31b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Théorème 31B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_theoreme_31b_up.png`

#### gofai_model_verificateur_18b · Vérificateur 18B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 4 GPU · **Rareté** : rare · **ATQ/VIE** : 4/5 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un automate de bois à loupe et tampon de laiton, examinant une fiche lumineuse. Portrait, fond vert.
- **Fichier** : `gofai_model_verificateur_18b.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Vérificateur 18B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_verificateur_18b_up.png`

#### gofai_model_rempart_d_archive_65b · Rempart d'archive 65B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 5 GPU · **Rareté** : rare · **ATQ/VIE** : 4/8 · **Mots-clés** : Garde
- **Règle** : Garde.
- **Visuel** : Un mur de rayonnages de laiton, crénelé, une porte de bois blindée, projecteurs verts. Plan large, forteresse.
- **Fichier** : `gofai_model_rempart_d_archive_65b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Rempart d'archive 65B+** — Même sujet, avec une page de parchemin lumineuse ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_rempart_d_archive_65b_up.png`

#### gofai_model_collecteur_12b · Collecteur 12B
- **Type** : Modèle · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare · **ATQ/VIE** : 3/4 · **Mots-clés** : —
- **Règle** : À l'arrivée : pioche 1 carte.
- **Visuel** : Un automate de bois à panier de laiton, ramassant des fiches lumineuses dans une archive. Plan large, fond sombre.
- **Fichier** : `gofai_model_collecteur_12b.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Collecteur 12B+** — Même sujet, avec un engrenage de laiton doublé ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_model_collecteur_12b_up.png`

### Améliorations (14)

#### gofai_upgrade_fine_tuning_d_archive · Fine-tuning d'archive
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +2 ATQ
- **Règle** : Attache : +2 ATQ.
- **Visuel** : Une clé de laiton ajustant une serrure de bois, des copeaux de parchemin. Gros plan, fond vert.
- **Fichier** : `gofai_upgrade_fine_tuning_d_archive.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Fine-tuning d'archive · Tranchant** — Même sujet, avec une règle de bois gravée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_fine_tuning_d_archive_up.png`

#### gofai_upgrade_arbre_de_decision · Arbre de décision
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE.
- **Visuel** : Un arbre de laiton aux branches-organigrammes, chaque nœud un petit cube lumineux. Objet, fond noir.
- **Fichier** : `gofai_upgrade_arbre_de_decision.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Arbre de décision · Profond** — Même sujet, avec une règle de bois gravée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_arbre_de_decision_up.png`

#### gofai_upgrade_garde_statique · Garde statique
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +3 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +3 VIE et Garde.
- **Visuel** : Un bouclier de bois cerclé de laiton, posé devant un automate, lumière verte. Objet, fond sombre.
- **Fichier** : `gofai_upgrade_garde_statique.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Garde statique · Sceau** — Même sujet, avec une marque d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_garde_statique_up.png`

#### gofai_upgrade_table_de_verite · Table de vérité
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +1 VIE
- **Règle** : Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1.
- **Visuel** : Une table de bois gravée de cases, des pions de laiton disposés, une colonne lumineuse. Objet, fond noir.
- **Fichier** : `gofai_upgrade_table_de_verite.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Table de vérité · Renforcé** — Même sujet, avec une règle de bois gravée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_table_de_verite_up.png`

#### gofai_upgrade_base_de_regles · Base de règles
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +3 VIE
- **Règle** : Attache : +1 ATQ, +3 VIE.
- **Visuel** : Un codex de laiton ouvert, pages de parchemin, une règle de bois en travers. Objet, fond vert.
- **Fichier** : `gofai_upgrade_base_de_regles.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Base de règles · Profond** — Même sujet, avec un sceau vert ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_base_de_regles_up.png`

#### gofai_upgrade_guardrail · Guardrail
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +4 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +4 VIE et Garde.
- **Visuel** : Un garde-corps de laiton enroulé autour d'un automate de bois, gyrophare vert. Objet, fond sombre.
- **Fichier** : `gofai_upgrade_guardrail.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Guardrail · Sceau** — Même sujet, avec un sceau vert ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_guardrail_up.png`

#### gofai_upgrade_rag_d_archive · RAG d'archive
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +1 ATQ, +2 VIE
- **Règle** : Attache : +1 ATQ, +2 VIE. À l'attache : pioche 1.
- **Visuel** : Un automate de bois lançant un filet de laiton dans un rayonnage, fiches lumineuses prises. Scène, fond vert.
- **Fichier** : `gofai_upgrade_rag_d_archive.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **RAG d'archive · Profond** — Même sujet, avec un sceau vert ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_rag_d_archive_up.png`

#### gofai_upgrade_elagage_logique · Élagage logique
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +2 ATQ, +1 VIE
- **Règle** : Attache : +2 ATQ, +1 VIE.
- **Visuel** : Des cisailles de laiton coupant une branche d'organigramme en bois, sève verte. Gros plan, fond noir.
- **Fichier** : `gofai_upgrade_elagage_logique.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Élagage logique · Tranchant** — Même sujet, avec une règle de bois gravée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_elagage_logique_up.png`

#### gofai_upgrade_preuve_formelle · Preuve formelle
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE.
- **Visuel** : Un sceau de laiton apposé sur un parchemin lumineux, lignes géométriques vertes. Objet, fond sombre.
- **Fichier** : `gofai_upgrade_preuve_formelle.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Preuve formelle · Renforcé** — Même sujet, avec un sceau vert ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_preuve_formelle_up.png`

#### gofai_upgrade_axiome_stable · Axiome stable
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +1 ATQ, +3 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +1 ATQ, +3 VIE et Garde.
- **Visuel** : Un cube de pierre verte sur trois piliers de laiton, parfaitement horizontal. Objet, fond noir.
- **Fichier** : `gofai_upgrade_axiome_stable.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Axiome stable · Sceau** — Même sujet, avec une marque d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_axiome_stable_up.png`

#### gofai_upgrade_memoire_indexee · Mémoire indexée
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune · **Bonus** : +5 VIE
- **Règle** : Attache : +5 VIE.
- **Visuel** : Un meuble de fiches de laiton, chaque tiroir marqué d'une encoche, lumière verte. Objet, fond sombre.
- **Fichier** : `gofai_upgrade_memoire_indexee.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Mémoire indexée · Profond** — Même sujet, avec une marque d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_memoire_indexee_up.png`

#### gofai_upgrade_inference_bornee · Inférence bornée
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare · **Bonus** : +3 ATQ, +1 VIE
- **Règle** : Attache : +3 ATQ, +1 VIE.
- **Visuel** : Un entonnoir de laiton guidant des fiches lumineuses vers une seule sortie. Objet, fond vert.
- **Fichier** : `gofai_upgrade_inference_bornee.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Inférence bornée · Tranchant** — Même sujet, avec une marque d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_inference_bornee_up.png`

#### gofai_upgrade_index_inverse · Index inversé
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +2 ATQ, +2 VIE
- **Règle** : Attache : +2 ATQ, +2 VIE. À l'attache : pioche 1.
- **Visuel** : Un réseau de fiches de laiton reliées par des fils verts, une requête remontant vers sa source. Objet, fond noir.
- **Fichier** : `gofai_upgrade_index_inverse.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Index inversé · Renforcé** — Même sujet, avec une règle de bois gravée ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_index_inverse_up.png`

#### gofai_upgrade_contrat_de_garde · Contrat de garde
- **Type** : Amélioration · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare · **Bonus** : +1 ATQ, +6 VIE · **Mot-clé** : Garde
- **Règle** : Attache : +1 ATQ, +6 VIE et Garde.
- **Visuel** : Un parchemin de laiton scellé, enroulé autour d'un bouclier de bois, lumière verte. Objet, fond sombre.
- **Fichier** : `gofai_upgrade_contrat_de_garde.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Contrat de garde · Sceau** — Même sujet, avec un sceau vert ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_upgrade_contrat_de_garde_up.png`

### Tactiques (14)

#### gofai_tactic_contre_exemple · Contre-exemple
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Étourdit tous les Modèles ennemis. Gagne 3 bouclier. Pioche 2 cartes.
- **Visuel** : Un cube de calcul ennemi figé par un échiquier de laiton, une pièce renversée, halo vert. Scène, fond noir.
- **Fichier** : `gofai_tactic_contre_exemple.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Contre-exemple · Paralysie** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_contre_exemple_up.png`

#### gofai_tactic_plan · Plan
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Pioche 1 carte. Gagne 2 bouclier.
- **Visuel** : Une table de bois couverte de cartes et de fils verts, une main de laiton déplaçant une épingle. Plan large, fond sombre.
- **Fichier** : `gofai_tactic_plan.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Plan · Profond** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_plan_up.png`

#### gofai_tactic_minimax · Minimax
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Détruis un Modèle ennemi.
- **Visuel** : Un arbre de laiton dont une branche est coupée, un pion de bois au sommet. Objet, fond noir.
- **Fichier** : `gofai_tactic_minimax.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Minimax · Sceau** — Même sujet, avec une ligne verte supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_minimax_up.png`

#### gofai_tactic_analyse_formelle · Analyse formelle
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Pioche 2 cartes. Gagne 2 bouclier.
- **Visuel** : Un parchemin lumineux couvert de lignes géométriques vertes, une loupe de laiton. Objet, fond sombre.
- **Fichier** : `gofai_tactic_analyse_formelle.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Analyse formelle · Profond** — Même sujet, avec un sceau d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_analyse_formelle_up.png`

#### gofai_tactic_contradiction · Contradiction
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Étourdit un Modèle ennemi. Gagne 1 bouclier.
- **Visuel** : Deux masques de bois se faisant face, l'un vert, l'autre noir, un fil de laiton tendu. Portrait double.
- **Fichier** : `gofai_tactic_contradiction.png`
- **Cadrage** : Portrait · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Contradiction · Paralysie** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_contradiction_up.png`

#### gofai_tactic_pare_feu · Pare-feu
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Gagne 10 bouclier.
- **Visuel** : Un mur de briques de laiton et de bois, flammes vertes repoussées, automate derrière. Plan large.
- **Fichier** : `gofai_tactic_pare_feu.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Pare-feu · Bouclier** — Même sujet, avec une ligne verte supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_pare_feu_up.png`

#### gofai_tactic_essaim_d_archives · Essaim d'archives
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Invoque trois Index 2B.
- **Visuel** : Trois petits automates de bois sortant d'un tiroir de laiton, fiches lumineuses. Plan large, fond vert.
- **Fichier** : `gofai_tactic_essaim_d_archives.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Essaim d'archives · Nuée** — Même sujet, avec un sceau d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_essaim_d_archives_up.png`

#### gofai_tactic_deduction · Déduction
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 1 GPU · **Rareté** : commune
- **Règle** : Pioche 1 carte. Gagne 3 bouclier.
- **Visuel** : Un fil de laiton reliant trois fiches lumineuses, une conclusion verte au bout. Objet, fond noir.
- **Fichier** : `gofai_tactic_deduction.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Déduction · Profond** — Même sujet, avec une ligne verte supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_deduction_up.png`

#### gofai_tactic_refutation · Réfutation
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : Étourdit un Modèle ennemi. Pioche 1 carte.
- **Visuel** : Un sceau de laiton brisant une fiche de bois, éclats verts suspendus. Gros plan, fond sombre.
- **Fichier** : `gofai_tactic_refutation.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Réfutation · Paralysie** — Même sujet, avec un sceau d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_refutation_up.png`

#### gofai_tactic_recusation · Récusation
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 4 dégâts à un Modèle ennemi. 2 dégâts à l'adversaire.
- **Visuel** : Un automate de bois tranchant un câble ennemi avec une règle de laiton, étincelles vertes. Scène, fond noir.
- **Fichier** : `gofai_tactic_recusation.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Récusation · Double** — Même sujet, avec une ligne verte supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_recusation_up.png`

#### gofai_tactic_quarantaine · Quarantaine
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Détruis un Modèle ennemi. Gagne 3 bouclier.
- **Visuel** : Un cube de calcul ennemi enfermé dans une cage de laiton, sceaux verts, brume. Objet, fond sombre.
- **Fichier** : `gofai_tactic_quarantaine.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Quarantaine · Sceau** — Même sujet, avec un éclat de laiton ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_quarantaine_up.png`

#### gofai_tactic_recursion · Récursion
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : commune
- **Règle** : 5 dégâts à un Modèle ennemi. Gagne 1 bouclier.
- **Visuel** : Un automate de bois se dessinant lui-même sur un parchemin, boucle verte infinie. Objet, fond noir.
- **Fichier** : `gofai_tactic_recursion.png`
- **Cadrage** : Objet · sujet centré · zone sûre 80 % · bas 15 % calme
- **Version améliorée** : **Récursion · Double** — Même sujet, avec une ligne verte supplémentaire ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_recursion_up.png`

#### gofai_tactic_preuve_par_l_absurde · Preuve par l'absurde
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare
- **Règle** : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 2 cartes.
- **Visuel** : Un automate de bois brisé au centre d'un cercle de laiton, une lumière verte traversant sa faille. Scène, sacrifice.
- **Fichier** : `gofai_tactic_preuve_par_l_absurde.png`
- **Cadrage** : Scène · action lisible au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Preuve par l'absurde · Dernier recours** — Même sujet, avec un sceau d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_preuve_par_l_absurde_up.png`

#### gofai_tactic_purge_d_archive · Purge d'archive
- **Type** : Tactique · **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare
- **Règle** : Coût : réduis ton intégrité maximale de 6. Détruis un Modèle ennemi. 4 dégâts à tous les Modèles ennemis. Pioche 1 carte.
- **Visuel** : Un rayonnage de laiton en feu, des fiches lumineuses se consumant, un automate tenant une torche verte. Plan large, destruction.
- **Fichier** : `gofai_tactic_purge_d_archive.png`
- **Cadrage** : Plan large · sujet principal au centre · zone sûre 80 % · bords libres
- **Version améliorée** : **Purge d'archive · Allégé** — Même sujet, avec un sceau d'archive ; la lumière est plus dense et le contour gagne un liseré. Halo doré très léger autour de l'illustration ; ne pas masquer l'art.
- **Fichier amélioré** : `gofai_tactic_purge_d_archive_up.png`

---

## Index des fichiers

Les 400 fichiers attendus sont listés ci-dessous dans l'ordre des familles. Les fichiers de base et améliorés sont séparés par une flèche.

### Dense

- `dense_model_vela_3b.png` → `dense_model_vela_3b_up.png`
- `dense_model_vela_7b.png` → `dense_model_vela_7b_up.png`
- `dense_model_vela_13b.png` → `dense_model_vela_13b_up.png`
- `dense_model_kren_8_4_8b.png` → `dense_model_kren_8_4_8b_up.png`
- `dense_model_kren_8_4_36b_a4b.png` → `dense_model_kren_8_4_36b_a4b_up.png`
- `dense_model_kren_8_4_70b.png` → `dense_model_kren_8_4_70b_up.png`
- `dense_model_nestseek_v4_1_180b.png` → `dense_model_nestseek_v4_1_180b_up.png`
- `dense_model_nestseek_v4_1_1t.png` → `dense_model_nestseek_v4_1_1t_up.png`
- `dense_model_nestseek_v3_2_70b.png` → `dense_model_nestseek_v3_2_70b_up.png`
- `dense_model_orion_70b.png` → `dense_model_orion_70b_up.png`
- `dense_model_orion_180b.png` → `dense_model_orion_180b_up.png`
- `dense_model_orion_405b.png` → `dense_model_orion_405b_up.png`
- `dense_model_aurore_1_24b.png` → `dense_model_aurore_1_24b_up.png`
- `dense_model_aurore_2_72b.png` → `dense_model_aurore_2_72b_up.png`
- `dense_model_bastion_9b.png` → `dense_model_bastion_9b_up.png`
- `dense_model_bastion_34b.png` → `dense_model_bastion_34b_up.png`
- `dense_model_fonte_12b.png` → `dense_model_fonte_12b_up.png`
- `dense_model_fonte_48b.png` → `dense_model_fonte_48b_up.png`
- `dense_model_etau_26b.png` → `dense_model_etau_26b_up.png`
- `dense_model_rempart_65b.png` → `dense_model_rempart_65b_up.png`
- `dense_model_marteau_7b.png` → `dense_model_marteau_7b_up.png`
- `dense_model_monolithe_1_8t.png` → `dense_model_monolithe_1_8t_up.png`
- `dense_upgrade_quantization_4bit.png` → `dense_upgrade_quantization_4bit_up.png`
- `dense_upgrade_fine_tuning_supervise.png` → `dense_upgrade_fine_tuning_supervise_up.png`
- `dense_upgrade_surchauffe_controlee.png` → `dense_upgrade_surchauffe_controlee_up.png`
- `dense_upgrade_poids_partages.png` → `dense_upgrade_poids_partages_up.png`
- `dense_upgrade_distillation.png` → `dense_upgrade_distillation_up.png`
- `dense_upgrade_elagage_structure.png` → `dense_upgrade_elagage_structure_up.png`
- `dense_upgrade_fusion_de_noyaux.png` → `dense_upgrade_fusion_de_noyaux_up.png`
- `dense_upgrade_lora_de_combat.png` → `dense_upgrade_lora_de_combat_up.png`
- `dense_upgrade_blindage_lourd.png` → `dense_upgrade_blindage_lourd_up.png`
- `dense_upgrade_tete_de_serie.png` → `dense_upgrade_tete_de_serie_up.png`
- `dense_upgrade_attention_sparse.png` → `dense_upgrade_attention_sparse_up.png`
- `dense_upgrade_parallelisme_tensoriel.png` → `dense_upgrade_parallelisme_tensoriel_up.png`
- `dense_upgrade_checkpoint_de_gradient.png` → `dense_upgrade_checkpoint_de_gradient_up.png`
- `dense_upgrade_cache_de_poids.png` → `dense_upgrade_cache_de_poids_up.png`
- `dense_tactic_requete.png` → `dense_tactic_requete_up.png`
- `dense_tactic_cache.png` → `dense_tactic_cache_up.png`
- `dense_tactic_analyse.png` → `dense_tactic_analyse_up.png`
- `dense_tactic_rafale.png` → `dense_tactic_rafale_up.png`
- `dense_tactic_charge.png` → `dense_tactic_charge_up.png`
- `dense_tactic_overclock.png` → `dense_tactic_overclock_up.png`
- `dense_tactic_pression.png` → `dense_tactic_pression_up.png`
- `dense_tactic_impact.png` → `dense_tactic_impact_up.png`
- `dense_tactic_compression.png` → `dense_tactic_compression_up.png`
- `dense_tactic_rupture.png` → `dense_tactic_rupture_up.png`
- `dense_tactic_deflagration.png` → `dense_tactic_deflagration_up.png`
- `dense_tactic_decimation.png` → `dense_tactic_decimation_up.png`
- `dense_tactic_recyclage_a_chaud.png` → `dense_tactic_recyclage_a_chaud_up.png`
- `dense_tactic_fonte_du_chassis.png` → `dense_tactic_fonte_du_chassis_up.png`

### MoE

- `moe_model_quorum_32x2b.png` → `moe_model_quorum_32x2b_up.png`
- `moe_model_essaim_8x1_5b.png` → `moe_model_essaim_8x1_5b_up.png`
- `moe_model_kren_moe_8x8b.png` → `moe_model_kren_moe_8x8b_up.png`
- `moe_model_choeur_16x3b.png` → `moe_model_choeur_16x3b_up.png`
- `moe_model_quorum_32x4b.png` → `moe_model_quorum_32x4b_up.png`
- `moe_model_essaim_8x3b.png` → `moe_model_essaim_8x3b_up.png`
- `moe_model_relais_6x9b.png` → `moe_model_relais_6x9b_up.png`
- `moe_model_gate_12x5b.png` → `moe_model_gate_12x5b_up.png`
- `moe_model_arbitre_7x8b.png` → `moe_model_arbitre_7x8b_up.png`
- `moe_model_portail_12x6b.png` → `moe_model_portail_12x6b_up.png`
- `moe_model_aurore_moe_8x7b.png` → `moe_model_aurore_moe_8x7b_up.png`
- `moe_model_kren_moe_8x22b.png` → `moe_model_kren_moe_8x22b_up.png`
- `moe_model_choeur_16x7b.png` → `moe_model_choeur_16x7b_up.png`
- `moe_model_gate_12x9b.png` → `moe_model_gate_12x9b_up.png`
- `moe_model_relais_6x13b.png` → `moe_model_relais_6x13b_up.png`
- `moe_model_bascule_4x13b.png` → `moe_model_bascule_4x13b_up.png`
- `moe_model_jury_10x4b.png` → `moe_model_jury_10x4b_up.png`
- `moe_model_consensus_24x3b.png` → `moe_model_consensus_24x3b_up.png`
- `moe_model_tribune_6x16b.png` → `moe_model_tribune_6x16b_up.png`
- `moe_model_carrefour_8x12b.png` → `moe_model_carrefour_8x12b_up.png`
- `moe_model_aurore_moe_8x22b.png` → `moe_model_aurore_moe_8x22b_up.png`
- `moe_model_conseil_30x1b.png` → `moe_model_conseil_30x1b_up.png`
- `moe_upgrade_routage_top_2.png` → `moe_upgrade_routage_top_2_up.png`
- `moe_upgrade_redistribution.png` → `moe_upgrade_redistribution_up.png`
- `moe_upgrade_cache_de_routage.png` → `moe_upgrade_cache_de_routage_up.png`
- `moe_upgrade_bascule_de_gate.png` → `moe_upgrade_bascule_de_gate_up.png`
- `moe_upgrade_routage_expert.png` → `moe_upgrade_routage_expert_up.png`
- `moe_upgrade_charge_d_experts.png` → `moe_upgrade_charge_d_experts_up.png`
- `moe_upgrade_jury_de_pairs.png` → `moe_upgrade_jury_de_pairs_up.png`
- `moe_upgrade_consensus_pondere.png` → `moe_upgrade_consensus_pondere_up.png`
- `moe_upgrade_attention_multi_tetes.png` → `moe_upgrade_attention_multi_tetes_up.png`
- `moe_upgrade_parallelisme_d_experts.png` → `moe_upgrade_parallelisme_d_experts_up.png`
- `moe_upgrade_rag_d_experts.png` → `moe_upgrade_rag_d_experts_up.png`
- `moe_upgrade_sparsite_conditionnelle.png` → `moe_upgrade_sparsite_conditionnelle_up.png`
- `moe_upgrade_routage_adaptatif.png` → `moe_upgrade_routage_adaptatif_up.png`
- `moe_upgrade_quorum_stable.png` → `moe_upgrade_quorum_stable_up.png`
- `moe_tactic_consensus.png` → `moe_tactic_consensus_up.png`
- `moe_tactic_division.png` → `moe_tactic_division_up.png`
- `moe_tactic_fusion_d_experts.png` → `moe_tactic_fusion_d_experts_up.png`
- `moe_tactic_recrutement.png` → `moe_tactic_recrutement_up.png`
- `moe_tactic_surcharge.png` → `moe_tactic_surcharge_up.png`
- `moe_tactic_balayage.png` → `moe_tactic_balayage_up.png`
- `moe_tactic_contre_mesure.png` → `moe_tactic_contre_mesure_up.png`
- `moe_tactic_requete_distribuee.png` → `moe_tactic_requete_distribuee_up.png`
- `moe_tactic_tribune.png` → `moe_tactic_tribune_up.png`
- `moe_tactic_quorum.png` → `moe_tactic_quorum_up.png`
- `moe_tactic_arbitrage.png` → `moe_tactic_arbitrage_up.png`
- `moe_tactic_triage.png` → `moe_tactic_triage_up.png`
- `moe_tactic_quorum_force.png` → `moe_tactic_quorum_force_up.png`
- `moe_tactic_expert_sacrifie.png` → `moe_tactic_expert_sacrifie_up.png`

### Latent

- `latent_model_embeddeur_3b.png` → `latent_model_embeddeur_3b_up.png`
- `latent_model_lueur_4b.png` → `latent_model_lueur_4b_up.png`
- `latent_model_chambre_2b.png` → `latent_model_chambre_2b_up.png`
- `latent_model_songe_v3_12b.png` → `latent_model_songe_v3_12b_up.png`
- `latent_model_compresseur_12b.png` → `latent_model_compresseur_12b_up.png`
- `latent_model_interpolateur_6b.png` → `latent_model_interpolateur_6b_up.png`
- `latent_model_reveur_v2_3_8b.png` → `latent_model_reveur_v2_3_8b_up.png`
- `latent_model_prisme_7b.png` → `latent_model_prisme_7b_up.png`
- `latent_model_trame_11b.png` → `latent_model_trame_11b_up.png`
- `latent_model_veille_18b.png` → `latent_model_veille_18b_up.png`
- `latent_model_compresseur_28b.png` → `latent_model_compresseur_28b_up.png`
- `latent_model_nocturne_40b.png` → `latent_model_nocturne_40b_up.png`
- `latent_model_reveur_v3_0_22b.png` → `latent_model_reveur_v3_0_22b_up.png`
- `latent_model_songe_v4_30b.png` → `latent_model_songe_v4_30b_up.png`
- `latent_model_embeddeur_7b.png` → `latent_model_embeddeur_7b_up.png`
- `latent_model_interpolateur_14b.png` → `latent_model_interpolateur_14b_up.png`
- `latent_model_hypnose_9b.png` → `latent_model_hypnose_9b_up.png`
- `latent_model_spectre_26b.png` → `latent_model_spectre_26b_up.png`
- `latent_model_abysse_70b.png` → `latent_model_abysse_70b_up.png`
- `latent_model_remanence_30b.png` → `latent_model_remanence_30b_up.png`
- `latent_model_mirage_v1_3_13b.png` → `latent_model_mirage_v1_3_13b_up.png`
- `latent_model_mirage_v2_0_34b.png` → `latent_model_mirage_v2_0_34b_up.png`
- `latent_upgrade_cache_latent.png` → `latent_upgrade_cache_latent_up.png`
- `latent_upgrade_quantization_8bit.png` → `latent_upgrade_quantization_8bit_up.png`
- `latent_upgrade_compression_residuelle.png` → `latent_upgrade_compression_residuelle_up.png`
- `latent_upgrade_memoire_associative.png` → `latent_upgrade_memoire_associative_up.png`
- `latent_upgrade_distillation_latente.png` → `latent_upgrade_distillation_latente_up.png`
- `latent_upgrade_lora_onirique.png` → `latent_upgrade_lora_onirique_up.png`
- `latent_upgrade_attention_creuse.png` → `latent_upgrade_attention_creuse_up.png`
- `latent_upgrade_reve_lucide.png` → `latent_upgrade_reve_lucide_up.png`
- `latent_upgrade_projection_latente.png` → `latent_upgrade_projection_latente_up.png`
- `latent_upgrade_brouillard_tisse.png` → `latent_upgrade_brouillard_tisse_up.png`
- `latent_upgrade_blindage_residuel.png` → `latent_upgrade_blindage_residuel_up.png`
- `latent_upgrade_memoire_de_reve.png` → `latent_upgrade_memoire_de_reve_up.png`
- `latent_upgrade_voile_de_reve.png` → `latent_upgrade_voile_de_reve_up.png`
- `latent_upgrade_filtre_residuel.png` → `latent_upgrade_filtre_residuel_up.png`
- `latent_tactic_decodage.png` → `latent_tactic_decodage_up.png`
- `latent_tactic_brouillard.png` → `latent_tactic_brouillard_up.png`
- `latent_tactic_echange_latent.png` → `latent_tactic_echange_latent_up.png`
- `latent_tactic_interpolation.png` → `latent_tactic_interpolation_up.png`
- `latent_tactic_reve_lucide.png` → `latent_tactic_reve_lucide_up.png`
- `latent_tactic_projection.png` → `latent_tactic_projection_up.png`
- `latent_tactic_onde.png` → `latent_tactic_onde_up.png`
- `latent_tactic_filtre.png` → `latent_tactic_filtre_up.png`
- `latent_tactic_purge.png` → `latent_tactic_purge_up.png`
- `latent_tactic_verrou.png` → `latent_tactic_verrou_up.png`
- `latent_tactic_recuperation.png` → `latent_tactic_recuperation_up.png`
- `latent_tactic_songe_amer.png` → `latent_tactic_songe_amer_up.png`
- `latent_tactic_compression_fatale.png` → `latent_tactic_compression_fatale_up.png`
- `latent_tactic_decalage.png` → `latent_tactic_decalage_up.png`

### GOFAI

- `gofai_model_symbolique_v1_0_2b.png` → `gofai_model_symbolique_v1_0_2b_up.png`
- `gofai_model_heuristique_3b.png` → `gofai_model_heuristique_3b_up.png`
- `gofai_model_solveur_7b.png` → `gofai_model_solveur_7b_up.png`
- `gofai_model_index_2b.png` → `gofai_model_index_2b_up.png`
- `gofai_model_axiome_4b.png` → `gofai_model_axiome_4b_up.png`
- `gofai_model_base_0_5b.png` → `gofai_model_base_0_5b_up.png`
- `gofai_model_arbre_pi_13b.png` → `gofai_model_arbre_pi_13b_up.png`
- `gofai_model_procureur_9b.png` → `gofai_model_procureur_9b_up.png`
- `gofai_model_planificateur_17b.png` → `gofai_model_planificateur_17b_up.png`
- `gofai_model_syllogisme_8b.png` → `gofai_model_syllogisme_8b_up.png`
- `gofai_model_automate_11b.png` → `gofai_model_automate_11b_up.png`
- `gofai_model_sentinelle_3b.png` → `gofai_model_sentinelle_3b_up.png`
- `gofai_model_registre_6b.png` → `gofai_model_registre_6b_up.png`
- `gofai_model_base_1_17b.png` → `gofai_model_base_1_17b_up.png`
- `gofai_model_arbre_pi_34b.png` → `gofai_model_arbre_pi_34b_up.png`
- `gofai_model_procureur_27b.png` → `gofai_model_procureur_27b_up.png`
- `gofai_model_automate_24b.png` → `gofai_model_automate_24b_up.png`
- `gofai_model_memoire_de_fer_24b.png` → `gofai_model_memoire_de_fer_24b_up.png`
- `gofai_model_theoreme_31b.png` → `gofai_model_theoreme_31b_up.png`
- `gofai_model_verificateur_18b.png` → `gofai_model_verificateur_18b_up.png`
- `gofai_model_rempart_d_archive_65b.png` → `gofai_model_rempart_d_archive_65b_up.png`
- `gofai_model_collecteur_12b.png` → `gofai_model_collecteur_12b_up.png`
- `gofai_upgrade_fine_tuning_d_archive.png` → `gofai_upgrade_fine_tuning_d_archive_up.png`
- `gofai_upgrade_arbre_de_decision.png` → `gofai_upgrade_arbre_de_decision_up.png`
- `gofai_upgrade_garde_statique.png` → `gofai_upgrade_garde_statique_up.png`
- `gofai_upgrade_table_de_verite.png` → `gofai_upgrade_table_de_verite_up.png`
- `gofai_upgrade_base_de_regles.png` → `gofai_upgrade_base_de_regles_up.png`
- `gofai_upgrade_guardrail.png` → `gofai_upgrade_guardrail_up.png`
- `gofai_upgrade_rag_d_archive.png` → `gofai_upgrade_rag_d_archive_up.png`
- `gofai_upgrade_elagage_logique.png` → `gofai_upgrade_elagage_logique_up.png`
- `gofai_upgrade_preuve_formelle.png` → `gofai_upgrade_preuve_formelle_up.png`
- `gofai_upgrade_axiome_stable.png` → `gofai_upgrade_axiome_stable_up.png`
- `gofai_upgrade_memoire_indexee.png` → `gofai_upgrade_memoire_indexee_up.png`
- `gofai_upgrade_inference_bornee.png` → `gofai_upgrade_inference_bornee_up.png`
- `gofai_upgrade_index_inverse.png` → `gofai_upgrade_index_inverse_up.png`
- `gofai_upgrade_contrat_de_garde.png` → `gofai_upgrade_contrat_de_garde_up.png`
- `gofai_tactic_contre_exemple.png` → `gofai_tactic_contre_exemple_up.png`
- `gofai_tactic_plan.png` → `gofai_tactic_plan_up.png`
- `gofai_tactic_minimax.png` → `gofai_tactic_minimax_up.png`
- `gofai_tactic_analyse_formelle.png` → `gofai_tactic_analyse_formelle_up.png`
- `gofai_tactic_contradiction.png` → `gofai_tactic_contradiction_up.png`
- `gofai_tactic_pare_feu.png` → `gofai_tactic_pare_feu_up.png`
- `gofai_tactic_essaim_d_archives.png` → `gofai_tactic_essaim_d_archives_up.png`
- `gofai_tactic_deduction.png` → `gofai_tactic_deduction_up.png`
- `gofai_tactic_refutation.png` → `gofai_tactic_refutation_up.png`
- `gofai_tactic_recusation.png` → `gofai_tactic_recusation_up.png`
- `gofai_tactic_quarantaine.png` → `gofai_tactic_quarantaine_up.png`
- `gofai_tactic_recursion.png` → `gofai_tactic_recursion_up.png`
- `gofai_tactic_preuve_par_l_absurde.png` → `gofai_tactic_preuve_par_l_absurde_up.png`
- `gofai_tactic_purge_d_archive.png` → `gofai_tactic_purge_d_archive_up.png`

