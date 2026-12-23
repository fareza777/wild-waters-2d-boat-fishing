"""
Processes Nano Banana generated hand-painted gouache assets into game-ready,
transparent, properly sized, APK-efficient PNGs for Wild Waters: 2D Boat Fishing.
"""
import glob
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART_DIR = r"C:\Users\ASUS\.gemini\antigravity\brain\35982657-91fc-4772-82c8-f59fc2864f9f"
OUT = r"c:\Wild Fishing\assets\art"


def find_latest(prefix: str) -> str:
    matches = sorted(glob.glob(os.path.join(ART_DIR, f"{prefix}*.jpg")) +
                     glob.glob(os.path.join(ART_DIR, f"{prefix}*.png")),
                     key=os.path.getmtime)
    if not matches:
        raise FileNotFoundError(f"No asset matching {prefix} in {ART_DIR}")
    return matches[-1]


def chroma_key_magenta_flood(img: Image.Image) -> Image.Image:
    """
    Flood-fill from exterior border pixels where color is close to #FF00FF magenta,
    with soft anti-aliased fringe alpha & despill so rosy/pink fish scales inside
    the silhouette are 100% preserved!
    """
    rgba = np.array(img.convert("RGBA"), dtype=np.float32)
    h, w, _ = rgba.shape
    r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]

    # Magenta distance: high R, low G, high B
    mag_score = ((r - g) + (b - g)) * 0.5 - np.abs(r - b) * 0.75
    is_bg_cand = (mag_score > 65.0) & (g < 155.0) & (r > 130.0) & (b > 130.0)

    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if is_bg_cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    # Also seed from interior magenta pockets (e.g. between boat rigging / rods)
    # Only pixels that are VERY strongly pure magenta (#FF00FF within tight tolerance)
    pure_mag = (r > 215) & (b > 215) & (g < 55)
    ys, xs = np.where(pure_mag & (~visited))
    for y, x in zip(ys[::4], xs[::4]):
        if not visited[y, x]:
            visited[y, x] = True
            q.append((int(y), int(x)))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and is_bg_cand[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    alpha = np.where(visited, 0.0, 255.0).astype(np.float32)

    # Identify 2px border around background for soft feathering + magenta despill
    bg_mask = Image.fromarray((visited.astype(np.uint8) * 255))
    dilated = np.array(bg_mask.filter(ImageFilter.MaxFilter(5))) > 0
    fringe = dilated & (~visited)

    # Soften fringe alpha based on magenta spill and neutralize magenta cast
    fr_mag = np.clip((mag_score - 25.0) / 80.0, 0.0, 1.0)
    alpha[fringe] = np.clip(255.0 * (1.0 - fr_mag[fringe] * 0.85), 0.0, 255.0)

    # Despill magenta on fringe pixels by clamping R and B toward G where magenta dominates
    spill = fringe & (mag_score > 15.0)
    avg_rb = (r + b) * 0.5
    excess = np.maximum(0.0, avg_rb - g)
    rgba[:, :, 0] = np.where(spill, np.clip(r - excess * 0.55, 0, 255), r)
    rgba[:, :, 2] = np.where(spill, np.clip(b - excess * 0.55, 0, 255), b)
    rgba[:, :, 3] = alpha

    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


def crop_and_fit(cell: Image.Image, target_w: int, target_h: int, pad: int = 16) -> Image.Image:
    bbox = cell.getbbox()
    if bbox is None:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    cropped = cell.crop(bbox)
    avail_w = target_w - pad * 2
    avail_h = target_h - pad * 2
    scale = min(avail_w / cropped.width, avail_h / cropped.height)
    nw = max(1, int(round(cropped.width * scale)))
    nh = max(1, int(round(cropped.height * scale)))
    resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - nw) // 2
    oy = (target_h - nh) // 2
    canvas.paste(resized, (ox, oy), resized)
    return canvas


def make_seamless_horizontal(img: Image.Image, target_w: int = 1280, target_h: int = 440) -> Image.Image:
    """Resize to target aspect and crossfade left/right seam for smooth horizontal wrapping."""
    img = img.convert("RGB")
    # Crop slightly top/bottom to match banner aspect cleanly while preserving shoreline at bottom
    src_w, src_h = img.size
    # Take the full width, keep bottom 82% of height (rich sky + horizon + shoreline)
    img = img.resize((target_w, int(target_w * src_h / src_w)), Image.Resampling.LANCZOS)
    if img.height > target_h:
        top = (img.height - target_h) // 2
        img = img.crop((0, top, target_w, top + target_h))
    else:
        img = img.resize((target_w, target_h), Image.Resampling.LANCZOS)

    arr = np.array(img, dtype=np.float32)
    # Create seamless wrap by blending a 96px overlap strip
    blend_w = 96
    rolled = np.roll(arr, target_w // 2, axis=1)
    # Blend near the new center seam (which becomes the wrap edge when rolled back)
    cx = target_w // 2
    half = blend_w // 2
    left_src = arr[:, -half:, :]
    right_src = arr[:, :half, :]
    t = np.linspace(0.0, 1.0, blend_w, dtype=np.float32)[None, :, None]
    # Smoothstep
    w = t * t * (3.0 - 2.0 * t)
    # Blend edges smoothly using flipped mirror fade at borders
    out = arr.copy()
    for i in range(half):
        alpha = (i / float(half)) * 0.5
        a = arr[:, i, :]
        b = arr[:, target_w - 1 - i, :]
        mid = a * (1.0 - alpha) + b * alpha
        mid_r = b * (1.0 - alpha) + a * alpha
        out[:, i, :] = mid
        out[:, target_w - 1 - i, :] = mid_r
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB")


def process_all():
    # 1. App Icon + Adaptive Icon layers
    icon_src = Image.open(find_latest("app_icon_raw")).convert("RGB")
    os.makedirs(os.path.join(OUT, "icons"), exist_ok=True)
    icon_src.resize((512, 512), Image.Resampling.LANCZOS).save(os.path.join(OUT, "icons", "icon_512.png"), optimize=True)
    icon_src.resize((192, 192), Image.Resampling.LANCZOS).save(os.path.join(OUT, "icons", "icon.png"), optimize=True)

    # Adaptive icon foreground (padded 72% inside 432x432 with circular soft mask) & background
    fg_canvas = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    inner = icon_src.resize((304, 304), Image.Resampling.LANCZOS).convert("RGBA")
    mask = Image.new("L", (304, 304), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, 303, 303], radius=64, fill=255)
    fg_canvas.paste(inner, (64, 64), mask)
    fg_canvas.save(os.path.join(OUT, "icons", "adaptive_foreground.png"), optimize=True)

    bg_canvas = Image.new("RGB", (432, 432))
    bg_arr = np.zeros((432, 432, 3), dtype=np.uint8)
    for y in range(432):
        f = y / 431.0
        if f < 0.55:
            t = f / 0.55
            c = np.array([250, 217, 155]) * (1 - t) + np.array([150, 212, 206]) * t
        else:
            t = (f - 0.55) / 0.45
            c = np.array([38, 138, 148]) * (1 - t) + np.array([15, 62, 86]) * t
        bg_arr[y, :, :] = c.astype(np.uint8)
    Image.fromarray(bg_arr, "RGB").save(os.path.join(OUT, "icons", "adaptive_background.png"), optimize=True)
    print("Processed App Icons (512, 192, Adaptive FG/BG)")

    # 2. Title Splash Background
    splash_src = Image.open(find_latest("title_splash_bg")).convert("RGB")
    os.makedirs(os.path.join(OUT, "ui"), exist_ok=True)
    splash_src.resize((1280, 720), Image.Resampling.LANCZOS).save(os.path.join(OUT, "ui", "title_splash_bg.png"), optimize=True)
    print("Processed Title Splash Background")

    # 3. Boats 2x2 sheet
    boats_src = Image.open(find_latest("boats_sheet_raw"))
    bw, bh = boats_src.size
    os.makedirs(os.path.join(OUT, "boats"), exist_ok=True)
    coords_boats = [(0, 0), (1, 0), (0, 1), (1, 1)]
    for idx, (col, row) in enumerate(coords_boats):
        cell = boats_src.crop((col * bw // 2, row * bh // 2, (col + 1) * bw // 2, (row + 1) * bh // 2))
        keyed = chroma_key_magenta_flood(cell)
        fitted = crop_and_fit(keyed, 384, 224, pad=14)
        fitted.save(os.path.join(OUT, "boats", f"boat_{idx}.png"), optimize=True)
    print("Processed 4 Boat Sprites (boat_0.png .. boat_3.png)")

    # 4. Fish 4x3 sheet
    fish_src = Image.open(find_latest("fish_archetypes_raw"))
    fw, fh = fish_src.size
    os.makedirs(os.path.join(OUT, "fish"), exist_ok=True)
    idx = 0
    for row in range(3):
        for col in range(4):
            cell = fish_src.crop((col * fw // 4, row * fh // 3, (col + 1) * fw // 4, (row + 1) * fh // 3))
            keyed = chroma_key_magenta_flood(cell)
            fitted = crop_and_fit(keyed, 256, 144, pad=18)
            fitted.save(os.path.join(OUT, "fish", f"fish_{idx}.png"), optimize=True)
            idx += 1
    print("Processed 12 Fish Archetype Sprites (fish_0.png .. fish_11.png)")

    # 5. Biome panoramas (process any that exist)
    os.makedirs(os.path.join(OUT, "biomes"), exist_ok=True)
    for bname in ["biome_river", "biome_lake", "biome_mangrove", "biome_coral"]:
        try:
            bsrc = Image.open(find_latest(bname))
            seamless = make_seamless_horizontal(bsrc, 1280, 440)
            seamless.save(os.path.join(OUT, "biomes", f"{bname}.png"), optimize=True)
            print(f"Processed {bname}.png")
        except FileNotFoundError:
            print(f"Waiting for {bname}...")


if __name__ == "__main__":
    process_all()
