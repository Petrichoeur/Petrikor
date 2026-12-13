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
    "cancel_enemy_plan",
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
     text="Déploiement : +1 ATQ à tous vos Modèles.", effects=[BUFF_ALL(1, 0)])
spec("dense_model_kren_8_4_36b_a4b", name="Kren 8.4 36B A4B", type="model", cost=gpu(4),
     attack=5, health=5, rarity="rare", text="", effects=[])
spec("dense_model_rempart_65b", name="Rempart 65B", type="model", cost=gpu(5),
     attack=3, health=8, rarity="rare", keywords=["riposte"],
     text="Riposte 2.", effects=[])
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
     text="Déploiement : +1 ATQ à tous vos Modèles.", effects=[BUFF_ALL(1, 0)])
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
     text="Invoquez 2 Quorum 32x2B (1/2).",
     effects=[{"op": "summon", "card": "moe_model_quorum_32x2b", "count": 2}])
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


def check_text_alignment(card: dict, card_stats: dict) -> list[str]:
    """Vérifie que les valeurs annoncées correspondent aux effets réels."""
    problems = []
    text = card.get("text", "")
    effects = card.get("effects", [])
    card_id = card["id"]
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
    expect(r"[Ss]oigne\w*\s+(\d+)\s+PV", payload, ("heal", "operator"), "soin")
    expect(r"perdez\s+(\d+)\s+Intégrité", costs, ("damage", "player"), "coût PV")
    expect(r"perdez\s+(\d+)\s+GPU", costs, ("resource", "gpu"), "coût GPU")
    expect(r"défaussez\s+(\d+)\s+cartes", costs, ("discard", ""), "coût défausse")
    expect(r"-\s*(\d+)\s*Intégrité max", costs, ("max_hp", ""), "coût PV max")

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
        card = json.loads(json.dumps(old_card))
        card_id = card["id"]
        if card.get("type") == "model" and card_id in ENEMY_MODEL_PATCH:
            atk, hp, tagline = ENEMY_MODEL_PATCH[card_id]
            card["attack"], card["health"] = atk, hp
            card["text"] = f"Modèle {atk}/{hp}. {tagline}"
            if "riposte" in card.get("keywords", []):
                card["text"] = f"Modèle {atk}/{hp}. Riposte 2. {tagline}"
        cards.append(card)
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
