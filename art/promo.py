"""The store page: icon and thumbnail, put together from the game's own sprites. Run after build.py:  python3 art/promo.py"""
import math, os, random, re
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
ART = open(os.path.join(HERE, "../src/client/Art.luau")).read()
OUT = os.path.join(HERE, "../promo")
os.makedirs(OUT, exist_ok=True)


def sprite(name, frame=1, scale=1, flip=False, rot=0, tint=None):
    v = [int(float(x)) for x in list(re.finditer(r"\b" + name + r" = \{ ([\d, .\-]+) \}", ART))[-1][1].split(",")]
    sheet = Image.open(os.path.join(HERE, f"sheet{'' if v[0] == 1 else v[0]}.png")).convert("RGBA")
    x, y = v[1 + frame * 2], v[2 + frame * 2]
    im = sheet.crop((x, y, x + v[1], y + v[2]))
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    if tint: im = Image.composite(Image.new("RGBA", im.size, tint), Image.new("RGBA", im.size), im.getchannel("A"))
    im = im.resize((round(im.width * scale), round(im.height * scale)), Image.NEAREST)
    return im.rotate(rot, Image.NEAREST, True) if rot else im


def put(canvas, im, cx, cy, shadow=0):
    x, y = round(cx - im.width / 2), round(cy - im.height / 2)
    if shadow:
        dark = Image.new("RGBA", im.size, (8, 5, 14, 170)); canvas.paste(dark, (x + shadow, y + shadow), im.getchannel("A").point(lambda a: a * 170 // 255))
    canvas.alpha_composite(im, (max(0, x), max(0, y)), (max(0, -x), max(0, -y))) if x < canvas.width and y < canvas.height else None


def gun(core, scale, flip=False, rot=0):
    """A gun with the window its core glows in."""
    a, b = sprite("hud_" + core, 1), sprite("core_" + core, 2)
    im = Image.new("RGBA", (max(a.width, b.width), max(a.height, b.height)))
    for q in (a, b): im.alpha_composite(q, ((im.width - q.width) // 2, (im.height - q.height) // 2))
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((round(im.width * scale), round(im.height * scale)), Image.NEAREST).rotate(rot, Image.NEAREST, True)


def burst(size, center, inner, outer, ray, rays=14, px=8, turn=0.1):
    """Sun rays and a dithered glow, in big pixels."""
    w, h = size[0] // px, size[1] // px
    im = Image.new("RGBA", (w, h)); cx, cy = center[0] / px, center[1] / px
    far = math.hypot(w, h) * .62
    for y in range(h):
        for x in range(w):
            d = min(1, math.hypot(x - cx, y - cy) / far)
            d = min(1, max(0, d + ((x + y) % 2 - .5) * .07)); d = round(d * 7) / 7
            c = [inner[i] + (outer[i] - inner[i]) * d for i in range(3)]
            if (math.atan2(y - cy, x - cx) / math.tau * rays + turn) % 1 < .5: c = [c[i] + (ray[i] - c[i]) * .22 * (1 - d * .7) for i in range(3)]
            im.putpixel((x, y), tuple(int(k) for k in c) + (255,))
    return im.resize(size, Image.NEAREST)


def glow(canvas, x, y, r, color, a):
    g = Image.new("RGBA", canvas.size); ImageDraw.Draw(g).ellipse((x - r, y - r, x + r, y + r), fill=color + (a,))
    canvas.alpha_composite(g.filter(ImageFilter.GaussianBlur(r * .45)))


def shells(canvas, n, box, scale, seed):
    random.seed(seed); d = ImageDraw.Draw(canvas)
    for _ in range(n):
        x, y, s = random.randint(box[0], box[2]), random.randint(box[1], box[3]), scale
        d.rectangle((x, y, x + s * 5, y + s * 2), fill=(26, 16, 30)); d.rectangle((x + s, y, x + s * 4, y + s), fill=random.choice(((255, 201, 60), (255, 138, 60), (255, 240, 176))))


def icon():
    c = burst((512, 512), (330, 250), (255, 150, 50), (74, 16, 60), (255, 230, 120), 12, 8)
    for n, x, y, f in (("Exploder_move", 424, 116, 2), ("Chaser_move", 440, 446, 1)):
        put(c, sprite(n, f, 3, x > 330), x, y, 6)
    glow(c, 450, 336, 110, (255, 220, 110), 210)
    put(c, sprite("Fire_run", 3, 6.4), 196, 262, 12)
    put(c, gun("Fire", 3.2, rot=9), 268, 372, 12)
    put(c, sprite("muz_Fire", 2, 5, rot=9), 452, 340)
    shells(c, 9, (20, 420, 300, 492), 6, 3)
    return c


def circuits(canvas, color, seed, px=6):
    """Faint traces on the wall, bending at right angles, with a pad at each end."""
    random.seed(seed); lay = Image.new("RGBA", canvas.size); d = ImageDraw.Draw(lay)
    for _ in range(34):
        x, y = random.randrange(0, canvas.width, 48), random.randrange(0, 860, 48)
        d.rectangle((x - px, y - px, x + px * 2, y + px * 2), fill=color + (90,))
        for k in range(random.randint(2, 4)):
            n = random.choice((-1, 1)) * random.randrange(96, 288, 48)
            x2, y2 = (x + n, y) if k % 2 == 0 else (x, y + n)
            d.rectangle((min(x, x2), min(y, y2), max(x, x2) + px, max(y, y2) + px), fill=color + (52,)); x, y = x2, y2
        d.rectangle((x - px, y - px, x + px * 2, y + px * 2), fill=color + (90,))
    canvas.alpha_composite(lay)


def thumb():
    """Everybody against Motherboard, in front of a dark, cold wall so the warm colors jump out."""
    c = burst((1920, 1080), (1200, 470), (26, 74, 110), (7, 10, 28), (70, 170, 200), 20, 12)
    circuits(c, (90, 220, 230), 4)
    d = ImageDraw.Draw(c)
    for y in range(880, 1080, 12):  # floor
        k = (y - 880) / 200; d.rectangle((0, y, 1920, y + 12), fill=(int(16 - 8 * k), int(24 - 12 * k), int(48 - 22 * k)))
    d.rectangle((0, 880, 1920, 885), fill=(52, 120, 150))
    glow(c, 1470, 460, 420, (60, 230, 210), 130)
    put(c, sprite("Motherboard_wind", 1, 5.6), 1470, 470, 18)
    for n, x, y, f, flip in (("Icebox_move", 1810, 930, 1, True), ("Shooter_move", 1620, 975, 2, True), ("Exploder_move", 1430, 990, 2, True)):
        put(c, sprite(n, f, 5, flip), x, y, 10)
    glow(c, 600, 840, 380, (255, 140, 60), 70)
    put(c, sprite("Storm_run", 3, 5.4), 120, 800, 12); put(c, gun("Storm", 2.3, False, 6), 195, 875, 10)
    put(c, sprite("Frost_run", 3, 5.4), 345, 790, 12); put(c, gun("Frost", 2.3, False, 10), 415, 865, 10)
    glow(c, 880, 420, 170, (255, 60, 90), 110)  # Nocturne, coming in from above
    put(c, sprite("Blood_dash", 1, 5.2, rot=-4), 835, 400, 12); put(c, gun("Blood", 2.2, rot=-2), 942, 446, 10)
    put(c, sprite("muz_Blood", 1, 4, rot=-2), 1044, 446)
    put(c, sprite("Fire_run", 3, 7), 650, 800, 14)
    put(c, gun("Fire", 3.3, rot=27), 740, 888, 14); glow(c, 925, 770, 90, (255, 230, 140), 200); put(c, sprite("muz_Fire", 2, 5, rot=27), 938, 774)
    glow(c, 1130, 940, 150, (90, 230, 140), 120)
    put(c, sprite("Samurai_taunt", 5, 5.4), 1155, 890, 12)
    put(c, sprite("logo", 1, 4.4), 410, 230, 16)
    shells(c, 24, (150, 1015, 1000, 1060), 6, 5)
    return c


if __name__ == "__main__":
    icon().convert("RGB").save(os.path.join(OUT, "icon.png")); thumb().convert("RGB").save(os.path.join(OUT, "thumbnail1.png"))
