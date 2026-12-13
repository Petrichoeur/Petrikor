#!/usr/bin/env python3
"""Import a Mapperatorinator-generated osu!mania 4K .osu beatmap into Petrikor's
Mixture of Experts config & telemetry JSONs.

Every playable note, hold, and timing point from 17.262s onward comes directly from
the neural beatmap (`moe/mixofexpert_mapperatorinator.osu`), preserving its exact
timestamps, holds, and 4K column choreography while adapting chords & extreme
densities for single-avatar 4-lane (Q/S/D/F and <-/-> arrow) playability.
"""

from __future__ import annotations

import collections
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OSU_PATH = ROOT / "moe" / "mixofexpert_mapperatorinator.osu"
CONFIG_PATH = ROOT / "moe" / "moe_config.json"
TELEMETRY_PATH = ROOT / "data" / "mixofexpert_audio.json"

MASTER_BPM = 106.0
BEAT_PERIOD = 60.0 / MASTER_BPM  # 0.5660377 s (half of Mapperatorinator's 212 BPM 8th grid)
FULL_LAST_BEAT = 148.85


def parse_osu(path: Path) -> tuple[list[tuple[float, float]], list[dict]]:
    sec = None
    timing_points: list[tuple[float, float]] = []
    raw_objects: list[dict] = []

    for line in path.read_text(encoding="utf-8").splitlines():
        s = line.strip()
        if not s or s.startswith("//"):
            continue
        if s.startswith("[") and s.endswith("]"):
            sec = s[1:-1]
            continue
        if sec == "TimingPoints":
            parts = s.split(",")
            if len(parts) >= 7 and int(parts[6]) == 1:
                t_sec = float(parts[0]) / 1000.0
                beat_len_ms = float(parts[1])
                bpm = 60000.0 / beat_len_ms if beat_len_ms > 0.0 else MASTER_BPM
                timing_points.append((t_sec, bpm))
        elif sec == "HitObjects":
            parts = s.split(",")
            if len(parts) < 5:
                continue
            x = int(parts[0])
            t_sec = int(parts[2]) / 1000.0
            obj_type = int(parts[3])
            lane = max(0, min(3, (x * 4) // 512))
            is_hold = bool(obj_type & 128)
            t_end = int(parts[5].split(":")[0]) / 1000.0 if (is_hold and len(parts) >= 6) else t_sec
            raw_objects.append({
                "t": t_sec,
                "t_end": max(t_sec, t_end),
                "lane": lane,
                "is_hold": is_hold,
                "dur": max(0.0, t_end - t_sec),
            })

    return timing_points, raw_objects


def build_beat_grid(phase_sec: float, duration_sec: float) -> list[float]:
    beats: list[float] = []
    t = phase_sec
    while t <= min(duration_sec, FULL_LAST_BEAT) + 1e-6:
        beats.append(round(t, 4))
        t += BEAT_PERIOD
    return beats


def main() -> None:
    if not OSU_PATH.exists():
        raise FileNotFoundError(f"Missing beatmap: {OSU_PATH}")

    config = json.loads(CONFIG_PATH.read_text(encoding="utf-8"))
    telemetry = json.loads(TELEMETRY_PATH.read_text(encoding="utf-8"))
    duration_sec = float(telemetry.get("duration_sec", 149.96))

    tps, raw_objects = parse_osu(OSU_PATH)
    # Anchor the 106 BPM quarter-note grid on Mapperatorinator's stable 212 BPM section (t=35.376s)
    anchor_t = 35.376
    for t_tp, bpm_tp in tps:
        if abs(bpm_tp - 212.0) < 0.15:
            anchor_t = t_tp
            break
    phase = anchor_t
    while phase - BEAT_PERIOD >= 14.35:
        phase -= BEAT_PERIOD
    phase = round(phase, 4)

    beat_times = build_beat_grid(phase, duration_sec)

    # Group HitObjects by exact timestamp so chords become high-priority single-avatar notes
    by_t: dict[int, list[dict]] = collections.defaultdict(list)
    for obj in raw_objects:
        key = int(round(obj["t"] * 1000.0))
        by_t[key].append(obj)

    # Identify musical Golden Choir/Sustain holds straight from Mapperatorinator's long holds
    raw_holds = sorted([o for o in raw_objects if o["is_hold"] and o["dur"] >= 0.55], key=lambda x: x["t"])
    # Merge adjacent staircase holds (e.g. 67.07..71.60 and 80.66..85.19) into single clean lasers
    merged_holds: list[dict] = []
    for h in raw_holds:
        if merged_holds and h["t"] <= merged_holds[-1]["t_end"] + 0.05:
            merged_holds[-1]["t_end"] = max(merged_holds[-1]["t_end"], h["t_end"])
            merged_holds[-1]["dur"] = merged_holds[-1]["t_end"] - merged_holds[-1]["t"]
        else:
            merged_holds.append(dict(h))

    hold_labels = [
        (52.0, 56.0, "CHŒUR · MIXTURE OF EXPERTS!"),
        (61.0, 64.0, "CHŒUR · EXPERTS!"),
        (66.5, 72.5, "CHŒUR · SEAL THEIR FATE!"),
        (80.0, 86.0, "CHŒUR · RÉSONANCE"),
        (115.5, 120.5, "CHŒUR · STAND ALONE!"),
        (147.0, 150.0, "NO EXPERT REMAINS."),
    ]

    def hold_label(t0: float) -> str:
        for a, b, lbl in hold_labels:
            if a <= t0 <= b:
                return lbl
        return "LASER · MAINTENIR"

    # Build clean candidate stream (exact Mapperatorinator timestamps only!)
    selected_holds: list[dict] = []
    hold_guards: list[tuple[float, float]] = []
    for h in merged_holds:
        # Cap super-long merged holds cleanly to keep rhythm exciting & interactive
        t0 = h["t"]
        t1 = min(h["t_end"], t0 + 3.20)
        if t1 - t0 < 0.55:
            continue
        selected_holds.append({
            "t": round(t0, 4),
            "t_end": round(t1, 4),
            "lane": int(h["lane"]),
            "kind": "hold",
            "choir": t0 >= 50.0,
            "label": hold_label(t0),
            "tone": "climax" if t0 >= 108.5 else ("orange" if t0 >= 50.0 else "cyan"),
        })
        hold_guards.append((t0 - 0.16, t1 + 0.16))

    def in_hold_guard(t: float) -> bool:
        return any(a <= t <= b for a, b in hold_guards)

    # Top-2 Gating schedule aligned to Mapperatorinator's 4-beat bars starting at Boss (98.2s)
    boss_start = 98.0
    gate_pairs = [(0, 1), (1, 2), (2, 3), (0, 3), (0, 2), (1, 3)]
    top2_schedule: list[dict] = []
    last_gt = -9.0
    for bt in beat_times:
        if boss_start <= bt <= 146.5 and (last_gt < 0 or bt - last_gt >= 2.15):
            pair = gate_pairs[len(top2_schedule) % len(gate_pairs)]
            top2_schedule.append({"t": bt, "lanes": [pair[0], pair[1]]})
            last_gt = bt

    # Section-calibrated minimum spacing for single-avatar arrow & Q/S/D/F playability
    # (Mapperatorinator's exact chords & on-beat slots get top priority!)
    def section_params(t: float) -> tuple[float, int]:
        if t < 29.6:
            return 0.44, 1   # Build: ~1.9-2.2 taps/s
        if t < 52.3:
            return 0.34, 2   # Drop / Verse 1: ~2.3-2.6 taps/s
        if t < 98.0:
            return 0.27, 3   # Chorus 1 & Break: ~2.7-3.0 taps/s
        if t < 108.8:
            return 0.26, 4   # Verse 2 Boss: ~2.9-3.1 taps/s
        return 0.25, 5       # Final Chorus Climax: ~3.0-3.3 taps/s

    # Priority score for choosing which exact Mapperatorinator timestamp wins inside a gap:
    # - 2-note chords = strongest musical accents!
    # - Quarter-beat slots on the 106 BPM grid = primary groove!
    def slot_priority(t_sec: float, group: list[dict]) -> float:
        is_chord = len(group) >= 2
        off_q = abs(((t_sec - phase + BEAT_PERIOD / 2) % BEAT_PERIOD) - BEAT_PERIOD / 2)
        off_8 = abs(((t_sec - phase + BEAT_PERIOD / 4) % (BEAT_PERIOD / 2)) - BEAT_PERIOD / 4)
        p = 0.0
        if is_chord:
            p += 3.0
        if off_q < 0.035:
            p += 2.2
        elif off_8 < 0.035:
            p += 1.0
        return p

    # Greedy selection keeping highest-priority Mapperatorinator events within arrow-safe gaps
    candidates: list[dict] = []
    for k_ms in sorted(by_t):
        t_sec = k_ms / 1000.0
        if in_hold_guard(t_sec):
            continue
        grp = by_t[k_ms]
        # Skip raw hold heads already promoted to selected_holds
        if all(o["is_hold"] and o["dur"] >= 0.55 for o in grp):
            continue
        min_gap, tier = section_params(t_sec)
        candidates.append({
            "t": round(t_sec, 4),
            "group": grp,
            "prio": slot_priority(t_sec, grp),
            "min_gap": min_gap,
            "tier": tier,
        })

    # Keep highest priority first while honoring min_gap (ties broken chronologically)
    ordered = sorted(candidates, key=lambda c: (-c["prio"], c["t"]))
    kept_taps: list[dict] = []
    for c in ordered:
        t = c["t"]
        mg = c["min_gap"]
        if any(abs(t - kt["t"]) < max(mg, kt["min_gap"]) * 0.92 for kt in kept_taps):
            continue
        kept_taps.append(c)
    kept_taps.sort(key=lambda c: c["t"])

    # Merge Holds + Taps chronologically and enforce <=1 lane jump under 0.54s (arrow/D-pad playable!)
    timeline: list[dict] = []
    for h in selected_holds:
        timeline.append({"kind": "hold", "t": h["t"], "data": h})
    for c in kept_taps:
        timeline.append({"kind": "tap", "t": c["t"], "data": c})
    timeline.sort(key=lambda x: x["t"])

    notes: list[dict] = []
    prev_lane = 1
    prev_t = 0.0
    for item in timeline:
        if item["kind"] == "hold":
            h = dict(item["data"])
            hl = int(h["lane"])
            dt = h["t"] - prev_t
            if prev_t > 0.0 and abs(hl - prev_lane) > 1 and dt < 0.54:
                hl = prev_lane + (1 if hl > prev_lane else -1)
            h["lane"] = max(0, min(3, hl))
            h["stem"] = h["lane"]
            h["pitch"] = 12 + h["lane"] * 6
            h["tier"] = 3 if h["t"] < 98.0 else 5
            notes.append(h)
            prev_lane = h["lane"]
            prev_t = h["t_end"]
        else:
            c = item["data"]
            t = c["t"]
            grp = c["group"]
            dt = t - prev_t
            # From Mapperatorinator's chord/single note, pick the playable lane (preferring exact outer columns on ties)
            target_lanes = [int(o["lane"]) for o in grp]
            desired = min(target_lanes, key=lambda l: (abs(l - prev_lane) > (1 if (prev_t > 0.0 and dt < 0.54) else 2), -(l in (0, 3)), abs(l - prev_lane)))
            if prev_t > 0.0 and dt < 0.25:
                lane = prev_lane
            elif prev_t > 0.0 and dt < 0.54:
                lane = prev_lane + max(-1, min(1, desired - prev_lane))
            else:
                lane = desired
            lane = max(0, min(3, lane))
            notes.append({
                "t": round(t, 4),
                "t_end": round(t, 4),
                "lane": lane,
                "kind": "tap",
                "choir": False,
                "stem": lane,
                "pitch": 10 + lane * 6,
                "tier": int(c["tier"]),
                "tone": "climax" if t >= 108.5 else ("orange" if t >= 52.0 else "cyan"),
            })
            prev_lane = lane
            prev_t = t

    # Boss Overload Red Hazards ("ESQUIVE !") synced cleanly onto Boss/Climax steps (>= 98.5s)
    last_haz_t = 96.0
    tap_only = [n for n in notes if n["kind"] == "tap"]
    hazards: list[dict] = []
    for i in range(1, len(tap_only)):
        pn = tap_only[i - 1]
        cn = tap_only[i]
        ht = float(cn["t"])
        hl = int(pn["lane"])
        if ht < 98.5 or ht > 144.8:
            continue
        if hl == int(cn["lane"]) or abs(hl - int(cn["lane"])) > 1:
            continue
        if ht - float(pn["t"]) < 0.26:
            continue
        if any(int(n["lane"]) == hl and (ht - 0.35) <= float(n["t"]) <= (ht + 0.55) and float(n["t"]) > float(pn["t"]) + 0.01 for n in notes):
            continue
        if in_hold_guard(ht) or any(abs(ht - h["t"]) < 0.65 for h in selected_holds):
            continue
        if ht - last_haz_t < 4.0:
            continue
        hazards.append({
            "t": round(ht, 4),
            "t_end": round(ht, 4),
            "lane": hl,
            "kind": "hazard",
            "choir": False,
            "stem": hl,
            "pitch": int(cn["pitch"]),
            "tier": int(cn["tier"]),
            "tone": "crimson",
        })
        last_haz_t = ht

    notes.extend(hazards)
    notes.sort(key=lambda x: (x["t"], 1 if x["kind"] == "hazard" else 0))

    # Update config & telemetry
    config["MASTER_BPM"] = MASTER_BPM
    config["BEAT_PHASE_SEC"] = phase
    config["BEAT_PERIOD_SEC"] = round(BEAT_PERIOD, 7)
    config["AUDIO_OFFSET_MS"] = 0.0
    config["SOURCE_BEATMAP"] = "res://moe/mixofexpert_mapperatorinator.osu"
    config["TIMING_WINDOWS_MS"] = {"perfect": 74, "good": 136}
    config["DIFFICULTY_PRESETS"] = {
        "auditeur": {"label": "AUDITEUR", "max_hp": 8,  "bunker_hp": 3, "window_mult": 1.0,  "speed": 1.04, "drop_chance": 0.0, "rank_s": True},
        "confort":  {"label": "CONFORT",  "max_hp": 12, "bunker_hp": 4, "window_mult": 1.18, "speed": 0.94, "drop_chance": 0.0, "rank_s": False},
    }
    CONFIG_PATH.write_text(json.dumps(config, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    telemetry["master_bpm"] = MASTER_BPM
    telemetry["beat_period_sec"] = round(BEAT_PERIOD, 7)
    telemetry["beat_phase_sec"] = phase
    telemetry["beat_times"] = beat_times
    telemetry["bar_times"] = beat_times[::4]
    telemetry["top2_schedule"] = top2_schedule
    telemetry["note_chart"] = notes
    TELEMETRY_PATH.write_text(json.dumps(telemetry, separators=(",", ":")), encoding="utf-8")

    # Summary stats
    play_notes = [n for n in notes if n["kind"] != "hazard"]
    n_tap = sum(1 for n in notes if n["kind"] == "tap")
    n_hold = sum(1 for n in notes if n["kind"] == "hold")
    n_haz = sum(1 for n in notes if n["kind"] == "hazard")
    lanes = [sum(1 for n in play_notes if n["lane"] == l) for l in range(4)]
    fast_sw = sum(1 for i in range(1, len(play_notes)) if play_notes[i]["lane"] != play_notes[i - 1]["lane"] and (play_notes[i]["t"] - play_notes[i - 1]["t_end"]) < 0.24)
    dbl_jmp = sum(1 for i in range(1, len(play_notes)) if abs(play_notes[i]["lane"] - play_notes[i - 1]["lane"]) > 1 and (play_notes[i]["t"] - play_notes[i - 1]["t_end"]) < 0.54)
    print(f"Imported {OSU_PATH.name} -> phase={phase:.4f}s, beats={len(beat_times)}, source_tps={len(tps)}")
    print(f"Chart: total={len(notes)} (tap={n_tap}, holds={n_hold}, hazards={n_haz}) | lanes={lanes} | fast_sw={fast_sw} | dbl_jmp={dbl_jmp}")
    for label, a, b in [("Build 17-30s", 17.0, 29.6), ("Drop/V1 30-52s", 29.6, 52.3),
                        ("Chorus1/Break 52-98s", 52.3, 98.0), ("Verse2 Boss 98-109s", 98.0, 108.8),
                        ("FinChor Climax 109-149s", 108.8, 149.5)]:
        ts = sum(1 for n in notes if n["kind"] == "tap" and a <= n["t"] < b)
        hs = sum(max(0.0, min(b, n["t_end"]) - max(a, n["t"])) for n in notes if n["kind"] == "hold")
        free = max(1.0, (b - a) - hs)
        print(f"  {label:24s}: {ts:3d} taps in {free:4.1f}s free ({ts/free:.2f} taps/s) + {hs:4.1f}s holds")


if __name__ == "__main__":
    main()
