"""python -I tools/blender/paintings_atlas.py
The yacht's oil paintings, packed into one 1024 x 1024 texture (Roblox's image cap) so the whole ship's
art is one image and one MeshPart. Sources: public-domain old masters from Wikimedia Commons, in
Desktop\\Roblox Assets\\Skullduggery\\Yacht\\paintings (seascapes, storms, moonlit ships, one portrait;
nothing a moderator could read as violent or suggestive). Writes yacht_paintings.jpg next to the
palette and yacht_paintings.json: each painting's UV rect (Blender's v, 0 at the bottom) and its
width / height, which tools/blender/yacht.py reads to hang each one at its true shape."""
import json
import os

from PIL import Image, ImageEnhance

SRC = r"C:\Users\rowan\Desktop\Roblox Assets\Skullduggery\Yacht\paintings"
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(REPO, "art", "skullduggery", "textures")
SIZE = 1024
GAP = 8
ROW_H = 330
# rows of the atlas, top to bottom
ROWS = [
    ["ninth_wave", "steamship_moon"],
    ["temeraire", "storm_moon"],
    ["moonrise", "galilee", "rembrandt"],
]

atlas = Image.new("RGB", (SIZE, SIZE), (34, 26, 20))
rects = {}
y = GAP
for row in ROWS:
    ims = [Image.open(os.path.join(SRC, n + ".jpg")).convert("RGB") for n in row]
    widths = [round(ROW_H * im.width / im.height) for im in ims]
    assert sum(widths) + GAP * (len(row) + 1) <= SIZE, (row, widths)
    x = GAP
    for n, im, w in zip(row, ims, widths):
        im = im.resize((w, ROW_H), Image.LANCZOS)
        im = ImageEnhance.Contrast(im).enhance(1.06)  # a little varnish depth
        # bleed: the picture stretched 4 px wider underneath, so mipmaps never pull in the gap colour
        atlas.paste(im.resize((w + 8, ROW_H + 8), Image.LANCZOS), (x - 4, y - 4))
        atlas.paste(im, (x, y))
        rects[n] = {"uv": [(x + 1) / SIZE, 1 - (y + ROW_H - 1) / SIZE, (x + w - 1) / SIZE, 1 - (y + 1) / SIZE],
                    "aspect": w / ROW_H}
        x += w + GAP
    y += ROW_H + GAP
assert y <= SIZE, y
os.makedirs(OUT, exist_ok=True)
atlas.save(os.path.join(OUT, "yacht_paintings.jpg"), quality=90, optimize=True)
with open(os.path.join(OUT, "yacht_paintings.json"), "w") as f:
    json.dump(rects, f, indent=1)
print("atlas", os.path.join(OUT, "yacht_paintings.jpg"), {k: round(v["aspect"], 3) for k, v in rects.items()})
