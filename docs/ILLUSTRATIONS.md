# PETRIKOR - Direction artistique et illustrations

> **Note · décembre 2026.** Cette planche date de l'ancienne structure de cartes (Matériel, Harnais, Service, Optimisation, Donnée, Incident). Les briefs restent une banque d'images utilisable, mais la structure actuelle est **Modèle / Amélioration / Tactique** (`docs/GAME_DESIGN.md`) et la vérité narrative est dans **`docs/SCENARIO.md`**. Les portraits à produire en priorité sont ceux des personnages : Sorel, Mara Quintero, Cyrus Vale, Imane Sokhna, Nadia Voss, Vera Lind.

## 1. Le parti pris

**Terminal de calcul : encre et néon.** Un jeu sombre, technique, lisible. On regarde une carte comme on lit un diagnostic système : d'un coup d'œil, sans effort, avec plaisir.

- Fond : circuit imprimé noir profond, traces cyan et magenta, vignettage.
- Panneaux : verre fumé, bordure néon, équerres d'angle.
- Typographie : JetBrains Mono (OFL), monospace, pour l'ensemble du jeu.
- Cartes : cadre teinté par type, illustration en bandeau, nom, type, règles, statistiques.
- Accents : cyan `#3fe0d0`, vert `#7dff9b`, ambre `#ffb340`, magenta `#c05cff`, cramoisi `#ff4d5e`, or `#ffd166`.

### Couleurs par type

| Type | Couleur | Glyphe |
|---|---|---|
| Matériel | `#ffb340` ambre | ⊞ |
| Modèle | `#ffd166` or | ◈ |
| Harnais | `#c05cff` magenta | ⊟ |
| Service | `#3fe0d0` cyan | ◆ |
| Optimisation | `#7dff9b` vert | ▽ |
| Donnée | `#e0a458` sable | ≡ |
| Incident | `#ff4d5e` cramoisi | ⊗ |

## 2. Les assets générés

Les illustrations sont produites avec **AGY (antigravity CLI)**, modèle **Hydrogen**, via l'outil `image-generator`. Le script reproductible est `tools/generate_assets.sh`.

```bash
make assets      # génère les fichiers manquants puis réimporte Godot
```

| Fichier | Rôle |
|---|---|
| `assets/gen/bg_main.png` | fond général (menu, événements, boutique, repos, fins) |
| `assets/gen/bg_map.png` | fond de la carte de run |
| `assets/gen/bg_combat.png` | fond de combat |
| `assets/gen/keyart_title.png` | fond du menu principal et de la fin Stability |
| `assets/gen/art_<type>.png` | plaque d'illustration par type de carte (7) |
| `assets/gen/art_family_<famille>.png` | plaque par famille de Modèle (4) |
| `assets/gen/art_plate_<n>.png` | plaques abstraites pour varier les cartes (8) |
| `assets/gen/portrait_<id>.png` | portraits d'ennemis (19) |

**Résolution des illustrations de carte :** une carte utilise, dans l'ordre :
1. `assets/art/<card_id>.png` si l'illustration définitive existe ;
2. une plaque de son type (1 fois sur 3) ;
3. une plaque de sa famille (1 fois sur 2 ensuite) ;
4. une plaque abstraite, choisie par hachage de l'identifiant.

Un lavis de couleur propre à chaque carte (`ArtDB.card_tint`) et une modulation légère (`ArtDB.art_modulate`) évitent que deux cartes partageant une plaque se ressemblent exactement.

**Portraits :** si `assets/gen/portrait_<id>.png` n'existe pas encore, un plateau abstrait est utilisé avec l'initiale de l'ennemi dans un coin. Rien n'est jamais vide.

> Quota : l'outil image-generator d'AGY a un quota de génération. Quand il est épuisé, `make assets` reprend automatiquement les fichiers manquants au prochain lancement (le script ignore ce qui existe déjà et réessaie jusqu'à 6 fois).

## 3. Remplacer une plaque par une illustration définitive

1. Livrer `assets/art/<card_id>.png` au format **1600 × 900** (16:9), sRGB, sans texte ni cadre.
2. Lancer `make import` (ou simplement démarrer le jeu).
3. Aucune modification de code : `ArtDB` détecte le fichier et le préfère à la plaque.

## 4. Briefs d'illustration par carte

Ces briefs restent la référence pour les illustrations définitives. Ils décrivent le sujet, l'action et la palette attendus.

### Spécifications techniques

| Élément | Valeur |
|---|---|
| Format carte | PNG, 1600 × 900 px (16:9), sRGB, fond opaque |
| Format portrait | PNG, 1000 × 1000 px, buste centré |
| Nommage carte | `assets/art/<card_id>.png` |
| Nommage portrait | `assets/gen/portrait_<id>.png` |
| Texte dans l'image | Interdit |
| Cadre | Interdit (le jeu dessine la carte) |
| Marge de sécurité | Sujet dans les 80 % centraux |

### Style commun

Encre et néon sur fond noir profond, formes nettes, halo discret, motifs de circuit imprimé, lumière rasante. Aucune marque réelle, aucun visage réel, aucun texte.

### Matériel (18)

- **`hw_boitier_standard`** - Coupe isométrique d'un boîtier serveur ouvert : carte mère unique, ventilateur arrêté, poussière en suspension.
- **`hw_grappe_cpu`** - Mur de sockets hexagonaux, chacun avec une LED ambre minuscule.
- **`hw_cpu_secours`** - Vieux processeur en vitrine, poignée rouge d'urgence, câbles lovés.
- **`hw_rack_gpu`** - Rack de huit GPU, lumière orange, ondulations de chaleur.
- **`hw_gpu_quantifie`** - Die de GPU sous loupe, circuits réduits à de gros blocs de pixels.
- **`hw_ferme_gpu`** - Hangar de calcul, tuyaux de refroidissement comme des orgues, brume orange.
- **`hw_npu_mobile`** - NPU de la taille d'une boîte d'allumettes sur un doigt ganté, grille teal.
- **`hw_accelerateur_latent`** - Accélérateur teal translucide en suspension dans un bac sombre.
- **`hw_puce_neuronale`** - Puce en forme de feuille, nervures cyan, cœur CPU en graine.
- **`hw_serveur_mixte`** - Serveur coupé en deux et boulonné : moitié GPU orange, moitié CPU ardoise.
- **`hw_serveur_desagrege`** - Deux armoires éloignées reliées par un long câble lumineux.
- **`hw_lame_cpu`** - Lame serveur fine glissée dans une étagère, une seule LED verte.
- **`hw_cluster_gpu`** - Petite ville de tours GPU orange, brume de chaleur sur les toits.
- **`hw_gpu_ancien`** - GPU sur une couverture de marché, die rayé, étiquette manuscrite.
- **`hw_npu_edge`** - NPU sur un rebord de fenêtre, reflet d'une plante dans le boîtier.
- **`hw_batterie_sodium`** - Batterie comme une jarre de terre cuite, sable chaud, câbles tressés.
- **`hw_serveur_quantifie`** - Serveur comprimé sous une presse, chiffres arrondis, aucun souffle.
- **`hw_grappe_mixte`** - Serveur à trois têtes (CPU, GPU, NPU) partageant une colonne de câbles.

### Modèle (28)

- **`model_compact`** - Petit cube dense avec un œil calme, un crayon pour l'échelle.
- **`model_marteau`** - Cube massif à bras-piston, étincelles, plaques de métal.
- **`model_frontier`** - Monolithe dans une plaine vide, surface en grande lentille, chaise pliante à ses pieds.
- **`model_choeur`** - Cinq masques empilés sur un même cou, accents magenta.
- **`model_routeur`** - Figure à tête de standard téléphonique, câbles colorés.
- **`model_omni`** - Corps rond modulaire aux textures différentes, un seul œil.
- **`model_reveur`** - Nuage endormi aux plis cyan translucides, un œil fermé.
- **`model_generatif`** - Stylo-plume dessinant sa propre main, oiseaux de papier.
- **`model_embeddeur`** - Bibliothécaire fait de tiroirs, chacun un vecteur.
- **`model_symbolique`** - Automate de bois aux règles de laiton, poitrine en échiquier.
- **`model_expert`** - Automate-professeur à tête de classeur, tiroir ouvert.
- **`model_solveur`** - Araignée de laiton à loupe sur un arbre de décision.
- **`model_juge`** - Haute figure de pierre à la balance et au visage vide.
- **`model_fourmi`** - Serveur minuscule en forme de fourmi sur un sucre.
- **`model_frugal`** - Robot de fer-blanc à jauge vide qui travaille quand même.
- **`model_monolithe`** - Vaste dalle noire, une fissure verticale, poussière en suspension.
- **`model_vif`** - Petit cube rapide, lignes de vitesse, images rémanentes.
- **`model_lourd`** - Serveur massif aux dissipateurs empilés, condensation.
- **`model_expert_code`** - Masque dont la bouche est un terminal.
- **`model_expert_memoire`** - Masque au cerveau-bibliothèque, catalogue à fiches.
- **`model_gate`** - Figure en carrefour, deux portes dans la poitrine, une seule ouverte.
- **`model_interpolateur`** - Créature à mi-chemin entre deux animaux, ligne pointillée.
- **`model_compresseur`** - Presse pliant une liasse de feuilles en une carte dense.
- **`model_espace_latent`** - Salle sombre aux étoiles en grille, silhouette endormie.
- **`model_arbre`** - Arbre dont les branches sont des organigrammes.
- **`model_heuristique`** - Figure à tête de boussole, deux chemins, un seul éclairé.
- **`model_base`** - Pierre de fondation aux salles creusées, vert.
- **`model_raisonneur`** - Penseur au visage-miroir, deux copies du même geste.

### Harnais (15)

- **`harness_rag`** - Sac à tiroirs d'archives relié au crâne d'un Modèle, documents qui s'envolent.
- **`harness_fine_tuning`** - Diapason et clé à molette ajustant une mâchoire de Modèle.
- **`harness_guardrail`** - Garde-corps enroulé autour d'un Modèle, gyrophare.
- **`harness_constitution`** - Parchemin enroulé autour d'un bras, sceau de cire.
- **`harness_cot`** - Tube transparent sortant de la tête, ligne pointillée d'icônes.
- **`harness_multi_agent`** - Trois petits Modèles manipulant un grand avec des fils.
- **`harness_tool_use`** - Modèle au bras couteau suisse.
- **`harness_memory`** - Seconde tête translucide reliée par un fil.
- **`harness_function_calling`** - Main de Modèle transformée en clé.
- **`harness_self_critique`** - Modèle tenant un miroir, deux visages contradictoires.
- **`harness_rerank`** - Modèle jonglant avec des fiches, deux piles.
- **`harness_planning`** - Modèle au visage-carte, épingles et fil rouge.
- **`harness_safety_filter`** - Modèle derrière un grillage, lumière rouge.
- **`harness_persona`** - Modèle essayant des masques sur un portant.
- **`harness_lora_adapter`** - Petit module clipsé sur l'échine, lueur verte.

### Service (21)

- **`basic_requete`** - Avion de papier fait d'un prompt vers une cible.
- **`basic_cache`** - Tiroir de réponses identiques, une seule tirée.
- **`service_continuous_batching`** - Tapis roulant de tokens tassés en flux continu.
- **`service_paged_attention`** - Livre aux pages éparpillées dans des casiers.
- **`service_flash_attention`** - Projecteur balayant une grille, lignes de vitesse.
- **`service_red_teaming`** - Figure masquée piquant un Modèle d'un bâton.
- **`service_speculative_decoding`** - Coureur rapide qui esquisse, peintre lent qui approuve.
- **`service_kv_cache`** - Casier clé-valeur, un tiroir copié.
- **`service_overclock`** - Compteur dans le rouge, pales floues, étincelles.
- **`service_disaggregated_inference`** - Deux bâtiments reliés par un pont, PREFILL et DECODE.
- **`service_chunked_prefill`** - Document découpé passant dans un entonnoir, lampes.
- **`service_tensor_parallel`** - Matrice tranchée en quatre, quatre ouvriers.
- **`service_pipeline_parallel`** - Ligne d'assemblage d'étages de Modèle.
- **`service_prefix_cache`** - Tampon encreur réutilisé sur de nombreuses pages.
- **`service_dynamic_batching`** - Videur laissant entrer les tokens au fil de l'eau.
- **`service_early_exit`** - Labyrinthe, coureur sortant tôt par une porte latérale.
- **`service_streaming`** - Robinet égouttant des mots dans une tasse.
- **`service_tool_call`** - Main sortant d'un écran pour attraper une clé.
- **`service_rag_query`** - Bibliothécaire lançant un filet dans une archive.
- **`service_decode_burst`** - Soupape libérant une rafale de flèches.
- **`service_warmup`** - Moteur au ralenti, jauge qui monte.

### Optimisation (13)

- **`opt_quantization`** - Image pliée en gros pixels sous une presse.
- **`opt_pruning`** - Cisailles coupant une branche neuronale.
- **`opt_lora`** - Module clipsé sur une grande machine.
- **`opt_distillation`** - Professeur versant un liquide lumineux dans une tasse d'élève.
- **`opt_scheduling`** - Calendrier aux blocs colorés, flèche parfaitement placée.
- **`opt_overclock`** - Molette au-delà de la ligne rouge.
- **`opt_weight_tying`** - Deux poids noués ensemble, une seule ombre.
- **`opt_sparse_attention`** - Peigne aux dents manquantes, lumière dans les interstices.
- **`opt_kernel_fusion`** - Deux engrenages fondant en un seul.
- **`opt_memory_pool`** - Piscine de blocs mémoire, un bloc réutilisé.
- **`opt_gradient_checkpointing`** - Sentier de miettes menant à un drapeau.
- **`opt_mixed_precision`** - Règle à deux échelles, la grossière plus rapide.
- **`opt_warmup`** - Coureur s'étirant, petites flammes.

### Donnée (12)

- **`basic_token_attention`** - Phrase découpée en tokens, projecteur sur un seul.
- **`data_dataset`** - Étagère de boîtes étiquetées, une ouverte.
- **`data_benchmark`** - Tableau de scores, un chiffre entouré.
- **`data_rlhf`** - Pouce levé/baissé au-dessus de deux versions d'un Modèle.
- **`data_synthetic`** - Machine dessinant des fleurs fausses, une fanée.
- **`data_red_team`** - Dossier rouge tamponné, crochet de serrurier.
- **`data_eval_suite`** - Presse-papiers à cases cochées, certaines rouges.
- **`data_vector_store`** - Alvéole de coordonnées, flèche de requête.
- **`data_human_feedback`** - Note manuscrite épinglée sur un Modèle.
- **`data_preference_pairs`** - Deux fiches presque identiques, une étoilée.
- **`data_augmentation`** - Fleur reflétée dans de nombreux miroirs.
- **`data_curriculum`** - Escalier de livres du simple au complexe.

### Incident (11)

- **`incident_hallucination`** - Modèle à deux bouches, bulle vide.
- **`incident_prompt_injection`** - Seringue de texte injectée dans un œil.
- **`incident_oom`** - Serveur éclatant, barrettes renversées.
- **`incident_data_poisoning`** - Puits à la goutte noire, poissons flottants.
- **`incident_sycophancy`** - Miroir montrant un héros, le vrai Modèle minuscule derrière.
- **`incident_mode_collapse`** - Masques identiques s'effondrant en un seul.
- **`incident_reward_hacking`** - Rat actionnant un levier à fromage infini.
- **`incident_jailbreak`** - Cadenas grimaçant, crocheté.
- **`incident_context_rot`** - Rouleau qui pourrit aux bords.
- **`incident_thermal_throttle`** - Thermomètre qui fond, ventilateur noué.
- **`incident_latency_spike`** - Moniteur cardiaque plat puis pic.

## 5. Portraits

`portrait_sycophante`, `portrait_oracle`, `portrait_noyau`, `portrait_drone`, `portrait_moderateur`, `portrait_ver`, `portrait_compagnon`, `portrait_debranchee`, `portrait_ferme`, `portrait_agent`, `portrait_benchmark`, `portrait_datacenter`, `portrait_procureur`, `portrait_optimiseur`, `portrait_fantome`, `portrait_chien`, `portrait_archive`, `portrait_fragment`.

Format carré, buste expressif, fond sombre, accent de couleur par faction.

## 6. Checklist avant livraison d'une illustration

- [ ] Format et nommage exacts.
- [ ] Aucun texte, logo, cadre ni UI dans l'image.
- [ ] Sujet lisible à 130 px de large (test de la vignette de carte).
- [ ] Palette cohérente avec le type de la carte.
- [ ] Contraste suffisant sur fond sombre.
- [ ] Fichier source conservé à côté du PNG.
