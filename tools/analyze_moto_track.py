#!/usr/bin/env python3
"""Progressive-Difficulty, Zero-Drift, Music-First Choreography for "Chromes and Bones".

5-Tier Escalating Intensity & Speed Curve (100% locked to real acoustic hits):
  Tier 1 (Intro & Verse, 7.4s-45s)       : Warm-up arpeggios, silky Cello Swipes, clean bass build
  Tier 2 (Chorus 1, 46s-63s)             : CHROMES / AND / BONES 3D ground words + EVERY-BEAT 4/4 groove
  Tier 3 (Bridge, 63.5s-75.7s)           : Cello waves + CHROMES / AND / BONES words -> FIREWALL Nitro Ramp
  Tier 4 (Arc 2 Drop & Arp Tunnel, 76-104s): Fast barricades, lead swipes, rapid arpeggio chains, double-snares
  Tier 5 (Metal Riff & Climax, 104-130.5s): Relentless every-beat chicanes/walls, 4-hit & 5-hit snare volleys,
                                            accelerating finale march -> CHROMES / AND / BONES Monolith!
  Epilogue (Outro, 131.6-144s)           : Flowing every-beat synth arpeggio + Final Solo Cello Swipe!
"""

from __future__ import annotations

import json
import shutil
from pathlib import Path

import librosa
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.signal import find_peaks

ROOT = Path(__file__).resolve().parent.parent
SRC_MP3 = ROOT / "moto" / "Chromes and Bones.mp3"
OUT_MP3 = ROOT / "assets" / "music" / "chromes_and_bones.mp3"
OUT_JSON = ROOT / "data" / "chromes_and_bones.json"


def sync_audio_file() -> None:
    OUT_MP3.parent.mkdir(parents=True, exist_ok=True)
    if not OUT_MP3.exists() or OUT_MP3.stat().st_size != SRC_MP3.stat().st_size:
        shutil.copy2(SRC_MP3, OUT_MP3)
    print(f"Using audio {OUT_MP3}")


def band_flux(S_mag: np.ndarray, freqs: np.ndarray, f_lo: float, f_hi: float) -> np.ndarray:
    m = (freqs >= max(20.0, f_lo)) & (freqs <= f_hi)
    log_b = np.log1p(12.0 * S_mag[m])
    diff = np.maximum(0.0, np.diff(log_b, axis=1, prepend=log_b[:, :1]))
    flux = diff.mean(axis=0)
    return flux / (float(np.percentile(flux, 99)) + 1e-6)


def snap_to_attack(
    target_t: float,
    times: np.ndarray,
    flux: np.ndarray,
    window: float = 0.055,
    min_flux: float = 0.28,
) -> float:
    m = (times >= target_t - window) & (times <= target_t + window)
    if not np.any(m):
        return float(target_t)
    idxs = np.where(m)[0]
    best_i = idxs[int(np.argmax(flux[idxs]))]
    if float(flux[best_i]) >= min_flux:
        return float(times[best_i])
    return float(target_t)


def build_zero_drift_beat_grid(
    times: np.ndarray,
    kick_flux: np.ndarray,
    snare_flux: np.ndarray,
    arp_flux: np.ndarray,
    dur: float,
) -> tuple[float, float, float, list[float]]:
    """Build a zero-drift piecewise beat grid anchored separately per musical era."""
    comb = kick_flux * 1.25 + snare_flux * 1.40 + arp_flux * 0.35

    anchor_c1 = snap_to_attack(48.338, times, kick_flux + snare_flux, window=0.05)
    anchor_out = snap_to_attack(137.178, times, kick_flux + snare_flux, window=0.05)
    beat_sec = (anchor_out - anchor_c1) / 208.0
    bpm = 60.0 / beat_sec
    phase = anchor_c1 % beat_sec

    intro_anchor = snap_to_attack(7.401, times, arp_flux, window=0.05)
    build_anchor = snap_to_attack(24.445, times, kick_flux + snare_flux, window=0.05)

    raw_beats: list[float] = []
    k_pre = int(np.floor(intro_anchor / beat_sec))
    for k in range(k_pre, 0, -1):
        bt = intro_anchor - k * beat_sec
        if bt >= 0.0:
            raw_beats.append(round(float(bt), 4))

    t_cur = intro_anchor
    while t_cur < build_anchor - 0.25:
        snapped = snap_to_attack(t_cur, times, comb, window=0.042, min_flux=0.65)
        raw_beats.append(round(float(t_cur * 0.20 + snapped * 0.80), 4))
        t_cur += beat_sec

    t_cur = build_anchor
    while t_cur < 31.10:
        snapped = snap_to_attack(t_cur, times, comb, window=0.042, min_flux=0.65)
        raw_beats.append(round(float(t_cur * 0.20 + snapped * 0.80), 4))
        t_cur += beat_sec

    n_start = -40
    n_end = int(np.ceil((dur + 2.0 - anchor_c1) / beat_sec))
    for k in range(n_start, n_end + 1):
        bt = anchor_c1 + k * beat_sec
        if bt <= 144.4:
            snapped = snap_to_attack(bt, times, comb, window=0.036, min_flux=0.75)
            bt = bt * 0.20 + snapped * 0.80
        raw_beats.append(round(float(bt), 4))

    clean_beats: list[float] = []
    for bt in raw_beats:
        if not clean_beats or bt > clean_beats[-1] + 0.22:
            clean_beats.append(bt)

    return float(bpm), float(phase), float(anchor_c1), clean_beats


def extract_smooth_swipe_pts(
    t0: float,
    t1: float,
    times: np.ndarray,
    log_cent_smooth: np.ndarray,
    x0: float,
    x1: float,
    n_pts: int = 8,
    contour_weight: float = 0.48,
    amp: float = 0.76,
    anchors: list[float] | None = None,
    max_slope: float = 2.25,
) -> list[list[float]]:
    us = np.linspace(0.0, 1.0, n_pts)
    if anchors is not None and len(anchors) >= 2:
        anchor_us = np.linspace(0.0, 1.0, len(anchors))
        base_xs = np.interp(us, anchor_us, anchors)
        if n_pts >= 5:
            sm = gaussian_filter1d(base_xs, sigma=0.85, mode="nearest")
            pin_a = np.sin(us * np.pi)
            base_xs = base_xs * (1.0 - 0.65 * pin_a) + sm * (0.65 * pin_a)
        base_xs[0] = anchors[0]
        base_xs[-1] = anchors[-1]
    else:
        base_xs = x0 + (x1 - x0) * (us * us * (3.0 - 2.0 * us))

    m = (times >= t0) & (times <= t1)
    if np.sum(m) >= 5 and contour_weight > 0.01:
        sample_ts = np.linspace(t0, t1, n_pts)
        vals = np.interp(sample_ts, times[m], log_cent_smooth[m])
        v_min, v_max = float(np.min(vals)), float(np.max(vals))
        if v_max - v_min > 0.10:
            norm = ((vals - v_min) / (v_max - v_min)) * 2.0 - 1.0
            if abs(x1 - x0) > 0.3 and np.sign(norm[-1] - norm[0]) != 0 and np.sign(norm[-1] - norm[0]) != np.sign(x1 - x0):
                norm = -norm
            pitch_xs = np.clip(norm * amp, -0.78, 0.78)
            pin = np.sin(us * np.pi)
            xs = base_xs * (1.0 - contour_weight * pin) + pitch_xs * (contour_weight * pin)
        else:
            xs = base_xs
    else:
        xs = base_xs

    dur_s = max(0.20, t1 - t0)
    dt_seg = dur_s / max(1, n_pts - 1)
    max_step = max_slope * dt_seg
    for _ in range(4):
        for i in range(1, n_pts - 1):
            dx = xs[i] - xs[i - 1]
            if abs(dx) > max_step:
                xs[i] = xs[i - 1] + np.sign(dx) * max_step
        for i in range(n_pts - 2, 0, -1):
            dx = xs[i] - xs[i + 1]
            if abs(dx) > max_step:
                xs[i] = xs[i + 1] + np.sign(dx) * max_step

    if n_pts >= 5:
        smoothed = gaussian_filter1d(xs, sigma=0.75, mode="nearest")
        pin_s = np.sin(us * np.pi)
        xs = xs * (1.0 - 0.85 * pin_s) + smoothed * (0.85 * pin_s)

    xs[0] = anchors[0] if (anchors and len(anchors) >= 2) else x0
    xs[-1] = anchors[-1] if (anchors and len(anchors) >= 2) else x1
    xs = np.clip(xs, -0.76, 0.76)
    return [[round(float(u), 3), round(float(x), 3)] for u, x in zip(us, xs)]


def extract_slide_envelope(
    t0: float,
    t1: float,
    times: np.ndarray,
    harm_env: np.ndarray,
    n_env: int = 28,
) -> list[float]:
    """Extract per-slide high-contrast [0.0..1.0] real harmonic cello/lead acoustic inflections."""
    m = (times >= t0) & (times <= t1)
    if np.sum(m) < 4:
        return [0.5] * n_env
    sample_ts = np.linspace(t0, t1, n_env)
    vals = np.interp(sample_ts, times[m], harm_env[m])
    # Light smoothing only so real bow swells, vibrato accents & drops stand out vividly!
    vals = gaussian_filter1d(vals, sigma=0.55, mode="nearest")
    lo = float(np.percentile(vals, 5))
    hi = float(np.percentile(vals, 97))
    if hi - lo < 1e-4:
        return [0.5] * n_env
    norm = np.clip((vals - lo) / (hi - lo), 0.0, 1.0)
    # Enhance dynamic contrast so quiet phrases drop sleek and accented notes pop unmistakably!
    norm = norm ** 1.35
    return [round(float(v), 3) for v in norm]


def get_verified_lyrics() -> list[dict]:
    return [
        {
            "start": 30.80, "end": 37.15, "mood": "pre",
            "words": [
                {"w": "The", "t": 30.96, "hero": False},
                {"w": "PRESSURE", "t": 31.80, "hero": True},
                {"w": "rises,", "t": 32.24, "hero": False},
                {"w": "hear", "t": 33.94, "hero": False},
                {"w": "the", "t": 34.04, "hero": False},
                {"w": "MAINFRAME", "t": 34.40, "hero": True},
                {"w": "CRACK", "t": 36.30, "hero": True},
            ],
        },
        {
            "start": 37.70, "end": 44.60, "mood": "build",
            "words": [
                {"w": "Once", "t": 37.88, "hero": False},
                {"w": "we", "t": 38.22, "hero": False},
                {"w": "cross", "t": 38.64, "hero": False},
                {"w": "the", "t": 39.00, "hero": False},
                {"w": "WIRE,", "t": 39.44, "hero": True},
                {"w": "there's", "t": 40.76, "hero": False},
                {"w": "NO", "t": 40.96, "hero": True},
                {"w": "TURNING", "t": 41.24, "hero": True},
                {"w": "BACK", "t": 42.40, "hero": True},
            ],
        },
        {
            "start": 45.40, "end": 51.65, "mood": "impact",
            "words": [
                {"w": "We", "t": 45.54, "hero": False},
                {"w": "are", "t": 45.90, "hero": False},
                {"w": "CHROMES", "t": 46.54, "hero": True},
                {"w": "and", "t": 47.50, "hero": False},
                {"w": "BONES", "t": 48.34, "hero": True},
                {"w": "burning", "t": 49.20, "hero": False},
                {"w": "in", "t": 49.86, "hero": False},
                {"w": "the", "t": 50.26, "hero": False},
                {"w": "DARK", "t": 50.82, "hero": True},
            ],
        },
        {
            "start": 51.90, "end": 55.05, "mood": "chorus",
            "words": [
                {"w": "A", "t": 52.00, "hero": False},
                {"w": "velvet", "t": 52.10, "hero": False},
                {"w": "PULSE", "t": 52.32, "hero": True},
                {"w": "beneath", "t": 52.74, "hero": False},
                {"w": "the", "t": 53.10, "hero": False},
                {"w": "ELECTRIC", "t": 53.44, "hero": True},
                {"w": "SPARK", "t": 54.04, "hero": True},
            ],
        },
        {
            "start": 55.38, "end": 58.65, "mood": "impact",
            "words": [
                {"w": "BREAK", "t": 55.54, "hero": True},
                {"w": "the", "t": 55.72, "hero": False},
                {"w": "FIREWALL,", "t": 55.96, "hero": True},
                {"w": "let", "t": 57.02, "hero": False},
                {"w": "the", "t": 57.06, "hero": False},
                {"w": "SUB-BASS", "t": 57.22, "hero": True},
                {"w": "ROAR", "t": 57.90, "hero": True},
            ],
        },
        {
            "start": 58.78, "end": 63.00, "mood": "chorus",
            "words": [
                {"w": "We're", "t": 58.90, "hero": False},
                {"w": "half", "t": 59.04, "hero": False},
                {"w": "MACHINE", "t": 59.18, "hero": True},
                {"w": "and", "t": 59.80, "hero": False},
                {"w": "half", "t": 60.18, "hero": False},
                {"w": "FOREVERMORE", "t": 60.54, "hero": True},
            ],
        },
        {
            "start": 65.00, "end": 70.30, "mood": "impact",
            "words": [
                {"w": "CHROMES", "t": 65.40, "hero": True},
                {"w": "and", "t": 66.34, "hero": False},
                {"w": "BONES,", "t": 66.84, "hero": True},
                {"w": "CHROMES", "t": 67.96, "hero": True},
                {"w": "and", "t": 68.48, "hero": False},
                {"w": "BONES", "t": 68.88, "hero": True},
            ],
        },
        {
            "start": 71.08, "end": 75.75, "mood": "build",
            "words": [
                {"w": "ALIVE", "t": 71.24, "hero": True},
                {"w": "inside", "t": 71.60, "hero": False},
                {"w": "the", "t": 72.28, "hero": False},
                {"w": "STATIC", "t": 72.82, "hero": True},
                {"w": "on", "t": 73.62, "hero": False},
                {"w": "our", "t": 74.24, "hero": False},
                {"w": "OWN", "t": 74.70, "hero": True},
            ],
        },
        {
            "start": 128.75, "end": 134.35, "mood": "monolith",
            "words": [
                {"w": "CHROMES", "t": 128.85, "hero": True},
                {"w": "AND", "t": 129.54, "hero": False},
                {"w": "BONES...", "t": 130.36, "hero": True},
            ],
        },
        {
            "start": 134.72, "end": 142.40, "mood": "outro",
            "words": [
                {"w": "Still", "t": 134.90, "hero": False},
                {"w": "breathing", "t": 136.00, "hero": True},
                {"w": "in", "t": 136.50, "hero": False},
                {"w": "the", "t": 137.05, "hero": False},
                {"w": "CODE.", "t": 137.12, "hero": True},
            ],
        },
    ]


def main() -> None:
    sync_audio_file()

    y, sr = librosa.load(str(OUT_MP3), sr=22050, mono=True)
    dur = float(librosa.get_duration(y=y, sr=sr))
    y_h, y_p = librosa.effects.hpss(y, margin=(1.8, 2.8))

    hop = 128
    n_fft = 2048
    S_p = np.abs(librosa.stft(y_p, n_fft=n_fft, hop_length=hop))
    S_h = np.abs(librosa.stft(y_h, n_fft=n_fft, hop_length=hop))
    S_all = np.abs(librosa.stft(y, n_fft=n_fft, hop_length=hop))
    freqs = librosa.fft_frequencies(sr=sr, n_fft=n_fft)
    times = librosa.frames_to_time(np.arange(S_p.shape[1]), sr=sr, hop_length=hop)

    kick_flux = band_flux(S_p, freqs, 35, 115)
    snare_flux = 0.40 * band_flux(S_p, freqs, 170, 440) + 0.60 * band_flux(S_p, freqs, 1300, 5000)
    crash_flux = band_flux(S_p, freqs, 5200, 10500)
    arp_flux = band_flux(S_all, freqs, 140, 2200)
    voc_flux = band_flux(S_all, freqs, 250, 3200)

    m_mel = (freqs >= 100) & (freqs <= 1600)
    f_mel = freqs[m_mel][:, None]
    S_mel = S_h[m_mel] ** 2
    mel_cent = (S_mel * f_mel).sum(axis=0) / (S_mel.sum(axis=0) + 1e-9)
    log_cent_smooth = gaussian_filter1d(np.log2(np.clip(mel_cent, 100.0, 1600.0)), sigma=11)

    # Real harmonic cello/lead acoustic envelope (110Hz..2400Hz) using dominant 92nd-percentile harmonics
    # so individual bowed notes, vocal swells & lead bends produce dramatic crisp peaks instead of flat averages!
    m_cello = (freqs >= 110) & (freqs <= 2400)
    harm_dom = np.percentile(S_h[m_cello], 92, axis=0) * 0.72 + S_h[m_cello].mean(axis=0) * 0.28
    harm_cello_env = np.log1p(14.0 * harm_dom)
    harm_cello_env = gaussian_filter1d(harm_cello_env, sigma=1.6)

    bpm, phase, bar25_anchor, beat_times = build_zero_drift_beat_grid(
        times, kick_flux, snare_flux, arp_flux, dur
    )
    beat_sec = 60.0 / bpm
    print(f"Zero-drift escalating grid: BPM={bpm:.3f}, beat_sec={beat_sec:.5f}s, bar25={bar25_anchor:.4f}s, beats={len(beat_times)}")

    def bar_beat_t(bar_num: int, beat_in_bar: float, snap_flux: np.ndarray | None = None, win: float = 0.045) -> float:
        total_beats = (bar_num - 25) * 4.0 + (beat_in_bar - 1.0)
        raw_t = bar25_anchor + total_beats * beat_sec
        if snap_flux is not None:
            return snap_to_attack(raw_t, times, snap_flux, window=win, min_flux=0.30)
        return float(raw_t)

    sub_raw = S_all[freqs < 130].mean(axis=0)
    mid_raw = S_all[(freqs >= 240) & (freqs <= 2800)].mean(axis=0)
    hi_raw = S_all[freqs > 3500].mean(axis=0)
    rms_raw = librosa.feature.rms(y=y, hop_length=hop)[0]

    def norm98(a: np.ndarray) -> np.ndarray:
        return np.clip(a / (float(np.percentile(a, 98)) + 1e-6), 0.0, 1.3)

    sub_n, mid_n, hi_n, rms_n = norm98(sub_raw), norm98(mid_raw), norm98(hi_raw), norm98(rms_raw)
    step = 0.05
    energy = []
    for i in range(int(np.ceil(dur / step))):
        t0, t1 = i * step, (i + 1) * step
        m = (times >= t0) & (times < t1)
        if np.any(m):
            energy.append([
                round(float(sub_n[m].mean()), 3),
                round(float(mid_n[m].mean()), 3),
                round(float(hi_n[m].mean()), 3),
                round(float(rms_n[m].mean()), 3),
            ])
        else:
            energy.append([0.0, 0.0, 0.0, 0.0])

    # Real 24-band log-spaced Mel/FFT spectrum at 30 Hz (0.0333s) encoded in 64-level Base64 alphabet
    spec_bands = 24
    spec_step = 1.0 / 30.0
    mel_spec = librosa.feature.melspectrogram(
        S=S_all ** 2, sr=sr, n_mels=spec_bands, fmin=45.0, fmax=10500.0
    )
    mel_log = np.log1p(28.0 * np.sqrt(mel_spec))
    # Contrast-shaped per-band normalization so real kicks, cello bows & synth highs jump cleanly with crisp dynamic valleys!
    band_floor = np.percentile(mel_log, 18.0, axis=1, keepdims=True)
    band_ceil = np.percentile(mel_log, 98.5, axis=1, keepdims=True)
    mel_norm = np.clip((mel_log - band_floor) / np.maximum(band_ceil - band_floor, 1e-5), 0.0, 1.0)
    mel_norm = mel_norm ** 1.65
    b64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    spec_frames = int(np.ceil(dur / spec_step))
    spec_packed: list[str] = []
    for i in range(spec_frames):
        t0, t1 = i * spec_step, (i + 1) * spec_step
        m = (times >= t0) & (times < t1)
        vec = mel_norm[:, m].max(axis=1) if np.any(m) else np.zeros(spec_bands)
        chars = "".join(b64[int(round(float(v) * 63.0))] for v in vec)
        spec_packed.append(chars)

    drum_env = kick_flux * 1.3 + snare_flux * 1.2
    drum_peaks, _ = find_peaks(drum_env, height=0.80, prominence=0.30, distance=int(0.28 * sr / hop))
    drum_hits_out = [round(float(times[p]), 3) for p in drum_peaks if 7.3 <= float(times[p]) <= 144.2]

    transition_start = 74.30
    transition_end = bar_beat_t(41, 1.0, snare_flux + crash_flux)
    outro_start = 128.80
    play_end = 143.95

    events: list[dict] = []

    def add_orb(t: float, x: float, chain_id: int = 0) -> None:
        events.append({
            "t": round(t, 3),
            "kind": "orb",
            "x": round(float(np.clip(x, -0.76, 0.76)), 3),
            "chain_id": chain_id,
            "arc2": t >= transition_end - 0.1,
        })

    def add_gate(t: float, x: float, drum: str = "kick") -> None:
        events.append({
            "t": round(t, 3),
            "kind": "gate",
            "x": round(float(np.clip(x, -0.74, 0.74)), 3),
            "drum": drum,
            "strength": 1.0,
            "arc2": t >= transition_end - 0.1,
        })

    def add_slide(
        t0: float,
        t1: float,
        x0: float,
        x1: float,
        inst: str,
        label: str,
        n_pts: int = 10,
        contour_weight: float = 0.62,
        anchors: list[float] | None = None,
        max_slope: float = 2.25,
    ) -> None:
        pts = extract_smooth_swipe_pts(
            t0, t1, times, log_cent_smooth, x0, x1,
            n_pts=n_pts, contour_weight=contour_weight,
            anchors=anchors, max_slope=max_slope,
        )
        n_env = max(20, min(48, int(round((t1 - t0) * 14.0))))
        env = extract_slide_envelope(t0, t1, times, harm_cello_env, n_env=n_env)
        events.append({
            "t": round(t0, 3),
            "t_end": round(t1, 3),
            "kind": "slide",
            "instrument": inst,
            "x": pts[0][1],
            "x_mid": pts[len(pts) // 2][1],
            "x_end": pts[-1][1],
            "pts": pts,
            "env": env,
            "arc2": t0 >= transition_end - 0.1,
            "label": label,
        })

    def add_barrier(t: float, subkind: str = "snare", label: str = "SNARE", word: str = "") -> None:
        is_a2 = t >= transition_end - 0.15
        ev = {
            "t": round(t, 3),
            "kind": "barrier",
            "subkind": subkind,
            "x": 0.0,
            "arc2": is_a2,
            "label": label,
        }
        if word:
            ev["word"] = word
        events.append(ev)

    def add_dramatic_ramp(t_boom: float, ramp_label: str, overpass_word: str = "") -> None:
        is_a2 = t_boom >= transition_end - 0.15
        ev: dict = {
            "t": round(t_boom, 3),
            "kind": "ramp",
            "x": 0.0,
            "arc2": is_a2,
            "label": ramp_label,
        }
        if overpass_word:
            ev["overpass_word"] = overpass_word
            ev["overpass_t"] = round(t_boom + 0.16, 3)
        events.append(ev)

    def add_wall(t: float, wall_x: float, half_w: float = 0.36, label: str | None = None) -> None:
        is_a2 = t >= transition_end - 0.1
        safe_x = round(-0.62 if wall_x >= 0.0 else 0.62, 3)
        events.append({
            "t": round(t, 3),
            "kind": "hazard_wall",
            "x": round(wall_x, 3),
            "half_w": round(half_w, 3),
            "safe_x": safe_x,
            "arc2": is_a2,
            "label": label if label else ("PARE-FEU" if is_a2 else "BARRICADE"),
        })

    def add_chicane(t: float, gap_x: float, gap_hw: float = 0.31) -> None:
        is_a2 = t >= transition_end - 0.1
        events.append({
            "t": round(t, 3),
            "kind": "split_gate",
            "x": round(float(np.clip(gap_x, -0.46, 0.46)), 3),
            "gap_hw": round(gap_hw, 3),
            "arc2": is_a2,
            "label": "CHICANE",
        })

    # =========================================================================
    # TIER 1 — INTRO ARPEGGIO, SOLO CELLO & PULSE BUILD (7.40s - 45.0s)
    # =========================================================================
    intro_arp_t0 = snap_to_attack(7.401, times, arp_flux, window=0.05)
    arp1_xs = [-0.56, -0.26, 0.12, 0.48, 0.64, 0.32, -0.08, -0.34, -0.10]
    for i, x in enumerate(arp1_xs):
        at = snap_to_attack(intro_arp_t0 + i * beat_sec, times, arp_flux, window=0.045, min_flux=0.40)
        add_orb(at, x, chain_id=1)

    intro_drop_t = snap_to_attack(11.494, times, kick_flux + crash_flux, window=0.05)
    add_dramatic_ramp(intro_drop_t, "NITRO ↗", "")

    # Solo Cello Symphony (4 expressive bowed swipes following real pitch & loudness inflections!)
    add_slide(intro_drop_t + 0.78, 14.22, -0.52, 0.66, "cello", "CELLO ↗", n_pts=10, contour_weight=0.64)
    add_slide(14.62, 17.64, 0.66, -0.68, "cello", "CELLO ↘", n_pts=11, contour_weight=0.70)
    add_gate(18.06, -0.66, "kick")
    add_slide(18.50, 20.64, -0.64, 0.64, "cello", "CELLO ↗", n_pts=9, contour_weight=0.64)
    add_gate(21.05, 0.64, "kick")
    add_slide(21.48, 23.80, 0.64, 0.0, "cello", "CELLO ↘", n_pts=9, contour_weight=0.64)

    # Heavy Industrial Pulse Build (24.445s - 30.85s) — EVERY BEAT builds energy!
    build_t0 = snap_to_attack(24.445, times, kick_flux + snare_flux, window=0.05)
    add_barrier(build_t0, subkind="slam", label="IMPACT")
    build_seq = [
        (2, "gate", -0.52),
        (3, "orb", -0.16),
        (4, "wall", -0.44),    # dodge right (+0.62)
        (6, "gate", 0.56),
        (7, "orb", 0.14),
        (8, "chicane", -0.32),
        (10, "gate", -0.56),
        (11, "orb", -0.10),
        (12, "wall", 0.44),    # dodge left (-0.62)
        (14, "gate", -0.48),
    ]
    for step_b, kind_b, val_b in build_seq:
        bt_b = snap_to_attack(build_t0 + step_b * beat_sec, times, kick_flux + snare_flux, window=0.055)
        if kind_b == "gate":
            add_gate(bt_b, val_b, "kick")
        elif kind_b == "orb":
            add_orb(bt_b, val_b, chain_id=0)
        elif kind_b == "wall":
            add_wall(bt_b, val_b, 0.35)
        elif kind_b == "chicane":
            add_chicane(bt_b, val_b, 0.33)

    # Verse 1 ("The pressure rises... Once we cross the wire...") — S-curve technical carve!
    add_slide(bar_beat_t(15, 2.0), bar_beat_t(17, 2.5), -0.56, 0.58, "cello", "PRESSURE ↗", n_pts=11, contour_weight=0.38, anchors=[-0.56, 0.54, -0.34, 0.58], max_slope=2.15)
    add_barrier(36.30, subkind="word_wall", label="CRACK", word="CRACK")
    add_gate(bar_beat_t(19, 1.0, kick_flux), -0.52, "kick")
    add_wall(bar_beat_t(19, 3.0, kick_flux), -0.44, 0.35)  # dodge right (+0.62)
    add_chicane(bar_beat_t(20, 1.0, kick_flux), 0.24, 0.33)
    add_slide(bar_beat_t(20, 4.0), bar_beat_t(22, 4.0), 0.24, 0.0, "vocal", "NO BACK ↗", n_pts=12, contour_weight=0.40, anchors=[0.24, -0.62, 0.58, -0.38, 0.0], max_slope=2.25)

    # =========================================================================
    # TIER 2 — CHORUS 1 (46.54s - 63.2s): EXACT EAR-VERIFIED "CHROMES" / "AND" / "BONES"!
    # 46.54s: "CHROMES" | 47.50s: "AND" | 48.34s: "BONES!!" (Dramatic Nitro Ramp soaring over BONES!)
    # =========================================================================
    add_barrier(46.54, subkind="word_wall", label="CHROMES", word="CHROMES")
    add_barrier(47.50, subkind="word_wall", label="AND", word="AND")
    add_dramatic_ramp(48.34, "NITRO ↗", "BONES")

    # Chorus 1 EVERY-BEAT 4/4 groove — wider sporty carving + sharper chicanes!
    # Bar 26:
    add_wall(bar_beat_t(26, 1.0, kick_flux), 0.44, 0.37)      # safe left (-0.62)
    add_orb(bar_beat_t(26, 2.0), -0.38, chain_id=0)
    add_barrier(bar_beat_t(26, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(26, 4.0, kick_flux), 0.52, "kick")
    # Bar 27:
    add_chicane(bar_beat_t(27, 1.0, kick_flux), 0.40, 0.28)
    add_orb(bar_beat_t(27, 2.0), -0.10, chain_id=0)
    add_barrier(bar_beat_t(27, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(27, 4.0, kick_flux), -0.46, "kick")
    # Bar 28:
    add_wall(bar_beat_t(28, 1.0, kick_flux), -0.44, 0.37)     # safe right (+0.62)
    add_orb(bar_beat_t(28, 2.0), 0.36, chain_id=0)
    add_barrier(bar_beat_t(28, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(28, 4.0, kick_flux), -0.48, "kick")
    # Bar 29: "BREAK the FIREWALL!"
    add_chicane(bar_beat_t(29, 1.0, kick_flux), -0.38, 0.28)
    add_orb(bar_beat_t(29, 2.0), 0.08, chain_id=0)
    add_barrier(55.96, subkind="word_wall", label="FIREWALL", word="FIREWALL")
    add_gate(bar_beat_t(29, 4.0, kick_flux), 0.56, "kick")
    # Bar 30: "let the SUB-BASS ROAR!"
    add_wall(bar_beat_t(30, 1.0, kick_flux), 0.44, 0.37)      # safe left (-0.62)
    add_orb(bar_beat_t(30, 2.0), -0.34, chain_id=0)
    add_barrier(57.74, subkind="word_wall", label="ROAR", word="ROAR")
    add_gate(bar_beat_t(30, 4.0, kick_flux), 0.44, "kick")
    # Bar 31:
    add_chicane(bar_beat_t(31, 1.0, kick_flux), 0.38, 0.28)
    add_orb(bar_beat_t(31, 2.0), -0.06, chain_id=0)
    add_barrier(bar_beat_t(31, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(31, 4.0, kick_flux), -0.56, "kick")

    # Bar 32: "...FOREVERMOOOORE!" — demanding full-width serpentine S-bend!
    add_slide(bar_beat_t(32, 1.5), bar_beat_t(33, 3.5), -0.58, 0.64, "vocal", "FOREVER ↗", n_pts=12, contour_weight=0.42, anchors=[-0.58, 0.60, -0.44, 0.64], max_slope=2.35)

    # =========================================================================
    # TIER 3 — BRIDGE: EXACT EAR-VERIFIED "CHROMES AND BONES, CHROMES AND BONES!"
    # =========================================================================
    add_slide(bar_beat_t(34, 1.0), 65.00, 0.60, -0.05, "cello", "CELLO ↘", n_pts=8, contour_weight=0.38, anchors=[0.60, -0.48, 0.32, -0.05], max_slope=2.25)

    # EXACT ear-verified syllables: 65.40 CHROMES, 66.34 AND, 66.84 BONES, 67.96 CHROMES, 68.48 AND, 68.88 BONES!
    add_barrier(65.40, subkind="word_wall", label="CHROMES", word="CHROMES")
    add_barrier(66.34, subkind="word_wall", label="AND", word="AND")
    add_barrier(66.84, subkind="word_wall", label="BONES", word="BONES")
    add_barrier(67.96, subkind="word_wall", label="CHROMES", word="CHROMES")
    add_barrier(68.48, subkind="word_wall", label="AND", word="AND")
    add_barrier(68.88, subkind="word_wall", label="BONES", word="BONES")

    # Rising Cello + Vocal Build ("ALIVE inside the STATIC on our OWN!") -> intense 5.4s serpentine slalom!
    add_slide(69.55, 74.95, -0.58, 0.0, "cello", "STATIC ↗", n_pts=15, contour_weight=0.36, anchors=[-0.58, 0.60, -0.64, 0.58, -0.40, 0.0], max_slope=2.30)

    # =========================================================================
    # TIER 4 — ARC 2 DROP 1 & HYPER ARPEGGIO TUNNEL (75.69s - 104.7s)
    # Pure dramatic Nitro Ramp launch into Act II (no stray word on the drop!)
    # =========================================================================
    add_dramatic_ramp(transition_end, "NITRO ↗", "")

    # Bars 42-44: Heavy dubstep stomp — wider aggressive carving + sharper chicanes!
    add_wall(bar_beat_t(42, 1.0, kick_flux), -0.42, 0.39)     # safe right (+0.62)
    add_gate(bar_beat_t(42, 2.0, kick_flux), 0.56, "kick")
    add_barrier(bar_beat_t(42, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(42, 4.0, kick_flux), -0.56, "kick")

    add_wall(bar_beat_t(43, 1.0, kick_flux), 0.42, 0.39)      # safe left (-0.62)
    add_gate(bar_beat_t(43, 2.0, kick_flux), -0.54, "kick")
    add_barrier(bar_beat_t(43, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(43, 4.0, kick_flux), 0.52, "kick")

    add_chicane(bar_beat_t(44, 1.0, kick_flux), -0.26, 0.26)
    add_orb(bar_beat_t(44, 2.0), 0.24, chain_id=0)
    add_barrier(bar_beat_t(44, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(44, 4.0, snare_flux), subkind="snare", label="SNARE")

    # Bars 45-48: High-energy Wailing Lead Swipes + Beat 3 Snares + Beat 4 Kick Gates!
    add_slide(bar_beat_t(45, 1.0), bar_beat_t(45, 2.65), -0.56, 0.58, "lead", "LEAD ↗", n_pts=8, contour_weight=0.58, anchors=[-0.56, -0.18, 0.44, 0.58], max_slope=2.40)
    add_barrier(bar_beat_t(45, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(45, 4.0, kick_flux), 0.58, "kick")

    add_slide(bar_beat_t(46, 1.0), bar_beat_t(46, 2.65), 0.58, -0.58, "lead", "LEAD ↘", n_pts=8, contour_weight=0.58, anchors=[0.58, 0.16, -0.46, -0.58], max_slope=2.40)
    add_barrier(bar_beat_t(46, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(46, 4.0, kick_flux), -0.58, "kick")

    add_slide(bar_beat_t(47, 1.0), bar_beat_t(47, 2.65), -0.58, 0.60, "lead", "LEAD ↗", n_pts=8, contour_weight=0.58, anchors=[-0.58, 0.34, -0.12, 0.60], max_slope=2.45)
    add_barrier(bar_beat_t(47, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(47, 4.0, kick_flux), 0.60, "kick")

    add_slide(bar_beat_t(48, 1.0), bar_beat_t(48, 2.65), 0.60, -0.60, "lead", "DIVE ↘", n_pts=8, contour_weight=0.60, anchors=[0.60, -0.22, 0.18, -0.60], max_slope=2.45)
    add_barrier(bar_beat_t(48, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(48, 4.0, kick_flux), -0.60, "kick")

    # Bars 49-57: HYPER SYNTH ARPEGGIO TUNNEL — EVERY SINGLE BEAT + DOUBLE SNARES + CHICANES!
    arp_tunnel_bars = [
        # (bar, b1_kind, x1, x2, dbl_snare, b4_orb_x)
        (49, "orb", -0.60, -0.18, False, 0.24),
        (50, "orb", 0.54, 0.66, False, 0.26),
        (51, "chicane", -0.28, -0.58, False, -0.20),
        (52, "orb", 0.24, 0.05, True, None),
        (53, "wall", 0.44, -0.34, False, 0.14),     # wall right -> safe left (-0.62), orb (-0.34)
        (54, "orb", 0.56, 0.24, True, None),
        (55, "chicane", -0.36, -0.62, False, -0.14),
        (56, "orb", 0.34, 0.64, True, None),
        (57, "wall", -0.44, 0.30, False, 0.0),      # wall left -> safe right (+0.62), orb (+0.30)
    ]
    for b, k1, x1, x2, dbl, x4 in arp_tunnel_bars:
        if k1 == "orb":
            add_orb(bar_beat_t(b, 1.0, arp_flux), x1, chain_id=2)
        elif k1 == "chicane":
            add_chicane(bar_beat_t(b, 1.0, kick_flux), x1, 0.30)
        elif k1 == "wall":
            add_wall(bar_beat_t(b, 1.0, kick_flux), x1, 0.36)
        add_orb(bar_beat_t(b, 2.0, arp_flux), x2, chain_id=2)
        add_barrier(bar_beat_t(b, 3.0, snare_flux), subkind="snare", label="SNARE")
        if dbl:
            add_barrier(bar_beat_t(b, 4.0, snare_flux), subkind="snare", label="SNARE")
        elif x4 is not None:
            add_orb(bar_beat_t(b, 4.0, arp_flux), x4, chain_id=2)

    # =========================================================================
    # TIER 5 — HEAVY METAL RIFF & GRAND CLIMAX BOSS FINALE (104.7s - 130.5s)
    # Maximum speed, relentless every-beat technical chicanes, walls & snare volleys!
    # =========================================================================
    add_barrier(bar_beat_t(58, 1.0, kick_flux + crash_flux), subkind="slam", label="IMPACT")
    add_gate(bar_beat_t(58, 2.0, kick_flux), 0.42, "kick")
    add_barrier(bar_beat_t(58, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(58, 4.0, kick_flux), -0.44, "kick")

    add_wall(bar_beat_t(59, 1.0, kick_flux), -0.44, 0.38)     # safe right (+0.62)
    add_gate(bar_beat_t(59, 2.0, kick_flux), 0.44, "kick")
    add_barrier(bar_beat_t(59, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_chicane(bar_beat_t(59, 4.0, kick_flux), 0.0, 0.30)

    # Bar 60: 5-BEAT HEAVY STOMP FILL! (108.13 -> 108.56 -> 108.99 -> 109.42 -> 109.84)!
    add_barrier(bar_beat_t(60, 1.0, snare_flux + kick_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(60, 2.0, snare_flux + crash_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(60, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(60, 4.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(61, 1.0, snare_flux + kick_flux), subkind="slam", label="IMPACT")
    add_gate(bar_beat_t(61, 2.0, kick_flux), -0.44, "kick")
    add_barrier(bar_beat_t(61, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(61, 4.0, kick_flux), 0.42, "kick")

    # Tighter Act 2 chicanes & wider Climax Cello Swipes
    add_chicane(bar_beat_t(62, 1.0, kick_flux), -0.40, 0.25)
    add_gate(bar_beat_t(62, 2.0, kick_flux), 0.42, "kick")
    add_barrier(bar_beat_t(62, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_wall(bar_beat_t(62, 4.0, kick_flux), -0.42, 0.39)     # safe right (+0.62)

    add_chicane(bar_beat_t(63, 1.0, kick_flux), 0.40, 0.25)
    add_gate(bar_beat_t(63, 2.0, kick_flux), -0.36, "kick")
    add_barrier(bar_beat_t(63, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(63, 4.0, snare_flux), subkind="snare", label="SNARE")

    add_wall(bar_beat_t(64, 1.0, kick_flux), 0.42, 0.39)      # safe left (-0.62)
    add_gate(bar_beat_t(64, 2.0, kick_flux), -0.56, "kick")
    add_barrier(bar_beat_t(64, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(64, 4.0, snare_flux), subkind="snare", label="SNARE")

    # GRAND CLIMAX (Bars 65-72): Blistering Cello Swipes + Beat 3 Snares + Beat 4 Gates + SNARE VOLLEYS!
    add_slide(bar_beat_t(65, 1.0), bar_beat_t(65, 2.65), -0.62, 0.62, "cello", "CELLO ↗", n_pts=8, contour_weight=0.55, anchors=[-0.62, 0.24, -0.14, 0.62], max_slope=2.45)
    add_barrier(bar_beat_t(65, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(65, 4.0, kick_flux), 0.60, "kick")

    add_slide(bar_beat_t(66, 1.0), bar_beat_t(66, 2.65), 0.62, -0.62, "cello", "CELLO ↘", n_pts=8, contour_weight=0.55, anchors=[0.62, -0.22, 0.14, -0.62], max_slope=2.45)
    add_barrier(bar_beat_t(66, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(66, 4.0, kick_flux), -0.60, "kick")

    add_slide(bar_beat_t(67, 1.0), bar_beat_t(67, 2.65), -0.62, 0.58, "cello", "CELLO ↗", n_pts=8, contour_weight=0.55, anchors=[-0.62, 0.42, -0.16, 0.58], max_slope=2.45)
    add_barrier(bar_beat_t(67, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(67, 4.0, kick_flux), 0.0, "kick")

    # Bar 68 -> Bar 69 Beat 1: 5-HIT CLIMAX SNARE VOLLEY!
    add_barrier(bar_beat_t(68, 1.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(68, 2.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(68, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(68, 4.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(69, 1.0, snare_flux + kick_flux), subkind="slam", label="CLIMAX")

    # Quick Technical Cello Whip S-Curve across Bar 69 Beat 2..4!
    add_slide(bar_beat_t(69, 2.0), bar_beat_t(69, 4.2), 0.52, -0.50, "cello", "CELLO ↘", n_pts=8, contour_weight=0.30, anchors=[0.52, -0.56, 0.24, -0.50], max_slope=2.45)

    # Bars 70..71: ACCELERATING FINALE SNARE MARCH!
    add_barrier(bar_beat_t(70, 1.0, snare_flux + kick_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(70, 2.0, kick_flux), 0.44, "kick")
    add_barrier(bar_beat_t(70, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(70, 4.0, kick_flux), -0.44, "kick")
    add_barrier(bar_beat_t(71, 1.0, snare_flux), subkind="snare", label="SNARE")
    add_gate(bar_beat_t(71, 2.0, kick_flux), 0.0, "kick")
    add_barrier(bar_beat_t(71, 3.0, snare_flux), subkind="snare", label="SNARE")
    add_barrier(bar_beat_t(71, 4.0, snare_flux), subkind="snare", label="SNARE")

    # MONOLITH FINALE: EXACT EAR-VERIFIED "CHROMES" (128.85) -> "AND" (129.54) -> DRAMATIC "BONES" RAMP (130.36)!
    add_barrier(128.85, subkind="word_wall", label="CHROMES", word="CHROMES")
    add_barrier(129.54, subkind="word_wall", label="AND", word="AND")
    add_dramatic_ramp(130.36, "NITRO ↗", "BONES")

    # =========================================================================
    # EPILOGUE — OUTRO ARPEGGIO & FINAL SOLO CELLO (132.0s - 143.75s)
    # Every-beat flowing synth orbs + emotional final Cello farewell!
    # =========================================================================
    outro_xs = [0.0, 0.34, 0.58, 0.42, 0.06, -0.34, -0.60, -0.44, -0.08, 0.32, 0.58, 0.38, -0.04, -0.42, -0.58, -0.34]
    for i, ox in enumerate(outro_xs):
        b = 74 + (i // 4)
        sub = 1.0 + (i % 4)
        add_orb(bar_beat_t(b, sub, arp_flux), ox, chain_id=3)

    add_slide(bar_beat_t(79, 1.0), bar_beat_t(80, 4.0), -0.36, 0.0, "cello", "CELLO FINAL", n_pts=9, contour_weight=0.68)

    # Sort chronologically and tag rapid snare chains!
    events.sort(key=lambda e: (float(e["t"]), 0 if e["kind"] == "ramp" else 1))

    barriers = [e for e in events if e["kind"] == "barrier"]
    for i, bev in enumerate(barriers):
        has_next = (i + 1 < len(barriers)) and (float(barriers[i + 1]["t"]) - float(bev["t"]) <= 0.62)
        has_prev = (i > 0) and (float(bev["t"]) - float(barriers[i - 1]["t"]) <= 0.62)
        bev["chain"] = bool(has_next or has_prev)
        bev["rapid_next"] = bool(has_next)

    lyrics = get_verified_lyrics()

    payload = {
        "title": "Chromes and Bones",
        "duration": round(dur, 3),
        "bpm": round(bpm, 4),
        "beat_phase": round(phase, 4),
        "beat_times": beat_times,
        "energy_step": step,
        "transition_start": transition_start,
        "transition_end": round(transition_end, 3),
        "outro_start": outro_start,
        "play_end": play_end,
        "drum_hits": drum_hits_out,
        "events": events,
        "energy": energy,
        "spec_step": round(spec_step, 5),
        "spec_bands": spec_bands,
        "spectrum": spec_packed,
        "lyrics": lyrics,
    }

    OUT_JSON.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    counts: dict[str, int] = {}
    word_walls = 0
    snare_jumps = 0
    for e in events:
        k = e["kind"]
        counts[k] = counts.get(k, 0) + 1
        if k == "barrier":
            if e.get("subkind") == "word_wall":
                word_walls += 1
            elif e.get("subkind") == "snare":
                snare_jumps += 1
    print(f"Wrote {OUT_JSON}: {len(events)} escalating events -> {counts} (snare_jumps={snare_jumps}, word_walls={word_walls}), {len(beat_times)} exact beats")


if __name__ == "__main__":
    main()
