#!/usr/bin/env python3
"""Static power audit for data/cards.json.

Every card gets a power score in "points de stat" (SP) and is compared to the
target curve for its cost:

    model   target = 2 * cost + 2   (1 ATQ = 1 SP, 1 VIE = 1 SP,
                                    1 production = 2 SP, keywords/effects weighted)
    tactic  target = 2 * cost + 2
    upgrade target = 2 * cost + 2   (1 ATQ = 2 SP, 1 VIE = 1 SP)

The curve is a smell detector, not a rule: a card may sit one point above or
below on purpose. Anything beyond +/-2 is flagged for review.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CARDS = ROOT / "data" / "cards.json"

EFFECT_SP = {
    "damage": 1.0,              # per point, 1 target
    "damage_all": 0.7,         # per point, hits models only
    "damage_all_enemy_models": 0.7,
    "damage_random_enemy_model": 0.8,
    "shield": 0.5,
    "draw": 2.0,
    "heal": 1.0,
    "stun": 2.5,
    "destroy": 5.0,
    "summon": 3.0,
    "resource": 2.0,
    "buff": 1.5,
    "add_card": 1.5,
}

KEYWORD_SP = {"garde": 1.0, "guard": 1.0}


def cost_of(card):
    cost = card.get("cost") or {}
    return int(cost.get("amount", 0))


def resource_of(card):
    return str((card.get("cost") or {}).get("resource", "cpu"))


def effect_score(effects):
    total = 0.0
    for effect in effects or []:
        op = str(effect.get("op", ""))
        amount = float(effect.get("amount", 1))
        weight = EFFECT_SP.get(op, 1.0)
        if op in ("damage", "damage_all", "damage_all_enemy_models", "shield", "heal"):
            total += weight * amount
        elif op == "buff":
            total += weight + 0.5 * float(effect.get("attack", 0)) + 0.5 * float(effect.get("health", 0))
        else:
            total += weight
    return total


def score(card):
    ctype = card.get("type")
    cost = cost_of(card)
    if ctype == "model":
        sp = float(card.get("attack", 0)) + float(card.get("health", 0))
        sp += 2.0 * sum(int(v) for v in (card.get("produce") or {}).values())
        sp += sum(KEYWORD_SP.get(str(k), 1.0) for k in card.get("keywords", []))
        sp += effect_score(card.get("effects"))
        sp += effect_score(card.get("death_effects"))
        return sp, 2.0 * cost + 2.0
    if ctype == "upgrade":
        bonus = card.get("stat_bonus") or {}
        sp = 2.0 * float(bonus.get("attack", 0)) + float(bonus.get("health", 0))
        sp += effect_score(card.get("effects"))
        sp += sum(KEYWORD_SP.get(str(k), 1.0) for k in card.get("keywords", []))
        return sp, 2.0 * cost + 2.0
    sp = effect_score(card.get("effects"))
    return sp, 2.0 * cost + 2.0


def main():
    cards = json.loads(CARDS.read_text(encoding="utf-8"))["cards"]
    rows = []
    for card in cards:
        if card.get("type") == "token" or str(card.get("id", "")).startswith("enemy"):
            continue
        sp, target = score(card)
        rows.append((sp - target, card, sp, target))
    rows.sort(key=lambda r: -r[0])
    print(f"{'carte':<26} {'type':<8} {'cout':<5} {'SP':>5} {'cible':>5} {'delta':>6}")
    flagged = 0
    for delta, card, sp, target in rows:
        if abs(delta) < 1.5:
            continue
        flagged += 1
        cost = f"{cost_of(card)}{resource_of(card)[0].upper()}"
        print(f"{card['id']:<26} {card['type']:<8} {cost:<5} {sp:5.1f} {target:5.1f} {delta:+6.1f}")
    print(f"\n{flagged} carte(s) hors courbe (|delta| >= 1.5) sur {len(rows)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
