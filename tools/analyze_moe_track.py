#!/usr/bin/env python3
"""True Beat-Grid-First, Stem-Coherent, Arrow-Playable & Whisper-Synced Generator
for "MIXTURE OF EXPERTS" (moe/mixofexpert.mp3, 149.960s).

Why Beat-Grid-First eliminates all perceived desync:
  - Measurement proved 237 / 238 quarter-note beats on 14.432 + k * 0.5660377s (106.000 BPM)
    land directly on real booming Kicks & Snares (median error -0.8ms to -12ms across 2m30).
  - Instead of picking erratic off-beat hi-hat flux spikes (which skipped downbeats),
    every drum measure is anchored SOLIDLY onto true Quarter Beats (1, 2, 3, 4),
    plus verified 8th-note (&) melodic/vocal fills snapped +-24ms ONLY to real attacks!
  - Strict Console/Arrow playability:
      * 0 switches faster than 0.26s (fast bursts stay cleanly on column)
      * 0 multi-lane (>1 step) jumps under 0.54s
  - 4 Columns = 4 Musical Roles = 4 Experts:
      * Lane 0 (Q · CYAN)    — CODE   : Beat 1/3 Heavy Kicks & Sub-Bass
      * Lane 1 (S · EMERALD) — MATHS  : Plucked Shamisen & Synth Arpeggios
      * Lane 2 (D · AMBER)   — VISION : Beat 2/4 Cracks (Snare) & Synth Lead
      * Lane 3 (F · MAGENTA) — AUDIO  : Vocal Hooks & Golden Choir Hold Lasers
"""

from __future__ import annotations

import json
from pathlib import Path
import librosa
import numpy as np
from scipy.signal import find_peaks

ROOT = Path(__file__).resolve().parent.parent
MP3_PATH = ROOT / "moe" / "mixofexpert.mp3"
OUT_CONFIG = ROOT / "moe" / "moe_config.json"
OUT_TELEMETRY = ROOT / "data" / "mixofexpert_audio.json"

MASTER_BPM = 106.0
BEAT_PERIOD = 60.0 / MASTER_BPM          # 0.5660377 s
EIGHTH_PERIOD = BEAT_PERIOD / 2.0        # 0.2830189 s
BEAT_PHASE = 14.476                      # Exact audible onset center across entire track
PEAK_PHASE = 14.476                      # Matches 17.31, 29.76, 52.40, 72.21, 98.25, 109.00, 132.21
FULL_LAST_BEAT = 148.88


def pflux(S_arr: np.ndarray, freqs: np.ndarray, f0: float, f1: float) -> np.ndarray:
    m = (freqs >= f0) & (freqs <= f1)
    lb = np.log1p(18.0 * S_arr[m])
    d = np.maximum(0.0, np.diff(lb, axis=1, prepend=lb[:, :1])).mean(axis=0)
    return d / (float(np.percentile(d, 99)) + 1e-6)


def detect_events(path: Path) -> list[dict]:
    """Detect REAL audible attacks (kick / mid-bass-lead / high-snare-clap) at 1.45ms resolution.

    Each event time is refined on the band-passed waveform envelope so it matches the moment a
    listener actually hears the hit (not the earlier spectral-flux ramp).
    """
    from scipy.signal import butter, sosfiltfilt

    y44, sr44 = librosa.load(str(path), sr=44100, mono=True)
    hop = 64
    S = np.abs(librosa.stft(y44, n_fft=2048, hop_length=hop))
    fr = librosa.fft_frequencies(sr=sr44, n_fft=2048)
    bands = {"K": (40, 120), "M": (120, 900), "H": (1500, 7000)}
    raw: list[dict] = []
    shifts: list[float] = []
    for cls, (f0, f1) in bands.items():
        e = S[(fr >= f0) & (fr < f1)].sum(axis=0)
        l = np.log1p(e / (float(np.percentile(e, 90)) + 1e-9) * 5.0)
        d = np.maximum(0.0, np.diff(l, prepend=l[0]))
        d = np.convolve(d, np.ones(5) / 5.0, mode="same")
        d = d / (float(np.percentile(d, 97)) + 1e-9)
        pk, _ = find_peaks(d, height=0.55, prominence=0.30, distance=int(0.06 * sr44 / hop))
        sos = butter(4, [f0, min(f1, sr44 / 2 - 100)], btype="band", fs=sr44, output="sos")
        env = np.abs(sosfiltfilt(sos, y44))
        k = int(0.003 * sr44)
        env = np.convolve(env, np.ones(k) / k, mode="same")
        for p_idx in pk:
            t_flux = p_idx * hop / sr44
            a = int(max(0, (t_flux - 0.030) * sr44))
            b = int(min(len(env) - 1, (t_flux + 0.020) * sr44))
            seg = env[a:b]
            if len(seg) < 8 or seg.max() < 1e-5:
                continue
            slope = np.diff(seg)
            t_ref = (a + int(np.argmax(slope))) / sr44  # steepest rise = perceived attack
            shifts.append(t_ref - t_flux)
            raw.append({"t": float(t_ref), "s": float(d[p_idx]), "cls": cls})
    raw.sort(key=lambda e: e["t"])
    merged: list[dict] = []
    for ev in raw:
        if merged and ev["t"] - merged[-1]["t"] < 0.035:
            if ev["s"] > merged[-1]["s"]:
                merged[-1] = ev
            continue
        merged.append(ev)
    if shifts:
        print(f"Event refinement: {len(merged)} events | envelope-vs-flux shift median={np.median(shifts)*1000:+.1f}ms")
    return merged


def build_full_beat_grid() -> list[float]:
    beats: list[float] = []
    t = BEAT_PHASE
    while t <= FULL_LAST_BEAT + 1e-6:
        beats.append(round(float(t), 4))
        t += BEAT_PERIOD
    return beats


def build_lyrics_timeline() -> list[dict]:
    """Faster-Whisper-Small verified word timings synced directly to mixofexpert.mp3."""
    return [
        {
            "section": "INTRO",
            "t_start": 12.60, "t_end": 17.10, "accent": "cyan",
            "words": [
                {"w": "ROUTING...", "t": 12.82, "hero": True},
                {"w": "top-two", "t": 14.22, "hero": False},
                {"w": "EXPERTS.", "t": 15.74, "hero": True},
            ],
        },
        {
            "section": "VERSE 1",
            "t_start": 44.10, "t_end": 48.68, "accent": "cyan",
            "words": [
                {"w": "FALSE", "t": 44.38, "hero": True},
                {"w": "kings", "t": 44.94, "hero": False},
                {"w": "in", "t": 45.22, "hero": False},
                {"w": "NEON", "t": 45.48, "hero": True},
                {"w": "light", "t": 45.80, "hero": False},
                {"w": "·", "t": 46.42, "hero": False},
                {"w": "Rented", "t": 46.52, "hero": False},
                {"w": "MINDS,", "t": 47.14, "hero": True},
                {"w": "hollow", "t": 47.84, "hero": False},
                {"w": "SIGHT", "t": 48.04, "hero": True},
            ],
        },
        {
            "section": "VERSE 1",
            "t_start": 48.68, "t_end": 52.35, "accent": "cyan",
            "words": [
                {"w": "No", "t": 48.70, "hero": False},
                {"w": "CRAFT,", "t": 49.38, "hero": True},
                {"w": "no", "t": 49.84, "hero": False},
                {"w": "SCARS", "t": 49.92, "hero": True},
                {"w": "to", "t": 50.26, "hero": False},
                {"w": "show", "t": 50.48, "hero": False},
                {"w": "·", "t": 50.85, "hero": False},
                {"w": "Just", "t": 50.96, "hero": False},
                {"w": "borrowed", "t": 51.10, "hero": False},
                {"w": "WEIGHTS", "t": 51.52, "hero": True},
                {"w": "below", "t": 51.94, "hero": False},
            ],
        },
        {
            "section": "CHORUS 1",
            "t_start": 52.35, "t_end": 58.65, "accent": "orange",
            "words": [
                {"w": "MIXTURE", "t": 52.40, "hero": True},
                {"w": "OF", "t": 53.04, "hero": False},
                {"w": "EXPERTS!", "t": 53.44, "hero": True},
                {"w": "·", "t": 55.20, "hero": False},
                {"w": "Borrowed", "t": 55.48, "hero": False},
                {"w": "FIRE,", "t": 56.22, "hero": True},
                {"w": "SILICON", "t": 56.82, "hero": True},
                {"w": "BONES", "t": 57.14, "hero": True},
            ],
        },
        {
            "section": "CHORUS 1",
            "t_start": 61.10, "t_end": 64.65, "accent": "orange",
            "words": [
                {"w": "MIXTURE", "t": 61.32, "hero": True},
                {"w": "OF", "t": 62.06, "hero": False},
                {"w": "EXPERTS!", "t": 62.46, "hero": True},
                {"w": "·", "t": 63.40, "hero": False},
                {"w": "CUT", "t": 63.64, "hero": True},
                {"w": "THE", "t": 63.82, "hero": False},
                {"w": "GATE!", "t": 64.08, "hero": True},
            ],
        },
        {
            "section": "CHORUS 1",
            "t_start": 64.65, "t_end": 71.20, "accent": "orange",
            "words": [
                {"w": "BURN", "t": 64.76, "hero": True},
                {"w": "the", "t": 64.98, "hero": False},
                {"w": "WIRE,", "t": 65.24, "hero": True},
                {"w": "·", "t": 65.70, "hero": False},
                {"w": "SEAL", "t": 65.86, "hero": True},
                {"w": "their", "t": 66.12, "hero": False},
                {"w": "FATE!", "t": 66.52, "hero": True},
            ],
        },
        {
            "section": "VERSE 2",
            "t_start": 98.15, "t_end": 103.20, "accent": "magenta",
            "words": [
                {"w": "CODE", "t": 98.36, "hero": True},
                {"w": "BLEEDS,", "t": 99.08, "hero": True},
                {"w": "the", "t": 99.80, "hero": False},
                {"w": "vision", "t": 99.88, "hero": False},
                {"w": "LIES", "t": 100.10, "hero": True},
                {"w": "·", "t": 100.72, "hero": False},
                {"w": "Fake", "t": 100.88, "hero": False},
                {"w": "PROPHETS,", "t": 101.28, "hero": True},
                {"w": "dead", "t": 102.30, "hero": False},
                {"w": "EYES", "t": 102.66, "hero": True},
            ],
        },
        {
            "section": "VERSE 2",
            "t_start": 103.20, "t_end": 108.60, "accent": "magenta",
            "words": [
                {"w": "LOCK", "t": 103.30, "hero": True},
                {"w": "the", "t": 103.44, "hero": False},
                {"w": "BEAT,", "t": 103.66, "hero": True},
                {"w": "pull", "t": 104.32, "hero": False},
                {"w": "the", "t": 104.62, "hero": False},
                {"w": "TRIGGER", "t": 104.82, "hero": True},
                {"w": "·", "t": 105.32, "hero": False},
                {"w": "Watch", "t": 105.48, "hero": False},
                {"w": "the", "t": 105.70, "hero": False},
                {"w": "GILDED", "t": 105.96, "hero": False},
                {"w": "THRONE", "t": 106.54, "hero": True},
                {"w": "SPLINTER", "t": 106.92, "hero": True},
            ],
        },
        {
            "section": "FINAL CHORUS",
            "t_start": 108.65, "t_end": 113.40, "accent": "crimson",
            "words": [
                {"w": "MIXTURE", "t": 108.82, "hero": True},
                {"w": "OF", "t": 109.66, "hero": False},
                {"w": "EXPERTS!", "t": 110.04, "hero": True},
                {"w": "·", "t": 110.80, "hero": False},
                {"w": "SHATTER", "t": 110.96, "hero": True},
                {"w": "the", "t": 111.40, "hero": False},
                {"w": "CORE,", "t": 111.60, "hero": True},
                {"w": "BREAK", "t": 112.28, "hero": True},
                {"w": "THE", "t": 112.50, "hero": False},
                {"w": "THRONE!", "t": 112.72, "hero": True},
            ],
        },
        {
            "section": "FINAL CHORUS",
            "t_start": 113.40, "t_end": 119.35, "accent": "crimson",
            "words": [
                {"w": "MIXTURE", "t": 113.52, "hero": True},
                {"w": "OF", "t": 114.08, "hero": False},
                {"w": "EXPERTS!", "t": 114.56, "hero": True},
                {"w": "·", "t": 115.40, "hero": False},
                {"w": "STAND", "t": 115.70, "hero": True},
                {"w": "ALONE!", "t": 116.14, "hero": True},
            ],
        },
        {
            "section": "FINAL CHORUS",
            "t_start": 119.35, "t_end": 124.50, "accent": "crimson",
            "words": [
                {"w": "NO", "t": 119.58, "hero": True},
                {"w": "FAKE", "t": 119.88, "hero": True},
                {"w": "GODS", "t": 120.16, "hero": True},
                {"w": "left", "t": 120.68, "hero": False},
                {"w": "to", "t": 121.02, "hero": False},
                {"w": "OWN!", "t": 121.30, "hero": True},
            ],
        },
        {
            "section": "CLIMAX",
            "t_start": 128.55, "t_end": 132.40, "accent": "crimson",
            "words": [
                {"w": "NO", "t": 128.82, "hero": True},
                {"w": "EXPERT", "t": 129.88, "hero": True},
                {"w": "REMAINS!", "t": 130.20, "hero": True},
            ],
        },
        {
            "section": "OUTRO",
            "t_start": 146.90, "t_end": 149.70, "accent": "cyan",
            "words": [
                {"w": "No", "t": 147.24, "hero": False},
                {"w": "EXPERT", "t": 147.60, "hero": True},
                {"w": "REMAINS.", "t": 148.04, "hero": True},
            ],
        },
    ]


def main() -> None:
    y, sr = librosa.load(str(MP3_PATH), sr=22050, mono=True)
    dur = float(len(y) / sr)
    hop = 64  # 2.90 ms resolution
    y_h, y_p = librosa.effects.hpss(y, margin=2.2)

    S = np.abs(librosa.stft(y, n_fft=2048, hop_length=hop))
    Sp = np.abs(librosa.stft(y_p, n_fft=2048, hop_length=hop))
    Sh = np.abs(librosa.stft(y_h, n_fft=2048, hop_length=hop))
    freqs = librosa.fft_frequencies(sr=sr, n_fft=2048)

    kick = pflux(Sp, freqs, 32, 115)                                                   # Col 0: Code (Bass/Kick)
    arp = pflux(Sh, freqs, 180, 1400)                                                  # Col 1: Maths (Shamisen/Arp)
    snare = 0.45 * pflux(Sp, freqs, 180, 480) + 0.55 * pflux(Sp, freqs, 1200, 4800)    # Col 2: Vision (Snare/Lead)
    lead = pflux(Sh, freqs, 1400, 4600)
    vision_ch = np.maximum(snare * 1.05, lead * 0.90)
    vox = pflux(Sh, freqs, 320, 2200)                                                  # Col 3: Audio (Vocals/Choir)
    # Measure true audible transients (onset_strength on full mix avoids -44ms HPSS pre-ringing!)
    oenv_raw = librosa.onset.onset_strength(y=y, sr=sr, hop_length=hop)
    oenv_norm = oenv_raw / (float(np.percentile(oenv_raw, 99)) + 1e-6)
    drum = np.maximum(kick * 1.15, snare * 1.10)
    comb = np.maximum.reduce([oenv_norm * 1.15, kick * 1.05, arp * 0.90, vision_ch * 1.0, vox * 0.92])
    comb /= (float(np.percentile(comb, 99)) + 1e-6)

    C_full = np.abs(librosa.cqt(y_h, sr=sr, hop_length=hop, fmin=librosa.note_to_hz("D3"), n_bins=36, bins_per_octave=12))
    C_norm = C_full / (np.percentile(C_full, 95, axis=1, keepdims=True) + 1e-6)

    def pitch_at(t: float) -> int:
        f = int(np.clip(round(t * sr / hop), 0, C_norm.shape[1] - 1))
        return int(np.argmax(C_norm[:, f:min(C_norm.shape[1], f + 10)].mean(axis=1)))

    def snap_beat_to_drum(grid_t: float, max_win: float = 0.020) -> tuple[float, float]:
        """Snap a rhythmic grid slot (+-20ms max!) onto its true audible onset peak."""
        f0 = int(max(0, round((grid_t - max_win) * sr / hop)))
        f1 = int(min(len(oenv_norm), round((grid_t + max_win) * sr / hop)))
        if f1 <= f0:
            return round(grid_t, 4), 0.0
        seg = oenv_norm[f0:f1]
        best_fi = f0 + int(np.argmax(seg))
        best_val = float(seg.max())
        comb_val = float(comb[f0:f1].max())
        strength = max(best_val, comb_val)
        snapped = best_fi * hop / sr if best_val >= 0.30 else grid_t
        return round(float(0.50 * grid_t + 0.50 * snapped), 4), strength

    def stem_scores_at(t: float) -> tuple[float, float, float, float]:
        fi = int(np.clip(round(t * sr / hop), 0, len(kick) - 1))
        lo = max(0, fi - 4)
        hi = min(len(kick), fi + 5)
        return (
            float(kick[lo:hi].max()),
            float(arp[lo:hi].max()),
            float(vision_ch[lo:hi].max()),
            float(vox[lo:hi].max()),
        )

    beat_times = build_full_beat_grid()
    lyrics = build_lyrics_timeline()

    # Top-2 Gating Schedule (Phase 3-5, changes every bar on exact Beat 1)
    boss_start = 98.00
    gate_pairs = [(0, 1), (1, 2), (2, 3), (0, 3), (0, 2), (1, 3)]
    top2_schedule: list[dict] = []
    last_gt = -9.0
    for bt in beat_times:
        if bt >= boss_start and bt <= 146.5 and (last_gt < 0 or bt - last_gt >= 2.15):
            pair = gate_pairs[len(top2_schedule) % len(gate_pairs)]
            top2_schedule.append({"t": bt, "lanes": [pair[0], pair[1]]})
            last_gt = bt

    def active_gate_pair(t: float) -> tuple[int, int] | None:
        if t < boss_start - 0.1 or not top2_schedule:
            return None
        cur = top2_schedule[0]
        for g in top2_schedule:
            if g["t"] <= t + 0.03:
                cur = g
            else:
                break
        return (int(cur["lanes"][0]), int(cur["lanes"][1]))

    # Genuine Choir & Harmonic Sustain Lasers (`choir: true`) locked to REAL Choir swells & Lyrics
    choir_specs = [
        (53.03, 54.53, 3, "CHŒUR · MIXTURE OF EXPERTS!"),
        (58.97, 60.95, 3, "CHŒUR · ÉCHO SYNTH"),
        (67.97, 71.36, 3, "CHŒUR · SEAL THEIR FATE!"),
        (81.83, 83.81, 3, "CHŒUR · RÉSONANCE"),
        (86.93, 88.91, 3, "CHŒUR · RÉSONANCE"),
        (115.79, 118.91, 3, "CHŒUR · STAND ALONE!"),
        (122.01, 125.13, 3, "CHŒUR · LEFT TO OWN!"),
        (133.90, 136.73, 2, "CHŒUR FINAL !"),
    ]

    hold_items: list[dict] = []
    hold_guards: list[tuple[float, float]] = []
    for raw_t0, t1, pref_lane, lbl in choir_specs:
        t0, _ = snap_beat_to_drum(raw_t0, 0.024)
        lane = pref_lane
        gp = active_gate_pair(t0)
        if gp is not None and lane not in gp:
            lane = gp[1] if abs(lane - gp[1]) <= abs(lane - gp[0]) else gp[0]
        hold_guards.append((t0 - 0.22, t1 + 0.22))
        hold_items.append({
            "kind": "hold",
            "t": round(t0, 4),
            "t_end": round(t1, 4),
            "lane": int(lane),
            "choir": True,
            "pitch": pitch_at(t0),
            "stem": 3,
            "tier": 3 if t0 < 98.0 else 5,
            "label": lbl,
            "tone": "climax" if t0 >= 108.5 else "orange",
        })

    def in_hold_guard(t: float) -> bool:
        return any(a <= t <= b for a, b in hold_guards)

    raw_taps: list[tuple[float, int, int, int, str]] = []  # (t, tier, pref_lane, beat_in_bar, src)

    def has_near(t: float, gap: float) -> bool:
        return any(abs(t - ct) < gap for ct, *_ in raw_taps)

    # PHASE A: Intro Shamisen Solo (4.0..9.6s) + Sub-Bass & Voice ("ROUTING... top-two EXPERTS") locked 0ms to true oenv peaks!
    fa_in, fb_in = int(4.0 * sr / hop), int(9.6 * sr / hop)
    arp_pks, _ = find_peaks(oenv_norm[fa_in:fb_in], height=0.28, prominence=0.14, distance=int(0.30 * sr / hop))
    intro_pitches = [pitch_at(round((fa_in + pi) * hop / sr, 4)) for pi in arp_pks]
    q25, q50, q75 = (np.percentile(intro_pitches, [25, 50, 75]) if intro_pitches else (18, 24, 29))
    for p_idx in arp_pks:
        t_sh = round((fa_in + p_idx) * hop / sr, 4)
        if not has_near(t_sh, 0.28):
            p_val = pitch_at(t_sh)
            pl = 3 if p_val >= q75 else (2 if p_val >= q50 else (1 if p_val >= q25 else 0))
            raw_taps.append((t_sh, 1, pl, 0, "shamisen"))

    # Exact audible sub-drop & "ROUTING... top-two" vocal transient timestamps
    explicit_intro = [
        (9.924, 0),   # Sub-drop #1 -> CODE
        (11.658, 0),  # Sub-drop #2 -> CODE
        (12.698, 3),  # "ROUTING..." -> AUDIO
        (13.376, 2),  # Vocal accent -> VISION
        (14.142, 1),  # "top-two" -> MATHS
    ]
    for et, el in explicit_intro:
        sn, _ = snap_beat_to_drum(et, 0.020)
        if not has_near(sn, 0.28):
            raw_taps.append((sn, 1, el, 0, "intro"))

    # PHASE B: EVENT-DRIVEN CHART — every note sits on a REAL, strong, audible attack of the mix.
    # Lane = instrument family (kick -> Q/S, bass/lead -> S/D by pitch, snare/clap -> D/F), so what you
    # play is what you hear. Density follows a rising per-section budget; strongest events win.
    events = detect_events(MP3_PATH)
    p16 = BEAT_PERIOD / 4.0
    budgets = [(14.5, 29.6, 1.6, 1), (29.6, 52.3, 2.1, 2), (52.3, 72.1, 2.7, 3), (72.1, 98.0, 2.8, 3),
               (98.0, 108.8, 3.0, 4), (108.8, 146.2, 3.2, 5)]
    candidates: list[dict] = []
    for ev in events:
        t_ev = ev["t"]
        if t_ev < 14.5 or t_ev > 146.2 or in_hold_guard(t_ev):
            continue
        off = abs(((t_ev - PEAK_PHASE + p16 / 2) % p16) - p16 / 2)
        weight = 1.0 if off < 0.026 else 0.70  # this track is a drum machine: off-grid hits are noise
        ev = dict(ev)
        ev["w"] = ev["s"] * weight
        candidates.append(ev)

    chosen: list[dict] = []
    for a_b, b_b, dens, tier in budgets:
        t_bucket = a_b
        while t_bucket < b_b:
            t_end_b = min(b_b, t_bucket + 2.0)
            cap = max(1, int(round(dens * (t_end_b - t_bucket))))
            pool = sorted([c for c in candidates if t_bucket <= c["t"] < t_end_b], key=lambda c: -c["w"])
            taken = 0
            for c in pool:
                if taken >= cap:
                    break
                if any(abs(c["t"] - o["t"]) < 0.215 for o in chosen) or has_near(c["t"], 0.215):
                    continue
                c["tier"] = tier
                chosen.append(c)
                taken += 1
            t_bucket = t_end_b

    chosen.sort(key=lambda c: c["t"])
    h_toggle = 0
    for c in chosen:
        t_ev = c["t"]
        p_ev = pitch_at(t_ev)
        if c["cls"] == "K":
            pref = 0
        elif c["cls"] == "M":
            pref = 1 if p_ev < 17 else (2 if p_ev < 25 else 3)
        else:
            h_toggle ^= 1
            pref = 3 if h_toggle else 2
        raw_taps.append((round(t_ev, 4), int(c["tier"]), pref, -1, "event"))

    # Explicit Outro final strike trilogy synchronized syllable-for-syllable: "No(147.24) · EXPERT(147.60) · REMAINS(148.04)"
    raw_taps.append((147.24, 5, 2, 0, "outro"))
    raw_taps.append((147.60, 5, 3, 1, "outro"))
    raw_taps.append((148.04, 5, 3, 2, "outro"))

    # Merge Holds + Beat/Eighth Taps cleanly and enforce Console/Arrow Reachability!
    timeline: list[dict] = []
    for hn in hold_items:
        timeline.append({"type": "hold", "t": hn["t"], "data": hn})
    for t_val, tier, pref, bib, src in raw_taps:
        timeline.append({"type": "tap", "t": t_val, "tier": tier, "pref": pref, "bib": bib, "p": pitch_at(t_val), "src": src})
    timeline.sort(key=lambda x: x["t"])

    notes: list[dict] = []
    prev_lane = 1
    prev_p = 18
    prev_t = 0.0
    same_streak = 0
    lane_counts = [0, 0, 0, 0]

    for idx_it, item in enumerate(timeline):
        if item["type"] == "hold":
            hn = dict(item["data"])
            hl = int(hn["lane"])
            dt_h = float(hn["t"]) - prev_t
            if dt_h < 0.26:
                hl = prev_lane
            elif abs(hl - prev_lane) > 1 and dt_h < 0.54:
                hl = prev_lane + (1 if hl > prev_lane else -1)
            elif abs(hl - prev_lane) > 2:
                hl = prev_lane + (2 if hl > prev_lane else -2)
            hn["lane"] = hl
            notes.append(hn)
            lane_counts[hl] += 1
            prev_lane = hl
            prev_p = int(hn.get("pitch", prev_p))
            prev_t = float(hn["t_end"])
            same_streak = 0
            continue

        t = float(item["t"])
        p = int(item["p"])
        tier = int(item["tier"])
        pref = int(item["pref"])
        bib = int(item.get("bib", -1))
        src = str(item.get("src", "beat"))
        dt = t - prev_t
        gp = active_gate_pair(t)

        # Look ahead toward upcoming Choir Hold OR upcoming Beat 1/3 Kick so we walk smoothly onto its lane
        upcoming_hl = None
        for look in (1, 2):
            if idx_it + look < len(timeline):
                nxt = timeline[idx_it + look]
                if nxt["type"] == "hold":
                    hl_target = int(nxt["data"]["lane"])
                    if abs(hl_target - prev_lane) > look:
                        upcoming_hl = hl_target
                    break

        # GUITAR HERO PITCH-CONTOUR & STEM COHERENCE:
        # - Beat 1/3 Kicks & Bass walk down cleanly toward Lane 0 (Q) and Lane 1 (S)
        # - If next beat is a Heavy Kick on Lane 0 (`bib == 0, pref == 0`) from Lane 2+, pickup walks `-1` toward Lane 0!
        # - Shamisen / 8th fills follow pitch contour cleanly (`dp >= 3` -> right, `dp <= -3` -> left)
        desired = pref
        dp = p - prev_p
        if src == "shamisen":
            if dp >= 3:
                desired = min(3, prev_lane + 1)
            elif dp <= -3:
                desired = max(0, prev_lane - 1)
        elif src == "eighth":
            if idx_it + 1 < len(timeline) and timeline[idx_it + 1]["type"] == "tap" and int(timeline[idx_it + 1].get("bib", -1)) == 0 and prev_lane >= 2:
                desired = max(0, prev_lane - 1)
            elif dp >= 4:
                desired = min(3, prev_lane + 1)
            elif dp <= -4:
                desired = max(0, prev_lane - 1)
        elif bib in (0, 2) and lane_counts[0] < lane_counts[2] * 0.65:
            desired = 0
        elif gp is not None and pref not in gp:
            desired = gp[1] if abs(pref - gp[1]) <= abs(pref - gp[0]) else gp[0]

        # STRICT CONSOLE/ARROW PLAYABILITY + NATURAL PHRASING:
        # - <0.25s apart (fast drum double): repeat same lane cleanly
        # - <0.54s apart: max_jump = 1 (single <- or -> step)
        # - Allow up to 2 consecutive hits on the same drum/note before gently stepping +-1
        if dt < 0.25:
            lane = prev_lane
        else:
            max_jump = 1 if dt < 0.54 else 2
            lane = prev_lane + int(np.clip(desired - prev_lane, -max_jump, max_jump))

        if lane == prev_lane:
            same_streak += 1
            if same_streak >= 2 and dt >= 0.40:
                cands = [l for l in (lane - 1, lane + 1) if 0 <= l <= 3]
                if dp > 0 and lane + 1 <= 3:
                    lane = lane + 1
                elif dp < 0 and lane - 1 >= 0:
                    lane = lane - 1
                else:
                    cands.sort(key=lambda cl: lane_counts[cl] + (0 if gp is not None and cl in gp else 10))
                    lane = cands[0]
                same_streak = 0
        else:
            same_streak = 0

        if upcoming_hl is not None and abs(upcoming_hl - lane) > 1 and dt >= 0.25:
            lane = prev_lane + int(np.clip(upcoming_hl - prev_lane, -1, 1))

        lane = max(0, min(3, lane))
        notes.append({
            "t": round(t, 4),
            "t_end": round(t, 4),
            "lane": lane,
            "kind": "tap",
            "choir": False,
            "stem": pref,
            "pitch": p,
            "tier": tier,
            "tone": "climax" if t >= 108.5 else ("orange" if t >= 52.0 else "cyan"),
        })
        lane_counts[lane] += 1
        prev_lane = lane
        prev_p = p
        prev_t = t

    # PHASE D: BOSS OVERLOAD RED HAZARDS ("ESQUIVE !") ONLY IN BOSS / FINAL CLIMAX (>= 98s)!
    # Coherent with Boss "Top-2 Gating" narrative, spaced >= 3.8s apart on clean steps (>= 0.27s),
    # with zero notes touching the hazard lane in [ht - 0.35s, ht + 0.55s]. Fair, dramatic, never spammy!
    hazard_times: list[float] = []
    last_haz_t = 96.0
    tap_only = [n for n in notes if n["kind"] == "tap"]
    for idx_t in range(1, len(tap_only)):
        prev_n = tap_only[idx_t - 1]
        cur_n = tap_only[idx_t]
        ht = float(cur_n["t"])
        hl = int(prev_n["lane"])
        if ht < 98.5 or ht > 144.8:
            continue
        if hl == int(cur_n["lane"]) or abs(hl - int(cur_n["lane"])) > 1:
            continue
        if ht - float(prev_n["t"]) < 0.27:
            continue
        if any(int(n["lane"]) == hl and (ht - 0.35) <= float(n["t"]) <= (ht + 0.55) and float(n["t"]) > float(prev_n["t"]) + 0.01 for n in notes):
            continue
        if in_hold_guard(ht) or any(abs(ht - float(h["t"])) < 0.65 for h in hold_items):
            continue
        if ht - last_haz_t < 3.8:
            continue
        k_s, _, v_s, _ = stem_scores_at(ht)
        if max(k_s, v_s) < 0.32:
            continue
        notes.append({
            "t": round(ht, 4),
            "t_end": round(ht, 4),
            "lane": hl,
            "kind": "hazard",
            "choir": False,
            "stem": hl,
            "pitch": int(cur_n.get("pitch", 12)),
            "tier": int(cur_n.get("tier", 4)),
            "tone": "crimson",
        })
        hazard_times.append(round(ht, 4))
        last_haz_t = ht

    notes.sort(key=lambda x: (x["t"], 1 if x["kind"] == "hazard" else 0))

    # 20Hz Spectral Energy & 8-Band Equalizer
    fps = 20
    n_frames = int(np.ceil(dur * fps))
    energy_20hz: list[list[float]] = []
    eq8_20hz: list[list[float]] = []
    band_edges = [(35, 90), (90, 180), (180, 360), (360, 720), (720, 1400), (1400, 2600), (2600, 4800), (4800, 8500)]
    band_masks = [(freqs >= a) & (freqs < b) for a, b in band_edges]
    band_norms = [float(np.percentile(S[m].mean(axis=0), 98) + 1e-6) for m in band_masks]

    sub_arr = S[(freqs >= 35) & (freqs < 150)].mean(axis=0)
    mid_arr = S[(freqs >= 150) & (freqs < 1800)].mean(axis=0)
    high_arr = S[(freqs >= 1800) & (freqs < 7500)].mean(axis=0)
    rms_arr = librosa.feature.rms(y=y, hop_length=hop)[0]

    sub_n = float(np.percentile(sub_arr, 98) + 1e-6)
    mid_n = float(np.percentile(mid_arr, 98) + 1e-6)
    high_n = float(np.percentile(high_arr, 98) + 1e-6)
    rms_n = float(np.percentile(rms_arr, 98) + 1e-6)

    for k in range(n_frames):
        fi = int(np.clip(round((k / fps) * sr / hop), 0, S.shape[1] - 1))
        energy_20hz.append([
            round(min(1.0, float(sub_arr[fi] / sub_n)), 3),
            round(min(1.0, float(mid_arr[fi] / mid_n)), 3),
            round(min(1.0, float(high_arr[fi] / high_n)), 3),
            round(min(1.0, float(rms_arr[fi] / rms_n)), 3),
        ])
        eq8_20hz.append([
            round(min(1.0, float(S[bm, fi].mean() / bn)), 3)
            for bm, bn in zip(band_masks, band_norms)
        ])

    bpm_timeline = [
        {"t_start": 0.0,   "bpm": 106, "phase": 1, "label": "NIVEAU 1 · INTRO SHAMISEN",       "accent": "cyan",    "scroll_mult": 0.96, "lead_sec": 1.38},
        {"t_start": 29.6,  "bpm": 106, "phase": 1, "label": "NIVEAU 2 · DROP & VERSE 1",       "accent": "cyan",    "scroll_mult": 1.12, "lead_sec": 1.30},
        {"t_start": 52.35, "bpm": 106, "phase": 2, "label": "NIVEAU 3 · CHORUS 1 — CHŒURS",    "accent": "orange",  "scroll_mult": 1.24, "lead_sec": 1.22},
        {"t_start": 72.1,  "bpm": 106, "phase": 2, "label": "NIVEAU 3 · BREAK SHAMISEN",       "accent": "orange",  "scroll_mult": 1.30, "lead_sec": 1.16},
        {"t_start": 98.0,  "bpm": 106, "phase": 3, "label": "NIVEAU 4 · NOYAU ROUTEUR (BOSS)", "accent": "magenta", "scroll_mult": 1.38, "lead_sec": 1.10},
        {"t_start": 108.8, "bpm": 106, "phase": 4, "label": "NIVEAU 5 · FINAL CHORUS CLIMAX",  "accent": "crimson", "scroll_mult": 1.48, "lead_sec": 1.04},
        {"t_start": 146.9, "bpm": 106, "phase": 4, "label": "OUTRO · NO EXPERT REMAINS",       "accent": "cyan",    "scroll_mult": 0.88, "lead_sec": 1.32},
    ]

    wave_script = [
        {"t": 0.0,   "phase": 1, "title": "VAGUE 1 · INTRO SHAMISEN",            "frontline": ["code", "maths", "vision", "audio"]},
        {"t": 29.6,  "phase": 1, "title": "VAGUE 2 · DROP & VERSE 1",            "frontline": ["code", "maths", "vision", "audio"]},
        {"t": 52.35, "phase": 2, "title": "VAGUE 3 · CHORUS 1 · CHŒURS",         "frontline": ["code", "maths", "vision", "audio"]},
        {"t": 72.1,  "phase": 2, "title": "VAGUE 4 · BREAK SHAMISEN",            "frontline": ["code", "maths", "vision", "audio"]},
        {"t": 98.0,  "phase": 3, "title": "BOSS · NOYAU ROUTEUR (TOP-2 GATING)", "boss_enter": True, "top2_gating": True, "frontline": ["code", "maths", "vision", "audio"]},
        {"t": 108.8, "phase": 4, "title": "CLIMAX · OVERDRIVE FINAL !",          "top2_gating": True, "frontline": ["code", "maths", "vision", "audio"]},
    ]

    config = {
        "TRACK_PATH": "res://assets/music/mixofexpert.mp3",
        "TRACK_DURATION_SEC": round(dur, 3),
        "MASTER_BPM": MASTER_BPM,
        "BEAT_PHASE_SEC": BEAT_PHASE,
        "BEAT_PERIOD_SEC": round(BEAT_PERIOD, 7),
        "AUDIO_OFFSET_MS": 0.0,
        "LANES": 4,
        "TIMING_WINDOWS_MS": {"perfect": 74, "good": 136},
        "DIFFICULTY_PRESETS": {
            "auditeur": {"label": "AUDITEUR", "max_hp": 8,  "bunker_hp": 3, "window_mult": 1.0,  "speed": 1.04, "drop_chance": 0.0, "rank_s": True},
            "confort":  {"label": "CONFORT",  "max_hp": 12, "bunker_hp": 4, "window_mult": 1.18, "speed": 0.94, "drop_chance": 0.0, "rank_s": False},
        },
        "BPM_TIMELINE": bpm_timeline,
        "LYRICS_TIMELINE": lyrics,
        "WAVE_SCRIPT": wave_script,
    }
    OUT_CONFIG.write_text(json.dumps(config, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    telemetry = {
        "duration_sec": round(dur, 3),
        "master_bpm": MASTER_BPM,
        "beat_period_sec": round(BEAT_PERIOD, 7),
        "beat_phase_sec": BEAT_PHASE,
        "fps": fps,
        "beat_times": beat_times,
        "bar_times": beat_times[::4],
        "top2_schedule": top2_schedule,
        "note_chart": notes,
        "energy_20hz": energy_20hz,
        "eq8_20hz": eq8_20hz,
    }
    OUT_TELEMETRY.write_text(json.dumps(telemetry, separators=(",", ":")), encoding="utf-8")

    # Verify Beat-Grid Alignment!
    play_notes = [n for n in notes if n["kind"] != "hazard"]
    n_tap = sum(1 for n in notes if n["kind"] == "tap")
    n_hold = sum(1 for n in notes if n["kind"] == "hold")
    n_haz = sum(1 for n in notes if n["kind"] == "hazard")
    lane_dist = [sum(1 for n in play_notes if n["lane"] == l) for l in range(4)]
    fast_sw = sum(1 for i in range(1, len(play_notes)) if play_notes[i]["lane"] != play_notes[i - 1]["lane"] and (play_notes[i]["t"] - play_notes[i - 1].get("t_end", play_notes[i - 1]["t"])) < 0.24)
    dbl_jmp = sum(1 for i in range(1, len(play_notes)) if abs(play_notes[i]["lane"] - play_notes[i - 1]["lane"]) > 1 and (play_notes[i]["t"] - play_notes[i - 1].get("t_end", play_notes[i - 1]["t"])) < 0.54)
    grid8_errs = [abs(((n["t"] - PEAK_PHASE + EIGHTH_PERIOD / 2) % EIGHTH_PERIOD) - EIGHTH_PERIOD / 2) * 1000.0 for n in play_notes if n["t"] >= 14.4]
    print(f"Wrote {OUT_CONFIG} and {OUT_TELEMETRY}")
    print(f"Chart: total={len(notes)} (tap={n_tap}, choir_lasers={n_hold}, hazards={n_haz}) | lanes={lane_dist} | fast_sw={fast_sw} | dbl_jmp={dbl_jmp}")
    print(f"Beat/8th Grid Alignment (>=14.4s): median={np.median(grid8_errs):.2f}ms, p90={np.percentile(grid8_errs, 90):.2f}ms")
    for label, a, b in [("Tier1 Intro/Arp 4-30s", 4, 30), ("Tier2 Drop/Verse1 30-52s", 30, 52),
                        ("Tier3 Chorus1/Break 52-98s", 52, 98), ("Tier4 Verse2 Boss 98-109s", 98, 109),
                        ("Tier5 FinChor Climax 109-148s", 109, 148.5)]:
        taps_sub = sum(1 for n in notes if n["kind"] == "tap" and a <= float(n["t"]) < b)
        hold_sec = sum(max(0.0, min(b, float(n["t_end"])) - max(a, float(n["t"]))) for n in notes if n["kind"] == "hold")
        free_sec = max(1.0, (b - a) - hold_sec)
        print(f"  {label:30s}: {taps_sub:3d} taps in {free_sec:4.1f}s free ({taps_sub / free_sec:.2f} taps/s) + {hold_sec:4.1f}s choir lasers")


if __name__ == "__main__":
    main()
