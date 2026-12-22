"""El Silbon x Krampus event art: title text over the Gemini poster.

Usage: python tools/event_poster.py "SAT DEC 26"
Writes the event thumbnail (with the date) and the lobby board art (no date: the board's own
countdown shows it) to docs/skeleton/visual-review/event/ and Desktop/Roblox Assets/Skullduggery/Event/.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
EVENT = os.path.join(HERE, "..", "docs", "skeleton", "visual-review", "event")
OUT = os.path.expanduser(r"~/Desktop/Roblox Assets/Skullduggery/Event")
FONT = os.path.expanduser(
    r"~/AppData/Local/Roblox/Versions/version-145f189a6a974303/content/fonts/LuckiestGuy-Regular.ttf"
)

ICE = (143, 227, 255)
ICE_DEEP = (40, 120, 200)
RED = (255, 84, 64)
RED_DEEP = (150, 20, 20)
CREAM = (246, 233, 204)
INK = (12, 10, 14)


def base() -> Image.Image:
    im = Image.open(os.path.join(EVENT, "gemini_teaser_2.png")).convert("RGB")
    # the sack charm on the last revolver still shows its tan colour: ink it like the rest
    px = im.load()
    for x in range(1108, 1155):
        for y in range(478, 548):
            r, g, b = px[x, y]
            inside = ((x - 1128) / 15) ** 2 + ((y - 521) / 22) ** 2 <= 1  # the bag itself
            tan = r > 70 and g > 0.55 * r and r - b > 25  # not the red wall, not the blue rim
            near = ((x - 1128) / 20) ** 2 + ((y - 518) / 30) ** 2 <= 1  # bag + string, not the brass posts
            if (tan and near) or (inside and b < r + 30):
                px[x, y] = INK
    im = im.resize((1920, 1080), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1.2, 60, 2))
    # darken the top so the title reads over the garland and skylight
    shade = Image.new("L", im.size, 0)
    d = ImageDraw.Draw(shade)
    for y in range(330):
        d.line([(0, y), (1920, y)], fill=int(170 * (1 - y / 330) ** 1.6))
    im.paste(Image.new("RGB", im.size, INK), (0, 0), shade)
    return im


def gradient_text(im, xy, text, font, top, bottom, stroke=14, shadow=10):
    """Text filled with a vertical gradient, a thick ink stroke and a drop shadow."""
    x, y = xy
    tmp = Image.new("L", im.size, 0)
    ImageDraw.Draw(tmp).text((x, y), text, font=font, fill=255, stroke_width=stroke, stroke_fill=255)
    sh = tmp.filter(ImageFilter.GaussianBlur(6))
    im.paste(Image.new("RGB", im.size, (0, 0, 0)), (shadow, shadow), sh.point(lambda v: int(v * 0.8)))
    im.paste(Image.new("RGB", im.size, INK), (0, 0), tmp)
    fill_mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(fill_mask).text((x, y), text, font=font, fill=255)
    bbox = fill_mask.getbbox()
    grad = Image.new("RGB", im.size)
    gd = ImageDraw.Draw(grad)
    y0, y1 = bbox[1], bbox[3]
    for yy in range(y0, y1 + 1):
        t = (yy - y0) / max(1, y1 - y0)
        gd.line([(0, yy), (im.size[0], yy)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    im.paste(grad, (0, 0), fill_mask)


def width(text, font, stroke):
    return ImageDraw.Draw(Image.new("L", (1, 1))).textbbox((0, 0), text, font=font, stroke_width=stroke)[2]


def title(im: Image.Image, sub: str) -> Image.Image:
    big = ImageFont.truetype(FONT, 132)
    amp = ImageFont.truetype(FONT, 96)
    small = ImageFont.truetype(FONT, 58)
    parts = [("EL SILBÓN", big, ICE, ICE_DEEP), (" & ", amp, CREAM, (200, 180, 140)), ("KRAMPUS", big, RED, RED_DEEP)]
    total = sum(width(t, f, 14) for t, f, _, _ in parts)
    x = (1920 - total) // 2
    for t, f, top, bot in parts:
        dy = 40 if f is big else 62
        gradient_text(im, (x, dy), t, f, top, bot)
        x += width(t, f, 14)
    # the ribbon at the bottom, between the two middle pedestals (under the title it hid El Silbon)
    w = width(sub, small, 0)
    rx0, rx1, ry0, ry1 = (1920 - w) // 2 - 46, (1920 + w) // 2 + 46, 996, 1070
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([rx0 + 6, ry0 + 6, rx1 + 6, ry1 + 6], 14, fill=(0, 0, 0))
    d.rounded_rectangle([rx0, ry0, rx1, ry1], 14, fill=INK, outline=CREAM, width=4)
    d.text(((1920 - w) // 2, ry0 + 9), sub, font=small, fill=CREAM)
    return im


def main():
    date = sys.argv[1] if len(sys.argv) > 1 else "COMING SOON"
    os.makedirs(OUT, exist_ok=True)
    jobs = {
        "Event thumbnail.jpg": f"EVENT  •  {date}",
        "Lobby board art.jpg": "EVENT COMING SOON",
    }
    for name, sub in jobs.items():
        im = title(base(), sub)
        for folder in (EVENT, OUT):
            im.save(os.path.join(folder, name), quality=93)
        print(name, im.size)


if __name__ == "__main__":
    main()
