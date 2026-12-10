# Audio credits — Petrikor SFX palette

All one-shot effects in this directory are **original synthesized works** made
for Petrikor by `tools/generate_sfx.py`. No third-party samples, loops or
recordings are included, so there is no attribution obligation and no sample
licence to track.

- **Source**: procedural synthesis (sine/noise/FM layers + shared synthetic
  reverb impulse).
- **Licence**: the repository's MIT licence (see `LICENSE`). The generator is
  the editable source of truth; regenerate with:
  `uv run --with numpy --with scipy python tools/generate_sfx.py`
- **Format**: WAV, 44.1 kHz, mono, 16-bit PCM, imported uncompressed
  (`compress/mode=0`) for clean transients.
- **Mastering**: DC-blocked, 1.2 ms fade-in / 18 ms fade-out, peak-normalized
  between -3.0 and -1.5 dBFS, zero clipped samples. Measured inter-sample true
  peak never exceeds -1.5 dBFS.

Kenney/OpenGameArt CC0 packs were considered first. `kenney.nl` returned
HTTP 403 from this build environment, and no third-party file was imported.
Synthesizing locally keeps the whole palette coherent (same room/reverb,
same low-mid weight) and licence-clean.

## Palette

| Event | Length | Peak | Design intent |
|---|---:|---:|---|
| `click` | 0.11 s | -3.0 dBFS | soft terminal tap: 2.3 kHz glass body + 420 Hz wood + tiny noise tick |
| `hover` | 0.08 s | -3.0 dBFS | lighter 3 kHz tick for pointer feedback (unused today, ready) |
| `card` | 0.34 s | -3.0 dBFS | card glide: band-passed paper air, muted 520→360 Hz pluck |
| `attack` | 0.53 s | -1.5 dBFS | weighted strike: 104→48 Hz sub, 215→130 Hz body, 1.3–7.2 kHz transient, short metal ring |
| `hit` | 0.29 s | -3.0 dBFS | shorter body impact: 155→72 Hz thud, 750–4500 Hz smack, 1.8 kHz tick |
| `turn` | 1.18 s | -3.0 dBFS | phase-shift whoosh (260–2600 Hz), A3/E4 pad swell, soft E5 bell at 0.30 s |
| `victory` | 1.80 s | -2.0 dBFS | solemn A-minor-add9 chord, soft bell arpeggio A4–C5–E5–B5–E6, long dark tail |
| `defeat` | 1.76 s | -2.5 dBFS | A1/E2/A3/F3 drone sagging a tone, dark air, quiet minor-second unease, low bell |
| `shield` | 0.70 s | -3.0 dBFS | glass shimmer 2.2–6.8 kHz + 880/1318/1760 Hz partials |
| `heal` | 0.96 s | -3.0 dBFS | warm rising 330→440 / 494→659 Hz dyad with airy shimmer |
| `draw` | 0.32 s | -3.0 dBFS | double paper flutter, 1.1–5.2 kHz, soft 300→220 Hz body |
| `step` | 0.19 s | -3.0 dBFS | soft footfall: 130→92 Hz thump, 300–2200 Hz texture, 620/940 Hz tap |
| `error` | 0.48 s | -3.0 dBFS | muted descending minor third 196→165 Hz, no buzzer, soft tick (refusal) |

The `error` event can serve as the generic refusal sound; no caller currently
uses it, but the name is available to `Sfx.play("error")`.
