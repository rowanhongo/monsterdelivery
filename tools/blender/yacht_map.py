"""python -I tools/blender/yacht_map.py
Puts the yacht's minimap picture together from the top-down shots `blender ... yacht.py -- minimap`
leaves in Desktop\\Roblox Assets\\Skullduggery\\Yacht\\map: the whole-ship shot underneath (hull, side
decks), every room's own shot cut exactly to its plan box on top, all on config/Maps' frame for the
yacht (the rooms' span x 1.06, bow to the right, port at the top), then brought down to 1024 wide
(Roblox's cap). Writes Maps\\YachtMap.png; YachtLayout.MapImageSize is its pixel size."""
import json
import os

from PIL import Image

MAP = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Yacht\map"
OUT = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Maps\YachtMap.png"
W = 1024

meta = json.load(open(os.path.join(MAP, "map.json")))
fr = meta["_frame"]
base = Image.open(os.path.join(MAP, "_Base.png")).convert("RGBA")
ppu = meta["_Base"]["ppu"]
canvas = base.copy()
for name, (x, y, w, h) in fr["rooms"].items():
    m = meta[name]
    im = Image.open(os.path.join(MAP, name + ".png")).convert("RGBA")
    rx, ry = m["res"]
    # the room shot's own plan origin (its top-left corner)
    ox = m["cx"] - rx / m["ppu"] / 2
    oy = m["cy"] - ry / m["ppu"] / 2
    # canvas pixel -> plan -> room-shot pixel (both at the same studs per pixel)
    k = m["ppu"] / ppu
    a, c = k, (fr["x0"] - ox) * m["ppu"]
    e, f = k, (fr["y0"] - oy) * m["ppu"]
    warped = im.transform(canvas.size, Image.AFFINE, (a, 0, c, 0, e, f), resample=Image.BICUBIC)
    box = (round((x - fr["x0"]) * ppu), round((y - fr["y0"]) * ppu),
           round((x + w - fr["x0"]) * ppu), round((y + h - fr["y0"]) * ppu))
    canvas.paste(warped.crop(box), box[:2])
H = round(W * fr["h"] / fr["w"])
out = canvas.resize((W, H), Image.LANCZOS)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
out.save(OUT, optimize=True)
print("map", OUT, out.size)
