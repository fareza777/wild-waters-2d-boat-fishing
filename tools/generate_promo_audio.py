#!/usr/bin/env python3
"""
Synthesizes a 30-second, cinema-grade, frame-accurate NATURAL SOUNDSCAPE + TACTILE SFX track
for the Wild Waters: 2D Boat Fishing Remotion Portrait & Landscape promo videos.

STRICT COMPLIANCE: ZERO musical instruments! Pure natural water/wind/wildlife ambience
+ crisp physical fishing SFX (sonar ping, line cast whoosh, plop, bite alert, reel drag clicks,
big trophy splash, wooden harbor knock, coin clink, night crickets, calm wave wash).

Timeline (30 fps, 900 frames = 30.0s):
  0.00s - 3.00s (frames   0 -  90): HOOK - Deep water rumble -> Sonar ping (0.45s) -> Big surge splash (1.65s)
  3.00s - 7.50s (frames  90 - 225): 4 BIOMES - River flow + gentle boat wake + seabird swooshes on cuts
  7.50s - 13.0s (frames 225 - 390): REEL DUEL - Cast whoosh (7.6s) -> Plop (8.3s) -> Bite alert (9.0s) -> Rapid reel drag clicks + leap splash (10.8s)
 13.00s - 17.5s (frames 390 - 525): TROPHY & MORPHS - Giant splash (13.05s) + crisp catch burst + subtle water-drop pops
 17.50s - 22.0s (frames 525 - 660): AQUARIUM & HARBOR - Underwater bubble ambience + tactile UI pop + coin clink (+20% sell)
 22.00s - 25.5s (frames 660 - 765): NIGHT HARBOR - Calm lake waves + soft night crickets + gentle water lap
 25.50s - 30.0s (frames 765 - 900): END CTA + F7 BRAND - Clean splash whoosh + resonant water droplet & calm fade out
"""
import os
import wave
import math
import numpy as np

SR = 44100
DURATION = 30.0
N = int(SR * DURATION)

ROOT = r"c:\Wild Fishing"
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
OUT_PATH = os.path.join(ROOT, "marketing", "remotion", "public", "audio", "promo_soundscape.wav")


def load_wav_mono(path: str) -> np.ndarray:
    with wave.open(path, "rb") as wf:
        ch = wf.getnchannels()
        sw = wf.getsampwidth()
        rate = wf.getframerate()
        raw = wf.readframes(wf.getnframes())
    if sw == 2:
        data = np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0
    elif sw == 1:
        data = (np.frombuffer(raw, dtype=np.uint8).astype(np.float32) - 128.0) / 128.0
    else:
        data = np.frombuffer(raw, dtype=np.int32).astype(np.float32) / 2147483648.0
    if ch > 1:
        data = data.reshape(-1, ch).mean(axis=1)
    if rate != SR and len(data) > 1:
        old_idx = np.linspace(0, len(data) - 1, len(data))
        new_len = int(len(data) * SR / rate)
        new_idx = np.linspace(0, len(data) - 1, new_len)
        data = np.interp(new_idx, old_idx, data).astype(np.float32)
    return data


def tile_loop(clip: np.ndarray, length: int) -> np.ndarray:
    if len(clip) == 0:
        return np.zeros(length, dtype=np.float32)
    reps = int(math.ceil(length / len(clip))) + 1
    return np.tile(clip, reps)[:length]


def add_at(mix_l: np.ndarray, mix_r: np.ndarray, clip: np.ndarray, t_sec: float, gain: float = 1.0, pan: float = 0.0) -> None:
    start = int(t_sec * SR)
    if start >= N or len(clip) == 0:
        return
    end = min(N, start + len(clip))
    seg = clip[: end - start] * gain
    gl = math.sqrt(0.5 * (1.0 - pan))
    gr = math.sqrt(0.5 * (1.0 + pan))
    mix_l[start:end] += seg * gl
    mix_r[start:end] += seg * gr


def synth_water_whoosh(dur: float = 0.48, pitch_rise: bool = True) -> np.ndarray:
    """Filtered natural ocean/air sweep whoosh (zero musical instruments)."""
    n = int(SR * dur)
    t = np.linspace(0.0, 1.0, n, dtype=np.float32)
    rng = np.random.default_rng(42)
    noise = rng.standard_normal(n).astype(np.float32)
    # Moving-average smooth low-pass envelope for organic rush of air/water
    kernel_size = 18 if pitch_rise else 28
    kernel = np.ones(kernel_size, dtype=np.float32) / kernel_size
    smooth = np.convolve(noise, kernel, mode="same")
    env = np.maximum(0.0, np.sin(t * math.pi)) ** 1.6
    return smooth * env * 0.65


def synth_water_drop(f0: float = 520.0, f1: float = 1280.0, dur: float = 0.14) -> np.ndarray:
    """Crisp natural water droplet bloop."""
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, dtype=np.float32)
    freq = f0 + (f1 - f0) * ((t / dur) ** 1.4)
    phase = 2.0 * math.pi * np.cumsum(freq) / SR
    env = np.exp(-t * 28.0) * np.minimum(1.0, t / 0.006)
    return (np.sin(phase) * env * 0.42).astype(np.float32)


def env_window(start_s: float, end_s: float, fade_in: float = 0.6, fade_out: float = 0.8) -> np.ndarray:
    e = np.zeros(N, dtype=np.float32)
    i0 = max(0, int(start_s * SR))
    i1 = min(N, int(end_s * SR))
    if i1 <= i0:
        return e
    e[i0:i1] = 1.0
    fi = min(i1 - i0, int(fade_in * SR))
    fo = min(i1 - i0, int(fade_out * SR))
    if fi > 0:
        e[i0 : i0 + fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    if fo > 0:
        e[i1 - fo : i1] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    return e


def main() -> None:
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    mix_l = np.zeros(N, dtype=np.float32)
    mix_r = np.zeros(N, dtype=np.float32)

    # Load real game ambience & SFX
    amb_river = tile_loop(load_wav_mono(os.path.join(AUDIO_DIR, "ambience", "amb_river.wav")), N)
    amb_ocean = tile_loop(load_wav_mono(os.path.join(AUDIO_DIR, "ambience", "amb_ocean.wav")), N)
    amb_lake = tile_loop(load_wav_mono(os.path.join(AUDIO_DIR, "ambience", "amb_lake.wav")), N)
    amb_night = tile_loop(load_wav_mono(os.path.join(AUDIO_DIR, "ambience", "amb_night.wav")), N)

    sfx_sonar = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_sonar.wav"))
    sfx_splash = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_splash.wav"))
    sfx_wake = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_boat_wake.wav"))
    sfx_cast = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_cast.wav"))
    sfx_plop = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_plop.wav"))
    sfx_bite = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_bite.wav"))
    sfx_reel = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_reel_click.wav"))
    sfx_counter = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_counter.wav"))
    sfx_catch = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_catch.wav"))
    sfx_coin = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_coin.wav"))
    sfx_bottle = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_bottle.wav"))
    sfx_tap = load_wav_mono(os.path.join(AUDIO_DIR, "sfx", "sfx_ui_tap.wav"))

    # --- Ambient Natural Beds (Crossfaded smoothly per scene) ---
    bed_river = amb_river * env_window(0.0, 8.5, 0.4, 1.2) * 0.34
    bed_ocean = amb_ocean * env_window(7.0, 18.2, 1.0, 1.2) * 0.36
    bed_lake = amb_lake * env_window(17.2, 23.0, 1.0, 1.2) * 0.30
    bed_night = amb_night * env_window(21.5, 29.8, 1.2, 1.6) * 0.38
    bed_total = bed_river + bed_ocean + bed_lake + bed_night
    # Slight natural stereo width via 14ms Haas decorrelation on ambience
    shift = int(0.014 * SR)
    mix_l += bed_total
    mix_r[shift:] += bed_total[:-shift]

    # --- Scene 1: 0.0s - 3.0s (HOOK: Sonar + Deep Shadow + Big Splash) ---
    add_at(mix_l, mix_r, synth_water_whoosh(0.55, True), 0.05, 0.55, 0.0)
    add_at(mix_l, mix_r, sfx_sonar, 0.45, 0.85, -0.15)
    add_at(mix_l, mix_r, sfx_sonar, 1.15, 0.65, 0.15)
    add_at(mix_l, mix_r, sfx_splash, 1.75, 1.05, 0.0)
    add_at(mix_l, mix_r, synth_water_whoosh(0.45, False), 2.55, 0.60, 0.0)

    # --- Scene 2: 3.0s - 7.5s (4 HAND-PAINTED BIOMES SWEEP) ---
    add_at(mix_l, mix_r, sfx_wake, 3.15, 0.65, -0.2)
    add_at(mix_l, mix_r, synth_water_whoosh(0.32, True), 4.10, 0.48, 0.18)
    add_at(mix_l, mix_r, sfx_wake, 4.45, 0.60, 0.2)
    add_at(mix_l, mix_r, synth_water_whoosh(0.32, True), 5.25, 0.48, -0.18)
    add_at(mix_l, mix_r, sfx_plop, 5.55, 0.55, 0.0)
    add_at(mix_l, mix_r, synth_water_whoosh(0.32, True), 6.35, 0.48, 0.15)
    add_at(mix_l, mix_r, sfx_splash, 6.65, 0.50, 0.10)

    # --- Scene 3: 7.5s - 13.0s (TENSION REEL DUEL!) ---
    add_at(mix_l, mix_r, sfx_cast, 7.65, 0.90, -0.25)
    add_at(mix_l, mix_r, sfx_plop, 8.30, 0.85, 0.20)
    add_at(mix_l, mix_r, sfx_bite, 8.95, 1.00, 0.0)
    # Escalating realistic mechanical reel drag clicks during fight!
    for i in range(18):
        click_t = 9.35 + i * (0.14 if i < 8 else 0.09)
        if click_t < 12.6:
            add_at(mix_l, mix_r, sfx_reel, click_t, 0.58 + (i * 0.015), -0.1 + 0.2 * (i % 2))
    add_at(mix_l, mix_r, sfx_splash, 10.65, 0.92, 0.22)
    add_at(mix_l, mix_r, sfx_counter, 11.40, 0.85, 0.0)
    add_at(mix_l, mix_r, sfx_splash, 12.25, 0.80, -0.18)

    # --- Scene 4: 13.0s - 17.5s (TROPHY CATCH & 480+ NATURAL MORPHS) ---
    add_at(mix_l, mix_r, sfx_splash, 13.05, 1.05, 0.0)
    add_at(mix_l, mix_r, sfx_catch, 13.20, 0.90, 0.0)
    add_at(mix_l, mix_r, synth_water_drop(480, 1100), 14.35, 0.70, -0.25)
    add_at(mix_l, mix_r, synth_water_drop(560, 1250), 15.10, 0.70, 0.0)
    add_at(mix_l, mix_r, synth_water_drop(640, 1420), 15.85, 0.70, 0.25)
    add_at(mix_l, mix_r, synth_water_whoosh(0.36, True), 17.10, 0.50, 0.0)

    # --- Scene 5: 17.5s - 22.0s (AQUARIUM, HARBOR PIER & UPGRADES) ---
    add_at(mix_l, mix_r, sfx_tap, 17.65, 0.70, -0.15)
    add_at(mix_l, mix_r, synth_water_drop(420, 960), 18.20, 0.65, 0.2)
    add_at(mix_l, mix_r, synth_water_drop(500, 1120), 18.60, 0.55, -0.2)
    add_at(mix_l, mix_r, sfx_bottle, 19.30, 0.72, 0.1)
    add_at(mix_l, mix_r, sfx_coin, 20.15, 0.85, -0.12)
    add_at(mix_l, mix_r, sfx_coin, 20.55, 0.80, 0.14)
    add_at(mix_l, mix_r, synth_water_whoosh(0.42, False), 21.65, 0.50, 0.0)

    # --- Scene 6: 22.0s - 25.5s (PEACEFUL NIGHT HARBOR & LANTERN) ---
    add_at(mix_l, mix_r, sfx_wake, 22.35, 0.45, 0.0)
    add_at(mix_l, mix_r, synth_water_drop(380, 820), 23.80, 0.45, -0.18)

    # --- Scene 7: 25.5s - 30.0s (CTA & F7 DEVELOPER END LOCKUP) ---
    add_at(mix_l, mix_r, synth_water_whoosh(0.45, True), 25.45, 0.60, 0.0)
    add_at(mix_l, mix_r, sfx_splash, 25.75, 0.72, 0.0)
    add_at(mix_l, mix_r, sfx_catch, 26.00, 0.75, 0.0)
    add_at(mix_l, mix_r, synth_water_drop(540, 1300), 27.90, 0.55, 0.0)

    # Soft master limiter + final 0.8s smooth fade out
    fade_out_n = int(0.8 * SR)
    fade_curve = np.linspace(1.0, 0.0, fade_out_n, dtype=np.float32)
    mix_l[-fade_out_n:] *= fade_curve
    mix_r[-fade_out_n:] *= fade_curve

    peak = max(float(np.max(np.abs(mix_l))), float(np.max(np.abs(mix_r))), 1e-6)
    norm = 0.88 / peak
    stereo = np.stack([np.tanh(mix_l * norm * 1.15) * 0.92, np.tanh(mix_r * norm * 1.15) * 0.92], axis=1)
    pcm = np.clip(stereo * 32767.0, -32768, 32767).astype(np.int16)

    with wave.open(OUT_PATH, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())

    print(f"[OK] Generated synced 30.0s natural soundscape WAV: {OUT_PATH} ({os.path.getsize(OUT_PATH) // 1024} KB)")


if __name__ == "__main__":
    main()
