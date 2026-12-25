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
    """Cinder up close, gun over the shoulder, with Motherboard's eye on him."""
    c = burst((512, 512), (300, 200), (34, 104, 140), (6, 8, 26), (90, 200, 220), 16, 8)
    glow(c, 330, 170, 200, (60, 230, 210), 120)
    put(c, sprite("Motherboard_wind", 1, 3.7, rot=6), 300, 192, 8)
    glow(c, 210, 380, 170, (255, 140, 50), 150)
    put(c, gun("Fire", 3.1, rot=62), 392, 330, 8)
    put(c, sprite("Fire_run", 3, 6), 222, 352, 10)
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


def streaks(canvas, to, color, n, seed, near, far, thick=6, alpha=110):
    """Speed lines that all run towards one point, thinner at the tail."""
    random.seed(seed); lay = Image.new("RGBA", canvas.size); d = ImageDraw.Draw(lay)
    for _ in range(n):
        a = random.uniform(math.pi * .66, math.pi * 1.34); r1 = random.uniform(near, far); r2 = r1 + random.uniform(160, 620); w = random.uniform(.4, 1) * thick
        p1 = (to[0] + math.cos(a) * r1, to[1] - math.sin(a) * r1); p2 = (to[0] + math.cos(a) * r2, to[1] - math.sin(a) * r2)
        nx, ny = math.sin(a) * w, math.cos(a) * w
        d.polygon((p1[0] - nx, p1[1] - ny, p1[0] + nx, p1[1] + ny, p2[0], p2[1]), fill=color + (random.randint(alpha // 2, alpha),))
    small = lay.resize((canvas.width // 6, canvas.height // 6), Image.NEAREST).resize(canvas.size, Image.NEAREST)  # chunky, like everything else
    canvas.alpha_composite(small)


def bolt(canvas, points, color, w, seed):
    random.seed(seed); d = ImageDraw.Draw(canvas); path = [points[0]]
    for a, b in zip(points, points[1:]):
        n = max(3, int(math.dist(a, b) // 45))
        for k in range(1, n): t = k / n; path.append((a[0] + (b[0] - a[0]) * t + random.randint(-24, 24), a[1] + (b[1] - a[1]) * t + random.randint(-24, 24)))
        path.append(b)
    for col, ww in ((INKY, w + 10), (color, w), ((255, 255, 255), w // 3)): d.line(path, fill=col, width=ww, joint="curve")


INKY = (13, 10, 18)


def hero(canvas, core, x, y, scale, rot, weapon, wx, wy, muzzle=None, wrot=0):
    """Somebody in mid-air with their weapon out. The whole pose is tilted by rot."""
    lay = Image.new("RGBA", (900, 700))
    put(lay, sprite(core + "_dash", 1, scale), 450, 350)
    if weapon: put(lay, weapon.rotate(wrot, Image.NEAREST, True) if wrot else weapon, 450 + wx, 350 + wy)
    if muzzle: put(lay, sprite("muz_" + core, muzzle[0], muzzle[1]), 450 + muzzle[2], 350 + muzzle[3])
    put(canvas, lay.rotate(rot, Image.NEAREST, True), x, y, 14)


def thumb(calm=False):
    """calm: nobody aims at anybody and nothing is being hit, which is what Roblox asks of thumbnails.
    Everybody dives at Motherboard at once. A dark, cold wall makes the warm colors jump out."""
    aim = (1500, 470)
    c = burst((1920, 1080), aim, (30, 92, 128), (5, 7, 22), (80, 190, 215), 26, 12)
    circuits(c, (90, 220, 230), 4)
    streaks(c, aim, (150, 235, 245), 60, 7, 420, 1300, 7, 90)
    glow(c, aim[0], aim[1], 430, (60, 230, 210), 130)
    # what is about to be hit
    put(c, sprite("Motherboard_wind", 3, 5.6, rot=-9), 1500, 450, 20)
    put(c, sprite("Charger_hit", 1, 4.8, True, 14), 1290, 960, 12)
    put(c, sprite("Exploder_wind" if calm else "Shooter_wind", 2, 5, True, -24), 1560, 940, 12)  # no cannon in the calm one
    put(c, sprite("Icebox_wind", 2, 5, True, -14), 1800, 880, 12)
    if calm:
        up = dict(wrot=48)
        for core, x, y, size, tilt, g, wx, wy, spin in (("Storm", 320, 890, 5, -4, 2.1, 120, 10, 42), ("Frost", 235, 580, 4.5, 12, 2.1, 110, 0, 44), ("Blood", 850, 310, 5, -6, 2.1, 110, 20, 48), ("Fire", 700, 690, 5.2, 5, 2.5, 150, 0, 46)):
            glow(c, x + 40, y, 190, dict(Storm=(150, 90, 255), Frost=(90, 210, 255), Blood=(255, 60, 90), Fire=(255, 140, 50))[core], 90)
            hero(c, core, x, y, size, tilt, gun(core, g, rot=spin), wx, wy)
        glow(c, 900, 900, 200, (90, 240, 150), 110)
        hero(c, "Samurai", 870, 905, 5, 8, sprite("Samurai_blade", 4, 3.4, rot=62), 175, -110)
    else:
        # hits landing on her
        glow(c, 1215, 395, 130, (255, 90, 110), 200); put(c, sprite("boom_Blood", 1, 6, rot=12), 1235, 410)
        glow(c, 1290, 680, 190, (255, 190, 90), 220); put(c, sprite("boom_Fire", 1, 9, rot=-10), 1300, 650)
        bolt(c, [(640, 955), (900, 1035), (1190, 950)], (183, 139, 255), 18, 3)
        put(c, sprite("hit_Storm", 1, 6), 1200, 925)
        # the five of them, all about the same size
        hero(c, "Storm", 320, 890, 5, -7, gun("Storm", 2.1), 165, 70, (1, 4.5, 330, 66))
        hero(c, "Frost", 235, 575, 4.5, 20, gun("Frost", 2.1), 150, 50, (1, 5, 315, 48))
        put(c, sprite("shot_Frost", 1, 6, rot=14), 690, 440); put(c, sprite("shot_Frost", 2, 6, rot=6), 940, 440)
        hero(c, "Blood", 850, 300, 5, -8, gun("Blood", 2.1), 150, 60, (1, 5, 300, 52))
        put(c, sprite("shot_Blood", 1, 6, rot=-10), 1150, 392)
        glow(c, 1130, 690, 120, (255, 220, 120), 190)
        hero(c, "Fire", 700, 700, 5.2, 4, gun("Fire", 2.5), 175, 70, (1, 5.5, 372, 62))
        glow(c, 1130, 850, 210, (90, 240, 150), 130)
        put(c, sprite("Samurai_wave", 1, 6.5, rot=8), 1215, 790)
        hero(c, "Samurai", 850, 900, 5, 10, sprite("Samurai_blade", 4, 3.6), 300, 24, None, 8)
        streaks(c, aim, (255, 255, 255), 14, 21, 560, 1500, 5, 110)
    put(c, sprite("logo", 1, 4.2), 370, 210, 16)
    shells(c, 16, (560, 380, 1150, 560), 6, 9) if not calm else None; shells(c, 12, (420, 760, 760, 860), 6, 12)
    return c


if __name__ == "__main__":
    icon().convert("RGB").save(os.path.join(OUT, "icon.png")); thumb().convert("RGB").save(os.path.join(OUT, "thumbnail1.png")); thumb(True).convert("RGB").save(os.path.join(OUT, "thumbnail1_calm.png"))
