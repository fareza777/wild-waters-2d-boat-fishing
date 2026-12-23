"""
Zero-Instrument Natural Soundscape & Tactile SFX Generator
for Wild Waters: 2D Boat Fishing (F7 Developer).

Strictly ZERO musical instruments (no synths, pianos, guitars, strings, drums, or BGM).
Generates seamless loopable natural ambiences and crisp physical SFX using numpy DSP.
"""
import os
import wave
import numpy as np

SR = 22050
OUT_AMB = os.path.join("c:\\Wild Fishing", "assets", "audio", "ambience")
OUT_SFX = os.path.join("c:\\Wild Fishing", "assets", "audio", "sfx")
os.makedirs(OUT_AMB, exist_ok=True)
os.makedirs(OUT_SFX, exist_ok=True)


def save_wav(path: str, samples: np.ndarray, sr: int = SR):
    samples = np.clip(samples, -0.95, 0.95)
    pcm = (samples * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def pink_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    white = rng.standard_normal(n)
    fft = np.fft.rfft(white)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    freqs[0] = 1.0
    fft /= np.sqrt(freqs)
    y = np.fft.irfft(fft, n=n)
    return y / (np.max(np.abs(y)) + 1e-8)


def bandpass(x: np.ndarray, low_hz: float, high_hz: float, sr: int = SR) -> np.ndarray:
    fft = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1.0 / sr)
    mask = (freqs >= low_hz) & (freqs <= high_hz)
    # Soft roll-off
    gain = np.zeros_like(freqs)
    gain[mask] = 1.0
    taper_lo = np.clip((freqs - low_hz * 0.6) / (low_hz * 0.4 + 1e-6), 0.0, 1.0)
    taper_hi = np.clip((high_hz * 1.4 - freqs) / (high_hz * 0.4 + 1e-6), 0.0, 1.0)
    gain = np.minimum(taper_lo, taper_hi)
    y = np.fft.irfft(fft * gain, n=len(x))
    return y


def make_seamless_loop(x: np.ndarray, xfade_sec: float = 0.6) -> np.ndarray:
    fade = int(xfade_sec * SR)
    if fade * 2 >= len(x):
        return x
    body = x[:-fade].copy()
    tail = x[-fade:]
    t = np.linspace(0.0, 1.0, fade)
    w_in = np.sin(t * np.pi * 0.5)
    w_out = np.cos(t * np.pi * 0.5)
    body[:fade] = body[:fade] * w_in + tail * w_out
    return body


def add_bird_chirp(buf: np.ndarray, start_sec: float, f0: float, f1: float, dur: float, amp: float):
    s = int(start_sec * SR)
    n = int(dur * SR)
    if s + n >= len(buf):
        return
    t = np.linspace(0.0, dur, n, endpoint=False)
    env = np.sin(np.pi * t / dur) ** 1.6
    # Frequency sweep natural bird call
    freq = f0 + (f1 - f0) * (t / dur) + 180.0 * np.sin(2.0 * np.pi * 18.0 * t)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    buf[s:s + n] += np.sin(phase) * env * amp


def generate_ambience():
    rng = np.random.default_rng(42)

    # 1. River & Creek gentle flowing water + occasional distant birds (6.6s -> 6.0s loop)
    dur = 6.6
    n = int(dur * SR)
    t = np.linspace(0.0, dur, n, endpoint=False)
    pn = pink_noise(n, rng)
    flow = bandpass(pn, 220, 1800) * 0.24
    # Gentle babbling modulation
    mod = 0.75 + 0.25 * np.sin(2 * np.pi * 0.45 * t) + 0.12 * np.sin(2 * np.pi * 1.15 * t)
    river = flow * mod + bandpass(pink_noise(n, rng), 60, 260) * 0.18
    # Soft distant bird calls (natural nature ambience)
    add_bird_chirp(river, 1.1, 2900, 3600, 0.14, 0.045)
    add_bird_chirp(river, 1.32, 3400, 2700, 0.12, 0.038)
    add_bird_chirp(river, 4.2, 2600, 3250, 0.15, 0.035)
    river = make_seamless_loop(river, 0.6)
    save_wav(os.path.join(OUT_AMB, "amb_river.wav"), river * 0.75)

    # 2. Calm Lake breeze & gentle hull lapping waves (6.6s -> 6.0s loop)
    pn2 = pink_noise(n, rng)
    breeze = bandpass(pn2, 120, 750) * (0.14 + 0.07 * np.sin(2 * np.pi * 0.3 * t))
    laps = bandpass(pink_noise(n, rng), 300, 2100) * (0.12 * np.maximum(0.0, np.sin(2 * np.pi * 0.5 * t)) ** 2)
    lake = breeze + laps
    add_bird_chirp(lake, 2.5, 2200, 2700, 0.18, 0.03)
    lake = make_seamless_loop(lake, 0.6)
    save_wav(os.path.join(OUT_AMB, "amb_lake.wav"), lake * 0.8)

    # 3. Ocean / Coastal gentle surf waves + distant seabird (6.6s -> 6.0s loop)
    pn3 = pink_noise(n, rng)
    swell = 0.5 + 0.5 * np.sin(2 * np.pi * (1.0 / 3.0) * t - 0.5)
    surf = bandpass(pn3, 90, 1400) * (0.12 + 0.24 * (swell ** 1.8))
    foam = bandpass(pink_noise(n, rng), 1400, 4200) * (0.06 * (swell ** 3.0))
    ocean = surf + foam
    add_bird_chirp(ocean, 1.8, 1900, 1450, 0.26, 0.035)
    ocean = make_seamless_loop(ocean, 0.6)
    save_wav(os.path.join(OUT_AMB, "amb_ocean.wav"), ocean * 0.78)

    # 4. Rain on water loop (5.6s -> 5.0s loop)
    dur_r = 5.6
    nr = int(dur_r * SR)
    rain_bed = bandpass(pink_noise(nr, rng), 600, 5200) * 0.22
    # Add individual raindrop micro-plinks on water
    for _ in range(95):
        pos = rng.integers(0, nr - int(0.03 * SR))
        dn = int(0.022 * SR)
        dt = np.linspace(0, 0.022, dn, endpoint=False)
        f = rng.uniform(1100, 2600)
        drop = np.sin(2 * np.pi * f * dt) * np.exp(-dt * 140.0) * rng.uniform(0.03, 0.08)
        rain_bed[pos:pos + dn] += drop
    rain = make_seamless_loop(rain_bed, 0.6)
    save_wav(os.path.join(OUT_AMB, "amb_rain.wav"), rain * 0.72)


def generate_sfx():
    rng = np.random.default_rng(101)

    # 1. Line Cast Whoosh (0.38s)
    dur = 0.38
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    noise = pink_noise(n, rng)
    whoosh = bandpass(noise, 450, 3200) * np.sin(np.pi * t / dur) ** 1.4 * np.exp(-t * 2.2)
    whip = np.sin(2 * np.pi * (900 - 520 * (t / dur)) * t) * np.exp(-t * 14.0) * 0.14
    save_wav(os.path.join(OUT_SFX, "sfx_cast.wav"), (whoosh * 0.75 + whip))

    # 2. Lure Plop in water (0.28s)
    dur = 0.28
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    # Classic rising bubble-plop pitch sweep
    f_plop = 280.0 + 480.0 * (1.0 - np.exp(-t * 26.0))
    phase = 2 * np.pi * np.cumsum(f_plop) / SR
    plop = np.sin(phase) * np.exp(-t * 18.0) * 0.65
    splash_tail = bandpass(pink_noise(n, rng), 700, 3400) * np.exp(-t * 15.0) * 0.22
    save_wav(os.path.join(OUT_SFX, "sfx_plop.wav"), plop + splash_tail)

    # 3. Fish Splash (0.55s)
    dur = 0.55
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    env = (1.0 - np.exp(-t * 45.0)) * np.exp(-t * 5.2)
    splash = bandpass(pink_noise(n, rng), 350, 4800) * env * 0.65
    thump = np.sin(2 * np.pi * 130.0 * t) * np.exp(-t * 22.0) * 0.35
    save_wav(os.path.join(OUT_SFX, "sfx_splash.wav"), splash + thump)

    # 4. Reel Drag Clicker (crisp mechanical ratchet tick, 0.055s)
    dur = 0.055
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    tick = (np.sin(2 * np.pi * 2400 * t) * 0.4 + np.sin(2 * np.pi * 3900 * t) * 0.25) * np.exp(-t * 130.0)
    tick += bandpass(pink_noise(n, rng), 1800, 6000) * np.exp(-t * 160.0) * 0.35
    save_wav(os.path.join(OUT_SFX, "sfx_reel_click.wav"), tick * 0.8)

    # 5. Bite Alert (double water-drop / wood-knock pulse, zero musical instruments, 0.32s)
    dur = 0.32
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    sig = np.zeros(n)
    for offset, f0, f1 in [(0.0, 520.0, 980.0), (0.11, 680.0, 1280.0)]:
        s = int(offset * SR)
        ln = int(0.11 * SR)
        lt = np.linspace(0, 0.11, ln, endpoint=False)
        f = f0 + (f1 - f0) * (1.0 - np.exp(-lt * 32.0))
        ph = 2 * np.pi * np.cumsum(f) / SR
        sig[s:s + ln] += np.sin(ph) * np.exp(-lt * 24.0) * 0.55
    save_wav(os.path.join(OUT_SFX, "sfx_bite.wav"), sig)

    # 6. Catch Success (crisp triple bubbly water-chime / tactile splash pop, 0.52s)
    dur = 0.52
    n = int(dur * SR)
    sig = np.zeros(n)
    for offset, f0 in [(0.0, 620.0), (0.09, 820.0), (0.19, 1080.0)]:
        s = int(offset * SR)
        ln = int(0.18 * SR)
        lt = np.linspace(0, 0.18, ln, endpoint=False)
        f = f0 * (1.0 + 0.18 * (1.0 - np.exp(-lt * 35.0)))
        ph = 2 * np.pi * np.cumsum(f) / SR
        sig[s:s + ln] += np.sin(ph) * np.exp(-lt * 16.0) * 0.42
    t = np.linspace(0, dur, n, endpoint=False)
    sig += bandpass(pink_noise(n, rng), 900, 4200) * np.exp(-t * 9.0) * 0.18
    save_wav(os.path.join(OUT_SFX, "sfx_catch.wav"), sig)

    # 7. Line Snap / Escaped (sharp tension snap + splash, 0.34s)
    dur = 0.34
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    snap = bandpass(pink_noise(n, rng), 1200, 6500) * np.exp(-t * 45.0) * 0.8
    twang = np.sin(2 * np.pi * (420 - 260 * (t / dur)) * t) * np.exp(-t * 14.0) * 0.4
    save_wav(os.path.join(OUT_SFX, "sfx_snap.wav"), snap + twang)

    # 8. UI Soft Tap (clean tactile wooden click, 0.045s)
    dur = 0.045
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    ui = np.sin(2 * np.pi * 1350 * t) * np.exp(-t * 110.0) * 0.42
    ui += bandpass(pink_noise(n, rng), 1500, 4000) * np.exp(-t * 180.0) * 0.18
    save_wav(os.path.join(OUT_SFX, "sfx_ui_tap.wav"), ui)

    # 9. Sonar Ping (crisp nautical underwater echo pulse, 0.42s)
    dur = 0.42
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    ping = np.sin(2 * np.pi * 1760.0 * t) * np.exp(-t * 9.5) * 0.42
    echo = np.zeros(n)
    s_e = int(0.14 * SR)
    echo[s_e:] = ping[:n - s_e] * 0.35
    save_wav(os.path.join(OUT_SFX, "sfx_sonar.wav"), ping + echo)

    # 10. Coin / Upgrade Clink (tactile metallic double clink, 0.25s)
    dur = 0.25
    n = int(dur * SR)
    sig = np.zeros(n)
    for offset, f0 in [(0.0, 2100.0), (0.065, 2750.0)]:
        s = int(offset * SR)
        ln = int(0.14 * SR)
        lt = np.linspace(0, 0.14, ln, endpoint=False)
        sig[s:s + ln] += (np.sin(2 * np.pi * f0 * lt) * 0.38 + np.sin(2 * np.pi * f0 * 1.51 * lt) * 0.18) * np.exp(-lt * 26.0)
    save_wav(os.path.join(OUT_SFX, "sfx_coin.wav"), sig)

    # 11. Boat Ripple / Paddle Splash (0.26s)
    dur = 0.26
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    pad = bandpass(pink_noise(n, rng), 260, 1900) * np.sin(np.pi * t / dur) ** 1.3 * 0.34
    save_wav(os.path.join(OUT_SFX, "sfx_boat_wake.wav"), pad)


if __name__ == "__main__":
    generate_ambience()
    generate_sfx()
    print("Generated all zero-instrument natural ambience & SFX WAV files.")
