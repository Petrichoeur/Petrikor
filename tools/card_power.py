#!/usr/bin/env python3
"""Static power audit for data/cards.json.

Every card gets a power score in "points de stat" (SP) and is compared to the
target curve for its cost:

    model   target = 2 * cost + 2   (1 ATQ = 1 SP, 1 VIE = 1 SP,
                                    keywords/effects weighted)
    tactic  target = 2 * cost + 2
    upgrade target = 2 * cost + 2   (1 ATQ = 2 SP, 1 VIE = 1 SP)

The curve is a smell detector, not a rule: a card may sit one point above or
below on purpose. Anything beyond +/-2 is flagged for review. Card sacrifices
(cost effects marked `cost: true`) are excluded from the payoff, which is why
sacrifice cards legitimately sit above the curve.

Modes:
    (default)    power audit of the player catalogue
    --check-texts  verify that announced values match resolved effects
"""

import json
import re
import sys
from pathlib import Path
from collections import Counter

ROOT = Path(__file__).resolve().parent.parent
CARDS = ROOT / "data" / "cards.json"
ENEMIES = ROOT / "data" / "enemies.json"

EFFECT_SP = {
    "damage": 1.0,              # per point, 1 target
    "damage_all": 0.7,         # per point, hits models only
    "damage_all_enemy_models": 0.7,
    "damage_random_enemy_model": 0.8,
    "shield": 0.5,
    "draw": 2.0,                # per card
    "heal": 1.0,
    "stun": 2.5,
    "destroy": 5.0,
    "summon": 2.0,             # per summoned body (its stat line counts too)
    "resource": 2.0,           # per GPU
    "buff": 1.5,
    "add_card": 1.5,
    "discard": -1.0,           # per card (cost)
    "cancel_enemy_plan": 3.0,
    "max_hp": 1.0,            # per point (cost)
}

KEYWORD_SP = {"garde": 1.0, "guard": 1.0, "riposte": 1.0}


def cost_of(card):
    cost = card.get("cost") or {}
    return int(cost.get("amount", 0))


def resource_of(card):
    return str((card.get("cost") or {}).get("resource", "cpu"))


def is_cost_effect(effect):
    return bool(effect.get("cost"))


def iter_effects(effects):
    if isinstance(effects, list):
        for eff in effects:
            if isinstance(eff, dict):
                yield eff
                for key in ("then", "else", "effects"):
                    yield from iter_effects(eff.get(key))


def collect_amounts(effects, costs_only=False):
    """Somme des montants par (op, cible), branches if/then/else exclusives
    (seule la branche la plus élevée compte). `costs_only` ne collecte que
    les effets marqués `cost: true` (sacrifices)."""
    counts = Counter()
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


def effect_score(effects):
    """Payoff only: cost effects (sacrifices) are excluded on purpose."""
    total = 0.0
    bodies = []  # (attack, health) of summoned models, scored later
    for effect in effects or []:
        op = str(effect.get("op", ""))
        if is_cost_effect(effect):
            continue
        amount = float(effect.get("amount", effect.get("count", 1)))
        weight = EFFECT_SP.get(op, 1.0)
        if op in ("damage", "damage_all", "damage_all_enemy_models",
                  "damage_random_enemy_model", "shield", "heal", "draw", "resource"):
            total += weight * amount
        elif op == "buff":
            total += weight * 0.5 * (float(effect.get("attack", 0)) + float(effect.get("health", 0)))
        elif op == "summon":
            count = int(effect.get("count", 1))
            total += weight * count
            bodies.append(count)
        else:
            total += weight
    return total


def score(cards_by_id, card):
    ctype = card.get("type")
    cost = cost_of(card)
    if ctype == "model":
        sp = float(card.get("attack", 0)) + float(card.get("health", 0))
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
    # A summon's stat line joins the payoff: the tactic pays for real bodies.
    for effect in iter_effects(card.get("effects")):
        if str(effect.get("op", "")) == "summon" and not is_cost_effect(effect):
            summoned = cards_by_id.get(effect.get("card", ""))
            if summoned and summoned.get("type") == "model":
                count = int(effect.get("count", 1))
                sp += count * (float(summoned.get("attack", 0)) + float(summoned.get("health", 0))) * 0.5
    return sp, 2.0 * cost + 2.0


def check_texts(cards):
    """Announced values must match resolved effects, for both sides.

    Conditional branches (if/then/else) are exclusive: only the strongest
    branch counts toward the announced value.
    """
    problems = []
    stats = {c["id"]: c for c in cards if c.get("type") == "model"}
    entries = [(c, c.get("text", ""), c.get("effects", [])) for c in cards]
    enemies = json.loads(ENEMIES.read_text(encoding="utf-8"))["enemies"]
    for enemy in enemies:
        for action in enemy.get("actions", []):
            entries.append(({"id": f"{enemy['id']}::{action.get('id', '')}"},
                            action.get("text", ""), action.get("effects", [])))

    def expect(entry_id, text, pattern, actual, label):
        m = re.search(pattern, text)
        if m and int(m.group(1)) != actual:
            problems.append(f"{entry_id}: {label} annoncé {m.group(1)}, effet {actual}")

    for entry, text, effects in entries:
        entry_id = entry["id"]
        modes = entry.get("modes", [])
        if entry.get("tree") or modes:
            for mode in modes:
                if isinstance(mode, dict):
                    entries.append(({"id": f"{entry_id} · {mode.get('name', '?')}"},
                                    mode.get("text", ""), mode.get("effects", [])))
            continue
        payload = collect_amounts(effects)
        costs = collect_amounts(effects, costs_only=True)
        costs = Counter({key: (abs(v) if key == ("resource", "gpu") else v)
                         for key, v in costs.items()})
        expect(entry_id, text, r"[Ii]nflige\s+(\d+)\s+dégâts? à l'Auditeur",
               payload.get(("damage", "player"), 0), "dégâts Auditeur")
        expect(entry_id, text, r"[Ii]nfligez\s+(\d+)\s+dégâts? à l'Opérateur",
               payload.get(("damage", "operator"), 0), "dégâts Opérateur")
        expect(entry_id, text, r"[Ii]nflige\w*\s+(\d+)\s+dégâts? à un Modèle",
               payload.get(("damage", "enemy_model"), 0), "dégâts Modèle")
        aoe = payload.get(("damage_all", ""), 0) + payload.get(("damage_all_enemy_models", ""), 0)
        expect(entry_id, text, r"[Ii]nflige\w*\s+(\d+)\s+dégâts? aux Modèles", aoe, "dégâts de zone")
        expect(entry_id, text, r"[Gg]agne\w*\s+(\d+)\s+Bouclier",
               payload.get(("shield", ""), 0), "bouclier")
        expect(entry_id, text, r"[Pp]iochez\s+(\d+)\s+cartes?",
               payload.get(("draw", ""), 0), "pioche")
        heal_total = payload.get(("heal", "operator"), 0) + payload.get(("heal", "player"), 0)
        expect(entry_id, text, r"[Ss]oigne\w*\s+(\d+)\s+PV", heal_total, "soin")
        expect(entry_id, text, r"perdez\s+(\d+)\s+Intégrité",
               costs.get(("damage", "player"), 0), "coût PV")
        # Invocations : stats annoncées vs carte réelle.
        for effect in iter_effects(effects):
            if str(effect.get("op", "")) == "summon":
                summoned = stats.get(effect.get("card", ""))
                if summoned is None:
                    problems.append(f"{entry_id}: invoque une carte inconnue {effect.get('card')}")
                    continue
                m = re.search(r"\((\d+)/(\d+)\)", text)
                if m and (int(m.group(1)), int(m.group(2))) != (summoned.get("attack"), summoned.get("health")):
                    problems.append(
                        f"{entry_id}: {summoned['id']} annoncé {m.group(1)}/{m.group(2)}, "
                        f"réel {summoned.get('attack')}/{summoned.get('health')}")
    return problems


def main():
    cards = json.loads(CARDS.read_text(encoding="utf-8"))["cards"]
    if "--check-texts" in sys.argv:
        problems = check_texts(cards)
        for p in problems:
            print("  -", p)
        print(f"{len(problems)} annonce(s) mensongère(s).")
        return 1 if problems else 0
    cards_by_id = {c["id"]: c for c in cards}
    rows = []
    for card in cards:
        # Family filter, not a prefix: noyau_*, oracle_*… are enemy cards too.
        if card.get("type") == "token" or card.get("family") == "enemy":
            continue
        sp, target = score(cards_by_id, card)
        rows.append((sp - target, card, sp, target))
    rows.sort(key=lambda r: -r[0])
    print(f"{'carte':<28} {'type':<8} {'cout':<5} {'SP':>5} {'cible':>5} {'delta':>6}")
    flagged = 0
    for delta, card, sp, target in rows:
        if abs(delta) < 1.5:
            continue
        flagged += 1
        cost = f"{cost_of(card)}{resource_of(card)[0].upper()}"
        print(f"{card['id']:<28} {card['type']:<8} {cost:<5} {sp:5.1f} {target:5.1f} {delta:+6.1f}")
    print(f"\n{flagged} carte(s) hors courbe (|delta| >= 1.5) sur {len(rows)} joueur.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
