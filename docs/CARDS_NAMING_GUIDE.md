# PETRIKOR — Guide de nommage et de direction artistique

> Ce guide fixe les conventions des 200 cartes, des 200 améliorations et des 400 fichiers image. Il s'applique aux nouveaux contenus comme aux renommages.

## 1. Trois types, trois grammaires

| Type | Rôle | Grammaire du nom | Exemple |
|---|---|---|---|
| **Modèle** | Créature permanente, ATQ/VIE | Famille de modèle + version + taille/architecture | `NestSeek v4.1 1T` |
| **Amélioration** | Technique attachée à un Modèle | Technique + spécification | `Routage top-2` |
| **Tactique** | Commande immédiate | Action ou ordre | `Requête`, `Purge`, `Rafale` |

Un nom de Modèle ne doit jamais être un concept (`Routage`, `Quantization`, `Fine-tuning`). Un concept va sur une Amélioration. Une Tactique ne doit jamais ressembler à un nom de produit : c'est un verbe ou une action.

## 2. Noms de Modèles

**Forme canonique** : `[Famille de modèle] [version] [taille/architecture]`.

- `NestSeek v4.1 1T` — famille NestSeek, version 4.1, taille 1 trillion.
- `Kren 8.4 36B A4B` — famille Kren, version 8.4, 36 milliards, architecture A4B (4 experts actifs).
- `Aurore-MoE 8x7B` — famille Aurore, architecture mixture-of-experts 8 × 7B.
- `Vela 3B`, `Orion 70B`, `MIRAGE v1.3 13B`.

**Versions.** `vMAJEUR.MINEUR` (`v4.1`, `v1.3`) ou `MAJEUR.MINEUR` (`8.4`). Une révision mineure peut ajouter un suffixe court (`v2.3`). Éviter les dates et les numéros de build à quatre chiffres.

**Tailles.** `1.5B`, `3B`, `7B`, `8B`, `13B`, `22B`, `34B`, `36B`, `70B`, `180B`, `405B`, `1T`, `1.8T`. Les architectures MoE utilisent `8x7B`, `8x22B`, `16x3B`, `32x2B`. Les architectures à experts actifs utilisent `A4B`, `A22B`.

**Univers.** Dense = Kortex, industriel, ambre. MoE = services distribués, magenta. Latent = Anthea, verre cyan. GOFAI = archives, bois et vert. Les familles de modèles récurrentes sont NestSeek, Kren, Vela, Orion, Aurore, Bastion, Fonte, Étau, Rempart, Marteau, Monolithe (Dense) ; Aurore-MoE, Kren-MoE, Chœur, Gate, Relais, Quorum, Essaim, Bascule, Jury, Arbitre, Portail, Tribune, Carrefour, Conseil (MoE) ; MIRAGE, Rêveur, Songe, Embeddeur, Compresseur, Interpolateur, Nocturne, Prisme, Veille, Hypnose, Spectre, Lueur, Abysse, Trame, Rémanence (Latent) ; Symbolique, Heuristique, Solveur, Index, Axiome, Base, Arbre-π, Procureur, Planificateur, Syllogisme, Automate, Sentinelle, Registre, Théorème, Vérificateur, Collecteur (GOFAI).

**Interdits.** Marques réelles, noms de produits existants, suffixes marketing (`Pro`, `Ultra`, `Max`), noms de personnes réelles, emojis. Les noms doivent sonner comme des checkpoints de modèles, pas comme des accessoires.

## 3. Noms d'Améliorations

Une Amélioration nomme une **technique** et, si utile, sa **spécification**. Elle n'a ni version ni taille.

- `Routage top-2`, `Routage expert`, `Routage adaptatif`.
- `Quantization 4-bit`, `Quantization 8-bit`.
- `Fine-tuning supervisé`, `Fine-tuning d'archive`.
- `Cache latent`, `Cache de routage`, `Cache de poids`.
- `Arbre de décision`, `Distillation`, `Distillation latente`, `LoRA`, `LoRA de combat`, `LoRA onirique`, `Attention sparse`, `Attention creuse`, `Attention multi-têtes`.

**Règle.** Si le nom peut être joué comme une carte, c'est une Tactique. S'il décrit une transformation durable d'un Modèle, c'est une Amélioration. Les concepts génériques seuls (`Routage`, `Quantization`) sont acceptés uniquement s'ils sont le nom exact d'une technique et qu'aucun autre nom ne crée d'ambiguïté ; préférer une spécification (`Routage top-2`) pour éviter les doublons.

## 4. Noms de Tactiques

Une Tactique est une **commande** ou une **action**. Elle se lit comme un ordre donné à la table.

- `Requête`, `Purge`, `Rafale`, `Compression`, `Décimation`.
- `Balayage`, `Surcharge`, `Impact`, `Rupture`, `Déflagration`.
- `Interpolation`, `Décodage`, `Projection`, `Onde`, `Filtre`.
- `Minimax`, `Contre-exemple`, `Quarantaine`, `Récursion`, `Purge d'archive`.

**Interdits.** `Attaque 1`, `Effet spécial`, `Bonus`, `Carte 3`. Une Tactique ne porte pas de version ni de taille. Éviter les noms qui décrivent une amélioration permanente.

## 5. Amélioration unique d'une carte

Chaque carte possède **exactement une amélioration**. Elle s'applique à une instance, une seule fois, via un événement ou la forge. Le nom de l'amélioration suit une règle stable.

| Type de base | Nom amélioré | Exemple |
|---|---|---|
| Modèle | nom de base + `+` | `NestSeek v4.1 1T+` |
| Amélioration | nom de base + ` · ` + module | `Routage top-2 · Profond` |
| Tactique | nom de base + ` · ` + module | `Requête · Double` |

**Modules.** `Double` (dégâts accrus), `Étendu` (zone ou ciblage plus large), `Profond` (PV, pioche ou bouclier), `Tranchant` (ATQ), `Renforcé` (stats mixtes), `Bouclier`, `Sceau` (Garde ou destruction), `Paralysie` (étourdissement), `Nuée` (invocation), `Élan` (buff), `Noyau` (ressource), `Allégé` (sacrifice réduit), `Dernier recours` (sacrifice conservé, payoff augmenté).

**Contenu.** Le texte amélioré est complet : il ne s'agit pas d'un delta. Le coût peut rester identique ou augmenter de 1 GPU pour une Tactique élargie ; une amélioration de sacrifice peut coûter 1 GPU de moins. Les effets utilisent les mêmes primitives et les mêmes ciblages que la carte de base.

**Une seule fois.** Le champ `application` de `docs/CARD_UPGRADES.json` vaut `once_per_card_instance`. Une copie améliorée ne peut pas l'être une seconde fois ; les autres copies de la même carte restent normales. Il n'existe pas de `_up2`.

## 6. Ids et noms de fichiers image

**Id de carte** : `{famille}_{type}_{slug}`. Types : `model`, `upgrade`, `tactic`. Familles : `dense`, `moe`, `latent`, `gofai`.

**Fichier image** : `{id}.png`. Version améliorée : `{id}_up.png`.

- `dense_model_nestseek_v4_1_1t.png` → `dense_model_nestseek_v4_1_1t_up.png`
- `moe_model_kren_8_4_36b_a4b.png` → `moe_model_kren_8_4_36b_a4b_up.png`
- `gofai_upgrade_arbre_de_decision.png` → `gofai_upgrade_arbre_de_decision_up.png`

**Slug.** Minuscules, chiffres et underscores uniquement. Retirer les accents (`Étau` → `etau`, `Chœur` → `choeur`). Les points deviennent des underscores (`v4.1` → `v4_1`, `1.5B` → `1_5b`). Les tirets, apostrophes et espaces deviennent des underscores. Pas de double underscore, pas d'underscore final. Pas de suffixe de type dans le slug : le type est déjà dans l'id.

**Interdits.** `art_plate_1`, `image1`, `carte_finale`, `model_01`, `temp`, `final_v2`. Un fichier sans famille, type et slug lisible est refusé.

## 7. Palette par famille

| Famille | Couleurs | Motifs | Lumière |
|---|---|---|---|
| **Dense** | ambre `#ffb340`, or `#ffd166`, cuivre, basalte | serveurs massifs, laiton, fours, plaques de blindage | rasante, chaude, poussière en suspension |
| **MoE** | magenta `#c05cff`, violet, cyan `#3fe0d0`, laiton rose | masques, chœurs, câbles, relais, portes | néons multiples, brume violette |
| **Latent** | cyan `#3fe0d0`, bleu profond, nacre, violet pâle | verre, volutes, yeux, trames, facettes | froide, diffuse, bioluminescente |
| **GOFAI** | vert `#7dff9b`, parchemin `#e0a458`, laiton, ardoise | bois, règles, engrenages, archives, sceaux | chaude et stable, halo vert |

Le fond reste noir profond ou charbonneux. Les accents de famille servent au halo, aux arêtes et aux circuits, jamais d'aplat dominant. Pas de dégradé arc-en-ciel.

## 8. Cadrage et zone de sécurité

| Note | Usage | Zone sûre |
|---|---|---|
| `Portrait` | Modèle humanoïde, masque, automate | sujet centré, 80 % centraux, bas 15 % calme |
| `Objet` | Amélioration, artefact, module | objet centré, 80 % centraux, bas 15 % calme |
| `Plan large` | Monolithe, paysage de serveurs, scène de foule | sujet principal au centre, bords libres |
| `Scène` | Tactique, action, sacrifice | action lisible au centre, bords libres |

**Halo amélioré.** Les images `_up` reçoivent un halo très léger, doré (Dense, GOFAI) ou cyan (MoE, Latent), autour de l'illustration. Le halo ne masque pas le sujet, ne couvre pas la zone de sécurité et ne remplace pas la lumière de la scène. C'est un liseré périphérique, pas un aplat.

## 9. Anti-générique

| À éviter | À préférer |
|---|---|
| `Modèle 1`, `Modèle 2` | `Vela 3B`, `Kren 8.4 36B A4B` |
| `Routage` seul | `Routage top-2`, `Routage expert` |
| `Amélioration` | `Cache latent`, `LoRA onirique` |
| `Attaque`, `Dégâts` | `Rafale`, `Rupture`, `Décimation` |
| `art_plate_1`, `image1` | `dense_model_vela_3b.png` |
| `Carte spéciale`, `Bonus` | `Preuve par l'absurde`, `Quorum forcé` |

**Règle de relecture.** Si le nom pourrait appartenir à n'importe quelle carte du jeu, il est trop générique. Ajouter une famille, une version, une taille, une technique ou une action.

## 10. Checklist avant livraison

- [ ] Le nom du Modèle contient une version et une taille/architecture.
- [ ] L'Amélioration nomme une technique, pas une action.
- [ ] La Tactique nomme une action, pas un produit.
- [ ] L'id est en snake_case et suit `{famille}_{type}_{slug}`.
- [ ] Le fichier image est `{id}.png` ; la version améliorée est `{id}_up.png`.
- [ ] Chaque carte a exactement une amélioration dans `docs/CARD_UPGRADES.json`.
- [ ] Le texte amélioré est complet et utilise les primitives existantes.
- [ ] Le halo `_up` est périphérique et ne masque pas l'art.
- [ ] Aucun texte, logo, cadre ou interface dans l'image.
- [ ] Le nom et l'id sont uniques dans les 200 cartes.

