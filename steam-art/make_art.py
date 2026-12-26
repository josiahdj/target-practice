"""usage: art.py scene.png out_folder - Steam library pictures"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
scene = Image.open(sys.argv[1]).convert("RGB")
out = sys.argv[2]
FONT = "/System/Library/Fonts/Avenir Next Condensed.ttc"
RED, CREAM, INK, GOLD, GREEN = (216, 40, 30), (247, 240, 222), (24, 20, 26), (255, 197, 49), (182, 255, 60)


def heavy(size):
    for i in range(20):
        try:
            font = ImageFont.truetype(FONT, size, index=i)
        except OSError:
            break
        if font.getname()[1] == "Heavy":
            return font
    return ImageFont.truetype(FONT, size)


def target(size):
    """A steel plate with a crosshair on it, drawn large and shrunk for smooth edges."""
    s = size * 3
    im = Image.new("RGBA", (s, s))
    d = ImageDraw.Draw(im)
    c = s / 2
    def disc(r, color): d.ellipse((c - r * c, c - r * c, c + r * c, c + r * c), fill=color)
    for r, color in ((0.86, INK), (0.82, RED), (0.55, CREAM), (0.27, RED)):
        disc(r, color)
    for x, y in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        px, py, r = c + x * c * 0.49, c + y * c * 0.49, c * 0.022
        d.ellipse((px - r, py - r, px + r, py + r), fill=(110, 22, 18))
    for width, color in ((0.052, INK), (0.03, GREEN)):
        w = int(c * width)
        r = c * 0.40 + w / 2
        d.ellipse((c - r, c - r, c + r, c + r), outline=color, width=w)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            d.line((c + dx * c * 0.27, c + dy * c * 0.27, c + dx * c * 0.56, c + dy * c * 0.56), fill=color, width=w)
    return im.resize((size, size), Image.LANCZOS)


def backdrop(w, h, x=0.5, y=0.5, zoom=1.0):
    scale = max(w / scene.width, h / scene.height) * zoom
    im = scene.resize((round(scene.width * scale), round(scene.height * scale)), Image.LANCZOS)
    left, top = round((im.width - w) * x), round((im.height - h) * y)
    return im.crop((left, top, left + w, top + h)).convert("RGBA")


def shade(im, box_top, strength):
    """Darkens towards the bottom so that the title stands out."""
    layer = Image.new("L", (1, im.height))
    for y in range(im.height):
        layer.putpixel((0, y), int(strength * max(0, min(1, (y / im.height - box_top) / (1 - box_top) * 1.6))))
    dark = Image.new("RGBA", im.size, INK + (255,))
    dark.putalpha(layer.resize(im.size))
    im.alpha_composite(dark)


def place(im, picture, cx, cy):
    at = (int(cx - picture.width / 2), int(cy - picture.height / 2))
    shadow = Image.new("RGBA", im.size)
    shadow.paste((0, 0, 0, 170), (at[0] + 6, at[1] + 12), picture)
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(12)))
    im.alpha_composite(picture, at)


def words(im, text, cx, cy, width, color):
    size = 400
    while heavy(size).getlength(text) > width:
        size -= 2
    d = ImageDraw.Draw(im)
    d.text((cx, cy), text, font=heavy(size), fill=color, anchor="mm", stroke_width=max(3, size // 22), stroke_fill=INK)


cover = backdrop(600, 900, 0.5, 0.5)
shade(cover, 0.5, 215)
place(cover, target(560), 300, 330)
words(cover, "TARGET", 300, 690, 520, CREAM)
words(cover, "PRACTICE", 300, 812, 520, GOLD)
cover.convert("RGB").save(f"{out}/cover.png")

wide = backdrop(920, 430, 0.5, 0.45)
shade(wide, 0.0, 120)
place(wide, target(400), 215, 215)
words(wide, "TARGET", 655, 145, 440, CREAM)
words(wide, "PRACTICE", 655, 285, 440, GOLD)
wide.convert("RGB").save(f"{out}/wide.png")

hero = backdrop(1920, 620, 0.5, 0.36)
place(hero, target(500), 1500, 320)
hero.convert("RGB").save(f"{out}/hero.png")

logo = Image.new("RGBA", (900, 420))
words(logo, "TARGET", 450, 115, 780, CREAM)
words(logo, "PRACTICE", 450, 310, 780, GOLD)
logo.crop(logo.getbbox()).save(f"{out}/logo.png")
target(256).save(f"{out}/icon.png")

sheet = Image.new("RGB", (1560, 1560), (60, 60, 70))
sheet.paste(cover.convert("RGB"), (20, 20))
sheet.paste(wide.convert("RGB"), (630, 20))
sheet.paste(logo.resize((logo.width // 2, logo.height // 2)), (640, 500), logo.resize((logo.width // 2, logo.height // 2)))
icon = target(256)
sheet.paste(icon, (1200, 500), icon)
sheet.paste(hero.convert("RGB").resize((1520, 491)), (20, 960))
sheet.save(sys.argv[3])
