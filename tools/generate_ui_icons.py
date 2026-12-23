"""
Generates crisp, cozy, high-DPI (128x128, 4x supersampled) storybook game UI icons
for Wild Waters: 2D Boat Fishing — replacing generic text boxes & system glyphs.
"""
import math
import os
from PIL import Image, ImageDraw

OUT = r"c:\Wild Fishing\assets\art\ui\icons"
os.makedirs(OUT, exist_ok=True)
S = 256  # Render at 256x256 then downsample to 96x96 with LANCZOS for razor-sharp AA


def new_canvas():
    return Image.new("RGBA", (S, S), (0, 0, 0, 0))


def save_icon(img: Image.Image, name: str):
    out = img.resize((96, 96), Image.Resampling.LANCZOS)
    out.save(os.path.join(OUT, f"{name}.png"), optimize=True)


def draw_coin():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    d.ellipse([24, 28, 232, 236], fill="#B86B14")
    d.ellipse([24, 20, 232, 228], fill="#F7C343", outline="#8F510D", width=10)
    d.ellipse([48, 44, 208, 204], fill="#FFD966", outline="#C7821B", width=6)
    # Center fish emblem silhouette
    d.polygon([(92, 124), (72, 102), (72, 146)], fill="#B86B14")
    d.ellipse([90, 98, 178, 150], fill="#B86B14")
    d.ellipse([148, 114, 160, 126], fill="#FFD966")
    # Specular shine
    d.arc([44, 40, 160, 156], 200, 265, fill="#FFF6CC", width=10)
    save_icon(im, "icon_coin")


def draw_shop():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Cozy awning & satchel bag
    d.arc([78, 30, 178, 124], 180, 360, fill="#6E4427", width=16)
    d.rounded_rectangle([42, 84, 214, 224], radius=28, fill="#D98B3B", outline="#5E381E", width=10)
    d.rounded_rectangle([54, 96, 202, 146], radius=16, fill="#F0AA56")
    # Brass clasp
    d.rounded_rectangle([108, 134, 148, 168], radius=10, fill="#FFD452", outline="#6E4427", width=6)
    save_icon(im, "icon_shop")


def draw_book():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Field guide Fishpedia book
    d.rounded_rectangle([44, 34, 214, 222], radius=20, fill="#1E7F74", outline="#104540", width=10)
    d.rectangle([50, 40, 82, 216], fill="#145C54")
    # Cream page edge
    d.rounded_rectangle([68, 194, 204, 214], radius=8, fill="#FFF6E0")
    # Gold fish badge on cover
    d.polygon([(118, 124), (96, 102), (96, 146)], fill="#FFD452")
    d.ellipse([116, 98, 192, 150], fill="#FFD452", outline="#104540", width=5)
    d.ellipse([166, 114, 176, 124], fill="#104540")
    save_icon(im, "icon_book")


def draw_tank():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Glass aquarium bowl
    d.ellipse([30, 52, 226, 224], fill="#2DA6B5", outline="#124A57", width=10)
    # Upper glass rim
    d.rounded_rectangle([68, 36, 188, 66], radius=14, fill="#BFEFF5", outline="#124A57", width=8)
    # Light water top highlight
    d.chord([44, 68, 212, 208], 195, 345, fill="#5CCEE0")
    # Cute bright goldfish inside
    d.polygon([(112, 144), (84, 122), (84, 166)], fill="#FF8A3D")
    d.ellipse([108, 120, 178, 168], fill="#FF9F45", outline="#8F3B0B", width=5)
    d.ellipse([154, 134, 164, 144], fill="#172A30")
    # Bubbles
    d.ellipse([170, 94, 186, 110], fill="#E6FBFF")
    d.ellipse([186, 114, 198, 126], fill="#E6FBFF")
    save_icon(im, "icon_tank")


def draw_trap():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Woven wooden fish trap / crab pot
    d.rounded_rectangle([40, 74, 216, 216], radius=24, fill="#C48B4B", outline="#593B1A", width=10)
    for x in (82, 128, 174):
        d.line([(x, 80), (x, 210)], fill="#6E4921", width=8)
    for y in (118, 168):
        d.line([(46, y), (210, y)], fill="#6E4921", width=8)
    # Floating red-white buoy tied on top
    d.line([(128, 74), (128, 52)], fill="#593B1A", width=8)
    d.ellipse([100, 22, 156, 66], fill="#E85A4F", outline="#593B1A", width=7)
    d.chord([100, 22, 156, 66], 0, 180, fill="#FFF8EB")
    save_icon(im, "icon_trap")


def draw_daily():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Warm gift chest / ribbon box
    d.rounded_rectangle([44, 96, 212, 220], radius=18, fill="#E86A42", outline="#6E2814", width=10)
    d.rounded_rectangle([34, 68, 222, 112], radius=14, fill="#F58556", outline="#6E2814", width=10)
    # Golden ribbon
    d.rectangle([110, 72, 146, 216], fill="#FFD452")
    d.ellipse([78, 30, 130, 74], fill="#FFD452", outline="#8F5710", width=8)
    d.ellipse([126, 30, 178, 74], fill="#FFD452", outline="#8F5710", width=8)
    save_icon(im, "icon_daily")


def draw_trophy():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Golden trophy cup
    d.arc([34, 56, 94, 136], 90, 270, fill="#D48A1E", width=14)
    d.arc([162, 56, 222, 136], 270, 90, fill="#D48A1E", width=14)
    d.chord([64, 18, 192, 166], 0, 180, fill="#FFD452", outline="#804E0D", width=10)
    d.rectangle([64, 42, 192, 98], fill="#FFD452")
    d.line([(64, 42), (64, 100)], fill="#804E0D", width=10)
    d.line([(192, 42), (192, 100)], fill="#804E0D", width=10)
    d.line([(58, 42), (198, 42)], fill="#804E0D", width=10)
    d.rectangle([112, 158, 144, 196], fill="#E09B26", outline="#804E0D", width=8)
    d.rounded_rectangle([76, 190, 180, 224], radius=12, fill="#6E4427", outline="#3D2413", width=8)
    save_icon(im, "icon_trophy")


def draw_map():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Compass / World Waters medallion
    d.ellipse([28, 28, 228, 228], fill="#FFF6E0", outline="#1B6B63", width=12)
    d.ellipse([48, 48, 208, 208], fill="#D8F2EC", outline="#2E8C82", width=6)
    # Compass needle
    d.polygon([(128, 52), (150, 128), (128, 118), (106, 128)], fill="#E05246")
    d.polygon([(128, 204), (150, 128), (128, 138), (106, 128)], fill="#1B5663")
    d.ellipse([116, 116, 140, 140], fill="#FFD452", outline="#1B5663", width=5)
    save_icon(im, "icon_map")


def draw_gear():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    cx, cy = 128, 128
    for i in range(8):
        ang = i * (math.pi / 4.0)
        x = cx + math.cos(ang) * 76
        y = cy + math.sin(ang) * 76
        d.ellipse([x - 24, y - 24, x + 24, y + 24], fill="#5D7882", outline="#243840", width=8)
    d.ellipse([54, 54, 202, 202], fill="#7B97A1", outline="#243840", width=10)
    d.ellipse([90, 90, 166, 166], fill="#FFF8EB", outline="#243840", width=9)
    save_icon(im, "icon_gear")


def draw_sonar():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    d.ellipse([26, 26, 230, 230], fill="#12474E", outline="#0B2D33", width=10)
    for r in (78, 52, 26):
        d.ellipse([128 - r, 128 - r, 128 + r, 128 + r], outline="#4CE0CF", width=6)
    d.pieslice([36, 36, 220, 220], 295, 355, fill=(76, 224, 207, 110))
    d.ellipse([156, 80, 178, 102], fill="#FFE066")
    d.ellipse([86, 146, 104, 164], fill="#FFE066")
    save_icon(im, "icon_sonar")


def draw_cast():
    im = new_canvas()
    d = ImageDraw.Draw(im)
    # Curved fishing rod & bobber hook
    d.line([(36, 206), (118, 60), (192, 46)], fill="#FFF6E0", width=14, joint="curve")
    d.line([(192, 46), (192, 146)], fill="#D4F5F0", width=6)
    d.ellipse([162, 134, 222, 194], fill="#FF6B4A", outline="#5E1D12", width=8)
    d.chord([162, 134, 222, 194], 0, 180, fill="#FFF8EB", outline="#5E1D12", width=8)
    save_icon(im, "icon_cast")


def draw_weather_icons():
    # Sun
    im = new_canvas()
    d = ImageDraw.Draw(im)
    for i in range(8):
        ang = i * math.pi / 4.0
        d.line([(128 + math.cos(ang) * 66, 128 + math.sin(ang) * 66),
                (128 + math.cos(ang) * 98, 128 + math.sin(ang) * 98)], fill="#F5A623", width=16)
    d.ellipse([70, 70, 186, 186], fill="#FFD452", outline="#C97B14", width=9)
    save_icon(im, "icon_sun")

    # Rain cloud
    im2 = new_canvas()
    d2 = ImageDraw.Draw(im2)
    d2.ellipse([48, 72, 136, 152], fill="#DCECF2", outline="#4B6B78", width=8)
    d2.ellipse([96, 44, 196, 144], fill="#EFF7FA", outline="#4B6B78", width=8)
    d2.ellipse([142, 76, 218, 152], fill="#DCECF2", outline="#4B6B78", width=8)
    d2.rectangle([82, 108, 182, 150], fill="#EFF7FA")
    for rx in (86, 128, 170):
        d2.line([(rx, 168), (rx - 12, 212)], fill="#3498DB", width=12)
    save_icon(im2, "icon_rain")

    # Crescent Moon
    im3 = new_canvas()
    d3 = ImageDraw.Draw(im3)
    d3.ellipse([44, 40, 208, 204], fill="#FFE285", outline="#8F6B1E", width=9)
    d3.ellipse([92, 26, 232, 166], fill=(0, 0, 0, 0))
    # Clear crescent cutout cleanly
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([48, 44, 204, 200], fill=255)
    md.ellipse([98, 28, 236, 166], fill=0)
    crescent = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cd = ImageDraw.Draw(crescent)
    cd.ellipse([48, 44, 204, 200], fill="#FFE285")
    crescent.putalpha(mask)
    save_icon(crescent, "icon_moon")


def draw_arrows_and_close():
    # Left arrow
    im = new_canvas()
    d = ImageDraw.Draw(im)
    d.polygon([(52, 128), (186, 44), (160, 128), (186, 212)], fill="#165C56", outline="#0D3834", width=10)
    save_icon(im, "icon_left")

    # Right arrow
    im2 = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    save_icon(im2, "icon_right")

    # Close X
    im3 = new_canvas()
    d3 = ImageDraw.Draw(im3)
    d3.line([(66, 66), (190, 190)], fill="#FFFFFF", width=26)
    d3.line([(190, 66), (66, 190)], fill="#FFFFFF", width=26)
    save_icon(im3, "icon_close")

    # Share icon
    im4 = new_canvas()
    d4 = ImageDraw.Draw(im4)
    d4.line([(72, 128), (176, 66)], fill="#165C56", width=14)
    d4.line([(72, 128), (176, 190)], fill="#165C56", width=14)
    for px, py in [(72, 128), (176, 66), (176, 190)]:
        d4.ellipse([px - 28, py - 28, px + 28, py + 28], fill="#249488", outline="#114A44", width=8)
    save_icon(im4, "icon_share")


if __name__ == "__main__":
    draw_coin()
    draw_shop()
    draw_book()
    draw_tank()
    draw_trap()
    draw_daily()
    draw_trophy()
    draw_map()
    draw_gear()
    draw_sonar()
    draw_cast()
    draw_weather_icons()
    draw_arrows_and_close()
    print("Generated 18 crisp storybook UI icons.")
