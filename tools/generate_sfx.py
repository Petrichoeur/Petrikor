#!/usr/bin/env python3
"""Generate Petrikor's one-shot SFX palette.

Design direction: "Aurore terminal" -- warm sub-bass impacts, muted metal,
glass shimmer and airy filtered noise. Everything is synthesized from scratch
(no third-party samples, no licence) at 44.1 kHz mono, peak-normalized between
-3 and -1 dBFS, with short fade-in/out so no one-shot clicks or clips.

Run:
    uv run --with numpy --with scipy python tools/generate_sfx.py
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44_100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
OUT.mkdir(parents=True, exist_ok=True)

# A shared, dark-ish impulse response keeps the whole palette in one room.
_IR_RNG = np.random.default_rng(7331)


def _ir(duration: float = 0.52, decay: float = 0.20, cutoff: float = 6200.0) -> np.ndarray:
    n = int(duration * SR)
    noise = _IR_RNG.standard_normal(n)
    env = np.exp(-np.arange(n) / (decay * SR))
    ir = lowpass(noise * env, cutoff)
    ir[: int(0.012 * SR)] = 0.0  # pre-delay
    ir /= math.sqrt(float(np.sum(ir * ir))) or 1.0
    return ir


def t(duration: float) -> np.ndarray:
    return np.arange(int(duration * SR), dtype=np.float64) / SR


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = butter(order, cutoff / (SR / 2.0), btype="low", output="sos")
    return sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = butter(order, cutoff / (SR / 2.0), btype="high", output="sos")
    return sosfilt(sos, x)


def bandpass(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    lo = max(20.0, lo)
    hi = min(SR / 2.0 - 100.0, hi)
    sos = butter(order, [lo / (SR / 2.0), hi / (SR / 2.0)], btype="band", output="sos")
    return sosfilt(sos, x)


IR = _ir()


def noise(duration: float, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).standard_normal(int(duration * SR))


def sine_sweep(f0: float, f1: float, duration: float, curve: float = 1.0) -> np.ndarray:
    """Sine with an exponential-ish frequency glide from f0 to f1."""
    n = int(duration * SR)
    k = np.linspace(0.0, 1.0, n)
    freq = f0 * (f1 / f0) ** (k ** curve)
    phase = 2.0 * math.pi * np.cumsum(freq) / SR
    return np.sin(phase)


def tone(freq: float, duration: float, detune: float = 0.0) -> np.ndarray:
    return np.sin(2.0 * math.pi * (freq + detune) * t(duration))


def perc(duration: float, attack: float, decay: float, curve: float = 1.0) -> np.ndarray:
    """Percussive envelope: smooth raised-cosine attack then exponential decay."""
    n = int(duration * SR)
    a = max(1, min(n, int(attack * SR)))
    env = np.zeros(n)
    env[:a] = np.sin(np.linspace(0.0, math.pi / 2.0, a)) ** 1.4
    env[a:] = np.exp(-np.arange(n - a) / max(1e-6, decay * SR)) ** curve
    return env


def swell(duration: float, attack: float, release: float) -> np.ndarray:
    n = int(duration * SR)
    a = max(1, int(attack * SR))
    r = max(1, int(release * SR))
    env = np.ones(n)
    env[:a] = np.sin(np.linspace(0.0, math.pi / 2.0, a)) ** 1.3
    tail = np.sin(np.linspace(math.pi / 2.0, 0.0, r)) ** 1.2
    env[-r:] *= tail
    return env


def fm_bell(freq: float, duration: float, index: float = 0.7, ratio: float = 2.0,
            attack: float = 0.004, decay: float = 0.18) -> np.ndarray:
    n = int(duration * SR)
    tt = np.arange(n) / SR
    mod_env = np.exp(-tt / (0.05 + decay * 0.25))
    mod = np.sin(2.0 * math.pi * freq * ratio * tt) * index * mod_env
    return np.sin(2.0 * math.pi * freq * tt + mod) * perc(duration, attack, decay)


def reverb(x: np.ndarray, wet: float, tail: float = 0.35, bright: float = 1.0) -> np.ndarray:
    """Add the shared IR and let the tail ring past the dry signal."""
    n = len(x)
    padded = np.pad(x, (0, int(tail * SR)))
    wet_sig = fftconvolve(padded, IR)[: len(padded)]
    peak = float(np.max(np.abs(wet_sig))) or 1.0
    wet_sig *= (float(np.max(np.abs(x))) or 1.0) * 0.75 / peak
    if bright < 1.0:
        wet_sig = lowpass(wet_sig, 4500.0 * bright)
    return padded + wet * wet_sig


def finish(name: str, x: np.ndarray, peak_db: float) -> None:
    """DC-block, fade the very edges, peak-normalize and write 16-bit PCM."""
    x = highpass(np.nan_to_num(x), 24.0, order=2)
    n = len(x)
    # 1.2 ms fade-in avoids a DC step; 18 ms fade-out removes the tail click.
    a = min(n, int(0.0012 * SR))
    r = min(n, int(0.018 * SR))
    x[:a] *= np.linspace(0.0, 1.0, a) ** 1.5
    x[-r:] *= np.linspace(1.0, 0.0, r) ** 1.2
    peak = float(np.max(np.abs(x))) or 1.0
    target = 10.0 ** (peak_db / 20.0)
    x *= target / peak
    # Safety: never hand a sample above 0 dBFS to the importer.
    x = np.clip(x, -0.999, 0.999)
    pcm = np.round(x * 32767.0).astype("<i2")
    path = OUT / f"{name}.wav"
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    dur = len(x) / SR
    peak_out = 20.0 * math.log10(max(float(np.max(np.abs(x))), 1e-9))
    print(f"{name:8s} {dur:5.2f}s  peak {peak_out:5.1f} dBFS  {path.stat().st_size // 1024:4d} KiB")


# --------------------------------------------------------------------------- #
# Individual voices
# --------------------------------------------------------------------------- #

def make_click() -> np.ndarray:
    d = 0.060
    tt = t(d)
    body = sine_sweep(2350.0, 1750.0, d) * perc(d, 0.001, 0.012)
    tick = bandpass(noise(d, 11), 1600.0, 7200.0) * perc(d, 0.0007, 0.0035)
    wood = tone(420.0, d) * perc(d, 0.0015, 0.020)
    x = 0.55 * body + 0.30 * tick + 0.18 * wood
    return reverb(x, 0.06, 0.05)


def make_hover() -> np.ndarray:
    d = 0.045
    x = sine_sweep(3100.0, 2800.0, d) * perc(d, 0.001, 0.008)
    x += 0.25 * bandpass(noise(d, 21), 2600.0, 8000.0) * perc(d, 0.0006, 0.0025)
    return reverb(x, 0.05, 0.04)


def make_card() -> np.ndarray:
    d = 0.24
    tt = t(d)
    air = bandpass(noise(d, 31), 900.0, 4800.0)
    glide = np.exp(-tt / 0.055) + 0.65 * np.exp(-((tt - 0.095) ** 2) / (2 * 0.030 ** 2))
    x = 0.55 * air * glide
    x += 0.30 * sine_sweep(520.0, 360.0, d) * perc(d, 0.006, 0.07)
    x += 0.10 * tone(180.0, d) * perc(d, 0.010, 0.10)
    return reverb(x, 0.08, 0.10)


def make_attack() -> np.ndarray:
    d = 0.34
    tt = t(d)
    sub = sine_sweep(104.0, 48.0, d, curve=1.7) * perc(d, 0.002, 0.105) * 0.60
    body = sine_sweep(215.0, 130.0, d, curve=1.4) * perc(d, 0.002, 0.075) * 0.45
    chest = tone(162.0, d) * perc(d, 0.0015, 0.090) * 0.30
    knock = bandpass(noise(d, 41), 1300.0, 7200.0) * perc(d, 0.0008, 0.009) * 0.55
    crack = bandpass(noise(d, 43), 650.0, 3200.0) * perc(d, 0.0015, 0.032) * 0.30
    impact = bandpass(noise(d, 45), 450.0, 2600.0) * perc(d, 0.002, 0.095) * 0.38
    thump = tone(430.0, d) * perc(d, 0.002, 0.080) * 0.16
    metal = (tone(612.0, d) + 0.45 * tone(917.0, d)) * perc(d, 0.003, 0.070) * 0.15
    ring = tone(1560.0, d) * perc(d, 0.004, 0.045) * 0.06
    x = sub + body + chest + knock + crack + impact + thump + metal + ring
    return reverb(x, 0.15, 0.19)


def make_hit() -> np.ndarray:
    d = 0.19
    sub = sine_sweep(155.0, 72.0, d, curve=1.6) * perc(d, 0.0015, 0.065) * 0.66
    body = sine_sweep(330.0, 200.0, d) * perc(d, 0.0015, 0.050) * 0.42
    smack = bandpass(noise(d, 51), 750.0, 4500.0) * perc(d, 0.0007, 0.016) * 0.52
    tick = tone(1800.0, d) * perc(d, 0.001, 0.007) * 0.10
    impact = bandpass(noise(d, 53), 500.0, 2600.0) * perc(d, 0.001, 0.055) * 0.34
    wood = tone(760.0, d) * perc(d, 0.0015, 0.040) * 0.12
    x = sub + body + smack + tick + impact + wood
    return reverb(x, 0.09, 0.10)


def make_turn() -> np.ndarray:
    d = 0.82
    tt = t(d)
    whoosh = bandpass(noise(d, 61), 260.0, 2600.0) * swell(d, 0.16, 0.42)
    pad = (tone(220.0, d, -0.6) + 0.8 * tone(329.63, d, 0.7)) * swell(d, 0.20, 0.50) * 0.24
    # a bell enters after the whoosh peaks, giving the "phase shift" a focus
    bell = np.zeros(int(d * SR))
    at = int(0.30 * SR)
    b = fm_bell(659.25, d - 0.30, index=0.55, decay=0.16)
    end = min(len(bell), at + len(b))
    bell[at:end] = b[:end - at] * 0.30
    x = 0.48 * whoosh + pad + bell
    return reverb(x, 0.30, 0.36)


def make_victory() -> np.ndarray:
    d = 1.38
    out = np.zeros(int(d * SR))
    chord = [(110.0, 0.34), (164.81, 0.24), (220.0, 0.22), (261.63, 0.14), (493.88, 0.07)]
    for freq, amp in chord:
        env = swell(d, 0.07, 0.55)
        v = (tone(freq, d, -0.4) + tone(freq, d, 0.5)) * 0.5
        v += 0.26 * (tone(freq * 2.0, d) + tone(freq * 2.0, d, 0.8)) * 0.5
        v += 0.10 * tone(freq * 3.0, d)
        out += amp * v * env
    # Soft A-minor-add9 bell arpeggio: solemn, not a cartoon fanfare.
    for i, (freq, delay, amp) in enumerate([
        (440.0, 0.00, 0.42), (523.25, 0.13, 0.36),
        (659.25, 0.26, 0.30), (987.77, 0.40, 0.20),
        (1318.51, 0.55, 0.09),
    ]):
        b = fm_bell(freq, d - delay, index=0.65, decay=0.34, attack=0.006)
        at = int(delay * SR)
        end = min(len(out), at + len(b))
        out[at:end] += amp * b[:end - at]
    out *= swell(d, 0.02, 0.30)
    air = bandpass(noise(d, 131), 2800.0, 7500.0) * swell(d, 0.30, 0.55) * 0.060
    out += air
    return reverb(out, 0.30, 0.42)


def make_defeat() -> np.ndarray:
    d = 1.32
    tt = t(d)
    drop = np.clip(tt / 1.15, 0.0, 1.0) ** 1.4
    # Low voices sag a whole tone; a low-mid voice keeps it audible on small
    # speakers, and a quiet minor second adds unease without a horror sting.
    f1 = 55.0 * (46.25 / 55.0) ** drop
    f2 = 82.41 * (69.30 / 82.41) ** drop
    f3 = 110.0 * (92.50 / 110.0) ** drop
    f4 = 164.81 * (138.59 / 164.81) ** drop
    p1 = 2 * math.pi * np.cumsum(f1) / SR
    p2 = 2 * math.pi * np.cumsum(f2) / SR
    p3 = 2 * math.pi * np.cumsum(f3) / SR
    p4 = 2 * math.pi * np.cumsum(f4) / SR
    drone = (np.sin(p1) + 0.55 * np.sin(p2) + 0.34 * np.sin(p3) + 0.16 * np.sin(p4)) * swell(d, 0.06, 0.65)
    drone += 0.20 * np.sin(2 * p3) * swell(d, 0.20, 0.55)
    dark = lowpass(noise(d, 71), 2200.0) * swell(d, 0.18, 0.80) * 0.46
    dissonant = np.zeros(int(d * SR))
    at = int(0.55 * SR)
    seg = t(d - 0.55)
    dissonant[at:at + len(seg)] = np.sin(2 * math.pi * 58.27 * seg) * perc(d - 0.55, 0.25, 0.65) * 0.09
    bell = fm_bell(196.0, d - 0.18, index=0.45, ratio=2.0, attack=0.03, decay=0.42)
    sigh = bandpass(noise(d, 73), 500.0, 3000.0) * swell(d, 0.28, 0.72) * 0.10
    x = drone + dark + sigh + dissonant
    end = min(len(x), int(0.18 * SR) + len(bell))
    x[int(0.18 * SR):end] += bell[:end - int(0.18 * SR)] * 0.22
    return reverb(x, 0.32, 0.44)


def make_shield() -> np.ndarray:
    d = 0.46
    tt = t(d)
    shimmer = bandpass(noise(d, 81), 2200.0, 6800.0) * perc(d, 0.018, 0.16)
    glass = (tone(880.0, d, -0.5) + 0.7 * tone(1318.5, d, 0.6)
             + 0.35 * tone(1760.0, d, -0.8)) * perc(d, 0.010, 0.14)
    x = 0.30 * shimmer + 0.42 * glass
    return reverb(x, 0.24, 0.24)


def make_heal() -> np.ndarray:
    d = 0.66
    tt = t(d)
    rise = np.clip(tt / 0.40, 0.0, 1.0)
    f1 = 330.0 * (440.0 / 330.0) ** rise
    f2 = 494.0 * (659.25 / 494.0) ** rise
    p1 = 2 * math.pi * np.cumsum(f1) / SR
    p2 = 2 * math.pi * np.cumsum(f2) / SR
    warm = (np.sin(p1) + 0.55 * np.sin(p2)) * swell(d, 0.05, 0.30)
    warm += 0.20 * (np.sin(2 * p1) + 0.5 * np.sin(2 * p2)) * swell(d, 0.10, 0.28)
    air = bandpass(noise(d, 91), 1500.0, 6000.0) * swell(d, 0.10, 0.35) * 0.22
    x = 0.52 * warm + air
    return reverb(x, 0.27, 0.30)


def make_draw() -> np.ndarray:
    d = 0.20
    tt = t(d)
    flutter = bandpass(noise(d, 101), 1100.0, 5200.0)
    env = np.exp(-tt / 0.045) + 0.55 * np.exp(-((tt - 0.075) ** 2) / (2 * 0.022 ** 2))
    x = 0.62 * flutter * env
    x += 0.16 * sine_sweep(300.0, 220.0, d) * perc(d, 0.004, 0.06)
    return reverb(x, 0.08, 0.12)


def make_step() -> np.ndarray:
    d = 0.115
    x = sine_sweep(130.0, 92.0, d, curve=1.5) * perc(d, 0.0015, 0.040) * 0.62
    x += 0.38 * bandpass(noise(d, 111), 300.0, 2200.0) * perc(d, 0.001, 0.038)
    x += tone(620.0, d) * perc(d, 0.001, 0.012) * 0.12
    x += tone(940.0, d) * perc(d, 0.001, 0.010) * 0.10
    return reverb(x, 0.07, 0.08)


def make_error() -> np.ndarray:
    """Muted descending minor third: a refusal, not a buzzer."""
    d = 0.30
    out = np.zeros(int(d * SR))
    for freq, delay, dur in [(196.0, 0.0, 0.115), (164.81, 0.105, 0.165)]:
        tt = t(dur)
        v = (np.sin(2 * math.pi * freq * tt)
             + 0.30 * np.sin(2 * math.pi * freq * 2 * tt)
             + 0.12 * np.sin(2 * math.pi * freq * 3 * tt))
        v *= perc(dur, 0.004, 0.075)
        at = int(delay * SR)
        end = min(len(out), at + len(v))
        out[at:end] += v[:end - at]
    tick = bandpass(noise(d, 121), 900.0, 3600.0) * perc(d, 0.0008, 0.009) * 0.10
    out = lowpass(out + tick, 2800.0)
    return reverb(out, 0.12, 0.18)


VOICES = {
    "click": (make_click, -3.0),
    "hover": (make_hover, -3.0),
    "card": (make_card, -3.0),
    "attack": (make_attack, -1.5),
    "hit": (make_hit, -3.0),
    "turn": (make_turn, -3.0),
    "victory": (make_victory, -2.0),
    "defeat": (make_defeat, -2.5),
    "shield": (make_shield, -3.0),
    "heal": (make_heal, -3.0),
    "draw": (make_draw, -3.0),
    "step": (make_step, -3.0),
    "error": (make_error, -3.0),
}


def main() -> None:
    for name, (fn, peak_db) in VOICES.items():
        finish(name, fn(), peak_db)


if __name__ == "__main__":
    main()
