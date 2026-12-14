#!/usr/bin/env python3
"""Régénère data/cards.json et filtre docs/CARD_UPGRADES.json.

Source de vérité unique :
- `data/enemies.json` porte les actions ennemies (texte + effets) ;
  les cartes tactiques `family: enemy` de cards.json en sont GÉNÉRÉES,
  ce qui met fin à la double maintenance texte/effet des deux fichiers.
- PLAYER_SPEC ci-dessous porte le catalogue joueur curaté : chaque carte
  a un rôle, les textes annoncent exactement les effets résolus.
- Les métadonnées d'illustration (image_filename / image_brief) des cartes
  conservées sont préservées depuis l'ancien cards.json.

Le script valide à la fin :
- unicité des ids et conformité des ops/cibles au validateur GDScript ;
- alignement texte ↔ effets (patterns français) ;
- toutes les références externes (events, story, tests, vitrine, starters).

Usage : python3 tools/curate_cards.py [--check]
  --check  : valide seulement les fichiers existants, sans rien écrire.
"""

from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CARDS_PATH = ROOT / "data" / "cards.json"
ENEMIES_PATH = ROOT / "data" / "enemies.json"
UPGRADES_PATH = ROOT / "docs" / "CARD_UPGRADES.json"

VALID_OPS = {
    "damage", "damage_all", "damage_all_enemy_models", "damage_random_enemy_model",
    "heal", "shield", "draw", "resource", "buff", "destroy", "stun",
    "summon", "add_card", "if", "repeat", "discard", "max_hp",
    "cancel_enemy_plan", "evolve", "merge", "roll",
}
VALID_TARGETS = {
    "operator", "enemy_model", "enemy_model_or_operator", "any_model",
    "random_enemy_model", "all_enemy_models",
    "friendly_model", "all_friendly_models", "self", "player", "auto",
}
VALID_FAMILIES = {"dense", "moe", "latent", "gofai", "neutral", "enemy"}

# ---------------------------------------------------------------------------
# Catalogue joueur : 87 cartes, une identité par famille.
#   Dense  (Surparamétrage) : les plus gros corps, burst direct.
#   MoE    (Routage)        : largeur, pioche, effets de board.
#   Latent (Cache)          : bouclier, étourdissement, tempo.
#   GOFAI  (Arbre de décision) : burst, sacrifices, contre-jeu.
# ---------------------------------------------------------------------------

def gpu(amount: int) -> dict:
    return {"resource": "gpu", "amount": amount}


DAMAGE = lambda a, t: {"op": "damage", "amount": a, "target": t}
AOE = lambda a: {"op": "damage_all_enemy_models", "amount": a}
SHIELD = lambda a: {"op": "shield", "amount": a}
DRAW = lambda a: {"op": "draw", "amount": a}
BUFF_ALL = lambda a, h: {"op": "buff", "attack": a, "health": h, "target": "all_friendly_models"}
BUFF_ONE = lambda a, h: {"op": "buff", "attack": a, "health": h, "target": "friendly_model"}
STUN = {"op": "stun", "target": "enemy_model"}
DESTROY_ENEMY = {"op": "destroy", "target": "enemy_model"}
HP_COST = lambda a: {"op": "damage", "amount": a, "target": "player", "cost": True, "ignore_shield": True}

PLAYER_SPEC: dict[str, dict] = {}

def spec(card_id: str, **fields) -> None:
    assert card_id not in PLAYER_SPEC, f"id dupliqué dans la spec: {card_id}"
    PLAYER_SPEC[card_id] = fields

# ----- DENSE : Surparamétrage (23) -----------------------------------------

spec("dense_model_vela_3b", name="Vela 3B", type="model", cost=gpu(1),
     attack=2, health=2, rarity="common",
     text="Déploiement : 1 dégât à un Modèle ennemi.",
     effects=[DAMAGE(1, "enemy_model")])
spec("dense_model_vela_7b", name="Vela 7B", type="model", cost=gpu(2),
     attack=2, health=3, rarity="common", universal=True,
     text="Déploiement : +2 Bouclier.", effects=[SHIELD(2)])
spec("dense_model_kren_8_4_8b", name="Kren 8.4 8B", type="model", cost=gpu(2),
     attack=4, health=2, rarity="common", text="", effects=[])
spec("dense_model_marteau_7b", name="Marteau 7B", type="model", cost=gpu(2),
     attack=3, health=3, rarity="common",
     text="Déploiement : 1 dégât à un Modèle ennemi.",
     effects=[DAMAGE(1, "enemy_model")])
spec("dense_model_aurore_1_24b", name="Aurore-1 24B", type="model", cost=gpu(3),
     attack=3, health=5, rarity="common",
     text="Déploiement : +2 Bouclier.", effects=[SHIELD(2)])
spec("dense_model_fonte_12b", name="Fonte 12B", type="model", cost=gpu(3),
     attack=3, health=3, rarity="common",
     text="Déploiement : 1 dégât aux Modèles ennemis.", effects=[AOE(1)])
spec("dense_model_etau_26b", name="Étau 26B", type="model", cost=gpu(4),
     attack=4, health=5, rarity="rare",
     text="Déploiement : Fondation : +2 ATQ à tous vos Modèles si vous avez au moins 3 Modèles en jeu, sinon +1 ATQ.",
     effects=[{"op": "if", "condition": {"kind": "own_models_at_least", "value": 3},
               "then": [BUFF_ALL(2, 0)],
               "else": [BUFF_ALL(1, 0)]}])
spec("dense_model_kren_8_4_36b_a4b", name="Kren 8.4 36B A4B", type="model", cost=gpu(4),
     attack=5, health=5, rarity="rare", text="", effects=[])
spec("dense_model_rempart_65b", name="Rempart 65B", type="model", cost=gpu(5),
     attack=3, health=8, rarity="rare", keywords=["riposte"],
     growth={"attack": 0, "health": 1},
     text="Riposte 2. Au début de chacun de vos tours, ce Modèle gagne +1 VIE.", effects=[])
spec("dense_model_orion_405b", name="Orion 405B", type="model", cost=gpu(6),
     attack=6, health=7, rarity="rare", keywords=["riposte"],
     text="Riposte 2.", effects=[])
spec("dense_model_monolithe_1_8t", name="Monolithe 1.8T", type="model", cost=gpu(6),
     attack=7, health=6, rarity="rare",
     text="Déploiement : 1 dégât aux Modèles ennemis.", effects=[AOE(1)])

spec("dense_upgrade_quantization_4bit", name="Quantization 4-bit", type="upgrade", cost=gpu(1),
     rarity="common", universal=True,
     text="Confère +1 ATQ et +2 VIE.", stat_bonus={"attack": 1, "health": 2})
spec("dense_upgrade_fine_tuning_supervise", name="Fine-tuning supervisé", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +2 ATQ.", stat_bonus={"attack": 2, "health": 0})
spec("dense_upgrade_fusion_de_noyaux", name="Fusion de noyaux", type="upgrade", cost=gpu(2),
     rarity="common", text="Confère +2 ATQ et +2 VIE.", stat_bonus={"attack": 2, "health": 2})
spec("dense_upgrade_distillation", name="Distillation", type="upgrade", cost=gpu(2),
     rarity="rare", text="Confère +3 ATQ.", stat_bonus={"attack": 3, "health": 0})

spec("dense_tactic_requete", name="Requête", type="tactic", cost=gpu(1),
     rarity="common", universal=True,
     text="Infligez 3 dégâts (Modèle ou Opérateur).",
     effects=[DAMAGE(3, "enemy_model_or_operator")])
spec("dense_tactic_cache", name="Cache", type="tactic", cost=gpu(1),
     rarity="common", universal=True, text="Gagnez 6 Bouclier.", effects=[SHIELD(6)])
spec("dense_tactic_analyse", name="Analyse", type="tactic", cost=gpu(1),
     rarity="common", universal=True, text="Piochez 2 cartes.", effects=[DRAW(2)])
spec("dense_tactic_impact", name="Impact", type="tactic", cost=gpu(1),
     rarity="common",
     text="Infligez 2 dégâts à un Modèle ennemi. +1 ATQ à tous vos Modèles.",
     effects=[DAMAGE(2, "enemy_model"), BUFF_ALL(1, 0)])
spec("dense_tactic_fonte_du_chassis", name="Fonte du châssis", type="tactic", cost=gpu(1),
     rarity="rare",
     text="Sacrifice : détruisez un Modèle allié. +3 ATQ et +1 VIE à vos autres Modèles. Piochez 1 carte.",
     effects=[
         {"op": "destroy", "target": "friendly_model", "cost": True},
         BUFF_ALL(3, 1), DRAW(1),
     ],
     sacrifice={"kind": "model"})
spec("dense_tactic_rafale", name="Rafale", type="tactic", cost=gpu(2),
     rarity="common", universal=True,
     text="Infligez 6 dégâts à l'Opérateur ennemi.", effects=[DAMAGE(6, "operator")])
spec("dense_tactic_recyclage_a_chaud", name="Recyclage à chaud", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : perdez 4 Intégrité. Infligez 4 dégâts aux Modèles ennemis et 2 à l'Opérateur.",
     effects=[HP_COST(4), AOE(4), DAMAGE(2, "operator")],
     sacrifice={"kind": "hp", "amount": 4})
spec("dense_tactic_rupture", name="Rupture", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Infligez 5 dégâts à un Modèle ennemi et 2 à l'Opérateur.",
     effects=[DAMAGE(5, "enemy_model"), DAMAGE(2, "operator")])

# ----- MoE : Routage (21) ---------------------------------------------------

spec("moe_model_quorum_32x2b", name="Quorum 32x2B", type="model", cost=gpu(1),
     attack=1, health=2, rarity="common",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("moe_model_essaim_8x1_5b", name="Essaim 8x1.5B", type="model", cost=gpu(1),
     attack=2, health=2, rarity="common", text="", effects=[])
spec("moe_model_essaim_8x3b", name="Essaim 8x3B", type="model", cost=gpu(2),
     attack=2, health=4, rarity="common", universal=True,
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("moe_model_choeur_16x3b", name="Chœur 16x3B", type="model", cost=gpu(2),
     attack=2, health=3, rarity="common",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("moe_model_kren_moe_8x8b", name="Kren-MoE 8x8B", type="model", cost=gpu(2),
     attack=3, health=3, rarity="common", text="", effects=[])
spec("moe_model_gate_12x5b", name="Gate 12x5B", type="model", cost=gpu(3),
     attack=3, health=5, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("moe_model_aurore_moe_8x7b", name="Aurore-MoE 8x7B", type="model", cost=gpu(4),
     attack=5, health=5, rarity="rare", text="", effects=[])
spec("moe_model_carrefour_8x12b", name="Carrefour 8x12B", type="model", cost=gpu(5),
     attack=5, health=6, rarity="rare",
     text="Déploiement : +1 ATQ à tous vos Modèles. Chaîne 2 : piochez 1 carte.",
     effects=[BUFF_ALL(1, 0),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
               "then": [DRAW(1)]}])
spec("moe_model_aurore_moe_8x22b", name="Aurore-MoE 8x22B", type="model", cost=gpu(6),
     attack=6, health=7, rarity="rare",
     keywords=["riposte"], text="Riposte 2.", effects=[])

spec("moe_upgrade_routage_top_2", name="Routage top-2", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +1 ATQ et +2 VIE.", stat_bonus={"attack": 1, "health": 2})
spec("moe_upgrade_redistribution", name="Redistribution", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +3 VIE. Déploiement : +2 Bouclier.",
     stat_bonus={"attack": 0, "health": 3}, effects=[SHIELD(2)])
spec("moe_upgrade_charge_d_experts", name="Charge d'experts", type="upgrade", cost=gpu(2),
     rarity="common", text="Confère +3 ATQ.", stat_bonus={"attack": 3, "health": 0})
spec("moe_upgrade_consensus_pondere", name="Consensus pondéré", type="upgrade", cost=gpu(2),
     rarity="rare", keywords=["riposte"], text="Confère +2 ATQ, +1 VIE et Riposte 2.",
     stat_bonus={"attack": 2, "health": 1})

spec("moe_tactic_surcharge", name="Surcharge", type="tactic", cost=gpu(1),
     rarity="common", universal=True,
     text="+2 ATQ et +2 VIE à un Modèle allié.", effects=[BUFF_ONE(2, 2)])
spec("moe_tactic_recrutement", name="Recrutement", type="tactic", cost=gpu(2),
     rarity="common", universal=True,
     text="Invoquez 2 Quorum 32x2B (1/2). Chaîne 3 : un troisième Quorum 32x2B.",
     effects=[{"op": "summon", "card": "moe_model_quorum_32x2b", "count": 2},
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 3},
               "then": [{"op": "summon", "card": "moe_model_quorum_32x2b", "count": 1}]}])
spec("moe_tactic_fusion_d_experts", name="Fusion d'experts", type="tactic", cost=gpu(2),
     rarity="common",
     text="+2 ATQ à tous vos Modèles. Piochez 1 carte.",
     effects=[BUFF_ALL(2, 0), DRAW(1)])
spec("moe_tactic_balayage", name="Balayage", type="tactic", cost=gpu(2),
     rarity="common", universal=True,
     text="Infligez 3 dégâts aux Modèles ennemis et 2 à l'Opérateur.",
     effects=[AOE(3), DAMAGE(2, "operator")])
spec("moe_tactic_division", name="Division", type="tactic", cost=gpu(3),
     rarity="common", text="Invoquez 2 Essaim 8x1.5B (2/2).",
     effects=[{"op": "summon", "card": "moe_model_essaim_8x1_5b", "count": 2}])
spec("moe_tactic_tribune", name="Prise de parole", type="tactic", cost=gpu(3),
     rarity="rare", text="Piochez 3 cartes.", effects=[DRAW(3)])
spec("moe_tactic_expert_sacrifie", name="Expert sacrifié", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : détruisez un Modèle allié. Détruisez un Modèle ennemi. Piochez 1 carte.",
     effects=[
         {"op": "destroy", "target": "friendly_model", "cost": True},
         DESTROY_ENEMY, DRAW(1),
     ],
     sacrifice={"kind": "model"})
spec("moe_tactic_quorum_force", name="Quorum forcé", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : défaussez 2 cartes. Piochez 3 cartes. Gagnez 1 GPU et 2 Bouclier.",
     effects=[
         {"op": "discard", "amount": 2, "cost": True},
         DRAW(3),
         {"op": "resource", "resource": "gpu", "amount": 1},
         SHIELD(2),
     ],
     sacrifice={"kind": "discard", "amount": 2})

# ----- LATENT : Cache (21) --------------------------------------------------

spec("latent_model_lueur_4b", name="Lueur 4B", type="model", cost=gpu(1),
     attack=2, health=2, rarity="common", text="", effects=[])
spec("latent_model_embeddeur_3b", name="Embeddeur 3B", type="model", cost=gpu(1),
     attack=1, health=2, rarity="common",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("latent_model_songe_v3_12b", name="Songe v3 12B", type="model", cost=gpu(2),
     attack=2, health=3, rarity="common",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("latent_model_reveur_v2_3_8b", name="Rêveur v2.3 8B", type="model", cost=gpu(2),
     attack=2, health=4, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("latent_model_prisme_7b", name="Prisme 7B", type="model", cost=gpu(3),
     attack=3, health=4, rarity="common",
     text="Déploiement : +3 Bouclier.", effects=[SHIELD(3)])
spec("latent_model_trame_11b", name="Trame 11B", type="model", cost=gpu(3),
     attack=3, health=5, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("latent_model_compresseur_28b", name="Compresseur 28B", type="model", cost=gpu(4),
     attack=4, health=6, rarity="rare",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("latent_model_mirage_v1_3_13b", name="Mirage v1.3 13B", type="model", cost=gpu(4),
     attack=4, health=5, rarity="rare",
     text="Déploiement : étourdit un Modèle ennemi.", effects=[STUN])
spec("latent_model_nocturne_40b", name="Nocturne 40B", type="model", cost=gpu(5),
     attack=5, health=7, rarity="rare",
     text="Déploiement : +3 Bouclier.", effects=[SHIELD(3)])

spec("latent_upgrade_cache_latent", name="Cache latent", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +1 ATQ et +2 VIE.", stat_bonus={"attack": 1, "health": 2})
spec("latent_upgrade_compression_residuelle", name="Compression résiduelle", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +4 VIE.", stat_bonus={"attack": 0, "health": 4})
spec("latent_upgrade_lora_onirique", name="LoRA onirique", type="upgrade", cost=gpu(2),
     rarity="common", text="Confère +2 ATQ et +2 VIE.", stat_bonus={"attack": 2, "health": 2})
spec("latent_upgrade_brouillard_tisse", name="Brouillard tissé", type="upgrade", cost=gpu(2),
     rarity="rare", keywords=["riposte"], text="Confère +1 ATQ, +4 VIE et Riposte 2.",
     stat_bonus={"attack": 1, "health": 4})

spec("latent_tactic_projection", name="Projection", type="tactic", cost=gpu(1),
     rarity="common",
     text="Infligez 2 dégâts à un Modèle ennemi. Piochez 1 carte.",
     effects=[DAMAGE(2, "enemy_model"), DRAW(1)])
spec("latent_tactic_brouillard", name="Brouillard", type="tactic", cost=gpu(1),
     rarity="common", text="Étourdissez un Modèle ennemi.", effects=[STUN])
spec("latent_tactic_echange_latent", name="Échange latent", type="tactic", cost=gpu(2),
     rarity="common", text="Piochez 2 cartes. Gagnez 2 Bouclier.",
     effects=[DRAW(2), SHIELD(2)])
spec("latent_tactic_decodage", name="Décodage", type="tactic", cost=gpu(2),
     rarity="common", text="Infligez 6 dégâts à un Modèle ennemi.",
     effects=[DAMAGE(6, "enemy_model")])
spec("latent_tactic_songe_amer", name="Songe amer", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : perdez 5 Intégrité. Piochez 3 cartes. Gagnez 4 Bouclier.",
     effects=[HP_COST(5), DRAW(3), SHIELD(4)],
     sacrifice={"kind": "hp", "amount": 5})
spec("latent_tactic_compression_fatale", name="Compression fatale", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Sacrifice : perdez 2 GPU. Infligez 6 dégâts aux Modèles ennemis et 3 à l'Opérateur.",
     effects=[
         {"op": "resource", "resource": "gpu", "amount": -2, "cost": True},
         AOE(6), DAMAGE(3, "operator"),
     ],
     sacrifice={"kind": "gpu", "amount": 2})
spec("latent_tactic_purge", name="Purge", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Détruisez un Modèle ennemi et infligez 2 dégâts à l'Opérateur.",
     effects=[DESTROY_ENEMY, DAMAGE(2, "operator")])
spec("latent_tactic_reve_lucide", name="Rêve lucide", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Étourdissez tous les Modèles ennemis. Piochez 2 cartes.",
     effects=[{"op": "stun", "target": "all_enemy_models"}, DRAW(2)])

# ----- GOFAI : Arbre de décision (22) ----------------------------------------

spec("gofai_model_index_2b", name="Index 2B", type="model", cost=gpu(1),
     attack=1, health=2, rarity="common", legacy="sonde",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)])
spec("gofai_model_heuristique_3b", name="Heuristique 3B", type="model", cost=gpu(1),
     attack=2, health=2, rarity="common",
     text="Déploiement : +2 Bouclier.", effects=[SHIELD(2)])
spec("gofai_model_symbolique_v1_0_2b", name="Symbolique v1.0 2B", type="model", cost=gpu(2),
     attack=2, health=3, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("gofai_model_arbre_pi_13b", name="Arbre-π 13B", type="model", cost=gpu(2),
     attack=2, health=4, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("gofai_model_base_0_5b", name="Base 0.5B", type="model", cost=gpu(3),
     attack=3, health=3, rarity="common",
     text="Déploiement : étourdit un Modèle ennemi.", effects=[STUN])
spec("gofai_model_sentinelle_3b", name="Sentinelle 3B", type="model", cost=gpu(3),
     attack=3, health=4, rarity="common",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("gofai_model_automate_11b", name="Automate 11B", type="model", cost=gpu(3),
     attack=2, health=5, rarity="common",
     text="Déploiement : 2 dégâts aux Modèles ennemis.", effects=[AOE(2)])
spec("gofai_model_rempart_d_archive_65b", name="Rempart d'archive 65B", type="model", cost=gpu(4),
     attack=4, health=8, rarity="rare",
     keywords=["riposte"], text="Riposte 2.", effects=[])
spec("gofai_model_verificateur_18b", name="Vérificateur 18B", type="model", cost=gpu(4),
     attack=5, health=5, rarity="rare", text="", effects=[])
spec("gofai_model_theoreme_31b", name="Théorème 31B", type="model", cost=gpu(5),
     attack=6, health=6, rarity="rare", text="", effects=[])

spec("gofai_upgrade_fine_tuning_d_archive", name="Fine-tuning d'archive", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +2 ATQ.", stat_bonus={"attack": 2, "health": 0})
spec("gofai_upgrade_protocole_statique", name="Protocole statique", type="upgrade", cost=gpu(1),
     rarity="common", keywords=["riposte"], text="Confère +3 VIE et Riposte 2.",
     stat_bonus={"attack": 0, "health": 3},
     legacy="gofai_upgrade_garde_statique")
spec("gofai_upgrade_guardrail", name="Guardrail", type="upgrade", cost=gpu(2),
     rarity="rare", keywords=["riposte"], text="Confère +1 ATQ, +3 VIE et Riposte 2.",
     stat_bonus={"attack": 1, "health": 3}, universal=True)
spec("gofai_upgrade_preuve_formelle", name="Preuve formelle", type="upgrade", cost=gpu(2),
     rarity="rare", text="Confère +3 ATQ.", stat_bonus={"attack": 3, "health": 0})

spec("gofai_tactic_plan", name="Plan", type="tactic", cost=gpu(1),
     rarity="common", text="Piochez 1 carte. Gagnez 2 Bouclier.",
     effects=[DRAW(1), SHIELD(2)])
spec("gofai_tactic_contradiction", name="Contradiction", type="tactic", cost=gpu(1),
     rarity="common",
     text="Annulez la dernière carte du plan adverse. Gagnez 2 Bouclier.",
     effects=[{"op": "cancel_enemy_plan", "amount": 1}, SHIELD(2)])
spec("gofai_tactic_recusation", name="Récusation", type="tactic", cost=gpu(2),
     rarity="common",
     text="Infligez 4 dégâts à un Modèle ennemi et 4 à l'Opérateur.",
     effects=[DAMAGE(4, "enemy_model"), DAMAGE(4, "operator")])
spec("gofai_tactic_minimax", name="Minimax", type="tactic", cost=gpu(2),
     rarity="rare", text="Détruisez un Modèle ennemi.", effects=[DESTROY_ENEMY])
spec("gofai_tactic_preuve_par_l_absurde", name="Preuve par l'absurde", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : détruisez un Modèle allié. Détruisez un Modèle ennemi. Piochez 2 cartes.",
     effects=[
         {"op": "destroy", "target": "friendly_model", "cost": True},
         DESTROY_ENEMY, DRAW(2),
     ],
     sacrifice={"kind": "model"})
spec("gofai_tactic_purge_d_archive", name="Purge d'archive", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Sacrifice : -6 Intégrité max. Détruisez un Modèle ennemi. Infligez 4 dégâts aux Modèles ennemis.",
     effects=[
         {"op": "max_hp", "amount": 6, "cost": True},
         DESTROY_ENEMY, AOE(4),
     ],
     sacrifice={"kind": "max_hp", "amount": 6})
spec("gofai_tactic_contre_exemple", name="Contre-exemple", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Étourdissez tous les Modèles ennemis. Gagnez 3 Bouclier. Piochez 2 cartes.",
     effects=[{"op": "stun", "target": "all_enemy_models"}, SHIELD(3), DRAW(2)])

# ---------------------------------------------------------------------------


# ---------------------------------------------------------------------------
# Signatures d'archétype (2026) : Fondation, Chaîne, Évolution, Jet.
# 32 nouvelles cartes, courbe SP respectée, textes audités par le checker.
# ---------------------------------------------------------------------------

# ----- DENSE · Fondation : la masse qui s'installe --------------------------

spec("dense_model_contrefort_9b", name="Contrefort 9B", type="model", cost=gpu(1),
     attack=1, health=4, rarity="common", growth={"attack": 0, "health": 1},
     text="Au début de chacun de vos tours, ce Modèle gagne +1 VIE.", effects=[],
     image_brief="Un mur de cuivre bas et épais, renforcé de taquets de laiton. Objet, lumière d'atelier, fond sombre.")
spec("dense_model_colosse_70b", name="Colosse 70B", type="model", cost=gpu(4),
     attack=6, health=5, rarity="common",
     text="Déploiement : Fondation : gagne +2 ATQ si vous avez au moins 3 Modèles en jeu.",
     effects=[{"op": "if", "condition": {"kind": "own_models_at_least", "value": 3},
               "then": [{"op": "buff", "attack": 2, "health": 0}]}],
     image_brief="Un cube de calcul colossal retenu par des câbles d'acier, encore au sol, poussière en suspension. Plan large, échelle écrasante.")
spec("dense_model_fournaise_45b", name="Fournaise 45B", type="model", cost=gpu(3),
     attack=3, health=3, rarity="common",
     text="Déploiement : 3 dégâts aux Modèles ennemis si vous avez perdu au moins 8 PV, sinon 1.",
     effects=[{"op": "if", "condition": {"kind": "hp_lost_at_least", "value": 8},
               "then": [{"op": "damage_all_enemy_models", "amount": 3}],
               "else": [{"op": "damage_all_enemy_models", "amount": 1}]}],
     image_brief="Un bloc de calcul fendu, du métal en fusion coulant de la fissure sur une grille de laiton. Gros plan, chaleur.")
spec("dense_model_mastodonte_120b", name="Mastodonte 120B", type="model", cost=gpu(5),
     attack=5, health=8, rarity="rare", growth={"attack": 1, "health": 1},
     text="Au début de chacun de vos tours, ce Modèle gagne +1 ATQ et +1 VIE.", effects=[],
     image_brief="Un mastodonte de serveurs avançant sur des rails, câbles traînant au sol. Plan large contre-jour, poids visible.")
spec("dense_tactic_assise", name="Assise", type="tactic", cost=gpu(2),
     rarity="common",
     text="Fondation : +2 ATQ et +2 VIE à tous vos Modèles si vous avez au moins 3 Modèles en jeu, sinon +1 VIE à tous vos Modèles.",
     effects=[{"op": "if", "condition": {"kind": "own_models_at_least", "value": 3},
               "then": [{"op": "buff", "attack": 2, "health": 2, "target": "all_friendly_models"}],
               "else": [{"op": "buff", "attack": 0, "health": 1, "target": "all_friendly_models"}]}],
     image_brief="Des fondations de laiton coulées autour de trois cubes de calcul alignés. Vue rasante, stabilité.")
spec("dense_tactic_poids_du_passe", name="Poids du passé", type="tactic", cost=gpu(1),
     rarity="common",
     text="Infligez 5 dégâts à l'Opérateur si vous avez perdu au moins 10 PV, sinon 2.",
     effects=[{"op": "if", "condition": {"kind": "hp_lost_at_least", "value": 10},
               "then": [{"op": "damage", "amount": 5, "target": "operator"}],
               "else": [{"op": "damage", "amount": 2, "target": "operator"}]}],
     image_brief="Un boulet de laiton relié à une chaîne, posé sur un dossier d'audit fermé. Objet, silence lourd.")
spec("dense_tactic_dette", name="Dette", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Sacrifice : perdez 6 Intégrité. Fondation : infligez 8 dégâts à l'Opérateur si vous avez au moins 3 Modèles en jeu, sinon 5.",
     effects=[HP_COST(6),
              {"op": "if", "condition": {"kind": "own_models_at_least", "value": 3},
               "then": [{"op": "damage", "amount": 8, "target": "operator"}],
               "else": [{"op": "damage", "amount": 5, "target": "operator"}]}],
     sacrifice={"kind": "hp", "amount": 6},
     image_brief="Un registre de dettes ouvert, une main de laiton y apposant un cachet rouge. Gros plan, dette.")
spec("dense_tactic_gravitation", name="Gravitation", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Fondation : soignez 4 PV et gagnez 8 Bouclier si vous avez au moins 3 Modèles en jeu, sinon gagnez 3 Bouclier.",
     effects=[{"op": "if", "condition": {"kind": "own_models_at_least", "value": 3},
               "then": [{"op": "heal", "amount": 4, "target": "player"},
                        {"op": "shield", "amount": 8}],
               "else": [{"op": "shield", "amount": 3}]}],
     image_brief="Trois cubes de calcul suspendus dans une cage de laiton, l'un des trois plus bas que les autres. Objet, attraction.")

# ----- MoE · Chaîne : la cascade ---------------------------------------------

spec("moe_model_relay_8x1b", name="Relais 8x1B", type="model", cost=gpu(1),
     attack=2, health=2, rarity="common",
     text="Chaîne 2 : piochez 1 carte.",
     effects=[{"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
              "then": [DRAW(1)]}],
     image_brief="Un relais de laiton tendu entre deux poteaux, un signal magenta le parcourant. Plan large, transmission.")
spec("moe_model_aiguilleur_16x2b", name="Aiguilleur 16x2B", type="model", cost=gpu(2),
     attack=3, health=2, rarity="common",
     text="Chaîne 3 : +2 ATQ à tous vos Modèles.",
     effects=[{"op": "if", "condition": {"kind": "chain_at_least", "value": 3},
              "then": [BUFF_ALL(2, 0)]}],
     image_brief="Une aiguille de laiton pointant vers trois voies, une lumière magenta sur la troisième. Objet, direction.")
spec("moe_tactic_enchaine", name="Enchaîné", type="tactic", cost=gpu(1),
     rarity="common",
     text="Gagnez 2 Bouclier. Chaîne 2 : piochez 1 carte.",
     effects=[SHIELD(2),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
               "then": [DRAW(1)]}],
     image_brief="Deux maillons de laiton imbriqués, un fil magenta passant dans chaque. Objet, fond noir.")
spec("moe_tactic_ballotage", name="Ballotage", type="tactic", cost=gpu(2),
     rarity="common",
     text="Infligez 4 dégâts à l'Opérateur. Chaîne 2 : piochez 1 carte.",
     effects=[DAMAGE(4, "operator"),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
               "then": [DRAW(1)]}],
     image_brief="Un chariot de laiton oscillant entre deux rails, des mains de calcul le tenant. Scène, indécision.")
spec("moe_tactic_vague_experte", name="Vague experte", type="tactic", cost=gpu(2),
     rarity="common",
     text="Infligez 3 dégâts aux Modèles ennemis. Chaîne 3 : +1 ATQ à tous vos Modèles.",
     effects=[AOE(3),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 3},
               "then": [BUFF_ALL(1, 0)]}],
     image_brief="Trois vagues de lumière magenta se suivant de près, chacune plus haute. Plan large, cadence.")
spec("moe_tactic_cascade", name="Cascade", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Piochez 3 cartes. Chaîne 3 : +2 ATQ à tous vos Modèles.",
     effects=[DRAW(3),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 3},
               "then": [BUFF_ALL(2, 0)]}],
     image_brief="Un escalier de laiton dont chaque marche déborde de lumière magente vers la suivante. Vue en coupe, écoulement.")
spec("moe_upgrade_chainon", name="Maillon", type="upgrade", cost=gpu(1),
     rarity="common",
     text="Confère +1 ATQ et +1 VIE. Chaîne 2 : piochez 1 carte.",
     stat_bonus={"attack": 1, "health": 1},
     effects=[{"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
              "then": [DRAW(1)]}],
     image_brief="Un maillon de laiton isolé sur fond noir, sa surface réfléchissant la lumière magenta. Objet, éclat.")
spec("moe_model_chorale_32x4b", name="Chorale 32x4B", type="model", cost=gpu(4),
     attack=4, health=5, rarity="rare",
     text="Chaîne 2 : piochez 1 carte. Chaîne 3 : +1 ATQ à tous vos Modèles.",
     effects=[{"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
              "then": [DRAW(1)]},
             {"op": "if", "condition": {"kind": "chain_at_least", "value": 3},
              "then": [BUFF_ALL(1, 0)]}],
     image_brief="Trente-deux masques de laiton en gradins, seuls quelques-uns éclairés de magenta. Plan large, chorégraphie.")

# ----- Latent · Évolution : la mue --------------------------------------------

spec("latent_tactic_evolution_ciblee", name="Évolution ciblée", type="tactic", cost=gpu(2),
     rarity="common",
     text="Évolution : un Modèle allié gagne +3 ATQ et +3 VIE et peut attaquer immédiatement.",
     effects=[{"op": "evolve", "attack": 3, "health": 3, "target": "friendly_model"}],
     image_brief="Un cocon de verre cyan fendu, une silhouette de calcul plus nette à l'intérieur. Gros plan, mue.")
spec("latent_tactic_incubation", name="Incubation", type="tactic", cost=gpu(1),
     rarity="common",
     text="Évolution : perdez 1 GPU. Un Modèle allié gagne +1 ATQ et +1 VIE et peut attaquer immédiatement.",
     effects=[{"op": "evolve", "gpu": 1, "attack": 1, "health": 1, "target": "friendly_model", "cost": True}],
     sacrifice={"kind": "gpu", "amount": 1},
     image_brief="Une plaque chauffante de laiton sous un cocon de verre, la température visible en cyan. Objet, patience.")
spec("latent_tactic_metamorphose", name="Métamorphose", type="tactic", cost=gpu(4),
     rarity="rare",
     text="Évolution : perdez 3 GPU. Un Modèle allié gagne +4 ATQ et +3 VIE et peut attaquer immédiatement.",
     effects=[{"op": "evolve", "gpu": 3, "attack": 4, "health": 3, "target": "friendly_model", "cost": True}],
     sacrifice={"kind": "gpu", "amount": 3},
     image_brief="Une chrysalide de verre cyan se reformant autour d'un cube de calcul plus grand. Gros plan, renaissance.")
spec("latent_tactic_fusion_latente", name="Fusion latente", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Détruisez un Modèle allié. Votre Modèle restant avec le plus d'ATQ gagne son ATQ et sa VIE.",
     effects=[{"op": "merge", "target": "friendly_model"}],
     image_brief="Deux blocs de verre cyan s'interpénétrant, la frontière entre eux en train de disparaître. Objet, fusion.")
spec("latent_model_chrysalide_2b", name="Chrysalide 2B", type="model", cost=gpu(1),
     attack=0, health=3, rarity="common", hatch={"attack": 2, "health": 3},
     text="Au début de votre prochain tour, ce Modèle gagne +2 ATQ et +3 VIE.", effects=[],
     image_brief="Un cocon de verre cyan posé sur une étagère de laiton, une lueur intérieure faible. Objet, attente.")
spec("latent_model_cocoon_14b", name="Cocon 14B", type="model", cost=gpu(3),
     attack=1, health=5, rarity="common", hatch={"attack": 4, "health": 4},
     text="Au début de votre prochain tour, ce Modèle gagne +4 ATQ et +4 VIE.", effects=[],
     image_brief="Un cocon plus large, suspendu à des câbles, des veines cyan parcourant sa surface. Objet, maturité.")
spec("latent_model_reve_eveille_28b", name="Rêve éveillé 28B", type="model", cost=gpu(5),
     attack=5, health=5, rarity="rare", hatch={"attack": 3, "health": 5},
     text="Au début de votre prochain tour, ce Modèle gagne +3 ATQ et +5 VIE.", effects=[],
     image_brief="Une figure de calcul ouvrant les yeux au centre d'un nuage cyan, le rêve encore visible autour. Portrait, éveil.")
spec("latent_upgrade_mue", name="Mue", type="upgrade", cost=gpu(2),
     rarity="common",
     text="Confère +2 ATQ et +2 VIE. Le Modèle peut attaquer immédiatement.",
     stat_bonus={"attack": 2, "health": 2},
     effects=[{"op": "evolve", "attack": 0, "health": 0}],
     image_brief="Une peau de verre vide, encore bleutée, posée à côté d'un cube de calcul neuf. Objet, métamorphose.")

# ----- GOFAI · Jet : le hasard pesé -------------------------------------------

spec("gofai_tactic_estimation", name="Estimation", type="tactic", cost=gpu(1),
     rarity="common",
     text="Jet 1-4 : 1 à 4 dégâts à l'Opérateur.",
     effects=[{"op": "roll", "min": 1, "max": 4, "target": "operator"}],
     image_brief="Un dé de laiton à six faces, le 4 en haut, un compte-regard ambre le fixant. Objet, incertitude.")
spec("gofai_tactic_echantillonnage", name="Échantillonnage", type="tactic", cost=gpu(2),
     rarity="common",
     text="Jet 2-6 : 2 à 6 dégâts à un Modèle ennemi.",
     effects=[{"op": "roll", "min": 2, "max": 6, "target": "enemy_model"}],
     image_brief="Six fiches ambre étalées en éventail, deux d'entre elles marquées d'un cachet. Gros plan, mesure.")
spec("gofai_tactic_grand_nombre", name="Grand nombre", type="tactic", cost=gpu(3),
     rarity="common",
     text="Jet 3-8 : 3 à 8 dégâts à l'Opérateur. Gagnez 3 Bouclier.",
     effects=[{"op": "roll", "min": 3, "max": 8, "target": "operator"},
              SHIELD(3)],
     image_brief="Une table couverte de dés de laiton, tous montrant des faces différentes. Plan large, hasard pesé.")
spec("gofai_tactic_intervalle", name="Intervalle", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Jet 2-5 : 2 à 5 dégâts à l'Opérateur. Piochez 1 carte.",
     effects=[{"op": "roll", "min": 2, "max": 5, "target": "operator"},
              DRAW(1)],
     image_brief="Deux butées de laiton entre lesquelles une bille rebondit, la bille se rapprochant de la butée haute. Objet, bornes.")
spec("gofai_tactic_hypothese_nulle", name="Hypothèse nulle", type="tactic", cost=gpu(1),
     rarity="common",
     text="Si la carte du dessus de votre pioche est une carte GOFAI : infligez 4 dégâts à l'Opérateur. Sinon : gagnez 4 Bouclier.",
     effects=[{"op": "if", "condition": {"kind": "top_card_family_is", "family": "gofai"},
               "then": [DAMAGE(4, "operator")],
               "else": [SHIELD(4)]}],
     image_brief="Un plateau de balance vide face à un plateau portant une fiche ambre. Objet, vérification.")
spec("gofai_tactic_preuve_a_priori", name="Preuve a priori", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Si la carte du dessus de votre pioche est une carte GOFAI : piochez 2 cartes et gagnez 4 Bouclier. Sinon : piochez 1 carte et gagnez 2 Bouclier.",
     effects=[{"op": "if", "condition": {"kind": "top_card_family_is", "family": "gofai"},
               "then": [DRAW(2), SHIELD(4)],
               "else": [DRAW(1), SHIELD(2)]}],
     image_brief="Un dossier ouvert dont la première page est déjà rédigée, la suivante encore blanche. Gros plan, présomption.")
spec("gofai_model_alea_8b", name="Aléa 8B", type="model", cost=gpu(3),
     attack=3, health=3, rarity="common",
     text="Déploiement : Jet 1-4 : 1 à 4 dégâts à l'Opérateur.",
     effects=[{"op": "roll", "min": 1, "max": 4, "target": "operator"}],
     image_brief="Un cube de calcul dont les faces affichent des nombres différents, une face ambre allumée. Objet, variabilité.")
spec("gofai_upgrade_borne_sup", name="Borne sup", type="upgrade", cost=gpu(2),
     rarity="common",
     text="Confère +1 ATQ et +2 VIE. Déploiement : Jet 1-3 : 1 à 3 dégâts à l'Opérateur.",
     stat_bonus={"attack": 1, "health": 2},
     effects=[{"op": "roll", "min": 1, "max": 3, "target": "operator"}],
     image_brief="Une réglette de laiton bloquée à sa valeur maximale, l'index ambre collé au butoir. Objet, plafond.")

# ----- DENSE : extension (rôles manquants) ----------------------------------

spec("dense_model_socle_2b", name="Socle 2B", type="model", cost=gpu(1),
     attack=1, health=4, rarity="common",
     text="", effects=[],
     image_brief="Un socle de laiton massif sous un petit cube de calcul, boulons apparents. Objet, gros plan, lumière ambre rasante.")
spec("dense_model_enclume_18b", name="Enclume 18B", type="model", cost=gpu(4),
     attack=4, health=6, rarity="rare", keywords=["riposte"],
     text="Riposte 2.", effects=[],
     image_brief="Une enclume de serveur sur laquelle reposent trois cubes de calcul incandescents. Atelier sombre, étincelles.")
spec("dense_model_athanor_300b", name="Athanor 300B", type="model", cost=gpu(5),
     attack=6, health=6, rarity="rare",
     text="Déploiement : 2 dégâts à un Modèle ennemi.",
     effects=[DAMAGE(2, "enemy_model")],
     image_brief="Un alambic monumental de laiton, ses anneaux superposés distillant une lumière ambre. Plan large, vapeur dorée.")
spec("dense_model_ouragan_140b", name="Ouragan 140B", type="model", cost=gpu(6),
     attack=8, health=7, rarity="rare", text="", effects=[],
     image_brief="Une colonne de serveurs en rotation, entourée d'un vortex de câbles et de poussière. Contre-jour, violence contenue.")
spec("dense_upgrade_sous_couche", name="Sous-couche renforcée", type="upgrade", cost=gpu(1),
     rarity="common", text="Confère +3 VIE.", stat_bonus={"attack": 0, "health": 3},
     image_brief="Une plaque de laiton glissée sous un cube de calcul, rivets frais. Gros plan technique, fond noir.")
spec("dense_upgrade_perceptron", name="Perceptron dense", type="upgrade", cost=gpu(2),
     rarity="rare",
     text="Confère +1 ATQ et +1 VIE. Déploiement : 2 dégâts à un Modèle ennemi.",
     effects=[DAMAGE(2, "enemy_model")],
     stat_bonus={"attack": 1, "health": 1},
     image_brief="Un faisceau de projecteurs ambre convergeant sur un cube de calcul, les autres dans l'ombre. Objet, contraste net.")
spec("dense_tactic_overclock", name="Overclock", type="tactic", cost=gpu(1),
     rarity="common", universal=True, text="Gagnez 2 GPU.",
     effects=[{"op": "resource", "resource": "gpu", "amount": 2}],
     image_brief="Un compteur de laiton dans le rouge, aiguille tremblante, étincelles autour d'un cube de calcul. Gros plan, chaleur.")
spec("dense_tactic_avalanche", name="Avalanche", type="tactic", cost=gpu(3),
     rarity="rare",
     text="Infligez 3 dégâts à un Modèle ennemi et 3 à l'Opérateur.",
     effects=[DAMAGE(3, "enemy_model"), DAMAGE(3, "operator")],
     image_brief="Une paroi de serveurs cédant, des cubes de calcul dévalant une pente de basalte. Plan large, poussière ocre.")

# ----- MoE : extension ------------------------------------------------------

spec("moe_model_grappe_16x1b", name="Grappe 16x1B", type="model", cost=gpu(1),
     attack=1, health=1, rarity="common",
     text="Déploiement : invoque un Essaim 8x1.5B (2/2).",
     effects=[{"op": "summon", "card": "moe_model_essaim_8x1_5b", "count": 1}],
     image_brief="Une grappe de seize billes magenta reliées par des fils ténus, oscillant au-dessus d'un socle. Objet, fond violet.")
spec("moe_model_routage_64x2b", name="Routage 64x2B", type="model", cost=gpu(2),
     attack=2, health=2, rarity="common",
     text="Déploiement : +1 ATQ à tous vos Modèles.", effects=[BUFF_ALL(1, 0)],
     image_brief="Un aiguillage de laiton à deux voies lumineuses, des cubes passant de l'une à l'autre. Objet, fond noir.")
spec("moe_model_senat_40x2b", name="Sénat 40x2B", type="model", cost=gpu(3),
     attack=3, health=3, rarity="common",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)],
     image_brief="Quarante masques minuscules en hémicycle, une estrade vide au centre éclairée de magenta. Plan large, solennité étrange.")
spec("moe_model_sentinelle_12x8b", name="Sentinelle 12x8B", type="model", cost=gpu(4),
     attack=4, health=6, rarity="rare", keywords=["riposte"],
     text="Riposte 2.", effects=[],
     image_brief="Une arche gardée par douze cubes de calcul en prière, un portail magenta au centre. Plan large, forteresse.")
spec("moe_model_amalgame_8x40b", name="Amalgame 8x40B", type="model", cost=gpu(6),
     attack=7, health=7, rarity="rare",
     text="Déploiement : +1 ATQ à tous vos Modèles.", effects=[BUFF_ALL(1, 0)],
     image_brief="Huit masques fondus en une seule sphère striée de magenta, suspendue au-dessus de la baie. Plan très large, mythique.")
spec("moe_tactic_sondage", name="Sondage", type="tactic", cost=gpu(1),
     rarity="common",
     text="Piochez 1 carte si vous avez au moins deux Modèles, sinon 2 Bouclier.",
     effects=[
         {"op": "if", "condition": {"kind": "own_models_at_least", "value": 2},
          "then": [DRAW(1)], "else": [SHIELD(2)]},
     ],
     image_brief="Une urne de laiton transparente où tombent des fiches lumineuses, moitié pleines, moitié vides. Objet, fond sombre.")
spec("moe_tactic_vote", name="Vote", type="tactic", cost=gpu(3),
     rarity="rare",
     text="+1 ATQ et +1 VIE à tous vos Modèles. Piochez 1 carte. Chaîne 2 : gagnez 3 Bouclier.",
     effects=[BUFF_ALL(1, 1), DRAW(1),
              {"op": "if", "condition": {"kind": "chain_at_least", "value": 2},
               "then": [SHIELD(3)]}],
     image_brief="Des mains de calcul levées autour d'une table ronde, chaque main portant un badge magenta. Plan large, communion.")
spec("moe_upgrade_routage_recursif", name="Routage récursif", type="upgrade", cost=gpu(2),
     rarity="rare",
     text="Confère +1 ATQ et +1 VIE. Déploiement : piochez 1 carte.",
     effects=[DRAW(1)],
     stat_bonus={"attack": 1, "health": 1},
     image_brief="Un nœud de câbles magenta se repliant sur lui-même en spirale, chaque boucle plus petite. Objet, mouvement.")

# ----- LATENT : extension ----------------------------------------------------

spec("latent_model_voile_2b", name="Voile 2B", type="model", cost=gpu(1),
     attack=1, health=3, rarity="common",
     text="Déploiement : +2 Bouclier.", effects=[SHIELD(2)],
     image_brief="Un voile de verre dépoli derrière lequel veille une sphère cyan, plis translucides. Objet, froideur douce.")
spec("latent_model_brouillard_24b", name="Brouillard 24B", type="model", cost=gpu(2),
     attack=3, health=2, rarity="common", text="", effects=[],
     image_brief="Une silhouette de calcul se dissolvant en brume cyan, les bords indécis, un œil de lumière au centre. Portrait, flou voulu.")
spec("latent_model_spirale_12b", name="Spirale 12B", type="model", cost=gpu(3),
     attack=3, health=4, rarity="common",
     text="Déploiement : étourdit un Modèle ennemi.", effects=[STUN],
     image_brief="Une spirale de verre cyan tournant lentement, entraînant des éclats de calcul dans son sillage. Objet, hypnotique.")
spec("latent_model_requiem_60b", name="Requiem 60B", type="model", cost=gpu(5),
     attack=5, health=7, rarity="rare",
     text="Déploiement : étourdit un Modèle ennemi.", effects=[STUN],
     image_brief="Un clocher de verre penché sur une mer de brume cyan, sa cloche muette projetant des ondes visibles. Plan large, recueillement.")
spec("latent_tactic_memoire_flash", name="Mémoire flash", type="tactic", cost=gpu(1),
     rarity="common",
     text="Piochez 1 carte. Gagnez 3 Bouclier.",
     effects=[DRAW(1), SHIELD(3)],
     image_brief="Un éclair cyan figé au-dessus d'un bureau de calcul, des fiches suspendues dans la lumière. Gros plan, instantané.")
spec("latent_tactic_recouvrement", name="Recouvrement", type="tactic", cost=gpu(2),
     rarity="common", text="Gagnez 8 Bouclier.", effects=[SHIELD(8)],
     image_brief="Une chape de verre bleu recouvrant entièrement un cube de calcul, la lumière filtrant à travers. Objet, silence.")
spec("latent_tactic_etouffement", name="Étouffement", type="tactic", cost=gpu(2),
     rarity="rare",
     text="Étourdissez un Modèle ennemi. Gagnez 4 Bouclier.",
     effects=[STUN, SHIELD(4)],
     image_brief="Deux mains de verre refermées sur une flamme cyan, la lumière s'éteignant entre les doigts. Gros plan, étouffement.")
spec("latent_upgrade_gardien_de_brume", name="Gardien de brume", type="upgrade", cost=gpu(2),
     rarity="rare", keywords=["riposte"], text="Confère +1 ATQ, +3 VIE et Riposte 2.",
     stat_bonus={"attack": 1, "health": 3},
     image_brief="Une silhouette de laiton se dessinant dans la brume cyan, lanterne éteinte à la main. Portrait, attente.")

# ----- GOFAI : extension -----------------------------------------------------

spec("gofai_model_cout_borne_3b", name="Coût borné 3B", type="model", cost=gpu(1),
     attack=3, health=1, rarity="common", text="", effects=[],
     image_brief="Un cube de calcul ceint d'un corset de laiton gravé de limites, LED ambre frémissante. Objet, fond noir.")
spec("gofai_model_axiome_9b", name="Axiome 9B", type="model", cost=gpu(2),
     attack=3, health=3, rarity="common", text="", effects=[],
     image_brief="Une dalle de laiton portant trois axiomes gravés, un cube de calcul posé dessus comme un poids. Objet, sobriété.")
spec("gofai_model_poids_morts_14b", name="Poids morts 14B", type="model", cost=gpu(3),
     attack=4, health=4, rarity="common", text="", effects=[],
     image_brief="Une charge de cubes de calcul sanglée à un treuil de laiton, les câbles tendus au maximum. Scène industrielle, effort.")
spec("gofai_model_ordonnanceur_21b", name="Ordonnanceur 21B", type="model", cost=gpu(4),
     attack=4, health=6, rarity="rare",
     text="Déploiement : piochez 1 carte.", effects=[DRAW(1)],
     image_brief="Un pupitre de laiton où vingt et une fiches s'ordonnent seules en éventail, une main invisible les rangeant. Objet, ordre.")
spec("gofai_model_conjecture_48b", name="Conjecture 48B", type="model", cost=gpu(5),
     attack=5, health=7, rarity="rare", keywords=["riposte"],
     text="Riposte 2.", effects=[],
     image_brief="Une arche de laiton inachevée, son sommet en pointillés de lumière, un cube de calcul la franchissant. Plan large, promesse.")
spec("gofai_tactic_bifurcation", name="Bifurcation", type="tactic", cost=gpu(1),
     rarity="common", tree="bifurcation",
     text="Choisissez : piochez 1 carte OU gagnez 4 Bouclier, puis un second choix.",
     effects=[],
     image_brief="Un arbre de laiton à deux branches, l'une portant une fiche, l'autre un bouclier de verre. Objet, décision.")
spec("gofai_tactic_coup_davance", name="Coup d'avance", type="tactic", cost=gpu(2),
     rarity="common",
     text="Jet 2-4 : 2 à 4 dégâts à l'Opérateur. Piochez 1 carte.",
     effects=[{"op": "roll", "min": 2, "max": 4, "target": "operator"}, DRAW(1)],
     image_brief="Un pion de laiton déjà avancé de trois cases sur une grille de calcul, les autres pions à l'arrêt. Gros plan, avance.")
spec("gofai_tactic_contre_audit", name="Contre-audit", type="tactic", cost=gpu(2),
     rarity="rare", tree="contre_audit",
     text="Choisissez : infligez 4 dégâts à l'Opérateur OU gagnez 8 Bouclier, puis un second choix.",
     effects=[],
     image_brief="Un tampon de laiton frappant un dossier inversé, la marque laissant une trace ambre sur le bois. Gros plan, ironie.")

spec("gofai_tactic_dilemme", name="Dilemme", type="tactic", cost=gpu(2),
     rarity="common", tree="dilemme",
     text="Choisissez : infligez 3 dégâts à l'Opérateur OU piochez 1 carte et gagnez 2 Bouclier, puis un second choix.",
     effects=[],
     image_brief="Une balance de laiton en équilibre parfait, chaque plateau portant une fiche ambre. Objet, fond noir, tension.")

spec("gofai_tactic_dualite", name="Dualité", type="tactic", cost=gpu(3),
     rarity="rare", tree="dualite",
     text="Choisissez : infligez 2 dégâts aux Modèles ennemis OU soignez 6 PV, puis un second choix.",
     effects=[],
     image_brief="Une pièce de laiton posée sur la tranche, une face gravée d'une flamme, l'autre d'un bandeau. Gros plan, équilibre instable.")

# Un arbre préfabriqué par carte : dix arbres écrits, jamais générés.
spec("gofai_tactic_filtrage", name="Filtrage", type="tactic", cost=gpu(1),
     rarity="common", tree="filtrage",
     text="Choisissez : piochez 2 cartes OU gagnez 8 Bouclier, puis un second choix.",
     effects=[],
     image_brief="Une grille de fiches ambre dont certaines cases se vident, les autres se verrouillent. Objet, contraste net.")
spec("gofai_tactic_desaccord", name="Désaccord", type="tactic", cost=gpu(2),
     rarity="common", tree="desaccord",
     text="Choisissez : infligez 4 dégâts à l'Opérateur OU soignez 4 PV, puis un second choix.",
     effects=[],
     image_brief="Deux tampons de laiton opposés, l'un frappant un dossier, l'autre le refermant. Gros plan, tension.")
spec("gofai_tactic_precedent", name="Précédent", type="tactic", cost=gpu(2),
     rarity="common", tree="precedent",
     text="Choisissez : piochez 1 carte et gagnez 2 Bouclier OU infligez 3 dégâts à l'Opérateur, puis un second choix.",
     effects=[],
     image_brief="Une chaîne de fiches ambre se répondant de proche en proche, un cachet au bout. Objet, fond noir.")
spec("gofai_tactic_restriction", name="Restriction", type="tactic", cost=gpu(3),
     rarity="rare", tree="restriction",
     text="Choisissez : étourdissez tous les Modèles ennemis et infligez 2 dégâts OU infligez 5 dégâts à l'Opérateur, puis un second choix.",
     effects=[],
     image_brief="Un cerclage de laiton resserré autour d'un cube de calcul, les câbles extérieurs coupés. Objet, fond noir.")
spec("gofai_tactic_reparation", name="Réparation", type="tactic", cost=gpu(2),
     rarity="common", tree="reparation",
     text="Choisissez : soignez 6 PV OU infligez 6 dégâts à l'Opérateur, puis un second choix.",
     effects=[],
     image_brief="Une plaque de laiton ressoudée sur un cube de calcul, la soudure encore jaune. Gros plan, atelier.")
spec("gofai_tactic_arbitrage_final", name="Arbitrage final", type="tactic", cost=gpu(4),
     rarity="rare", tree="arbitrage_final",
     text="Choisissez : +4 ATQ à tous vos Modèles et piochez 2 cartes OU infligez 6 dégâts à l'Opérateur, puis un second choix.",
     effects=[],
     image_brief="Une table de laiton ronde, un marteau posé au centre, les deux extrémités lumineuses. Plan large, verdict.")

# Jetons ennemis : stats rehaussées, textes réalignés.
# ---------------------------------------------------------------------------

ENEMY_MODEL_PATCH = {
    "enemy_drone": (1, 3, "Drone de sécurité du Conseil."),
    "enemy_ver": (2, 4, "Parasite d'archive coriace."),
    "enemy_ferme": (3, 4, "Ventilateur de salle de cuves."),
    "enemy_sycophante": (3, 4, "Écho qui répète vos éloges."),
    "enemy_oracle": (4, 5, "Reflet prédit de l'Auditeur."),
    "enemy_noyau": (5, 4, "Souvenir du monde d'avant."),
    "enemy_cerbere": (3, 6, "Sentinelle du Noyau."),
    "enemy_moderateur_model": (3, 4, "Agent de conformité."),
    "enemy_debranchee_model": (4, 3, "Militante anti-calcul."),
    "enemy_agent_model": (3, 5, "Exécuteur polyvalent."),
    "enemy_benchmark_model": (3, 4, "Sonde d'évaluation."),
    "enemy_archive_model": (3, 5, "Registre blindé."),
    "enemy_sentinelle_model": (1, 6, "Sentinelle du périmètre."),
    "enemy_expert_model": (2, 3, "Expert mobilisé."),
    "enemy_golem_model": (5, 7, "Colosse de calcul."),
}

## Tokens ennemis nouvellement créés : nom, stats, débit et rôle. Ils
## n'existent pas dans l'ancien catalogue ; le générateur les injecte.
ENEMY_NEW_MODELS = {
    "enemy_rongeuse": {
        "name": "Rongeuse", "attack": 1, "health": 3, "debit": 1,
        "keywords": [], "tagline": "Petite bouche sur le câble des pompes.",
    },
    "enemy_mecanicien": {
        "name": "Mécanicien", "attack": 2, "health": 3, "debit": 2,
        "keywords": [], "tagline": "Ouvrier de la digue, assermenté à la Station.",
    },
}

FAMILY_ORDER = {"dense": 0, "moe": 1, "latent": 2, "gofai": 3, "enemy": 4, "neutral": 5}
TYPE_ORDER = {"model": 0, "upgrade": 1, "tactic": 2}


def collect_amounts(effects, costs_only=False) -> Counter:
    """Somme des montants par (op, cible).

    Les branches if/then/else sont exclusives : seule la plus élevée compte.
    `costs_only` ne collecte que les effets marqués `cost: true` (sacrifices).
    """
    counts: Counter = Counter()
    if not isinstance(effects, list):
        return counts
    for eff in effects:
        if not isinstance(eff, dict):
            continue
        is_cost = bool(eff.get("cost"))
        op = eff.get("op")
        if op == "if":
            then_c = collect_amounts(eff.get("then", []), costs_only)
            else_c = collect_amounts(eff.get("else", []), costs_only)
            for key in set(then_c) | set(else_c):
                counts[key] += max(then_c.get(key, 0), else_c.get(key, 0))
            continue
        if op == "repeat":
            inner = collect_amounts(eff.get("effects", []), costs_only)
            times = max(0, int(eff.get("times", 1)))
            for key, val in inner.items():
                counts[key] += val * times
            continue
        if is_cost != costs_only:
            continue
        if op in ("damage", "damage_all", "damage_all_enemy_models",
                  "shield", "draw", "heal", "discard", "stun", "summon", "destroy"):
            counts[(op, eff.get("target", ""))] += int(eff.get("amount", eff.get("count", 1)))
        elif op == "resource":
            counts[(op, eff.get("resource", "gpu"))] += int(eff.get("amount", 0))
        elif op == "max_hp":
            counts[(op, "")] += int(eff.get("amount", 0))
        elif op == "buff":
            counts[("buff_attack", eff.get("target", ""))] += int(eff.get("attack", 0))
            counts[("buff_health", eff.get("target", ""))] += int(eff.get("health", 0))
        elif op == "evolve":
            if costs_only:
                counts[("resource", "gpu")] += int(eff.get("gpu", 0))
            else:
                counts[("buff_attack", "friendly_model")] += int(eff.get("attack", 0))
                counts[("buff_health", "friendly_model")] += int(eff.get("health", 0))
        elif op == "roll":
            if costs_only:
                continue
            # un Jet annoncé X-Y : la vérification de texte compare les
            # bornes ; le payload moyen est stocké à part.
            counts[("roll_avg", eff.get("target", "operator"))] += (int(eff.get("min", 1)) + int(eff.get("max", 1)))
    return counts


def iter_effects(effects, skip_costs=False):
    if isinstance(effects, list):
        for eff in effects:
            if isinstance(eff, dict):
                if skip_costs and eff.get("cost"):
                    continue
                yield eff
                for key in ("then", "else", "effects"):
                    yield from iter_effects(eff.get(key), skip_costs)
    elif isinstance(effects, dict):
        for key in ("then", "else", "effects"):
            yield from iter_effects(effects.get(key), skip_costs)


def iter_conditions(effects):
    """Itère les dictionnaires de condition, y compris dans les branches."""
    if isinstance(effects, list):
        for eff in effects:
            if isinstance(eff, dict):
                cond = eff.get("condition", {})
                if isinstance(cond, dict) and cond.get("kind"):
                    yield cond
                for key in ("then", "else", "effects"):
                    yield from iter_conditions(eff.get(key, []))


def check_text_alignment(card: dict, card_stats: dict) -> list[str]:
    """Vérifie que les valeurs annoncées correspondent aux effets réels,
    y compris le texte de chaque branche d'une carte-décision. Une carte à
    branches n'annonce rien elle-même : chaque branche porte son texte,
    et c'est lui qui est vérifié."""
    problems = []
    text = card.get("text", "")
    effects = card.get("effects", [])
    card_id = card["id"]
    modes = card.get("modes", [])
    for mode in modes:
        if not isinstance(mode, dict):
            continue
        mode_card = {"id": f"{card_id} · {mode.get('name', '?')}", "text": mode.get("text", ""), "effects": mode.get("effects", [])}
        problems += check_text_alignment(mode_card, card_stats)
    if modes:
        return problems
    if card.get("tree"):
        # Le résumé de la carte décrit le premier étage ; les valeurs exactes
        # vivent dans l'arbre préfabriqué, vérifié une fois pour toutes.
        return problems
    payload = collect_amounts(effects)
    costs = collect_amounts(effects, costs_only=True)
    # Les coûts GPU sont stockés en montants négatifs : le texte annonce
    # la valeur absolue (« perdez 2 GPU »).
    costs = Counter({key: (abs(value) if key == ("resource", "gpu") else value)
                     for key, value in costs.items()})

    def expect(pattern, counter, key, label):
        m = re.search(pattern, text)
        if m and int(m.group(1)) != counter.get(key, 0):
            problems.append(f"{card_id}: {label} annoncé {m.group(1)}, effet {counter.get(key, 0)}")

    expect(r"[Ii]nflige\s+(\d+)\s+dégâts? à l'Auditeur", payload, ("damage", "player"), "dégâts Auditeur")
    expect(r"[Ii]nfligez\s+(\d+)\s+dégâts? à l'Opérateur", payload, ("damage", "operator"), "dégâts Opérateur")
    expect(r"[Ii]nflige\w*\s+(\d+)\s+dégâts? \(Modèle ou Opérateur\)", payload, ("damage", "enemy_model_or_operator"), "dégâts ciblés")
    expect(r"[Ii]nflige\w*\s+(\d+)\s+dégâts? à un Modèle", payload, ("damage", "enemy_model"), "dégâts Modèle")
    aoe = payload.get(("damage_all", ""), 0) + payload.get(("damage_all_enemy_models", ""), 0)
    expect(r"[Ii]nflige\w*\s+(\d+)\s+dégâts? aux Modèles", Counter({("damage_all", ""): aoe}), ("damage_all", ""), "dégâts de zone")
    expect(r"[Gg]agne\w*\s+(\d+)\s+Bouclier", payload, ("shield", ""), "bouclier")
    expect(r"[Pp]iochez\s+(\d+)\s+cartes?", payload, ("draw", ""), "pioche")
    heal = payload.get(("heal", "operator"), 0) + payload.get(("heal", "player"), 0)
    expect(r"[Ss]oigne\w*\s+(\d+)\s+PV", Counter({("heal", "operator"): heal}), ("heal", "operator"), "soin")
    expect(r"perdez\s+(\d+)\s+Intégrité", costs, ("damage", "player"), "coût PV")
    expect(r"perdez\s+(\d+)\s+GPU", costs, ("resource", "gpu"), "coût GPU")
    expect(r"défaussez\s+(\d+)\s+cartes", costs, ("discard", ""), "coût défausse")
    expect(r"-\s*(\d+)\s*Intégrité max", costs, ("max_hp", ""), "coût PV max")

    # Jet X-Y : les bornes du texte et de l'effet roll concordent.
    m_roll = re.search(r"Jet\s+(\d+)-(\d+)\s*:", text)
    if m_roll:
        lo_text, hi_text = int(m_roll.group(1)), int(m_roll.group(2))
        rolls = [e for e in iter_effects(effects, skip_costs=False) if e.get("op") == "roll"]
        if rolls:
            first = rolls[0]
            if int(first.get("min", 0)) != lo_text or int(first.get("max", 0)) != hi_text:
                problems.append(f"{card_id}: Jet annoncé {lo_text}-{hi_text}, effet {first.get('min')}-{first.get('max')}")
    if re.search(r"Jet\s+\d+-\d+", text) and not [e for e in iter_effects(effects, skip_costs=False) if e.get("op") == "roll"]:
        problems.append(f"{card_id}: le texte annonce un Jet sans op roll")

    # Chaîne N : annoncée dans le texte si et seulement si présente dans
    # les conditions, et au même palier.
    chains_text = [int(v) for v in re.findall(r"Cha[uî]ne\s+(\d+)\s*:", text)]
    chains_eff = [int(c.get("value", 0)) for c in iter_conditions(effects) if c.get("kind") == "chain_at_least"]
    if sorted(chains_text) != sorted(chains_eff):
        problems.append(f"{card_id}: Chaîne annoncée {chains_text}, effets {chains_eff}")

    # Fondation : annoncée si et seulement si une condition own_models>=3.
    has_fondation_text = "Fondation" in text
    has_fondation_eff = any(c.get("kind") == "own_models_at_least" and int(c.get("value", 0)) >= 3
                           for c in iter_conditions(effects))
    if has_fondation_text and not has_fondation_eff:
        problems.append(f"{card_id}: « Fondation » sans condition 3 Modèles")

    # PV perdus : le palier annoncé correspond à la condition.
    m_hp = re.search(r"perdu au moins (\d+) PV", text)
    if m_hp:
        hp_eff = [int(c.get("value", 0)) for c in iter_conditions(effects) if c.get("kind") == "hp_lost_at_least"]
        if not hp_eff or int(m_hp.group(1)) not in hp_eff:
            problems.append(f"{card_id}: palier PV perdu annoncé {m_hp.group(1)}, effets {hp_eff}")

    # Dessus de pioche GOFAI : condition top_card_family_is.
    if "dessus de votre pioche" in text:
        if not any(c.get("kind") == "top_card_family_is" for c in iter_conditions(effects)):
            problems.append(f"{card_id}: annonce le dessus de pioche sans condition top_card_family_is")

    # Évolution : « peut attaquer immédiatement » ⇔ op evolve présente.
    if "peut attaquer immédiatement" in text:
        if not [e for e in iter_effects(effects, skip_costs=False) if e.get("op") == "evolve"]:
            problems.append(f"{card_id}: « peut attaquer immédiatement » sans op evolve")

    # growth/hatch : le texte annonce le gain, le champ porte les montants.
    m_growth = re.search(r"gagne\s*\+(\d+)\s*ATQ(?:\s*et\s*\+(\d+)\s*VIE)?", text)
    if m_growth and card.get("growth") or card.get("hatch"):
        field = card.get("growth") or card.get("hatch")
        a_txt = int(m_growth.group(1))
        h_txt = int(m_growth.group(2) or 0)
        if int(field.get("attack", 0)) != a_txt or int(field.get("health", 0)) != h_txt:
            problems.append(f"{card_id}: gain annoncé +{a_txt}/+{h_txt}, champ {field}")

    # Invocations : les stats annoncées (X/Y) correspondent à la carte invoquée.
    for eff in iter_effects(effects):
        if eff.get("op") == "summon":
            summoned = card_stats.get(eff.get("card", ""))
            if summoned is None:
                continue
            m = re.search(r"\((\d+)/(\d+)\)", text)
            if m and (int(m.group(1)), int(m.group(2))) != (summoned.get("attack"), summoned.get("health")):
                problems.append(
                    f"{card_id}: invoque {summoned['id']} annoncé {m.group(1)}/{m.group(2)}, "
                    f"réel {summoned.get('attack')}/{summoned.get('health')}")
    return problems


def validate_card(card: dict) -> list[str]:
    problems = []
    card_id = card.get("id", "?")
    for field in ("id", "name", "type", "text"):
        if field not in card:
            problems.append(f"{card_id}: champ manquant {field}")
    if card.get("family") not in VALID_FAMILIES:
        problems.append(f"{card_id}: famille inconnue {card.get('family')}")
    cost = card.get("cost", {})
    if not isinstance(cost, dict) or cost.get("resource") != "gpu":
        problems.append(f"{card_id}: coût invalide")
    for eff in iter_effects(card.get("effects", []), skip_costs=False):
        if eff.get("op") not in VALID_OPS:
            problems.append(f"{card_id}: op inconnue {eff.get('op')}")
        if "target" in eff and eff["target"] not in VALID_TARGETS:
            problems.append(f"{card_id}: cible inconnue {eff['target']}")
    if card.get("type") == "model":
        if "attack" not in card or "health" not in card or int(card.get("health", 0)) < 1:
            problems.append(f"{card_id}: stats de Modèle invalides")
    return problems


def build_player_cards(old: dict) -> list[dict]:
    cards = []
    for card_id, fields in PLAYER_SPEC.items():
        card = {"id": card_id, "family": fields.get("family")}
        # La famille se déduit du préfixe.
        card["family"] = card_id.split("_", 1)[0]
        merged = dict(fields)
        merged.pop("family", None)
        old_card = old.get(card_id, {})
        for meta in ("image_filename", "image_brief", "upgrade_id", "legacy"):
            if meta in old_card and meta not in merged:
                merged[meta] = old_card[meta]
        card.update(merged)
        card.setdefault("keywords", [])
        card.setdefault("effects", [])
        if card.get("type") == "model":
            card.setdefault("attack", 0)
            card.setdefault("health", 1)
        if card.get("type") == "upgrade":
            card.setdefault("attack", None)
            card.setdefault("health", None)
            card.setdefault("stat_bonus", {"attack": 0, "health": 0})
        else:
            card.pop("stat_bonus", None)
        card.setdefault("rarity", "common")
        cards.append(card)
    return cards


def build_enemy_cards(old: dict, enemies: dict) -> tuple[list[dict], list[str]]:
    cards: list[dict] = []
    problems: list[str] = []
    # 1) Modèles et améliorations : conservés, stats patchées, textes alignés.
    #    Les anciennes tactiques ennemies sont IGNORÉES : elles sont désormais
    #    générées depuis les actions de data/enemies.json (source unique),
    #    ce qui supprime la double maintenance à l'origine des textes
    #    mensongers.
    for old_card in old.values():
        if old_card.get("family") != "enemy" or old_card.get("type") == "tactic":
            continue
        if old_card.get("id") in ENEMY_NEW_MODELS:
            # Recréé ci-dessous depuis sa définition canonique.
            continue
        card = json.loads(json.dumps(old_card))
        card_id = card["id"]
        if card.get("type") == "model" and card_id in ENEMY_MODEL_PATCH:
            atk, hp, tagline = ENEMY_MODEL_PATCH[card_id]
            card["attack"], card["health"] = atk, hp
            card["text"] = f"Modèle {atk}/{hp}. {tagline}"
            if "riposte" in card.get("keywords", []):
                card["text"] = f"Modèle {atk}/{hp}. Riposte 2. {tagline}"
        cards.append(card)
    # 1.bis) Tokens nouvellement créés, injectés à la demande des decks.
    for token_id, spec in ENEMY_NEW_MODELS.items():
        cards.append({
            "id": token_id,
            "name": spec["name"],
            "type": "model",
            "family": "enemy",
            "rarity": "common",
            "cost": {"resource": "gpu", "amount": 0},
            "attack": spec["attack"],
            "health": spec["health"],
            "debit": spec["debit"],
            "kind": "summon",
            "keywords": list(spec["keywords"]),
            "text": f"Modèle {spec['attack']}/{spec['health']}. {spec['tagline']}",
        })
    # 2) Tactiques : générées depuis les actions d'enemies.json (source unique).
    known_ids = {c["id"] for c in cards}
    for enemy in enemies["enemies"]:
        for action in enemy.get("actions", []):
            action_id = action.get("id", "")
            if not action_id:
                problems.append(f"action sans id chez {enemy['id']}")
                continue
            effects = action.get("effects", [])
            card = {
                "id": action_id,
                "name": action.get("name", action_id),
                "type": "tactic",
                "family": "enemy",
                "cost": {"resource": "gpu", "amount": 0},
                "debit": int(action.get("cost", 1)),
                "kind": action.get("kind", "attack"),
                "signature": bool(action.get("signature", False)),
                "text": action.get("text", ""),
                "effects": json.loads(json.dumps(effects)),
                "rarity": "common",
            }
            if action_id in old:
                for meta in ("image_filename", "image_brief", "legacy", "upgrade_id"):
                    if meta in old[action_id]:
                        card[meta] = old[action_id][meta]
            known_ids.add(action_id)
            cards.append(card)
        # Chaque carte du deck doit exister.
        for entry in enemy.get("deck", []):
            if entry not in known_ids:
                problems.append(f"deck de {enemy['id']}: carte inconnue {entry}")
    # Les decks sont construits avant les invocations conditionnelles ; on
    # revalide une fois toutes les cartes collectées.
    all_ids = {c["id"] for c in cards}
    for enemy in enemies["enemies"]:
        for entry in enemy.get("deck", []):
            if entry not in all_ids:
                problems.append(f"deck de {enemy['id']}: carte inconnue {entry}")
    return cards, problems


def check_references(player_cards: list[dict], enemy_cards: list[dict], old: dict) -> list[str]:
    problems = []
    ids = {c["id"] for c in player_cards + enemy_cards}
    # 1) Cartes requises par les tests, la vitrine et le contenu narratif.
    required = [
        # events.json / story.json
        "dense_model_monolithe_1_8t", "dense_tactic_analyse",
        "dense_upgrade_quantization_4bit", "gofai_model_rempart_d_archive_65b",
        "gofai_upgrade_guardrail", "latent_model_nocturne_40b",
        # tests moteur et UI
        "gofai_model_index_2b", "gofai_model_symbolique_v1_0_2b",
        "dense_tactic_requete", "dense_tactic_cache", "latent_model_lueur_4b",
        "gofai_model_sentinelle_3b", "dense_model_marteau_7b",
        "dense_model_rempart_65b", "moe_tactic_surcharge", "latent_tactic_purge",
        "gofai_upgrade_protocole_statique", "gofai_upgrade_fine_tuning_d_archive",
        "gofai_model_arbre_pi_13b", "dense_tactic_rafale", "dense_model_vela_7b",
        "dense_model_aurore_1_24b", "latent_tactic_compression_fatale",
        "latent_tactic_songe_amer", "gofai_tactic_contradiction", "gofai_tactic_plan",
        "gofai_tactic_preuve_par_l_absurde", "gofai_tactic_purge_d_archive",
        "gofai_tactic_recusation", "gofai_model_automate_11b",
        "latent_model_compresseur_28b", "dense_tactic_fonte_du_chassis",
        "dense_tactic_impact", "dense_tactic_recyclage_a_chaud",
        "moe_tactic_expert_sacrifie", "moe_tactic_quorum_force",
        "moe_tactic_recrutement", "moe_model_quorum_32x2b",
        "latent_model_reveur_v2_3_8b", "gofai_model_heuristique_3b",
        "gofai_upgrade_garde_statique", "dense_model_orion_405b",
        "dense_model_kren_8_4_8b", "dense_model_kren_8_4_36b_a4b",
        # vitrine d'archétype (menu)
        "latent_model_mirage_v1_3_13b", "moe_model_aurore_moe_8x7b",
    ]
    required = [cid for cid in required if cid != "gofai_upgrade_garde_statique"]
    for card_id in required:
        if card_id not in ids:
            problems.append(f"carte requise absente du catalogue: {card_id}")
    # 2) Alias legacy utilisés par les tests (cartes canonisées incluses).
    legacy = {cid: c.get("legacy") for cid, c in old.items() if c.get("legacy")}
    for alias, target in [("sonde", "gofai_model_index_2b"),
                          ("requete", "dense_tactic_requete"),
                          ("gofai_upgrade_garde_statique", "gofai_upgrade_protocole_statique")]:
        owner = next((cid for cid, lg in legacy.items() if lg == alias), "")
        if owner != target:
            problems.append(f"alias legacy '{alias}' doit pointer vers {target} (pointe vers {owner})")
    # 3) Invocations : les cartes invoquées existent et leurs stats annoncées
    #    dans le texte correspondent.
    for card in player_cards + enemy_cards:
        for eff in iter_effects(card.get("effects", []), skip_costs=False):
            if eff.get("op") == "summon":
                summoned = eff.get("card", "")
                if summoned not in ids:
                    problems.append(f"{card['id']}: invoque une carte inconnue {summoned}")
    return problems


def filter_upgrades(player_ids: set[str]) -> tuple[int, int]:
    if not UPGRADES_PATH.exists():
        return 0, 0
    data = json.loads(UPGRADES_PATH.read_text())
    entries = data if isinstance(data, list) else data.get("upgrades", data.get("cards", []))
    kept = [u for u in entries if str(u.get("id", u.get("base_id", ""))) in player_ids]
    if isinstance(data, list):
        UPGRADES_PATH.write_text(json.dumps(kept, ensure_ascii=False, indent=2) + "\n")
    else:
        key = "upgrades" if "upgrades" in data else "cards"
        data[key] = kept
        UPGRADES_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    return len(kept), len(entries)


## Les dix arbres sont préfabriqués dans data/decision_trees.json : jamais
## générés à la volée. On vérifie qu'ils existent et que leurs quatre
## feuilles ont la même puissance (écart <= 1 SP) — l'équilibrage est dans
## la donnée, pas dans le hasard.
def validate_trees(problem_list: list[str]) -> dict:
    import json as _json
    path = ROOT / "data" / "decision_trees.json"
    if not path.exists():
        problem_list.append("data/decision_trees.json introuvable")
        return {}
    data = _json.loads(path.read_text())
    trees = {t["id"]: t for t in data.get("trees", [])}
    expected = ["bifurcation", "dilemme", "contre_audit", "dualite", "filtrage",
                "desaccord", "precedent", "restriction", "reparation", "arbitrage_final"]
    if len(trees) != 10 or any(t not in trees for t in expected):
        problem_list.append("10 arbres de décision préfabriqués attendus")
    for tree_id, tree in trees.items():
        steps = tree.get("steps", {})
        first = steps.get("s1", {}).get("choices", [])
        if len(first) != 2:
            problem_list.append(f"{tree_id}: deux choix attendus au premier étage")
            continue
        values = []
        for a in first:
            second = steps.get(a.get("next", ""), {}).get("choices", [])
            if len(second) != 2:
                problem_list.append(f"{tree_id}: deux choix attendus au second étage")
                continue
            for b in second:
                values.append(_tree_power(a.get("effects", []) + b.get("effects", [])))
        if values and max(values) - min(values) > 1.0:
            problem_list.append(f"{tree_id}: feuilles déséquilibrées {values}")
    return trees


def _tree_power(effects) -> float:
    total = 0.0
    for e in effects:
        op = e.get("op", "")
        amount = float(e.get("amount", 1))
        if op == "damage": total += amount
        elif op == "damage_all_enemy_models": total += amount * 2.5
        elif op == "shield": total += amount * 0.5
        elif op == "draw": total += amount * 2.0
        elif op == "heal": total += amount
        elif op == "stun": total += 2.5
        elif op == "buff": total += float(e.get("attack", 0)) * 0.5
    return total


def main() -> int:
    check_only = "--check" in sys.argv
    old_data = json.loads(CARDS_PATH.read_text())
    old = {c["id"]: c for c in old_data["cards"]}
    enemies = json.loads(ENEMIES_PATH.read_text())

    player_cards = build_player_cards(old)
    enemy_cards, problems = build_enemy_cards(old, enemies)

    cards = player_cards + enemy_cards
    ids = [c["id"] for c in cards]
    dupes = [cid for cid, n in Counter(ids).items() if n > 1]
    if dupes:
        problems.append(f"ids dupliqués: {dupes}")

    card_stats = {c["id"]: c for c in cards if c.get("type") == "model"}
    for card in cards:
        problems += validate_card(card)
        problems += check_text_alignment(card, card_stats)
    problems += check_references(player_cards, enemy_cards, old)
    trees = validate_trees(problems)

    if not check_only:
        cards.sort(key=lambda c: (FAMILY_ORDER.get(c["family"], 9),
                                  TYPE_ORDER.get(c.get("type"), 9), c["id"]))
        CARDS_PATH.write_text(json.dumps({"cards": cards}, ensure_ascii=False, indent=2) + "\n")
        kept, total = filter_upgrades({c["id"] for c in player_cards})
        print(f"catalogue écrit : {len(player_cards)} cartes joueur + {len(enemy_cards)} ennemies")
        print(f"CARD_UPGRADES.json filtré : {kept}/{total} améliorations conservées")

    fam_counts = Counter(c["family"] for c in cards)
    print("répartition :", dict(fam_counts))
    vanilla = [c["id"] for c in player_cards
               if c.get("type") == "model" and not c.get("text") and not c.get("effects")
               and not c.get("keywords")]
    print(f"modèles vanilla sans identité : {len(vanilla)}")
    if problems:
        print("\nPROBLÈMES :")
        for p in problems:
            print("  -", p)
        return 1
    print("\nvalidation OK : textes alignés, références intactes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
