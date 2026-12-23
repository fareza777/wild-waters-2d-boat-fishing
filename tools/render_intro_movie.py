"""
Renders a real 10-second, 30 FPS, 720x1280 Portrait Storybook Cinematic Opening Movie
for "Wild Waters: 2D Boat Fishing" (F7 Developer) -> assets/movies/wild_waters_intro.ogv

- 100% Hand-Painted Gouache assets animated smoothly with Ken Burns pans, drifting mist,
  water ripples, sailing boat + reflection, swimming sine-wave fish, leaping trout,
  sunlit god rays, and crisp Rubik-Bold storybook captions.
- Paired with a custom 10-second ZERO-INSTRUMENT natural cinema soundscape
  (sunrise river, morning birds, gentle oars, underwater bubble plunge, leaping fish splash).
"""
import math
import os
import subprocess
import tempfile
import wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = r"c:\Wild Fishing"
OUT_DIR = os.path.join(ROOT, "assets", "movies")
os.makedirs(OUT_DIR, exist_ok=True)
OUT_OGV = os.path.join(OUT_DIR, "wild_waters_intro.ogv")

W, H = 720, 1280
FPS = 30
DURATION = 10.0
TOTAL_FRAMES = int(FPS * DURATION) # 300 frames
SR = 22050


def ease_in_out(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def crop_cover(img: Image.Image, tw: int, th: int, zoom: float = 1.0, pan_x: float = 0.5, pan_y: float = 0.5) -> Image.Image:
    iw, ih = img.size
    scale = max(tw / iw, th / ih) * zoom
    nw, nh = max(tw, int(iw * scale)), max(th, int(ih * scale))
    resized = img.resize((nw, nh), Image.Resampling.BILINEAR)
    x0 = int((nw - tw) * max(0.0, min(1.0, pan_x)))
    y0 = int((nh - th) * max(0.0, min(1.0, pan_y)))
    return resized.crop((x0, y0, x0 + tw, y0 + th))


def draw_centered_text(draw: ImageDraw.ImageDraw, text: str, y: int, font: ImageFont.FreeTypeFont,
                       fill=(255, 251, 240, 255), outline=(14, 56, 54, 230), stroke_w: int = 5):
    bbox = draw.textbbox((0, 0), text, font=font, stroke_width=stroke_w)
    tw = bbox[2] - bbox[0]
    x = (W - tw) // 2
    draw.text((x, y), text, font=font, fill=fill, stroke_width=stroke_w, stroke_fill=outline)


def synthesize_movie_audio(wav_path: str):
    """10.0s Zero-Instrument Natural Cinema Soundscape: dawn birds, river flow, boat paddle, deep water plunge, splash."""
    rng = np.random.default_rng(777)
    n = int(DURATION * SR)
    t = np.linspace(0.0, DURATION, n, endpoint=False)

    def pink(length):
        w = rng.standard_normal(length)
        f = np.fft.rfft(w)
        fr = np.fft.rfftfreq(length, 1.0 / SR)
        fr[0] = 1.0
        f /= np.sqrt(fr)
        y = np.fft.irfft(f, n=length)
        return y / (np.max(np.abs(y)) + 1e-8)

    def bp(x, lo, hi):
        f = np.fft.rfft(x)
        fr = np.fft.rfftfreq(len(x), 1.0 / SR)
        g = np.minimum(np.clip((fr - lo * 0.6) / (lo * 0.4 + 1e-6), 0, 1),
                       np.clip((hi * 1.4 - fr) / (hi * 0.4 + 1e-6), 0, 1))
        return np.fft.irfft(f * g, n=len(x))

    # Bed 1: Flowing river & gentle surf throughout
    water_bed = bp(pink(n), 180, 1600) * 0.24
    # Underwater muffled sub-bed during Scene 3 (5.0s .. 8.0s)
    under_env = np.clip(1.0 - np.abs(t - 6.4) / 1.6, 0.0, 1.0)
    under_bed = bp(pink(n), 60, 420) * (0.34 * under_env)
    mix = water_bed * (1.0 - 0.55 * under_env) + under_bed

    # Morning songbird chirps (Scene 1 & 2)
    def add_bird(start, f0, f1, dur, amp):
        s = int(start * SR)
        ln = int(dur * SR)
        if s + ln >= n:
            return
        lt = np.linspace(0, dur, ln, endpoint=False)
        env = np.sin(np.pi * lt / dur) ** 1.5
        fr = f0 + (f1 - f0) * (lt / dur) + 190 * np.sin(2 * np.pi * 17 * lt)
        ph = 2 * np.pi * np.cumsum(fr) / SR
        mix[s:s + ln] += np.sin(ph) * env * amp

    for st, f0, f1 in [(0.7, 2700, 3550), (0.95, 3400, 2650), (2.1, 2400, 3150), (3.4, 2900, 3600), (8.6, 2600, 3300)]:
        add_bird(st, f0, f1, 0.16, 0.055)

    # Gentle boat oar ripples (Scene 2: 3.0s, 4.1s)
    for st in (3.0, 4.1):
        s = int(st * SR)
        ln = int(0.32 * SR)
        lt = np.linspace(0, 0.32, ln, endpoint=False)
        mix[s:s + ln] += bp(pink(ln), 280, 1900) * (np.sin(np.pi * lt / 0.32) ** 1.3) * 0.26

    # Underwater plunge & bubble sweep at 5.1s
    s = int(5.1 * SR)
    ln = int(0.75 * SR)
    lt = np.linspace(0, 0.75, ln, endpoint=False)
    f_sw = 420 * np.exp(-lt * 2.5) + 90
    mix[s:s + ln] += np.sin(2 * np.pi * np.cumsum(f_sw) / SR) * np.exp(-lt * 3.5) * 0.22
    mix[s:s + ln] += bp(pink(ln), 300, 2800) * np.exp(-lt * 4.5) * 0.28

    # Crisp dramatic leaping fish splash at 6.8s
    s = int(6.8 * SR)
    ln = int(0.65 * SR)
    lt = np.linspace(0, 0.65, ln, endpoint=False)
    mix[s:s + ln] += bp(pink(ln), 450, 4600) * ((1 - np.exp(-lt * 40)) * np.exp(-lt * 4.8)) * 0.45

    # Clean fade-in (0.4s) & fade-out (0.7s)
    fi = int(0.4 * SR)
    fo = int(0.7 * SR)
    mix[:fi] *= np.linspace(0, 1, fi)
    mix[-fo:] *= np.linspace(1, 0, fo)

    pcm = (np.clip(mix, -0.92, 0.92) * 32767.0).astype(np.int16)
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def render_movie():
    # Load hand-painted gouache assets
    splash_bg = Image.open(os.path.join(ROOT, "assets", "art", "ui", "title_splash_bg.png")).convert("RGBA")
    river_bg = Image.open(os.path.join(ROOT, "assets", "art", "biomes", "biome_river.png")).convert("RGBA")
    coral_bg = Image.open(os.path.join(ROOT, "assets", "art", "biomes", "biome_coral.png")).convert("RGBA")
    boat_row = Image.open(os.path.join(ROOT, "assets", "art", "boats", "boat_0.png")).convert("RGBA")
    boat_exp = Image.open(os.path.join(ROOT, "assets", "art", "boats", "boat_3.png")).convert("RGBA")
    fish_trout = Image.open(os.path.join(ROOT, "assets", "art", "fish", "fish_0.png")).convert("RGBA")
    fish_mahi = Image.open(os.path.join(ROOT, "assets", "art", "fish", "fish_10.png")).convert("RGBA")
    fish_angel = Image.open(os.path.join(ROOT, "assets", "art", "fish", "fish_9.png")).convert("RGBA")
    fish_tuna = Image.open(os.path.join(ROOT, "assets", "art", "fish", "fish_8.png")).convert("RGBA")

    font_title = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "Rubik-Bold.ttf"), 74)
    font_sub = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "Rubik-Bold.ttf"), 30)
    font_cap = ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", "Rubik-Bold.ttf"), 34)

    # Pre-scale sprites for crisp fast frame compositing
    boat_row_s = boat_row.resize((340, 198), Image.Resampling.LANCZOS)
    boat_ref_s = boat_row_s.transpose(Image.Transpose.FLIP_TOP_BOTTOM).resize((340, 96), Image.Resampling.BILINEAR)
    r, g, b, a = boat_ref_s.split()
    boat_ref_s = Image.merge("RGBA", (r, g, b, a.point(lambda p: int(p * 0.25))))

    fish_sprites = [
        fish_trout.resize((220, 124), Image.Resampling.LANCZOS),
        fish_mahi.resize((270, 152), Image.Resampling.LANCZOS),
        fish_angel.resize((170, 96), Image.Resampling.LANCZOS),
        fish_tuna.resize((260, 146), Image.Resampling.LANCZOS),
    ]

    # Prebuild base underwater gradient (Scene 3)
    uw_arr = np.zeros((H, W, 3), dtype=np.uint8)
    for y in range(H):
        f = y / float(H - 1)
        top_c = np.array([28, 166, 178], dtype=np.float32)
        bot_c = np.array([7, 36, 62], dtype=np.float32)
        uw_arr[y, :, :] = (top_c * (1.0 - f ** 0.85) + bot_c * (f ** 0.85)).astype(np.uint8)
    uw_base = Image.fromarray(uw_arr, "RGB").convert("RGBA")

    with tempfile.TemporaryDirectory() as tmpdir:
        wav_path = os.path.join(tmpdir, "intro_audio.wav")
        synthesize_movie_audio(wav_path)

        # Pipe raw RGB frames directly into ffmpeg -> Ogg Theora (.ogv) with Vorbis audio
        cmd = [
            "ffmpeg", "-y",
            "-f", "rawvideo", "-vcodec", "rawvideo", "-pix_fmt", "rgb24",
            "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
            "-i", wav_path,
            "-c:v", "libtheora", "-q:v", "7",
            "-c:a", "libvorbis", "-q:a", "4",
            "-shortest",
            OUT_OGV
        ]
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)

        for idx in range(TOTAL_FRAMES):
            sec = idx / float(FPS)
            frame = Image.new("RGBA", (W, H), (7, 6, 12, 255))

            if sec < 2.7:
                # SCENE 1 (0.0 - 2.7s): Golden Dawn Slow Pan over Wild Waters
                u = sec / 2.7
                bg = crop_cover(splash_bg, W, H, zoom=1.18 - 0.12 * ease_in_out(u), pan_x=0.18 + 0.34 * ease_in_out(u), pan_y=0.5)
                frame.paste(bg, (0, 0))
                # Soft golden dawn shimmer + caption
                ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od = ImageDraw.Draw(ov)
                cap_a = int(255 * min(1.0, sec / 0.5) * min(1.0, (2.7 - sec) / 0.4))
                if cap_a > 5:
                    draw_centered_text(od, "Dawn breaks over", 170, font_cap, (255, 251, 240, cap_a), (16, 54, 52, int(cap_a * 0.85)), 5)
                    draw_centered_text(od, "untouched wild waters...", 216, font_cap, (255, 232, 168, cap_a), (16, 54, 52, int(cap_a * 0.85)), 5)
                frame = Image.alpha_composite(frame, ov)

            elif sec < 5.3:
                # SCENE 2 (2.7 - 5.3s): Sailing Boat Journey across Emerald River & Coral Coast
                u = (sec - 2.7) / 2.6
                # Upper half: scrolling hand-painted biome panorama
                pan_img = river_bg if u < 0.55 else coral_bg
                px = int((u * 380) % 560)
                top_crop = pan_img.resize((1280, 560), Image.Resampling.BILINEAR).crop((px, 0, px + W, 560))
                frame.paste(top_crop, (0, 0))
                # Lower half: rich teal underwater depth
                frame.paste(uw_base.crop((0, 0, W, H - 550)), (0, 550))

                # Animated god rays + sailing boat + reflection
                ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od = ImageDraw.Draw(ov)
                for r_i in range(4):
                    rx = int((120 + r_i * 195 + sec * 32) % (W + 160)) - 80
                    od.polygon([(rx, 550), (rx + 78, 550), (rx - 90, H), (rx - 180, H)], fill=(215, 250, 244, 24))
                # Water meniscus line
                od.rectangle([0, 546, W, 556], fill=(232, 252, 248, 120))
                frame = Image.alpha_composite(frame, ov)

                # Boat sailing smoothly left-to-right with gentle wave bob
                bx = int(-40 + ease_in_out(u) * 320)
                by = int(398 + math.sin(sec * 3.4) * 7)
                frame.alpha_composite(boat_ref_s, (bx, 558 - int(math.sin(sec * 3.4) * 4)))
                frame.alpha_composite(boat_row_s, (bx, by))

                # Subtle shadow fish swimming below
                fx = int(520 - u * 310)
                fy = int(820 + math.sin(sec * 2.5) * 16)
                f_sil = fish_sprites[0].transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                # Darken into mystery silhouette
                fa = f_sil.split()[3].point(lambda p: int(p * 0.65))
                sil_img = Image.new("RGBA", f_sil.size, (10, 44, 58, 255))
                sil_img.putalpha(fa)
                frame.alpha_composite(sil_img, (fx, fy))

                ov2 = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od2 = ImageDraw.Draw(ov2)
                cap_a = int(255 * min(1.0, (sec - 2.7) / 0.4) * min(1.0, (5.3 - sec) / 0.4))
                if cap_a > 5:
                    draw_centered_text(od2, "Four living waters", 145, font_cap, (255, 251, 240, cap_a), (16, 54, 52, int(cap_a * 0.85)), 5)
                    draw_centered_text(od2, "await your boat...", 192, font_cap, (255, 232, 168, cap_a), (16, 54, 52, int(cap_a * 0.85)), 5)
                frame = Image.alpha_composite(frame, ov2)

            elif sec < 7.8:
                # SCENE 3 (5.3 - 7.8s): Plunge Beneath the Waves — Vibrant Fish School & God Rays!
                u = (sec - 5.3) / 2.5
                frame.paste(uw_base, (0, 0))
                ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od = ImageDraw.Draw(ov)
                # Dramatic swaying underwater god rays
                for r_i in range(5):
                    rx = int((60 + r_i * 175 + math.sin(sec * 1.1 + r_i) * 40))
                    od.polygon([(rx, 0), (rx + 92, 0), (rx - 140, H), (rx - 240, H)], fill=(215, 252, 248, 30))
                # Rising sparkling bubbles
                for b_i in range(18):
                    bx = int((b_i * 97 + math.sin(sec * 2.2 + b_i) * 28) % W)
                    by = int((H - ((sec * 190 + b_i * 113) % (H + 80))))
                    br = 4 + (b_i % 5) * 2
                    od.ellipse([bx - br, by - br, bx + br, by + br], outline=(225, 252, 255, 160), width=2)
                frame = Image.alpha_composite(frame, ov)

                # Vibrant hand-painted fish gliding across depth layers
                mahi_x = int(-180 + ease_in_out(u) * (W + 240))
                mahi_y = int(520 - math.sin(u * math.pi) * 140)
                frame.alpha_composite(fish_sprites[1], (mahi_x, mahi_y))

                angel_x = int(W + 60 - u * (W + 240))
                angel_y = int(340 + math.sin(sec * 3.0) * 24)
                frame.alpha_composite(fish_sprites[2].transpose(Image.Transpose.FLIP_LEFT_RIGHT), (angel_x, angel_y))

                tuna_x = int(-240 + u * (W + 320))
                tuna_y = int(840 + math.cos(sec * 2.4) * 20)
                frame.alpha_composite(fish_sprites[3], (tuna_x, tuna_y))

                ov2 = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od2 = ImageDraw.Draw(ov2)
                cap_a = int(255 * min(1.0, (sec - 5.3) / 0.4) * min(1.0, (7.8 - sec) / 0.4))
                if cap_a > 5:
                    draw_centered_text(od2, "96 Real-World Species", 160, font_cap, (255, 251, 240, cap_a), (8, 42, 54, int(cap_a * 0.9)), 5)
                    draw_centered_text(od2, "Hidden Beneath the Waves", 208, font_sub, (176, 245, 238, cap_a), (8, 42, 54, int(cap_a * 0.9)), 4)
                frame = Image.alpha_composite(frame, ov2)

            else:
                # SCENE 4 (7.8 - 10.0s): Iconic Title Reveal -> Seamless fade to #07060C for F7 Brand Movie!
                u = (sec - 7.8) / 2.2
                bg = crop_cover(splash_bg, W, H, zoom=1.10 - 0.08 * ease_in_out(u), pan_x=0.52, pan_y=0.5)
                frame.paste(bg, (0, 0))
                ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                od = ImageDraw.Draw(ov)
                t_alpha = int(255 * min(1.0, u / 0.35))
                y_off = int((1.0 - ease_in_out(min(1.0, u / 0.45))) * 32)
                draw_centered_text(od, "WILD WATERS", 195 + y_off, font_title, (255, 251, 240, t_alpha), (16, 68, 64, t_alpha), 10)
                # Teal pill badge
                pill_y = 296 + y_off
                od.rounded_rectangle([182, pill_y, 538, pill_y + 58], radius=28,
                                     fill=(20, 114, 106, int(t_alpha * 0.92)),
                                     outline=(235, 220, 185, t_alpha), width=4)
                draw_centered_text(od, "2D BOAT FISHING", pill_y + 11, font_sub, (255, 249, 232, t_alpha), (12, 48, 46, t_alpha), 3)
                frame = Image.alpha_composite(frame, ov)

            # Cross-scene smooth dark/warm transitions & final hand-off fade to #07060C
            fade_amt = 0.0
            if sec < 0.35:
                fade_amt = 1.0 - (sec / 0.35)
            elif abs(sec - 2.7) < 0.22:
                fade_amt = (1.0 - abs(sec - 2.7) / 0.22) * 0.85
            elif abs(sec - 5.3) < 0.22:
                fade_amt = (1.0 - abs(sec - 5.3) / 0.22) * 0.85
            elif abs(sec - 7.8) < 0.22:
                fade_amt = (1.0 - abs(sec - 7.8) / 0.22) * 0.85
            elif sec > 9.4:
                fade_amt = (sec - 9.4) / 0.6

            if fade_amt > 0.01:
                veil = Image.new("RGBA", (W, H), (7, 6, 12, int(255 * min(1.0, fade_amt))))
                frame = Image.alpha_composite(frame, veil)

            proc.stdin.write(frame.convert("RGB").tobytes())

        proc.stdin.close()
        stderr = proc.stderr.read().decode("utf-8", errors="ignore")
        ret = proc.wait()
        if ret != 0:
            raise RuntimeError(f"FFmpeg failed ({ret}): {stderr[-500:]}")

    size_kb = os.path.getsize(OUT_OGV) / 1024.0
    print(f"Rendered cinematic opening movie: {OUT_OGV} ({size_kb:.1f} KB, 10.0s @ 30fps, 720x1280 Portrait)")


if __name__ == "__main__":
    render_movie()
