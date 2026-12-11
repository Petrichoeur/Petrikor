# PETRIKOR — Pools de cartes, decks de départ et améliorations

> Proposition narrative et structurelle. `data/cards.json` n'est pas modifié : un agent d'infrastructure fera le merge après l'équilibrage. Les ids, les effets et les textes sont prêts à être repris.

## 1. Ce que change la refonte

- Les **Modèles** portent un nom de modèle crédible : famille de modèle, version et taille ou architecture. Exemples : `NestSeek v4.1 1T`, `Kren 8.4 36B A4B`, `Aurore-MoE 8x7B`, `Vela 3B`, `Orion 70B`.
- Les **Améliorations** portent les concepts techniques : Routage, Quantization, Fine-tuning, Cache latent, Arbre de décision, Distillation, LoRA, Attention sparse.
- Les **Tactiques** sont des commandes ou des actions : Requête, Purge, Rafale, Compression, Décimation.
- Chaque famille possède un **pool de 50 cartes** : 22 Modèles, 14 Améliorations, 14 Tactiques. C'est le catalogue de récompenses, de boutique et d'événements.
- Le joueur commence avec un **deck de 20 cartes** (section 6). Il acquiert les autres cartes pendant l'aventure ; le pool de 50 n'est pas sa collection de départ.
- Chaque carte possède **exactement une amélioration unique**, utilisable une seule fois par instance, via un événement ou la forge (section 7, et `docs/CARD_UPGRADES.json`).

## 2. Économie et courbe de puissance

- **Ressource unique** : GPU. Toutes les cartes des pools coûtent du GPU, de 1 à 6. Aucune carte ne coûte NPU ou CPU dans cette proposition.
- **Courbe** : `SP ≈ 2 × coût + 2`. Les effets sont valorisés avec les poids de `tools/card_power.py` : dégâts 1/pt, dégâts de zone 0,7/pt, bouclier 0,5/pt, pioche 2/carte, étourdissement 2,5, destruction 5, invocation 3, buff 1,5 + 0,5 par point de stat.
- **Sacrifices** : le coût (PV, Modèle, défausse, GPU, intégrité max) est exclu du SP de payoff et indiqué à part. Les cartes de sacrifice ont donc un payoff au-dessus de la courbe, compensé par un coût réel.
- **Primitives** : `damage`, `damage_all_enemy_models`, `shield`, `draw`, `buff`, `destroy`, `stun`, `summon`, `resource`. Les ciblages autorisés sont ceux de `CardDB`.

## 3. Répartition et validation

| Famille | Modèles | Améliorations | Tactiques | Total | Cartes existantes | Nouvelles |
|---|---:|---:|---:|---:|---:|---:|
| Dense | 22 | 14 | 14 | 50 | 24 | 26 |
| MoE | 22 | 14 | 14 | 50 | 24 | 26 |
| Latent | 22 | 14 | 14 | 50 | 26 | 24 |
| GOFAI | 22 | 14 | 14 | 50 | 26 | 24 |
| **Total** | **88** | **56** | **56** | **200** | **100** | **100** |

**Contrôles automatiques.** 200 ids uniques, 200 noms uniques, ids en snake_case, 100 cartes existantes couvertes exactement une fois, 100 cartes nouvelles, 4 pools de 50, 22/14/14 par famille, coûts GPU de 1 à 6. Les 200 améliorations sont uniques et couvrent les 200 cartes.

### Courbe des coûts par famille

| Famille | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---:|---:|---:|---:|---:|---:|
| Dense | 11 | 18 | 10 | 4 | 4 | 3 |
| MoE | 8 | 21 | 11 | 7 | 3 | 0 |
| Latent | 13 | 19 | 8 | 7 | 3 | 0 |
| GOFAI | 11 | 22 | 9 | 6 | 2 | 0 |

## 4. Les quatre pools

Les tableaux donnent le texte de règle exact. Le détail machine (effets, ciblages, mots-clés, ids d'invocation) est dans `docs/CARDS_POOLS_PROPOSAL.json`. Une étoile sur le SP signale une carte de sacrifice : le SP affiché est le payoff, hors coût.

### Dense

Kortex, calcul industriel, laiton et ambre.

#### Modèles (22)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `dense_model_vela_3b` | Vela 3B | 1 | 2/1 | commune | 4 / 4 | À l'arrivée : 1 dégât à un Modèle ennemi. | `dense_scaler` |
| `dense_model_vela_7b` | Vela 7B | 2 | 2/3 | commune | 6 / 6 | À l'arrivée : gagne 2 bouclier. | `serveur` |
| `dense_model_vela_13b` | Vela 13B | 2 | 3/3 | commune | 6 / 6 | Aucun effet. | `—` |
| `dense_model_kren_8_4_8b` | Kren 8.4 8B | 2 | 4/2 | commune | 6 / 6 | Aucun effet. | `—` |
| `dense_model_kren_8_4_36b_a4b` | Kren 8.4 36B A4B | 3 | 4/4 | rare | 8 / 8 | Aucun effet. | `d_reacteur` |
| `dense_model_kren_8_4_70b` | Kren 8.4 70B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `d_broie` |
| `dense_model_nestseek_v4_1_180b` | NestSeek v4.1 180B | 4 | 4/6 | rare | 10 / 10 | Aucun effet. | `—` |
| `dense_model_nestseek_v4_1_1t` | NestSeek v4.1 1T | 6 | 7/7 | rare | 14 / 14 | Aucun effet. | `—` |
| `dense_model_nestseek_v3_2_70b` | NestSeek v3.2 70B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `—` |
| `dense_model_orion_70b` | Orion 70B | 4 | 4/6 | rare | 11 / 10 | Garde. | `—` |
| `dense_model_orion_180b` | Orion 180B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `—` |
| `dense_model_orion_405b` | Orion 405B | 6 | 7/7 | rare | 15 / 14 | Garde. | `d_titan` |
| `dense_model_aurore_1_24b` | Aurore-1 24B | 3 | 3/5 | commune | 9 / 8 | À l'arrivée : gagne 2 bouclier. | `automate` |
| `dense_model_aurore_2_72b` | Aurore-2 72B | 5 | 5/7 | rare | 12 / 12 | Aucun effet. | `—` |
| `dense_model_bastion_9b` | Bastion 9B | 2 | 2/4 | commune | 7 / 6 | Garde. | `—` |
| `dense_model_bastion_34b` | Bastion 34B | 3 | 3/5 | commune | 9 / 8 | Garde. | `—` |
| `dense_model_fonte_12b` | Fonte 12B | 2 | 3/3 | commune | 6.7 / 6 | À l'arrivée : 1 dégât à tous les Modèles ennemis. | `dense_forge` |
| `dense_model_fonte_48b` | Fonte 48B | 4 | 4/5 | rare | 10.4 / 10 | À l'arrivée : 2 dégâts à tous les Modèles ennemis. | `d_fournaise` |
| `dense_model_etau_26b` | Étau 26B | 3 | 3/4 | rare | 9 / 8 | À l'arrivée : +1 ATQ à tous tes Modèles. | `d_belier` |
| `dense_model_rempart_65b` | Rempart 65B | 5 | 3/8 | rare | 12 / 12 | Garde. | `dense_frontier` |
| `dense_model_marteau_7b` | Marteau 7B | 2 | 3/3 | commune | 7 / 6 | À l'arrivée : 1 dégât à un Modèle ennemi. | `dense_marteau` |
| `dense_model_monolithe_1_8t` | Monolithe 1.8T | 6 | 7/7 | rare | 14.7 / 14 | À l'arrivée : 1 dégât à tous les Modèles ennemis. | `dense_monolithe` |

#### Améliorations (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `dense_upgrade_quantization_4bit` | Quantization 4-bit | 1 | +1 ATQ, +2 VIE | commune | 4 / 4 | Attache : +1 ATQ, +2 VIE. | `quantization` |
| `dense_upgrade_fine_tuning_supervise` | Fine-tuning supervisé | 1 | +2 ATQ | commune | 4 / 4 | Attache : +2 ATQ. | `—` |
| `dense_upgrade_surchauffe_controlee` | Surchauffe contrôlée | 1 | +3 ATQ, -1 VIE | commune | 5 / 4 | Attache : +3 ATQ, -1 VIE. | `d_fureur` |
| `dense_upgrade_poids_partages` | Poids partagés | 1 | +3 VIE | commune | 4 / 4 | Attache : +3 VIE. À l'attache : gagne 2 bouclier. | `—` |
| `dense_upgrade_distillation` | Distillation | 2 | +3 ATQ | rare | 6 / 6 | Attache : +3 ATQ. | `—` |
| `dense_upgrade_elagage_structure` | Élagage structuré | 2 | +1 ATQ, +4 VIE | commune | 6 / 6 | Attache : +1 ATQ, +4 VIE. | `—` |
| `dense_upgrade_fusion_de_noyaux` | Fusion de noyaux | 2 | +2 ATQ, +2 VIE | rare | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `—` |
| `dense_upgrade_lora_de_combat` | LoRA de combat | 2 | +2 ATQ, +2 VIE | commune | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `—` |
| `dense_upgrade_blindage_lourd` | Blindage lourd | 2 | +1 ATQ, +4 VIE | commune | 6 / 6 | Attache : +1 ATQ, +4 VIE. | `d_blindage_lourd` |
| `dense_upgrade_tete_de_serie` | Tête de série | 2 | +2 ATQ, +1 VIE | rare | 6 / 6 | Attache : +2 ATQ, +1 VIE et Garde. | `—` |
| `dense_upgrade_attention_sparse` | Attention sparse | 2 | +1 ATQ, +3 VIE | rare | 7 / 6 | Attache : +1 ATQ, +3 VIE. À l'attache : pioche 1. | `—` |
| `dense_upgrade_parallelisme_tensoriel` | Parallélisme tensoriel | 3 | +3 ATQ, +2 VIE | rare | 8 / 8 | Attache : +3 ATQ, +2 VIE. | `—` |
| `dense_upgrade_checkpoint_de_gradient` | Checkpoint de gradient | 3 | +7 VIE | commune | 8 / 8 | Attache : +7 VIE et Garde. | `—` |
| `dense_upgrade_cache_de_poids` | Cache de poids | 3 | +2 ATQ, +4 VIE | rare | 8 / 8 | Attache : +2 ATQ, +4 VIE. | `—` |

#### Tactiques (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `dense_tactic_requete` | Requête | 1 | — | commune | 3 / 4 | 3 dégâts à un Modèle ennemi ou à l'adversaire. | `requete` |
| `dense_tactic_cache` | Cache | 1 | — | commune | 3 / 4 | Gagne 6 bouclier. | `cache` |
| `dense_tactic_analyse` | Analyse | 1 | — | commune | 4 / 4 | Pioche 2 cartes. | `analyse` |
| `dense_tactic_rafale` | Rafale | 2 | — | commune | 6 / 6 | 6 dégâts à l'adversaire. | `rafale` |
| `dense_tactic_charge` | Charge | 1 | — | commune | 3 / 4 | +3 ATQ à tous tes Modèles. | `d_charge` |
| `dense_tactic_overclock` | Overclock | 1 | — | commune | 4 / 4 | Gagne 2 GPU. | `—` |
| `dense_tactic_pression` | Pression | 2 | — | commune | 6 / 6 | 4 dégâts à l'adversaire. Pioche 1 carte. | `d_pression` |
| `dense_tactic_impact` | Impact | 2 | — | commune | 6 / 6 | 4 dégâts à un Modèle ennemi. +1 ATQ à tous tes Modèles. | `d_impact` |
| `dense_tactic_compression` | Compression | 2 | — | commune | 6 / 6 | Pioche 2 cartes. Gagne 1 GPU. | `—` |
| `dense_tactic_rupture` | Rupture | 3 | — | rare | 8 / 8 | 6 dégâts à un Modèle ennemi. 2 dégâts à l'adversaire. | `dense_rupture` |
| `dense_tactic_deflagration` | Déflagration | 3 | — | rare | 6.5 / 8 | 5 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire. | `d_deflagration` |
| `dense_tactic_decimation` | Décimation | 3 | — | rare | 7 / 8 | Détruis un Modèle ennemi. 2 dégâts à l'adversaire. | `—` |
| `dense_tactic_recyclage_a_chaud` | Recyclage à chaud | 2 | — | rare | 5.5 / 6 * | Coût : perds 4 PV. 5 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire. | `—` |
| `dense_tactic_fonte_du_chassis` | Fonte du châssis | 1 | — | rare | 6 / 4 * | Coût : détruis un de tes Modèles. +4 ATQ et +1 VIE à tous tes autres Modèles. Pioche 1 carte. | `—` |

### MoE

Services distribués, masques et magenta.

#### Modèles (22)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `moe_model_quorum_32x2b` | Quorum 32x2B | 1 | 1/2 | commune | 5 / 4 | À l'arrivée : pioche 1 carte. | `moe_routeur` |
| `moe_model_essaim_8x1_5b` | Essaim 8x1.5B | 1 | 2/2 | commune | 4 / 4 | Aucun effet. | `m_sonde_experte` |
| `moe_model_kren_moe_8x8b` | Kren-MoE 8x8B | 2 | 3/3 | commune | 6 / 6 | Aucun effet. | `m_expert_memoire` |
| `moe_model_choeur_16x3b` | Chœur 16x3B | 2 | 2/3 | commune | 7 / 6 | À l'arrivée : pioche 1 carte. | `moe_choeur` |
| `moe_model_quorum_32x4b` | Quorum 32x4B | 2 | 3/3 | commune | 6 / 6 | Aucun effet. | `—` |
| `moe_model_essaim_8x3b` | Essaim 8x3B | 2 | 2/4 | commune | 7 / 6 | Garde. | `n_relais_double` |
| `moe_model_relais_6x9b` | Relais 6x9B | 3 | 3/4 | commune | 9 / 8 | À l'arrivée : pioche 1 carte. | `m_echangeur` |
| `moe_model_gate_12x5b` | Gate 12x5B | 3 | 3/5 | commune | 9 / 8 | Garde. | `moe_gate` |
| `moe_model_arbitre_7x8b` | Arbitre 7x8B | 3 | 2/4 | commune | 7 / 8 | Garde. | `m_arbitre` |
| `moe_model_portail_12x6b` | Portail 12x6B | 3 | 3/4 | commune | 8 / 8 | À l'arrivée : gagne 2 bouclier. | `m_portail` |
| `moe_model_aurore_moe_8x7b` | Aurore-MoE 8x7B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `—` |
| `moe_model_kren_moe_8x22b` | Kren-MoE 8x22B | 4 | 4/6 | rare | 10 / 10 | Aucun effet. | `—` |
| `moe_model_choeur_16x7b` | Chœur 16x7B | 4 | 4/5 | rare | 11 / 10 | À l'arrivée : pioche 1 carte. | `—` |
| `moe_model_gate_12x9b` | Gate 12x9B | 4 | 4/6 | rare | 11 / 10 | Garde. | `moe_experts` |
| `moe_model_relais_6x13b` | Relais 6x13B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `relais` |
| `moe_model_bascule_4x13b` | Bascule 4x13B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `—` |
| `moe_model_jury_10x4b` | Jury 10x4B | 3 | 3/4 | rare | 9 / 8 | À l'arrivée : pioche 1 carte. | `m_expert_code` |
| `moe_model_consensus_24x3b` | Consensus 24x3B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `—` |
| `moe_model_tribune_6x16b` | Tribune 6x16B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `—` |
| `moe_model_carrefour_8x12b` | Carrefour 8x12B | 5 | 5/7 | rare | 12 / 12 | Aucun effet. | `—` |
| `moe_model_aurore_moe_8x22b` | Aurore-MoE 8x22B | 5 | 6/6 | rare | 13 / 12 | Garde. | `—` |
| `moe_model_conseil_30x1b` | Conseil 30x1B | 3 | 2/6 | rare | 9 / 8 | Garde. | `—` |

#### Améliorations (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `moe_upgrade_routage_top_2` | Routage top-2 | 1 | +1 ATQ, +2 VIE | commune | 4 / 4 | Attache : +1 ATQ, +2 VIE. | `m_routage` |
| `moe_upgrade_redistribution` | Redistribution | 1 | +3 VIE | commune | 4 / 4 | Attache : +3 VIE. À l'attache : gagne 2 bouclier. | `moe_redistribution` |
| `moe_upgrade_cache_de_routage` | Cache de routage | 1 | +1 ATQ, +1 VIE | commune | 5 / 4 | Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1. | `—` |
| `moe_upgrade_bascule_de_gate` | Bascule de gate | 1 | +1 ATQ, +2 VIE | commune | 4 / 4 | Attache : +1 ATQ, +2 VIE. | `moe_bascule` |
| `moe_upgrade_routage_expert` | Routage expert | 2 | +2 ATQ, +2 VIE | commune | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `—` |
| `moe_upgrade_charge_d_experts` | Charge d'experts | 2 | +3 ATQ | commune | 6 / 6 | Attache : +3 ATQ. | `—` |
| `moe_upgrade_jury_de_pairs` | Jury de pairs | 2 | +1 ATQ, +4 VIE | commune | 6 / 6 | Attache : +1 ATQ, +4 VIE. | `m_jury` |
| `moe_upgrade_consensus_pondere` | Consensus pondéré | 2 | +2 ATQ, +1 VIE | rare | 6 / 6 | Attache : +2 ATQ, +1 VIE et Garde. | `—` |
| `moe_upgrade_attention_multi_tetes` | Attention multi-têtes | 2 | +2 ATQ, +2 VIE | rare | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `—` |
| `moe_upgrade_parallelisme_d_experts` | Parallélisme d'experts | 2 | +3 ATQ, +1 VIE | rare | 7 / 6 | Attache : +3 ATQ, +1 VIE. | `—` |
| `moe_upgrade_rag_d_experts` | RAG d'experts | 2 | +1 ATQ, +2 VIE | commune | 6 / 6 | Attache : +1 ATQ, +2 VIE. À l'attache : pioche 1. | `rag` |
| `moe_upgrade_sparsite_conditionnelle` | Sparsité conditionnelle | 3 | +2 ATQ, +3 VIE | rare | 7 / 8 | Attache : +2 ATQ, +3 VIE. | `—` |
| `moe_upgrade_routage_adaptatif` | Routage adaptatif | 3 | +2 ATQ, +2 VIE | rare | 8 / 8 | Attache : +2 ATQ, +2 VIE. À l'attache : pioche 1. | `—` |
| `moe_upgrade_quorum_stable` | Quorum stable | 3 | +7 VIE | rare | 8 / 8 | Attache : +7 VIE et Garde. | `—` |

#### Tactiques (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `moe_tactic_consensus` | Consensus | 2 | — | commune | 5 / 6 | Pioche 2 cartes. Gagne 2 bouclier. | `m_consensus` |
| `moe_tactic_division` | Division | 2 | — | commune | 6 / 6 | Invoque deux Essaim 8x1.5B. | `m_division` |
| `moe_tactic_fusion_d_experts` | Fusion d'experts | 2 | — | commune | 5 / 6 | +3 ATQ à tous tes Modèles. Pioche 1 carte. | `m_fusion_experts` |
| `moe_tactic_recrutement` | Recrutement | 2 | — | commune | 6 / 6 | Invoque deux Quorum 32x2B. | `recrutement` |
| `moe_tactic_surcharge` | Surcharge | 1 | — | commune | 3.5 / 4 | +2 ATQ et +2 VIE à un Modèle allié. | `surcharge` |
| `moe_tactic_balayage` | Balayage | 2 | — | commune | 4.8 / 6 | 4 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire. | `balayage` |
| `moe_tactic_contre_mesure` | Contre-mesure | 2 | — | commune | 4.5 / 6 | Étourdit un Modèle ennemi. Pioche 1 carte. | `n_contre_mesure` |
| `moe_tactic_requete_distribuee` | Requête distribuée | 1 | — | commune | 3 / 4 | 3 dégâts à un Modèle ennemi ou à l'adversaire. | `—` |
| `moe_tactic_tribune` | Prise de parole | 2 | — | rare | 6 / 6 | Pioche 3 cartes. | `—` |
| `moe_tactic_quorum` | Quorum | 3 | — | rare | 6.5 / 8 | Étourdit tous les Modèles ennemis. Pioche 2 cartes. | `—` |
| `moe_tactic_arbitrage` | Arbitrage | 3 | — | rare | 7 / 8 | Détruis un Modèle ennemi. Pioche 1 carte. | `—` |
| `moe_tactic_triage` | Triage | 2 | — | rare | 5.7 / 6 | 5 dégâts à un Modèle ennemi. 1 dégât à tous les Modèles ennemis. | `—` |
| `moe_tactic_quorum_force` | Quorum forcé | 2 | — | rare | 9 / 6 * | Coût : défausse 2 cartes. Pioche 3 cartes. Gagne 1 GPU et 2 bouclier. | `—` |
| `moe_tactic_expert_sacrifie` | Expert sacrifié | 2 | — | rare | 7 / 6 * | Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 1 carte. | `—` |

### Latent

Anthea, verre cyan, rêve et nacre.

#### Modèles (22)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `latent_model_embeddeur_3b` | Embeddeur 3B | 1 | 1/2 | commune | 5 / 4 | À l'arrivée : pioche 1 carte. | `latent_embeddeur` |
| `latent_model_lueur_4b` | Lueur 4B | 1 | 2/2 | commune | 4 / 4 | Aucun effet. | `—` |
| `latent_model_chambre_2b` | Chambre 2B | 1 | 1/3 | commune | 5 / 4 | Garde. | `—` |
| `latent_model_songe_v3_12b` | Songe v3 12B | 2 | 2/3 | commune | 7 / 6 | À l'arrivée : pioche 1 carte. | `l_songe` |
| `latent_model_compresseur_12b` | Compresseur 12B | 2 | 2/3 | commune | 7 / 6 | À l'arrivée : pioche 1 carte. | `latent_compresseur` |
| `latent_model_interpolateur_6b` | Interpolateur 6B | 2 | 2/4 | commune | 7 / 6 | Garde. | `—` |
| `latent_model_reveur_v2_3_8b` | Rêveur v2.3 8B | 2 | 2/4 | commune | 7 / 6 | Garde. | `latent_reveur` |
| `latent_model_prisme_7b` | Prisme 7B | 2 | 2/3 | commune | 6 / 6 | À l'arrivée : gagne 2 bouclier. | `n_calculateur` |
| `latent_model_trame_11b` | Trame 11B | 3 | 3/5 | commune | 9 / 8 | Garde. | `l_noeud` |
| `latent_model_veille_18b` | Veille 18B | 4 | 4/5 | rare | 10 / 10 | Garde. | `l_espace` |
| `latent_model_compresseur_28b` | Compresseur 28B | 4 | 4/6 | rare | 10 / 10 | Aucun effet. | `l_condenseur` |
| `latent_model_nocturne_40b` | Nocturne 40B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `latent_generatif` |
| `latent_model_reveur_v3_0_22b` | Rêveur v3.0 22B | 4 | 4/6 | rare | 11 / 10 | Garde. | `—` |
| `latent_model_songe_v4_30b` | Songe v4 30B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `noeud` |
| `latent_model_embeddeur_7b` | Embeddeur 7B | 2 | 3/3 | commune | 6 / 6 | Aucun effet. | `—` |
| `latent_model_interpolateur_14b` | Interpolateur 14B | 3 | 4/4 | commune | 8 / 8 | Aucun effet. | `—` |
| `latent_model_hypnose_9b` | Hypnose 9B | 4 | 3/4 | rare | 9.5 / 10 | À l'arrivée : étourdit un Modèle ennemi. | `—` |
| `latent_model_spectre_26b` | Spectre 26B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `—` |
| `latent_model_abysse_70b` | Abysse 70B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `—` |
| `latent_model_remanence_30b` | Rémanence 30B | 4 | 4/5 | rare | 11 / 10 | À l'arrivée : pioche 1 carte. | `n_sonde_avancee` |
| `latent_model_mirage_v1_3_13b` | MIRAGE v1.3 13B | 3 | 3/4 | rare | 9 / 8 | À l'arrivée : pioche 1 carte. | `—` |
| `latent_model_mirage_v2_0_34b` | MIRAGE v2.0 34B | 5 | 5/6 | rare | 13 / 12 | À l'arrivée : pioche 1 carte. | `—` |

#### Améliorations (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `latent_upgrade_cache_latent` | Cache latent | 1 | +3 VIE | commune | 4 / 4 | Attache : +3 VIE. À l'attache : gagne 2 bouclier. | `—` |
| `latent_upgrade_quantization_8bit` | Quantization 8-bit | 1 | +1 ATQ, +2 VIE | commune | 4 / 4 | Attache : +1 ATQ, +2 VIE. | `—` |
| `latent_upgrade_compression_residuelle` | Compression résiduelle | 1 | +4 VIE | commune | 4 / 4 | Attache : +4 VIE. | `l_compression` |
| `latent_upgrade_memoire_associative` | Mémoire associative | 1 | +1 ATQ, +1 VIE | commune | 5 / 4 | Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1. | `l_memoire` |
| `latent_upgrade_distillation_latente` | Distillation latente | 2 | +3 ATQ | rare | 6 / 6 | Attache : +3 ATQ. | `distillation` |
| `latent_upgrade_lora_onirique` | LoRA onirique | 2 | +2 ATQ, +2 VIE | commune | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `—` |
| `latent_upgrade_attention_creuse` | Attention creuse | 2 | +1 ATQ, +3 VIE | rare | 7 / 6 | Attache : +1 ATQ, +3 VIE. À l'attache : pioche 1. | `—` |
| `latent_upgrade_reve_lucide` | Rêve éveillé | 2 | +2 ATQ, +1 VIE | rare | 7 / 6 | Attache : +2 ATQ, +1 VIE. À l'attache : pioche 1. | `—` |
| `latent_upgrade_projection_latente` | Projection latente | 2 | +2 ATQ, +2 VIE | rare | 7 / 6 | Attache : +2 ATQ, +2 VIE. À l'attache : 1 dégât à un Modèle ennemi. | `—` |
| `latent_upgrade_brouillard_tisse` | Brouillard tissé | 2 | +1 ATQ, +4 VIE | commune | 7 / 6 | Attache : +1 ATQ, +4 VIE et Garde. | `—` |
| `latent_upgrade_blindage_residuel` | Blindage résiduel | 2 | +1 ATQ, +4 VIE | commune | 6 / 6 | Attache : +1 ATQ, +4 VIE. | `n_blindage` |
| `latent_upgrade_memoire_de_reve` | Mémoire de rêve | 3 | +2 ATQ, +4 VIE | rare | 8 / 8 | Attache : +2 ATQ, +4 VIE. | `—` |
| `latent_upgrade_voile_de_reve` | Voile de rêve | 3 | +7 VIE | rare | 8 / 8 | Attache : +7 VIE et Garde. | `—` |
| `latent_upgrade_filtre_residuel` | Filtre résiduel | 1 | +3 VIE | commune | 3.5 / 4 | Attache : +3 VIE. À l'attache : gagne 1 bouclier. | `—` |

#### Tactiques (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `latent_tactic_decodage` | Décodage | 2 | — | commune | 6 / 6 | 6 dégâts à un Modèle ennemi. | `latent_decodage` |
| `latent_tactic_brouillard` | Brouillard | 1 | — | commune | 2.5 / 4 | Étourdit un Modèle ennemi. | `latent_brouillard` |
| `latent_tactic_echange_latent` | Échange latent | 1 | — | commune | 5 / 4 | Pioche 2 cartes. Gagne 2 bouclier. | `latent_echange` |
| `latent_tactic_interpolation` | Interpolation | 2 | — | commune | 6 / 6 | Pioche 3 cartes. | `l_interpolation` |
| `latent_tactic_reve_lucide` | Rêve lucide | 3 | — | rare | 6.5 / 8 | Étourdit tous les Modèles ennemis. Pioche 2 cartes. | `l_reve_lucide` |
| `latent_tactic_projection` | Projection | 1 | — | commune | 4 / 4 | 2 dégâts à un Modèle ennemi. Pioche 1 carte. | `l_projection` |
| `latent_tactic_onde` | Onde | 2 | — | commune | 5.8 / 6 | 4 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire. | `l_onde` |
| `latent_tactic_filtre` | Filtre | 1 | — | commune | 3.5 / 4 | Gagne 3 bouclier. Pioche 1 carte. | `l_filtre` |
| `latent_tactic_purge` | Purge | 3 | — | rare | 7 / 8 | Détruis un Modèle ennemi. 2 dégâts à l'adversaire. | `purge` |
| `latent_tactic_verrou` | Verrou | 1 | — | commune | 2.5 / 4 | Étourdit un Modèle ennemi. | `n_verrou` |
| `latent_tactic_recuperation` | Récupération | 2 | — | commune | 5 / 6 | Gagne 6 bouclier. Pioche 1 carte. | `n_recuperation` |
| `latent_tactic_songe_amer` | Songe amer | 2 | — | rare | 8 / 6 * | Coût : perds 5 PV. Pioche 3 cartes. Gagne 4 bouclier. | `—` |
| `latent_tactic_compression_fatale` | Compression fatale | 3 | — | rare | 7.2 / 8 * | Coût : perds 2 GPU. 6 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire. | `—` |
| `latent_tactic_decalage` | Décalage | 2 | — | rare | 4.7 / 6 | 4 dégâts à un Modèle ennemi. 1 dégât à tous les Modèles ennemis. | `—` |

### GOFAI

Archives, bois, laiton et vert.

#### Modèles (22)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `gofai_model_symbolique_v1_0_2b` | Symbolique v1.0 2B | 1 | 1/2 | commune | 4 / 4 | Garde. | `gofai_symbolique` |
| `gofai_model_heuristique_3b` | Heuristique 3B | 1 | 2/2 | commune | 5 / 4 | À l'arrivée : gagne 2 bouclier. | `g_heuristique` |
| `gofai_model_solveur_7b` | Solveur 7B | 1 | 2/2 | commune | 6 / 4 | À l'arrivée : pioche 1 carte. | `gofai_solveur` |
| `gofai_model_index_2b` | Index 2B | 1 | 1/2 | commune | 5 / 4 | À l'arrivée : pioche 1 carte. | `sonde` |
| `gofai_model_axiome_4b` | Axiome 4B | 2 | 2/4 | commune | 7 / 6 | Garde. | `—` |
| `gofai_model_base_0_5b` | Base-0 5B | 2 | 3/3 | commune | 7 / 6 | À l'arrivée : gagne 2 bouclier. | `gofai_base` |
| `gofai_model_arbre_pi_13b` | Arbre-π 13B | 2 | 2/4 | commune | 7 / 6 | Garde. | `gofai_arbre` |
| `gofai_model_procureur_9b` | Procureur 9B | 2 | 2/4 | commune | 7 / 6 | Garde. | `g_procureur` |
| `gofai_model_planificateur_17b` | Planificateur 17B | 2 | 2/4 | commune | 7 / 6 | Garde. | `g_planificateur` |
| `gofai_model_syllogisme_8b` | Syllogisme 8B | 2 | 2/3 | commune | 7 / 6 | À l'arrivée : pioche 1 carte. | `g_memoire_fer` |
| `gofai_model_automate_11b` | Automate 11B | 3 | 2/5 | commune | 8.4 / 8 | À l'arrivée : 2 dégâts à tous les Modèles ennemis. | `g_automate` |
| `gofai_model_sentinelle_3b` | Sentinelle 3B | 3 | 3/4 | commune | 8 / 8 | Garde. | `sentinelle` |
| `gofai_model_registre_6b` | Registre 6B | 3 | 2/5 | rare | 8 / 8 | Garde. | `—` |
| `gofai_model_base_1_17b` | Base-1 17B | 4 | 4/6 | rare | 10 / 10 | Aucun effet. | `—` |
| `gofai_model_arbre_pi_34b` | Arbre-π 34B | 4 | 4/6 | rare | 11 / 10 | Garde. | `—` |
| `gofai_model_procureur_27b` | Procureur 27B | 4 | 4/6 | rare | 11 / 10 | Garde. | `—` |
| `gofai_model_automate_24b` | Automate 24B | 4 | 4/6 | rare | 10.7 / 10 | À l'arrivée : 1 dégât à tous les Modèles ennemis. | `—` |
| `gofai_model_memoire_de_fer_24b` | Mémoire-de-fer 24B | 4 | 5/5 | rare | 10 / 10 | Aucun effet. | `—` |
| `gofai_model_theoreme_31b` | Théorème 31B | 5 | 6/6 | rare | 12 / 12 | Aucun effet. | `—` |
| `gofai_model_verificateur_18b` | Vérificateur 18B | 4 | 4/5 | rare | 10 / 10 | Garde. | `—` |
| `gofai_model_rempart_d_archive_65b` | Rempart d'archive 65B | 5 | 4/8 | rare | 13 / 12 | Garde. | `n_forteresse` |
| `gofai_model_collecteur_12b` | Collecteur 12B | 3 | 3/4 | rare | 9 / 8 | À l'arrivée : pioche 1 carte. | `n_collecteur` |

#### Améliorations (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `gofai_upgrade_fine_tuning_d_archive` | Fine-tuning d'archive | 1 | +2 ATQ | commune | 4 / 4 | Attache : +2 ATQ. | `fine_tuning` |
| `gofai_upgrade_arbre_de_decision` | Arbre de décision | 1 | +1 ATQ, +2 VIE | commune | 4 / 4 | Attache : +1 ATQ, +2 VIE. | `g_arbre_decision` |
| `gofai_upgrade_garde_statique` | Garde statique | 1 | +3 VIE | commune | 4 / 4 | Attache : +3 VIE et Garde. | `g_garde_statique` |
| `gofai_upgrade_table_de_verite` | Table de vérité | 1 | +1 ATQ, +1 VIE | commune | 5 / 4 | Attache : +1 ATQ, +1 VIE. À l'attache : pioche 1. | `—` |
| `gofai_upgrade_base_de_regles` | Base de règles | 2 | +1 ATQ, +3 VIE | commune | 5 / 6 | Attache : +1 ATQ, +3 VIE. | `g_base_regles` |
| `gofai_upgrade_guardrail` | Guardrail | 2 | +4 VIE | commune | 5 / 6 | Attache : +4 VIE et Garde. | `guardrail` |
| `gofai_upgrade_rag_d_archive` | RAG d'archive | 2 | +1 ATQ, +2 VIE | commune | 6 / 6 | Attache : +1 ATQ, +2 VIE. À l'attache : pioche 1. | `—` |
| `gofai_upgrade_elagage_logique` | Élagage logique | 2 | +2 ATQ, +1 VIE | commune | 5 / 6 | Attache : +2 ATQ, +1 VIE. | `—` |
| `gofai_upgrade_preuve_formelle` | Preuve formelle | 2 | +2 ATQ, +2 VIE | rare | 6 / 6 | Attache : +2 ATQ, +2 VIE. | `gofai_fusion` |
| `gofai_upgrade_axiome_stable` | Axiome stable | 2 | +1 ATQ, +3 VIE | rare | 6 / 6 | Attache : +1 ATQ, +3 VIE et Garde. | `—` |
| `gofai_upgrade_memoire_indexee` | Mémoire indexée | 2 | +5 VIE | commune | 5 / 6 | Attache : +5 VIE. | `—` |
| `gofai_upgrade_inference_bornee` | Inférence bornée | 2 | +3 ATQ, +1 VIE | rare | 7 / 6 | Attache : +3 ATQ, +1 VIE. | `—` |
| `gofai_upgrade_index_inverse` | Index inversé | 3 | +2 ATQ, +2 VIE | rare | 8 / 8 | Attache : +2 ATQ, +2 VIE. À l'attache : pioche 1. | `—` |
| `gofai_upgrade_contrat_de_garde` | Contrat de garde | 3 | +1 ATQ, +6 VIE | rare | 9 / 8 | Attache : +1 ATQ, +6 VIE et Garde. | `—` |

#### Tactiques (14)

| ID | Nom | Coût | Stats / bonus | Rareté | SP | Règle | Ancien id |
|---|---|---:|---|---:|---:|---|---|
| `gofai_tactic_contre_exemple` | Contre-exemple | 3 | — | rare | 8 / 8 | Étourdit tous les Modèles ennemis. Gagne 3 bouclier. Pioche 2 cartes. | `gofai_contre` |
| `gofai_tactic_plan` | Plan | 1 | — | commune | 3 / 4 | Pioche 1 carte. Gagne 2 bouclier. | `gofai_plan` |
| `gofai_tactic_minimax` | Minimax | 2 | — | rare | 5 / 6 | Détruis un Modèle ennemi. | `g_minimax` |
| `gofai_tactic_analyse_formelle` | Analyse formelle | 2 | — | commune | 5 / 6 | Pioche 2 cartes. Gagne 2 bouclier. | `g_analyse_formelle` |
| `gofai_tactic_contradiction` | Contradiction | 1 | — | commune | 3 / 4 | Étourdit un Modèle ennemi. Gagne 1 bouclier. | `g_contradiction` |
| `gofai_tactic_pare_feu` | Pare-feu | 2 | — | commune | 5 / 6 | Gagne 10 bouclier. | `n_parefeu` |
| `gofai_tactic_essaim_d_archives` | Essaim d'archives | 3 | — | rare | 9 / 8 | Invoque trois Index 2B. | `n_essaim` |
| `gofai_tactic_deduction` | Déduction | 1 | — | commune | 3.5 / 4 | Pioche 1 carte. Gagne 3 bouclier. | `—` |
| `gofai_tactic_refutation` | Réfutation | 2 | — | commune | 4.5 / 6 | Étourdit un Modèle ennemi. Pioche 1 carte. | `—` |
| `gofai_tactic_recusation` | Récusation | 2 | — | commune | 6 / 6 | 4 dégâts à un Modèle ennemi. 2 dégâts à l'adversaire. | `—` |
| `gofai_tactic_quarantaine` | Quarantaine | 2 | — | rare | 6.5 / 6 | Détruis un Modèle ennemi. Gagne 3 bouclier. | `—` |
| `gofai_tactic_recursion` | Récursion | 2 | — | commune | 5.5 / 6 | 5 dégâts à un Modèle ennemi. Gagne 1 bouclier. | `—` |
| `gofai_tactic_preuve_par_l_absurde` | Preuve par l'absurde | 2 | — | rare | 9 / 6 * | Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 2 cartes. | `—` |
| `gofai_tactic_purge_d_archive` | Purge d'archive | 3 | — | rare | 9.8 / 8 * | Coût : réduis ton intégrité maximale de 6. Détruis un Modèle ennemi. 4 dégâts à tous les Modèles ennemis. Pioche 1 carte. | `—` |

## 5. Cartes de sacrifice

Huit cartes, deux par famille, couvrent les cinq coûts demandés : PV, Modèle allié, défausse, GPU et intégrité maximale. Le texte est exact ; les effets sont prêts pour le merge. Les effets de coût sont marqués `cost: true` et exclus du SP de payoff.

### Recyclage à chaud (`dense_tactic_recyclage_a_chaud`)

- **Famille** : Dense · **Coût** : 2 GPU · **Rareté** : rare
- **Texte** : Coût : perds 4 PV. 5 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire.
- **Coût de sacrifice** : `{"kind": "hp", "amount": 4}`
- **Effets** : `[{"op": "damage", "amount": 4, "target": "player", "cost": true, "ignore_shield": true}, {"op": "damage_all_enemy_models", "amount": 5}, {"op": "damage", "amount": 2, "target": "operator"}]`
- **SP de payoff** : 5.5 / 6
- **Note moteur** : Le coût en PV doit être payé avant le bouclier : utiliser ignore_shield ou un coût dédié si le resolver le permet.
- **Amélioration unique** : **Recyclage à chaud · Allégé** (`dense_tactic_recyclage_a_chaud_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "hp", "amount": 2}`
  - Texte : Coût : perds 2 PV. 5 dégâts à tous les Modèles ennemis. 2 dégâts à l'adversaire. Pioche 1 carte.

### Fonte du châssis (`dense_tactic_fonte_du_chassis`)

- **Famille** : Dense · **Coût** : 1 GPU · **Rareté** : rare
- **Texte** : Coût : détruis un de tes Modèles. +4 ATQ et +1 VIE à tous tes autres Modèles. Pioche 1 carte.
- **Coût de sacrifice** : `{"kind": "model"}`
- **Effets** : `[{"op": "destroy", "target": "friendly_model", "cost": true}, {"op": "buff", "attack": 4, "health": 1, "target": "all_friendly_models"}, {"op": "draw", "amount": 1}]`
- **SP de payoff** : 6 / 4
- **Note moteur** : Détruire le Modèle allié avant d'appliquer le buff ; le buff ne touche que les Modèles restants.
- **Amélioration unique** : **Fonte du châssis · Dernier recours** (`dense_tactic_fonte_du_chassis_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "model"}`
  - Texte : Coût : détruis un de tes Modèles. +4 ATQ et +2 VIE à tous tes Modèles. Pioche 1 carte.

### Quorum forcé (`moe_tactic_quorum_force`)

- **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Texte** : Coût : défausse 2 cartes. Pioche 3 cartes. Gagne 1 GPU et 2 bouclier.
- **Coût de sacrifice** : `{"kind": "discard", "amount": 2}`
- **Effets** : `[{"op": "draw", "amount": 3}, {"op": "resource", "resource": "gpu", "amount": 1}, {"op": "shield", "amount": 2}]`
- **SP de payoff** : 9 / 6
- **Note moteur** : Aucune primitive de défausse n'existe : ajouter un coût discard(2) ou une op discard avant la résolution ; ne pas livrer la carte sans ce coût.
- **Amélioration unique** : **Quorum forcé · Allégé** (`moe_tactic_quorum_force_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "discard", "amount": 1}`
  - Texte : Coût : défausse 1 carte. Pioche 2 cartes. Gagne 1 GPU. Gagne 1 bouclier.

### Expert sacrifié (`moe_tactic_expert_sacrifie`)

- **Famille** : MoE · **Coût** : 2 GPU · **Rareté** : rare
- **Texte** : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 1 carte.
- **Coût de sacrifice** : `{"kind": "model"}`
- **Effets** : `[{"op": "destroy", "target": "friendly_model", "cost": true}, {"op": "destroy", "target": "enemy_model"}, {"op": "draw", "amount": 1}]`
- **SP de payoff** : 7 / 6
- **Note moteur** : Détruire le Modèle allié avant la cible ennemie.
- **Amélioration unique** : **Expert sacrifié · Dernier recours** (`moe_tactic_expert_sacrifie_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "model"}`
  - Texte : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 1 carte. 1 dégât à tous les Modèles ennemis.

### Songe amer (`latent_tactic_songe_amer`)

- **Famille** : Latent · **Coût** : 2 GPU · **Rareté** : rare
- **Texte** : Coût : perds 5 PV. Pioche 3 cartes. Gagne 4 bouclier.
- **Coût de sacrifice** : `{"kind": "hp", "amount": 5}`
- **Effets** : `[{"op": "damage", "amount": 5, "target": "player", "cost": true, "ignore_shield": true}, {"op": "draw", "amount": 3}, {"op": "shield", "amount": 4}]`
- **SP de payoff** : 8 / 6
- **Note moteur** : Le coût en PV doit être payé avant le bouclier : utiliser ignore_shield ou un coût dédié si le resolver le permet.
- **Amélioration unique** : **Songe amer · Allégé** (`latent_tactic_songe_amer_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "hp", "amount": 3}`
  - Texte : Coût : perds 3 PV. Pioche 2 cartes. Gagne 6 bouclier.

### Compression fatale (`latent_tactic_compression_fatale`)

- **Famille** : Latent · **Coût** : 3 GPU · **Rareté** : rare
- **Texte** : Coût : perds 2 GPU. 6 dégâts à tous les Modèles ennemis. 3 dégâts à l'adversaire.
- **Coût de sacrifice** : `{"kind": "gpu", "amount": 2}`
- **Effets** : `[{"op": "resource", "resource": "gpu", "amount": -2, "cost": true}, {"op": "damage_all_enemy_models", "amount": 6}, {"op": "damage", "amount": 3, "target": "operator"}]`
- **SP de payoff** : 7.2 / 8
- **Note moteur** : Le coût de 3 GPU puis la perte de 2 GPU exigent 5 GPU disponibles ; le resolver borne à 0, donc vérifier la disponibilité avant de jouer.
- **Amélioration unique** : **Compression fatale · Allégé** (`latent_tactic_compression_fatale_up`)
  - Coût : 2 GPU · Sacrifice : `{"kind": "gpu", "amount": 1}`
  - Texte : Coût : perds 1 GPU. 7 dégâts à tous les Modèles ennemis. 4 dégâts à l'adversaire.

### Preuve par l'absurde (`gofai_tactic_preuve_par_l_absurde`)

- **Famille** : GOFAI · **Coût** : 2 GPU · **Rareté** : rare
- **Texte** : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 2 cartes.
- **Coût de sacrifice** : `{"kind": "model"}`
- **Effets** : `[{"op": "destroy", "target": "friendly_model", "cost": true}, {"op": "destroy", "target": "enemy_model"}, {"op": "draw", "amount": 2}]`
- **SP de payoff** : 9 / 6
- **Note moteur** : Détruire le Modèle allié avant la cible ennemie.
- **Amélioration unique** : **Preuve par l'absurde · Dernier recours** (`gofai_tactic_preuve_par_l_absurde_up`)
  - Coût : 1 GPU · Sacrifice : `{"kind": "model"}`
  - Texte : Coût : détruis un de tes Modèles. Détruis un Modèle ennemi. Pioche 1 carte. 1 dégât à tous les Modèles ennemis.

### Purge d'archive (`gofai_tactic_purge_d_archive`)

- **Famille** : GOFAI · **Coût** : 3 GPU · **Rareté** : rare
- **Texte** : Coût : réduis ton intégrité maximale de 6. Détruis un Modèle ennemi. 4 dégâts à tous les Modèles ennemis. Pioche 1 carte.
- **Coût de sacrifice** : `{"kind": "max_hp", "amount": 6}`
- **Effets** : `[{"op": "destroy", "target": "enemy_model"}, {"op": "damage_all_enemy_models", "amount": 4}, {"op": "draw", "amount": 1}]`
- **SP de payoff** : 9.8 / 8
- **Note moteur** : Aucune primitive de réduction d'intégrité maximale : ajouter un coût max_hp(6) avant résolution ; à défaut, remplacer par damage player 6 et l'indiquer dans le texte.
- **Amélioration unique** : **Purge d'archive · Allégé** (`gofai_tactic_purge_d_archive_up`)
  - Coût : 2 GPU · Sacrifice : `{"kind": "max_hp", "amount": 3}`
  - Texte : Coût : réduis ton intégrité maximale de 3. Détruis un Modèle ennemi. 4 dégâts à tous les Modèles ennemis. Pioche 1 carte.

**Hooks à prévoir.** `discard` (défausser N cartes) et `max_hp` (réduire l'intégrité maximale) n'ont pas de primitive dans `EffectResolver`. Le merge doit soit ajouter ces coûts, soit les remplacer par un équivalent explicitement validé. Les autres sacrifices passent par `damage` cible `player`, `destroy` cible `friendly_model` et `resource` GPU négatif.

## 6. Decks de départ de 20 cartes

Le deck de départ contient exactement 20 cartes, toutes de la famille choisie. Deux copies maximum par carte. Le joueur reste dans son archétype : les récompenses peuvent proposer des cartes de toutes les familles, mais le deck initial ne mélange pas les familles. Les 30 autres cartes du pool sont acquises pendant la run.

### Deck Dense — 20 cartes

Répartition : 11 Modèles, 4 Améliorations, 5 Tactiques. Coûts : 7 cartes à 1 GPU, 7 cartes à 2 GPU, 4 cartes à 3 GPU, 2 cartes à 4 GPU

| Qté | Carte | Type | Coût |
|---:|---|---|---:|
| 2 | Vela 3B | Modèle | 1 |
| 2 | Vela 7B | Modèle | 2 |
| 1 | Kren 8.4 8B | Modèle | 2 |
| 1 | Bastion 9B | Modèle | 2 |
| 1 | Marteau 7B | Modèle | 2 |
| 1 | Kren 8.4 36B A4B | Modèle | 3 |
| 1 | Kren 8.4 70B | Modèle | 4 |
| 1 | NestSeek v4.1 180B | Modèle | 4 |
| 1 | Étau 26B | Modèle | 3 |
| 1 | Quantization 4-bit | Amélioration | 1 |
| 1 | Fine-tuning supervisé | Amélioration | 1 |
| 1 | Distillation | Amélioration | 2 |
| 1 | Blindage lourd | Amélioration | 2 |
| 1 | Requête | Tactique | 1 |
| 1 | Cache | Tactique | 1 |
| 1 | Analyse | Tactique | 1 |
| 1 | Rupture | Tactique | 3 |
| 1 | Déflagration | Tactique | 3 |

### Deck MoE — 20 cartes

Répartition : 11 Modèles, 4 Améliorations, 5 Tactiques. Coûts : 7 cartes à 1 GPU, 9 cartes à 2 GPU, 3 cartes à 3 GPU, 1 carte à 4 GPU

| Qté | Carte | Type | Coût |
|---:|---|---|---:|
| 2 | Quorum 32x2B | Modèle | 1 |
| 2 | Essaim 8x1.5B | Modèle | 1 |
| 1 | Kren-MoE 8x8B | Modèle | 2 |
| 1 | Chœur 16x3B | Modèle | 2 |
| 1 | Essaim 8x3B | Modèle | 2 |
| 1 | Relais 6x9B | Modèle | 3 |
| 1 | Gate 12x5B | Modèle | 3 |
| 1 | Portail 12x6B | Modèle | 3 |
| 1 | Aurore-MoE 8x7B | Modèle | 4 |
| 1 | Routage top-2 | Amélioration | 1 |
| 1 | Redistribution | Amélioration | 1 |
| 1 | Routage expert | Amélioration | 2 |
| 1 | Jury de pairs | Amélioration | 2 |
| 1 | Requête distribuée | Tactique | 1 |
| 1 | Consensus | Tactique | 2 |
| 1 | Division | Tactique | 2 |
| 1 | Prise de parole | Tactique | 2 |
| 1 | Triage | Tactique | 2 |

### Deck Latent — 20 cartes

Répartition : 11 Modèles, 4 Améliorations, 5 Tactiques. Coûts : 8 cartes à 1 GPU, 9 cartes à 2 GPU, 2 cartes à 3 GPU, 1 carte à 4 GPU

| Qté | Carte | Type | Coût |
|---:|---|---|---:|
| 2 | Embeddeur 3B | Modèle | 1 |
| 2 | Lueur 4B | Modèle | 1 |
| 1 | Songe v3 12B | Modèle | 2 |
| 1 | Compresseur 12B | Modèle | 2 |
| 1 | Rêveur v2.3 8B | Modèle | 2 |
| 1 | Prisme 7B | Modèle | 2 |
| 1 | Trame 11B | Modèle | 3 |
| 1 | Veille 18B | Modèle | 4 |
| 1 | MIRAGE v1.3 13B | Modèle | 3 |
| 1 | Cache latent | Amélioration | 1 |
| 1 | Compression résiduelle | Amélioration | 1 |
| 1 | Distillation latente | Amélioration | 2 |
| 1 | LoRA onirique | Amélioration | 2 |
| 1 | Projection | Tactique | 1 |
| 1 | Filtre | Tactique | 1 |
| 1 | Interpolation | Tactique | 2 |
| 1 | Décodage | Tactique | 2 |
| 1 | Onde | Tactique | 2 |

### Deck GOFAI — 20 cartes

Répartition : 13 Modèles, 4 Améliorations, 3 Tactiques. Coûts : 10 cartes à 1 GPU, 7 cartes à 2 GPU, 3 cartes à 3 GPU

| Qté | Carte | Type | Coût |
|---:|---|---|---:|
| 2 | Symbolique v1.0 2B | Modèle | 1 |
| 2 | Heuristique 3B | Modèle | 1 |
| 1 | Solveur 7B | Modèle | 1 |
| 1 | Base-0 5B | Modèle | 2 |
| 1 | Arbre-π 13B | Modèle | 2 |
| 1 | Procureur 9B | Modèle | 2 |
| 1 | Planificateur 17B | Modèle | 2 |
| 1 | Syllogisme 8B | Modèle | 2 |
| 1 | Sentinelle 3B | Modèle | 3 |
| 1 | Automate 11B | Modèle | 3 |
| 1 | Collecteur 12B | Modèle | 3 |
| 1 | Fine-tuning d'archive | Amélioration | 1 |
| 1 | Arbre de décision | Amélioration | 1 |
| 1 | Garde statique | Amélioration | 1 |
| 1 | Base de règles | Amélioration | 2 |
| 1 | Plan | Tactique | 1 |
| 1 | Contradiction | Tactique | 1 |
| 1 | Analyse formelle | Tactique | 2 |

**Validation des decks.** Chaque deck fait 20 cartes, ne contient que des cartes de sa famille, respecte deux copies maximum et couvre les trois types. Le détail des courbes est dans le tableau ci-dessus.

## 7. Une amélioration unique par carte

Chaque carte des 200 possède une amélioration décrite dans `docs/CARD_UPGRADES.json`. L'amélioration n'est pas une carte séparée du pool : c'est un état amélioré de la carte, appliqué à une instance, une seule fois. Elle s'obtient en événement ou à la forge, jamais deux fois sur la même instance.

- **Modèles** : nom suffixé par `+` (`NestSeek v4.1 1T+`). L'amélioration ajoute des stats et un effet ou un mot-clé : dégâts à l'arrivée, bouclier, Garde, portée élargie.
- **Améliorations** : nom suivi d'un module (`Routage top-2 · Profond`). Le bonus de stat augmente et l'effet d'attache reste complet.
- **Tactiques** : nom suivi d'un module (`Requête · Double`). L'effet est plus fort ou plus large : dégâts accrus, ciblage élargi, pioche supplémentaire, étourdissement de zone, invocation supplémentaire.
- **Sacrifices** : l'amélioration réduit le coût (4 PV → 2 PV, 2 cartes → 1 carte, 2 GPU → 1 GPU, 6 intégrité max → 3) ou augmente le payoff. Le sacrifice reste réel.
- **Coût** : inchangé pour les Modèles et les Améliorations ; les Tactiques à effet élargi peuvent coûter 1 GPU de plus. Les améliorations de sacrifice coûtent souvent 1 GPU de moins.
- **Une seule fois** : le suivi se fait par instance de carte. Améliorer une copie n'améliore pas les autres copies du deck.

### Six exemples

- **NestSeek v4.1 1T** → **NestSeek v4.1 1T+** · coût 6 → 6 GPU · À l'arrivée : 1 dégât à un Modèle ennemi. · `dense_model_nestseek_v4_1_1t_up.png`
- **Quantization 4-bit** → **Quantization 4-bit · Profond** · coût 1 → 1 GPU · Attache : +2 ATQ, +3 VIE. · `dense_upgrade_quantization_4bit_up.png`
- **Requête** → **Requête · Double** · coût 1 → 1 GPU · 5 dégâts à un Modèle ennemi ou à l'adversaire. · `dense_tactic_requete_up.png`
- **Division** → **Division · Nuée** · coût 2 → 3 GPU · Invoque 3 × Essaim 8x1.5B. · `moe_tactic_division_up.png`
- **Songe amer** → **Songe amer · Allégé** · coût 2 → 1 GPU · Coût : perds 3 PV. Pioche 2 cartes. Gagne 6 bouclier. · `latent_tactic_songe_amer_up.png`
- **Purge d'archive** → **Purge d'archive · Allégé** · coût 3 → 2 GPU · Coût : réduis ton intégrité maximale de 3. Détruis un Modèle ennemi. 4 dégâts à tous les Modèles ennemis. Pioche 1 carte. · `gofai_tactic_purge_d_archive_up.png`

## 8. Acquisition pendant l'aventure

- **Départ** : deck de 20 cartes de la famille choisie (section 6).
- **Récompenses de combat** : trois cartes tirées dans le pool de 50 de la famille, avec un biais vers l'archétype du joueur. Les cartes rares apparaissent après les premiers combats.
- **Boutique** : cartes du pool, plus chères si rares ; les FLOPs restent la monnaie de commerce.
- **Événements** : cartes uniques, améliorations ou services de forge.
- **Forge** : applique l'amélioration unique d'une carte non encore améliorée, ou retire une carte.
- **Conséquence** : le pool de 50 est un catalogue, pas la collection de départ. Le deck grossit et se spécialise pendant la run ; le joueur peut rester dans son archétype ou improviser une hybridation légère.

## 9. Renommage des Modèles existants

Les 48 Modèles jouables existants sont tous couverts. La colonne « avant » reprend le nom de `data/cards.json` ; la colonne « après » donne le nom final et l'id proposé.

| Avant (id) | Avant (nom) | Après (nom) | Après (id) | Famille |
|---|---|---|---|---|
| `dense_scaler` | Scaler | Vela 3B | `dense_model_vela_3b` | Dense |
| `serveur` | Serveur de calcul | Vela 7B | `dense_model_vela_7b` | Dense |
| `d_reacteur` | Réacteur | Kren 8.4 36B A4B | `dense_model_kren_8_4_36b_a4b` | Dense |
| `d_broie` | Broyeur | Kren 8.4 70B | `dense_model_kren_8_4_70b` | Dense |
| `d_titan` | Titan | Orion 405B | `dense_model_orion_405b` | Dense |
| `automate` | Automate de secours | Aurore-1 24B | `dense_model_aurore_1_24b` | Dense |
| `dense_forge` | La Forge | Fonte 12B | `dense_model_fonte_12b` | Dense |
| `d_fournaise` | Fournaise | Fonte 48B | `dense_model_fonte_48b` | Dense |
| `d_belier` | Bélier | Étau 26B | `dense_model_etau_26b` | Dense |
| `dense_frontier` | Le Frontière | Rempart 65B | `dense_model_rempart_65b` | Dense |
| `dense_marteau` | Le Marteau | Marteau 7B | `dense_model_marteau_7b` | Dense |
| `dense_monolithe` | Le Monolithe | Monolithe 1.8T | `dense_model_monolithe_1_8t` | Dense |
| `moe_routeur` | Le Routeur | Quorum 32x2B | `moe_model_quorum_32x2b` | MoE |
| `m_sonde_experte` | Sonde experte | Essaim 8x1.5B | `moe_model_essaim_8x1_5b` | MoE |
| `m_expert_memoire` | Expert Mémoire | Kren-MoE 8x8B | `moe_model_kren_moe_8x8b` | MoE |
| `moe_choeur` | Le Chœur | Chœur 16x3B | `moe_model_choeur_16x3b` | MoE |
| `n_relais_double` | Relais double | Essaim 8x3B | `moe_model_essaim_8x3b` | MoE |
| `m_echangeur` | Échangeur | Relais 6x9B | `moe_model_relais_6x9b` | MoE |
| `moe_gate` | Le Gate | Gate 12x5B | `moe_model_gate_12x5b` | MoE |
| `m_arbitre` | Arbitre | Arbitre 7x8B | `moe_model_arbitre_7x8b` | MoE |
| `m_portail` | Portail | Portail 12x6B | `moe_model_portail_12x6b` | MoE |
| `moe_experts` | Les Experts | Gate 12x9B | `moe_model_gate_12x9b` | MoE |
| `relais` | Relais GPU | Relais 6x13B | `moe_model_relais_6x13b` | MoE |
| `m_expert_code` | Expert Code | Jury 10x4B | `moe_model_jury_10x4b` | MoE |
| `latent_embeddeur` | L'Embeddeur | Embeddeur 3B | `latent_model_embeddeur_3b` | Latent |
| `l_songe` | Songe | Songe v3 12B | `latent_model_songe_v3_12b` | Latent |
| `latent_compresseur` | Le Compresseur | Compresseur 12B | `latent_model_compresseur_12b` | Latent |
| `latent_reveur` | Le Rêveur | Rêveur v2.3 8B | `latent_model_reveur_v2_3_8b` | Latent |
| `n_calculateur` | Calculateur | Prisme 7B | `latent_model_prisme_7b` | Latent |
| `l_noeud` | Nœud latent | Trame 11B | `latent_model_trame_11b` | Latent |
| `l_espace` | Espace latent | Veille 18B | `latent_model_veille_18b` | Latent |
| `l_condenseur` | Condenseur | Compresseur 28B | `latent_model_compresseur_28b` | Latent |
| `latent_generatif` | Le Génératif | Nocturne 40B | `latent_model_nocturne_40b` | Latent |
| `noeud` | Nœud d'inférence | Songe v4 30B | `latent_model_songe_v4_30b` | Latent |
| `n_sonde_avancee` | Sonde avancée | Rémanence 30B | `latent_model_remanence_30b` | Latent |
| `gofai_symbolique` | Le Symbolique | Symbolique v1.0 2B | `gofai_model_symbolique_v1_0_2b` | GOFAI |
| `g_heuristique` | Heuristique | Heuristique 3B | `gofai_model_heuristique_3b` | GOFAI |
| `gofai_solveur` | Le Solveur | Solveur 7B | `gofai_model_solveur_7b` | GOFAI |
| `sonde` | Sonde locale | Index 2B | `gofai_model_index_2b` | GOFAI |
| `gofai_base` | La Base | Base-0 5B | `gofai_model_base_0_5b` | GOFAI |
| `gofai_arbre` | L'Arbre | Arbre-π 13B | `gofai_model_arbre_pi_13b` | GOFAI |
| `g_procureur` | Procureur | Procureur 9B | `gofai_model_procureur_9b` | GOFAI |
| `g_planificateur` | Planificateur | Planificateur 17B | `gofai_model_planificateur_17b` | GOFAI |
| `g_memoire_fer` | Mémoire de fer | Syllogisme 8B | `gofai_model_syllogisme_8b` | GOFAI |
| `g_automate` | Automate | Automate 11B | `gofai_model_automate_11b` | GOFAI |
| `sentinelle` | Sentinelle | Sentinelle 3B | `gofai_model_sentinelle_3b` | GOFAI |
| `n_forteresse` | Forteresse | Rempart d'archive 65B | `gofai_model_rempart_d_archive_65b` | GOFAI |
| `n_collecteur` | Collecteur | Collecteur 12B | `gofai_model_collecteur_12b` | GOFAI |

## 10. Correspondance complète des 100 cartes existantes

Cette table prouve que les 100 cartes jouables existantes sont reprises une fois et une seule. Les cartes neutres sont réparties dans les familles selon leur fonction narrative.

| Ancien id | Ancien nom | Nouveau nom | Nouvel id | Famille | Type |
|---|---|---|---|---|---|
| `dense_scaler` | Scaler | Vela 3B | `dense_model_vela_3b` | Dense | Modèle |
| `serveur` | Serveur de calcul | Vela 7B | `dense_model_vela_7b` | Dense | Modèle |
| `d_reacteur` | Réacteur | Kren 8.4 36B A4B | `dense_model_kren_8_4_36b_a4b` | Dense | Modèle |
| `d_broie` | Broyeur | Kren 8.4 70B | `dense_model_kren_8_4_70b` | Dense | Modèle |
| `d_titan` | Titan | Orion 405B | `dense_model_orion_405b` | Dense | Modèle |
| `automate` | Automate de secours | Aurore-1 24B | `dense_model_aurore_1_24b` | Dense | Modèle |
| `dense_forge` | La Forge | Fonte 12B | `dense_model_fonte_12b` | Dense | Modèle |
| `d_fournaise` | Fournaise | Fonte 48B | `dense_model_fonte_48b` | Dense | Modèle |
| `d_belier` | Bélier | Étau 26B | `dense_model_etau_26b` | Dense | Modèle |
| `dense_frontier` | Le Frontière | Rempart 65B | `dense_model_rempart_65b` | Dense | Modèle |
| `dense_marteau` | Le Marteau | Marteau 7B | `dense_model_marteau_7b` | Dense | Modèle |
| `dense_monolithe` | Le Monolithe | Monolithe 1.8T | `dense_model_monolithe_1_8t` | Dense | Modèle |
| `quantization` | Quantization | Quantization 4-bit | `dense_upgrade_quantization_4bit` | Dense | Amélioration |
| `d_fureur` | Fureur | Surchauffe contrôlée | `dense_upgrade_surchauffe_controlee` | Dense | Amélioration |
| `d_blindage_lourd` | Blindage lourd | Blindage lourd | `dense_upgrade_blindage_lourd` | Dense | Amélioration |
| `requete` | Requête | Requête | `dense_tactic_requete` | Dense | Tactique |
| `cache` | Cache | Cache | `dense_tactic_cache` | Dense | Tactique |
| `analyse` | Analyse | Analyse | `dense_tactic_analyse` | Dense | Tactique |
| `rafale` | Rafale | Rafale | `dense_tactic_rafale` | Dense | Tactique |
| `d_charge` | Charge | Charge | `dense_tactic_charge` | Dense | Tactique |
| `d_pression` | Pression | Pression | `dense_tactic_pression` | Dense | Tactique |
| `d_impact` | Impact | Impact | `dense_tactic_impact` | Dense | Tactique |
| `dense_rupture` | Rupture | Rupture | `dense_tactic_rupture` | Dense | Tactique |
| `d_deflagration` | Déflagration | Déflagration | `dense_tactic_deflagration` | Dense | Tactique |
| `moe_routeur` | Le Routeur | Quorum 32x2B | `moe_model_quorum_32x2b` | MoE | Modèle |
| `m_sonde_experte` | Sonde experte | Essaim 8x1.5B | `moe_model_essaim_8x1_5b` | MoE | Modèle |
| `m_expert_memoire` | Expert Mémoire | Kren-MoE 8x8B | `moe_model_kren_moe_8x8b` | MoE | Modèle |
| `moe_choeur` | Le Chœur | Chœur 16x3B | `moe_model_choeur_16x3b` | MoE | Modèle |
| `n_relais_double` | Relais double | Essaim 8x3B | `moe_model_essaim_8x3b` | MoE | Modèle |
| `m_echangeur` | Échangeur | Relais 6x9B | `moe_model_relais_6x9b` | MoE | Modèle |
| `moe_gate` | Le Gate | Gate 12x5B | `moe_model_gate_12x5b` | MoE | Modèle |
| `m_arbitre` | Arbitre | Arbitre 7x8B | `moe_model_arbitre_7x8b` | MoE | Modèle |
| `m_portail` | Portail | Portail 12x6B | `moe_model_portail_12x6b` | MoE | Modèle |
| `moe_experts` | Les Experts | Gate 12x9B | `moe_model_gate_12x9b` | MoE | Modèle |
| `relais` | Relais GPU | Relais 6x13B | `moe_model_relais_6x13b` | MoE | Modèle |
| `m_expert_code` | Expert Code | Jury 10x4B | `moe_model_jury_10x4b` | MoE | Modèle |
| `m_routage` | Routage | Routage top-2 | `moe_upgrade_routage_top_2` | MoE | Amélioration |
| `moe_redistribution` | Redistribution | Redistribution | `moe_upgrade_redistribution` | MoE | Amélioration |
| `moe_bascule` | Bascule | Bascule de gate | `moe_upgrade_bascule_de_gate` | MoE | Amélioration |
| `m_jury` | Jury | Jury de pairs | `moe_upgrade_jury_de_pairs` | MoE | Amélioration |
| `rag` | RAG | RAG d'experts | `moe_upgrade_rag_d_experts` | MoE | Amélioration |
| `m_consensus` | Consensus | Consensus | `moe_tactic_consensus` | MoE | Tactique |
| `m_division` | Division | Division | `moe_tactic_division` | MoE | Tactique |
| `m_fusion_experts` | Fusion d'experts | Fusion d'experts | `moe_tactic_fusion_d_experts` | MoE | Tactique |
| `recrutement` | Recrutement | Recrutement | `moe_tactic_recrutement` | MoE | Tactique |
| `surcharge` | Surcharge | Surcharge | `moe_tactic_surcharge` | MoE | Tactique |
| `balayage` | Balayage | Balayage | `moe_tactic_balayage` | MoE | Tactique |
| `n_contre_mesure` | Contre-mesure | Contre-mesure | `moe_tactic_contre_mesure` | MoE | Tactique |
| `latent_embeddeur` | L'Embeddeur | Embeddeur 3B | `latent_model_embeddeur_3b` | Latent | Modèle |
| `l_songe` | Songe | Songe v3 12B | `latent_model_songe_v3_12b` | Latent | Modèle |
| `latent_compresseur` | Le Compresseur | Compresseur 12B | `latent_model_compresseur_12b` | Latent | Modèle |
| `latent_reveur` | Le Rêveur | Rêveur v2.3 8B | `latent_model_reveur_v2_3_8b` | Latent | Modèle |
| `n_calculateur` | Calculateur | Prisme 7B | `latent_model_prisme_7b` | Latent | Modèle |
| `l_noeud` | Nœud latent | Trame 11B | `latent_model_trame_11b` | Latent | Modèle |
| `l_espace` | Espace latent | Veille 18B | `latent_model_veille_18b` | Latent | Modèle |
| `l_condenseur` | Condenseur | Compresseur 28B | `latent_model_compresseur_28b` | Latent | Modèle |
| `latent_generatif` | Le Génératif | Nocturne 40B | `latent_model_nocturne_40b` | Latent | Modèle |
| `noeud` | Nœud d'inférence | Songe v4 30B | `latent_model_songe_v4_30b` | Latent | Modèle |
| `n_sonde_avancee` | Sonde avancée | Rémanence 30B | `latent_model_remanence_30b` | Latent | Modèle |
| `l_compression` | Compression | Compression résiduelle | `latent_upgrade_compression_residuelle` | Latent | Amélioration |
| `l_memoire` | Mémoire associative | Mémoire associative | `latent_upgrade_memoire_associative` | Latent | Amélioration |
| `distillation` | Distillation | Distillation latente | `latent_upgrade_distillation_latente` | Latent | Amélioration |
| `n_blindage` | Blindage | Blindage résiduel | `latent_upgrade_blindage_residuel` | Latent | Amélioration |
| `latent_decodage` | Décodage | Décodage | `latent_tactic_decodage` | Latent | Tactique |
| `latent_brouillard` | Brouillard | Brouillard | `latent_tactic_brouillard` | Latent | Tactique |
| `latent_echange` | Échange latent | Échange latent | `latent_tactic_echange_latent` | Latent | Tactique |
| `l_interpolation` | Interpolation | Interpolation | `latent_tactic_interpolation` | Latent | Tactique |
| `l_reve_lucide` | Rêve lucide | Rêve lucide | `latent_tactic_reve_lucide` | Latent | Tactique |
| `l_projection` | Projection | Projection | `latent_tactic_projection` | Latent | Tactique |
| `l_onde` | Onde | Onde | `latent_tactic_onde` | Latent | Tactique |
| `l_filtre` | Filtre | Filtre | `latent_tactic_filtre` | Latent | Tactique |
| `purge` | Purge | Purge | `latent_tactic_purge` | Latent | Tactique |
| `n_verrou` | Verrou | Verrou | `latent_tactic_verrou` | Latent | Tactique |
| `n_recuperation` | Récupération | Récupération | `latent_tactic_recuperation` | Latent | Tactique |
| `gofai_symbolique` | Le Symbolique | Symbolique v1.0 2B | `gofai_model_symbolique_v1_0_2b` | GOFAI | Modèle |
| `g_heuristique` | Heuristique | Heuristique 3B | `gofai_model_heuristique_3b` | GOFAI | Modèle |
| `gofai_solveur` | Le Solveur | Solveur 7B | `gofai_model_solveur_7b` | GOFAI | Modèle |
| `sonde` | Sonde locale | Index 2B | `gofai_model_index_2b` | GOFAI | Modèle |
| `gofai_base` | La Base | Base-0 5B | `gofai_model_base_0_5b` | GOFAI | Modèle |
| `gofai_arbre` | L'Arbre | Arbre-π 13B | `gofai_model_arbre_pi_13b` | GOFAI | Modèle |
| `g_procureur` | Procureur | Procureur 9B | `gofai_model_procureur_9b` | GOFAI | Modèle |
| `g_planificateur` | Planificateur | Planificateur 17B | `gofai_model_planificateur_17b` | GOFAI | Modèle |
| `g_memoire_fer` | Mémoire de fer | Syllogisme 8B | `gofai_model_syllogisme_8b` | GOFAI | Modèle |
| `g_automate` | Automate | Automate 11B | `gofai_model_automate_11b` | GOFAI | Modèle |
| `sentinelle` | Sentinelle | Sentinelle 3B | `gofai_model_sentinelle_3b` | GOFAI | Modèle |
| `n_forteresse` | Forteresse | Rempart d'archive 65B | `gofai_model_rempart_d_archive_65b` | GOFAI | Modèle |
| `n_collecteur` | Collecteur | Collecteur 12B | `gofai_model_collecteur_12b` | GOFAI | Modèle |
| `fine_tuning` | Fine-tuning | Fine-tuning d'archive | `gofai_upgrade_fine_tuning_d_archive` | GOFAI | Amélioration |
| `g_arbre_decision` | Arbre de décision | Arbre de décision | `gofai_upgrade_arbre_de_decision` | GOFAI | Amélioration |
| `g_garde_statique` | Garde statique | Garde statique | `gofai_upgrade_garde_statique` | GOFAI | Amélioration |
| `g_base_regles` | Base de règles | Base de règles | `gofai_upgrade_base_de_regles` | GOFAI | Amélioration |
| `guardrail` | Guardrail | Guardrail | `gofai_upgrade_guardrail` | GOFAI | Amélioration |
| `gofai_fusion` | Fusion | Preuve formelle | `gofai_upgrade_preuve_formelle` | GOFAI | Amélioration |
| `gofai_contre` | Contre-exemple | Contre-exemple | `gofai_tactic_contre_exemple` | GOFAI | Tactique |
| `gofai_plan` | Plan | Plan | `gofai_tactic_plan` | GOFAI | Tactique |
| `g_minimax` | Minimax | Minimax | `gofai_tactic_minimax` | GOFAI | Tactique |
| `g_analyse_formelle` | Analyse formelle | Analyse formelle | `gofai_tactic_analyse_formelle` | GOFAI | Tactique |
| `g_contradiction` | Contradiction | Contradiction | `gofai_tactic_contradiction` | GOFAI | Tactique |
| `n_parefeu` | Pare-feu | Pare-feu | `gofai_tactic_pare_feu` | GOFAI | Tactique |
| `n_essaim` | Essaim | Essaim d'archives | `gofai_tactic_essaim_d_archives` | GOFAI | Tactique |

## 11. Notes d'intégration

- **Ids d'invocation** : `Division` invoque `moe_model_essaim_8x1_5b`, `Recrutement` invoque `moe_model_quorum_32x2b`, `Essaim d'archives` invoque `gofai_model_index_2b`. Ces ids existent dans le pool.
- **Coûts de sacrifice** : `damage` cible `player` pour les PV, `destroy` cible `friendly_model` pour un Modèle, `resource` GPU négatif pour le GPU. `discard` et `max_hp` demandent un hook.
- **Améliorations** : `docs/CARD_UPGRADES.json` est la source de vérité. Le champ `upgrade_id` vaut `{id}_up`. Le champ `application` vaut `once_per_card_instance`.
- **Illustrations** : `docs/CARDS_ART_BRIEF.md` donne les 400 visuels et les noms de fichiers. Les anciens `art_plate_*` ne sont plus utilisés.
- **Équilibrage** : les deux sacrifices à payoff +3 (`Quorum forcé`, `Preuve par l'absurde`) sont assumés : leur coût est lourd et l'amélioration reste dans la même logique.

