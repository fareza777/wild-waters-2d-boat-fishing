"""
Extends zero-instrument natural audio with nocturnal crickets/frogs ambience,
alpine wind ambience, aerial counter splash, and drift bottle cork-pop SFX.
"""
import os
import wave
import numpy as np

SR = 22050
OUT_AMB = r"c:\Wild Fishing\assets\audio\ambience"
OUT_SFX = r"c:\Wild Fishing\assets\audio\sfx"


def save_wav(path: str, samples: np.ndarray):
    pcm = (np.clip(samples, -0.94, 0.94) * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def pink(n, rng):
    w = rng.standard_normal(n)
    f = np.fft.rfft(w)
    fr = np.fft.rfftfreq(n, 1.0 / SR)
    fr[0] = 1.0
    f /= np.sqrt(fr)
    y = np.fft.irfft(f, n=n)
    return y / (np.max(np.abs(y)) + 1e-8)


def bp(x, lo, hi):
    f = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1.0 / SR)
    g = np.minimum(np.clip((fr - lo * 0.6) / (lo * 0.4 + 1e-6), 0, 1),
                   np.clip((hi * 1.4 - fr) / (hi * 0.4 + 1e-6), 0, 1))
    return np.fft.irfft(f * g, n=len(x))


def loop_xfade(x, sec=0.5):
    fade = int(sec * SR)
    body = x[:-fade].copy()
    tail = x[-fade:]
    t = np.linspace(0, 1, fade)
    body[:fade] = body[:fade] * np.sin(t * np.pi * 0.5) + tail * np.cos(t * np.pi * 0.5)
    return body


def main():
    rng = np.random.default_rng(2026)

    # 1. Night ambience: serene nocturnal cricket chirps + soft breeze (zero musical instruments)
    dur = 5.5
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    night = bp(pink(n, rng), 90, 420) * 0.12
    # Gentle natural cricket pulse clusters (~4.2kHz modulated by 28Hz)
    for start in (0.4, 1.6, 2.9, 4.1):
        s = int(start * SR)
        ln = int(0.55 * SR)
        lt = np.linspace(0, 0.55, ln, endpoint=False)
        pulse = (0.5 + 0.5 * np.sin(2 * np.pi * 24.0 * lt)) ** 3
        env = np.sin(np.pi * lt / 0.55)
        night[s:s + ln] += np.sin(2 * np.pi * 4150 * lt) * pulse * env * 0.048
    save_wav(os.path.join(OUT_AMB, "amb_night.wav"), loop_xfade(night, 0.5))

    # 2. Aerial Counter SFX (crisp rod whip + triumphant splash pop)
    dur = 0.42
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    whip = bp(pink(n, rng), 600, 4200) * np.exp(-t * 10.0) * 0.55
    pop = np.sin(2 * np.pi * np.cumsum(480 + 780 * (1 - np.exp(-t * 22))) / SR) * np.exp(-t * 14.0) * 0.48
    save_wav(os.path.join(OUT_SFX, "sfx_counter.wav"), whip + pop)

    # 3. Drift Bottle Pickup SFX (hollow glass cork-pop + bright water droplet)
    dur = 0.34
    n = int(dur * SR)
    t = np.linspace(0, dur, n, endpoint=False)
    cork = np.sin(2 * np.pi * np.cumsum(260 + 520 * (1 - np.exp(-t * 36))) / SR) * np.exp(-t * 24.0) * 0.65
    sparkle = np.sin(2 * np.pi * 1640 * t) * np.exp(-np.maximum(0, t - 0.07) * 20.0) * (t > 0.07) * 0.35
    save_wav(os.path.join(OUT_SFX, "sfx_bottle.wav"), cork + sparkle)

    print("Generated amb_night.wav, sfx_counter.wav, sfx_bottle.wav.")


if __name__ == "__main__":
    main()
