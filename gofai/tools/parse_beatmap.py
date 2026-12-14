#!/usr/bin/env python3
"""Parse a Mapperatorinator-generated .osu beatmap into `gofai/data/gofai_beatmap.json`
for Lethal Beat — GOFAI Edition.

Produces:
- bpm, offset_ms, duration_ms
- beats: chronological quarter-note beats with timestamps, downbeats, kiai flag, bpm
- half_beats: eighth-note offbeats for Overclock dashes and Tier 3-4 rallies
- sections: 4-act narrative structure derived from kiai & note density
  (ACT_1_CALIBRATION, ACT_2_LABYRINTH, ACT_3_EXPERT_BOSS, ACT_4_OVERCLOCK_CLIMAX)
- events: gameplay timeline derived from .osu HitObjects (targets, obstacles,
  power-ups, boss volleys, arena state pulses)
"""

from __future__ import annotations

import json
import math
import statistics
from pathlib import Path

GOFAI_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = GOFAI_DIR / "data"
OUTPUT_JSON = DATA_DIR / "gofai_beatmap.json"


def find_osu_file() -> Path:
    osu_files = sorted(DATA_DIR.glob("*.osu"))
    if not osu_files:
        raise FileNotFoundError(f"No .osu beatmap found in {DATA_DIR}")
    return osu_files[-1]


def parse_osu(path: Path) -> dict:
    section = None
    uninherited_tps: list[dict] = []
    inherited_tps: list[dict] = []
    hit_objects: list[dict] = []
    metadata: dict[str, str] = {}

    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("//"):
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            continue

        if section == "Metadata" and ":" in line:
            k, v = line.split(":", 1)
            metadata[k.strip()] = v.strip()
        elif section == "TimingPoints":
            parts = line.split(",")
            if len(parts) < 2:
                continue
            time_ms = float(parts[0])
            beat_len = float(parts[1])
            meter = int(parts[2]) if len(parts) > 2 else 4
            uninherited = int(parts[6]) if len(parts) > 6 else (1 if beat_len > 0 else 0)
            effects = int(parts[7]) if len(parts) > 7 else 0
            kiai = bool(effects & 1)
            if uninherited == 1 and beat_len > 0:
                uninherited_tps.append({
                    "time_ms": time_ms,
                    "beat_len_ms": beat_len,
                    "bpm": 60000.0 / beat_len,
                    "meter": max(1, meter),
                    "kiai": kiai,
                })
            else:
                inherited_tps.append({
                    "time_ms": time_ms,
                    "sv": -100.0 / beat_len if beat_len < 0 else 1.0,
                    "kiai": kiai,
                })
        elif section == "HitObjects":
            parts = line.split(",")
            if len(parts) < 5:
                continue
            x = int(parts[0])
            y = int(parts[1])
            t_ms = int(parts[2])
            obj_type = int(parts[3])
            hitsound = int(parts[4])
            is_slider = bool(obj_type & 2)
            is_spinner = bool(obj_type & 8)
            is_hold = bool(obj_type & 128)
            is_new_combo = bool(obj_type & 4)
            hit_objects.append({
                "x": x,
                "y": y,
                "time_ms": t_ms,
                "time": round(t_ms / 1000.0, 4),
                "is_slider": is_slider,
                "is_spinner": is_spinner,
                "is_hold": is_hold,
                "is_new_combo": is_new_combo,
                "hitsound": hitsound,
            })

    return {
        "metadata": metadata,
        "uninherited_tps": sorted(uninherited_tps, key=lambda t: t["time_ms"]),
        "inherited_tps": sorted(inherited_tps, key=lambda t: t["time_ms"]),
        "hit_objects": sorted(hit_objects, key=lambda o: o["time_ms"]),
    }


def normalize_bpm(raw_bpm: float) -> float:
    """Keep playable arcade BPM in a comfortable 90..175 BPM range."""
    bpm = raw_bpm
    while bpm > 178.0:
        bpm *= 0.5
    while bpm < 84.0:
        bpm *= 2.0
    return bpm


def build_kiai_intervals(uninherited: list[dict], inherited: list[dict], duration_ms: float) -> list[tuple[float, float]]:
    all_tps = sorted(
        [(t["time_ms"], t["kiai"]) for t in uninherited] + [(t["time_ms"], t["kiai"]) for t in inherited],
        key=lambda x: x[0],
    )
    intervals: list[tuple[float, float]] = []
    cur_start: float | None = None
    for t_ms, kiai in all_tps:
        if kiai and cur_start is None:
            cur_start = t_ms
        elif not kiai and cur_start is not None:
            if t_ms > cur_start:
                intervals.append((cur_start / 1000.0, t_ms / 1000.0))
            cur_start = None
    if cur_start is not None:
        intervals.append((cur_start / 1000.0, duration_ms / 1000.0))
    return intervals


def is_in_intervals(t_sec: float, intervals: list[tuple[float, float]]) -> bool:
    for a, b in intervals:
        if a <= t_sec <= b:
            return True
    return False


def main() -> None:
    osu_path = find_osu_file()
    parsed = parse_osu(osu_path)
    tps = parsed["uninherited_tps"]
    objs = parsed["hit_objects"]

    if not tps:
        tps = [{"time_ms": 0.0, "beat_len_ms": 500.0, "bpm": 120.0, "meter": 4, "kiai": False}]

    # Determine dominant BPM weighted by section duration
    last_obj_ms = float(objs[-1]["time_ms"]) if objs else 180000.0
    duration_ms = max(last_obj_ms + 3000.0, 175000.0)
    duration_sec = duration_ms / 1000.0

    # Pick dominant BPM
    bpm_weights: dict[int, float] = {}
    for i, tp in enumerate(tps):
        t0 = tp["time_ms"]
        t1 = tps[i + 1]["time_ms"] if i + 1 < len(tps) else duration_ms
        nbpm = normalize_bpm(tp["bpm"])
        key = int(round(nbpm * 10))
        bpm_weights[key] = bpm_weights.get(key, 0.0) + max(0.0, t1 - t0)
    dominant_bpm = max(bpm_weights.items(), key=lambda kv: kv[1])[0] / 10.0

    # Anchor offset on first timing point near dominant BPM
    anchor_ms = tps[0]["time_ms"]
    for tp in tps:
        if abs(normalize_bpm(tp["bpm"]) - dominant_bpm) < 1.5:
            anchor_ms = tp["time_ms"]
            break
    beat_len_ms = 60000.0 / dominant_bpm
    offset_ms = anchor_ms % beat_len_ms
    if offset_ms < 0:
        offset_ms += beat_len_ms

    kiai_intervals = build_kiai_intervals(tps, parsed["inherited_tps"], duration_ms)

    # Compute local note density per 4-second window to detect intensity peaks
    # even if Mapperatorinator did not emit explicit kiai flags
    window_sec = 4.0
    n_bins = max(1, int(math.ceil(duration_sec / window_sec)))
    densities = [0] * n_bins
    for o in objs:
        b = min(n_bins - 1, max(0, int(o["time"] // window_sec)))
        densities[b] += 1
    median_density = statistics.median(densities) if densities else 1.0
    high_density_thresh = max(median_density * 1.25, 4.0)

    # Build chronological beats and half-beats
    beats: list[dict] = []
    half_beats: list[dict] = []
    t_ms = offset_ms
    b_idx = 0
    while t_ms <= duration_ms:
        t_sec = round(t_ms / 1000.0, 4)
        bin_i = min(n_bins - 1, max(0, int(t_sec // window_sec)))
        kiai = is_in_intervals(t_sec, kiai_intervals) or (densities[bin_i] >= high_density_thresh)
        beats.append({
            "index": b_idx,
            "time": t_sec,
            "downbeat": (b_idx % 4 == 0),
            "kiai": kiai,
            "bpm": round(dominant_bpm, 2),
        })
        ht_sec = round((t_ms + beat_len_ms * 0.5) / 1000.0, 4)
        if ht_sec * 1000.0 <= duration_ms:
            half_beats.append({
                "index": b_idx,
                "time": ht_sec,
                "kiai": kiai,
            })
        t_ms += beat_len_ms
        b_idx += 1

    # 4-Act structure aligned with the 3-minute track & intensity curve
    t_act2 = round(min(45.0, duration_sec * 0.25), 2)
    t_act3 = round(min(90.0, duration_sec * 0.50), 2)
    t_act4 = round(min(150.0, duration_sec * 0.83), 2)
    sections = [
        {
            "name": "ACT_1_CALIBRATION",
            "label": "ACTE I — CALIBRATION SYMBOLIQUE",
            "start": 0.0,
            "end": t_act2,
            "target_tier": 1,
            "kiai": False,
        },
        {
            "name": "ACT_2_LABYRINTH",
            "label": "ACTE II — LABYRINTHE BOOLÉEN",
            "start": t_act2,
            "end": t_act3,
            "target_tier": 2,
            "kiai": False,
        },
        {
            "name": "ACT_3_EXPERT_BOSS",
            "label": "ACTE III — BOSS : LE SYSTÈME EXPERT",
            "start": t_act3,
            "end": t_act4,
            "target_tier": 3,
            "kiai": True,
        },
        {
            "name": "ACT_4_OVERCLOCK_CLIMAX",
            "label": "ACTE IV — CLIMAX OVERCLOCK",
            "start": t_act4,
            "end": round(duration_sec, 2),
            "target_tier": 4,
            "kiai": True,
        },
    ]

    # Convert .osu HitObjects into rich, paced GOFAI gameplay events
    gate_kinds = ["gate_and", "gate_or", "gate_xor", "gate_not", "punchcard", "decision_tree", "truth_cube"]
    obstacle_kinds = ["deflector_ur", "deflector_dr", "bumper_if", "bumper_xor", "laser_green", "laser_amber", "floor_shock", "teleporter"]
    powerup_kinds = ["gold_card", "vacuum_tube", "chip_shield", "decision_tree", "tape_magnet", "quartz_slow", "floppy_heal", "battery", "bug_malus"]
    boss_attacks = ["proj_volley", "drone_deploy", "turret_beam", "arm_slam", "fireball_burst"]

    events: list[dict] = []
    last_target_t = -10.0
    last_obs_t = -10.0
    last_pup_t = -10.0
    last_boss_t = -10.0

    for idx, o in enumerate(objs):
        t = o["time"]
        if t < 1.5 or t > duration_sec - 3.0:
            continue
        norm_y = max(0.14, min(0.86, o["y"] / 384.0))
        norm_x = max(0.45, min(0.88, 0.48 + (o["x"] / 512.0) * 0.38))

        if t < t_act2:
            # Act 1: Punchcards & Logic Gates on tempo
            if t - last_target_t >= 2.2:
                kind = gate_kinds[idx % len(gate_kinds)]
                events.append({
                    "time": t,
                    "type": "spawn_target",
                    "kind": kind,
                    "nx": round(norm_x, 3),
                    "ny": round(norm_y, 3),
                    "act": 1,
                })
                last_target_t = t
            elif o["is_slider"] and t - last_pup_t >= 14.0:
                events.append({
                    "time": t,
                    "type": "spawn_powerup",
                    "kind": powerup_kinds[(idx // 2) % (len(powerup_kinds) - 1)],
                    "nx": round(0.55 + (idx % 3) * 0.08, 3),
                    "ny": round(norm_y, 3),
                    "act": 1,
                })
                last_pup_t = t

        elif t < t_act3:
            # Act 2: Dynamic obstacles + targets + powerups
            if t - last_obs_t >= 5.5:
                events.append({
                    "time": t,
                    "type": "spawn_obstacle",
                    "kind": obstacle_kinds[idx % len(obstacle_kinds)],
                    "nx": round(0.42 + (o["x"] / 512.0) * 0.28, 3),
                    "ny": round(norm_y, 3),
                    "act": 2,
                })
                last_obs_t = t
            elif t - last_target_t >= 2.4:
                events.append({
                    "time": t,
                    "type": "spawn_target",
                    "kind": gate_kinds[idx % len(gate_kinds)],
                    "nx": round(norm_x, 3),
                    "ny": round(norm_y, 3),
                    "act": 2,
                })
                last_target_t = t
            if (o["is_new_combo"] or o["is_slider"]) and t - last_pup_t >= 11.0:
                events.append({
                    "time": t,
                    "type": "spawn_powerup",
                    "kind": powerup_kinds[idx % len(powerup_kinds)],
                    "nx": round(0.50 + (idx % 4) * 0.06, 3),
                    "ny": round(norm_y, 3),
                    "act": 2,
                })
                last_pup_t = t

        elif t < t_act4:
            # Act 3: Boss Expert System attacks synced to .osu HitObjects
            if t - last_boss_t >= 1.8:
                atk = boss_attacks[idx % len(boss_attacks)]
                events.append({
                    "time": t,
                    "type": "boss_volley",
                    "kind": atk,
                    "ny": round(norm_y, 3),
                    "intensity": 2 if o["is_slider"] else 1,
                    "act": 3,
                })
                last_boss_t = t
            if o["is_new_combo"] and t - last_pup_t >= 13.0:
                events.append({
                    "time": t,
                    "type": "spawn_powerup",
                    "kind": powerup_kinds[idx % (len(powerup_kinds) - 1)],
                    "nx": round(0.46 + (idx % 3) * 0.08, 3),
                    "ny": round(norm_y, 3),
                    "act": 3,
                })
                last_pup_t = t

        else:
            # Act 4: Climax Overclock — frantic boss volleys & overdrive pulses
            if t - last_boss_t >= 1.1:
                atk = boss_attacks[idx % len(boss_attacks)]
                events.append({
                    "time": t,
                    "type": "boss_volley",
                    "kind": atk,
                    "ny": round(norm_y, 3),
                    "intensity": 3,
                    "act": 4,
                })
                last_boss_t = t
            if o["is_new_combo"] and t - last_pup_t >= 10.0:
                events.append({
                    "time": t,
                    "type": "spawn_powerup",
                    "kind": powerup_kinds[idx % (len(powerup_kinds) - 1)],
                    "nx": 0.52,
                    "ny": round(norm_y, 3),
                    "act": 4,
                })
                last_pup_t = t

    events.sort(key=lambda e: e["time"])

    # Build a crisp, 100% playable 4-lane horizontal Rhythm-Pong note chart directly from
    # Mapperatorinator's neural HitObjects (preserving exact musical phrasing & kiai peaks).
    notes: list[dict] = []
    last_note_t = -10.0
    last_lane = 1
    for o in objs:
        t = o["time"]
        if t < 10.5 or t > duration_sec - 2.5:
            continue
        # Ensure single-paddle playability: min gap 0.21s in kiai, 0.27s normally
        bin_i = min(n_bins - 1, max(0, int(t // window_sec)))
        in_kiai = is_in_intervals(t, kiai_intervals) or (densities[bin_i] >= high_density_thresh)
        min_gap = 0.20 if in_kiai else 0.27
        if t - last_note_t < min_gap:
            # Upgrade previous note to an amber overclock note on dense chords/flams
            if notes and (t - last_note_t) < 0.08:
                notes[-1]["kind"] = "overclock"
            continue
        # Map osu! Y (0..384) cleanly to 4 horizontal lanes (0=top .. 3=bottom)
        lane = max(0, min(3, int((o["y"] / 384.0) * 4.0)))
        # Keep fast jumps smooth (at most 2 lanes jump on very fast notes)
        if (t - last_note_t) < 0.30 and abs(lane - last_lane) > 2:
            lane = last_lane + (2 if lane > last_lane else -2)
            lane = max(0, min(3, lane))
        kind = "overclock" if (o["is_slider"] or o["is_new_combo"] and in_kiai) else "normal"
        notes.append({
            "time": round(t, 4),
            "lane": lane,
            "kind": kind,
            "kiai": in_kiai,
            "letter": "",
            "letter_idx": -1,
        })
        last_note_t = t
        last_lane = lane

    # Ear-verified timestamps for ALL 6 "G-O-F-A-I!" vocal calls in GOFAI.mp3:
    # - 1st call of each chorus (sung rock): G — O — F - A - I ([0.000, 0.547, 0.958, 1.368, 1.642])
    # - 2nd call of each chorus (fast robotic burst after "O-O-M"): G-O-F-A-I in 5 even 8ths
    #   ([0.000, 0.240, 0.480, 0.720, 0.960]) all aligned on the SAME lane for a clean rapid burst!
    gofai_call_specs = [
        (47.180,  [0.000, 0.547, 0.958, 1.368, 1.642], [0, 1, 2, 1, 0]),
        (53.920,  [0.000, 0.240, 0.480, 0.720, 0.960], [1, 1, 1, 1, 1]),
        (83.269,  [0.000, 0.547, 0.958, 1.368, 1.642], [1, 0, 1, 2, 3]),
        (90.000,  [0.000, 0.240, 0.480, 0.720, 0.960], [2, 2, 2, 2, 2]),
        (135.660, [0.000, 0.547, 0.958, 1.368, 1.642], [0, 1, 2, 3, 2]),
        (142.380, [0.000, 0.240, 0.480, 0.720, 0.960], [1, 1, 1, 1, 1]),
    ]
    letters = ["G", "O", "F", "A", "I"]

    # Strip any overlapping raw notes within each call window so no stray note shifts the letters
    filtered_notes: list[dict] = []
    for n in notes:
        t = n["time"]
        in_call = any((ct - 0.16) <= t <= (ct + offs[-1] + 0.22) for ct, offs, _ in gofai_call_specs)
        if not in_call:
            filtered_notes.append(n)

    for call_t, offs, pat in gofai_call_specs:
        for k, (off, ch) in enumerate(zip(offs, letters)):
            filtered_notes.append({
                "time": round(call_t + off, 4),
                "lane": pat[k],
                "kind": "overclock",
                "kiai": True,
                "letter": ch,
                "letter_idx": k,
            })

    filtered_notes.sort(key=lambda n: n["time"])

    # Smooth transitions globally so no fast note (< 0.78s gap) ever jumps more than 1 lane
    # (prevents impossible 3->0 jumps right after G-O-F-A-I calls!).
    for i in range(1, len(filtered_notes)):
        prev_n = filtered_notes[i - 1]
        cur_n = filtered_notes[i]
        # Don't alter the choreographed G-O-F-A-I letters themselves
        if cur_n.get("letter"):
            continue
        gap = cur_n["time"] - prev_n["time"]
        max_jump = 1 if gap < 0.78 else 2
        diff = cur_n["lane"] - prev_n["lane"]
        if abs(diff) > max_jump:
            cur_n["lane"] = max(0, min(3, prev_n["lane"] + (max_jump if diff > 0 else -max_jump)))

    notes = filtered_notes

    # Load synced lyrics cues if extracted (gofai/data/gofai_lyrics.json)
    lyrics_path = DATA_DIR / "gofai_lyrics.json"
    lyrics = json.loads(lyrics_path.read_text(encoding="utf-8")) if lyrics_path.exists() else []

    out = {
        "source_osu": osu_path.name,
        "title": parsed["metadata"].get("Title", "Lethal Beat GOFAI"),
        "bpm": round(dominant_bpm, 2),
        "offset_ms": round(offset_ms, 2),
        "duration_ms": round(duration_ms, 1),
        "duration_sec": round(duration_sec, 3),
        "beat_period": round(60.0 / dominant_bpm, 5),
        "total_hit_objects": len(objs),
        "beats": beats,
        "half_beats": half_beats,
        "sections": sections,
        "events": events,
        "notes": notes,
        "lyrics": lyrics,
    }
    OUTPUT_JSON.write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(
        f"Parsed {osu_path.name} -> {OUTPUT_JSON.name}: "
        f"BPM={out['bpm']}, offset={out['offset_ms']}ms, duration={out['duration_sec']}s, "
        f"{len(beats)} beats, {len(notes)} playable notes, {len(lyrics)} lyric cues"
    )


if __name__ == "__main__":
    main()
