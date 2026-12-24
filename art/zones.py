"""Everything a zone is built from: floor, walls, cover, pits, doors and decoration. Decor.luau puts the pieces together.
Each zone draws with its own short list of colors only, because all zones share one sheet and a sheet holds 254."""
import random
from types import SimpleNamespace
from kit import *

W = "#ffffff"
# a-d floor, dark to light. e-i walls. t u v trim. l m n light. x y z second accent.
def pal(floor, wall, trim, light, extra):
    return SimpleNamespace(**dict(zip("abcdefghituvlmnxyz", (floor + " " + wall + " " + trim + " " + light + " " + extra).split())), k=INK)
P = {
    1: pal("#2b2425 #3b3231 #433937 #524642", "#1d1718 #3a2826 #5d3b2f #855440 #b87a55", "#4a505e #747c8e #aab2c0", "#b8391c #ff8a2b #ffd86a", "#6b1f1a #c9952c #2a2d38"),  # foundry
    2: pal("#22323f #2c414f #334b5a #456475", "#121e28 #2a4656 #447080 #7aaebb #c4e4ea", "#3c4a5c #6c8093 #e6f4f8", "#1f7fa0 #5fe6ff #d2fbff", "#234a86 #4d8fd6 #ff5a6e"),  # cold storage
    3: pal("#1b1726 #26202f #2d2638 #3b3249", "#120e1c #2c2140 #45325f #6a4b86 #9a74b4", "#3a3550 #6b6488 #b6aed0", "#a51d5e #ff4d9a #ffc4e0", "#137a94 #2ee0f0 #ffd23c"),  # the strip
    4: pal("#1a2024 #252e33 #2c373c #3b494e", "#0e1416 #28343a #40525a #5f757c #90a8a8", "#54453a #86705a #b8a486", "#3f6d1c #86cc34 #d6ff86", "#5b3a5e #a868a0 #1c3a34"),  # sewer
    5: pal("#231021 #2f1628 #371a2e #4d2438", "#1c0913 #521428 #861f3c #b8324c #e8606a", "#7a4a14 #d99a2e #ffe08a", "#c0321e #ffb52e #fff4c0", "#0f4a34 #1f8050 #f4ead8"),  # casino
    6: pal("#1b2a1e #253726 #2d422a #3d5834", "#12201a #35594e #5f8f7e #a4cdb8 #e8f6e4", "#4c2f20 #7d5034 #b07c4c", "#2f6b30 #5fae40 #b4e868", "#a03c78 #ff86c4 #ffe27a"),  # greenhouse
    7: pal("#171b2b #212740 #282f4b #384162", "#0b0d19 #4b546e #8791ad #c4cce0 #f4f7ff", "#333b57 #5c678c #99a5c8", "#3c46b0 #7f92ff #d6deff", "#1d8a78 #5affc8 #ff6a5a"),  # station
    8: pal("#46301f #573d27 #61452c #7a5937", "#291a12 #6b4427 #9a673a #c98e52 #efc583", "#125a5e #22969a #84dcd0", "#c4481a #ff9a30 #ffe48a", "#8a5a18 #dca83a #e8dcc0"),  # desert
}
KINDS = "floor wall face edge side cover solo block strip big patch litter propa propb foot pit pitwall arch posts".split()
TAU = math.tau
new = lambda w, h=None: Spr(w, h)


def blob(s, cx, cy, rx, ry, c, seed=1, rough=.18, where=None):
    """An oval with a wobbly edge."""
    r = random.Random(seed); f = [(r.uniform(0, TAU), r.uniform(.3, 1)) for _ in range(4)]
    for y in range(s.h):
        for x in range(s.w):
            u, v = (x - cx) / rx, (y - cy) / ry; a = math.atan2(v, u)
            if math.hypot(u, v) <= 1 + rough * sum(math.sin(a * (k + 2) + p) * q for k, (p, q) in enumerate(f)) / 2 and (not where or where(x, y)): s.px(x, y, c)


def dots(s, seed, n, colors, x=0, y=0, w=None, h=None):
    r = random.Random(seed)
    for _ in range(n): s.px(x + r.randrange(w or s.w), y + r.randrange(h or s.h), r.choice(colors))


def ring(s, cx, cy, rx, ry, c, w=1):
    s.oval(cx, cy, rx, ry, c, lambda x, y: ((x - cx) / (rx - w)) ** 2 + ((y - cy) / (ry - w)) ** 2 > 1)


def flame(s, cx, base, h, f, p, w=5):
    """Fire standing on (cx, base). f: frame 0-3."""
    for k in range(-w, w + 1):
        t = h * (1 - (k / (w + 1)) ** 2) * (.72 + .28 * math.sin(k * 1.9 + f * TAU / 4) )
        for j in range(round(t)):
            q = j / max(1, t) + abs(k) / (w + 2) * .8
            s.px(cx + k, base - j, p.n if q < .42 else p.m if q < .95 else p.l)


########################################################### floor
def floor(t, n):
    """64x64. Calm on purpose: fights happen on top of this. Frame 1 and 2 are plain, 3 and 4 have a little more going on."""
    p, s, r = P[t], new(64), random.Random(t * 91 + n); s.rect(0, 0, 64, 64, p.b)
    if t == 1:  # iron plates, one large and two half ones, with bolts and a walking pattern
        for x, y, w, h, q in ((0, 0, 32, 32, 0), (32, 0, 32, 16, 1), (32, 16, 32, 16, 0), (0, 32, 16, 32, 1), (16, 32, 48, 32, 0)):
            c = p.c if (q + n) % 2 else p.b; s.rect(x, y, w, h, c); s.rect(x, y + h - 1, w, 1, p.a); s.rect(x + w - 1, y, 1, h, p.a); s.rect(x, y, w - 1, 1, p.c if c == p.b else p.d)
            for a, b in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)): s.px(x + a, y + b, p.d); s.px(x + a, y + b + 1, p.a)
        if n in (1, 3):
            for y in range(37, 60, 4):
                for x in range(21, 60, 6): s.line(x + (y // 4 % 2) * 3, y + 1, x + 2 + (y // 4 % 2) * 3, y - 1, p.c if (n % 2) else p.a)
        dots(s, n, 26, (p.a, p.c))
    elif t == 2:  # wide lab tiles with a sheen
        for y in (0, 32):
            for x in (0, 32):
                c = p.c if (x + y) // 32 % 2 else p.b; s.rect(x, y, 32, 32, c); s.rect(x, y + 31, 32, 1, p.a); s.rect(x + 31, y, 1, 32, p.a); s.rect(x, y, 31, 1, p.d if c == p.c else p.c)
                if r.random() < .5:
                    o = r.randint(6, 16)
                    for k in range(9): s.px(x + o + k, y + 14 - k, p.d); s.px(x + o + 3 + k, y + 14 - k, p.c if c == p.b else p.d)
        if n >= 2: blob(s, 34, 33, 9, 5, p.d, n); blob(s, 35, 32, 6, 3, p.c, n + 3)
    elif t == 3:  # asphalt: no tiles at all, just grit and cracks
        dots(s, n, 210, (p.a, p.a, p.c, p.c, p.d))
        if n >= 2:
            x, y = 10 + n * 8, 6
            for _ in range(34): s.px(x, y, p.a); s.px(x + 1, y, p.c); x += r.choice((-1, 0, 1, 1)); y += 1
        if n == 1: s.box(38, 20, 14, 14, p.c, p.d, p.a); [s.rect(41, 23 + k * 3, 8, 1, p.a) for k in range(3)]
    elif t == 4:  # wet brick laid in rows
        for j in range(8):
            for i in range(-1, 4):
                x, y = i * 16 + j % 2 * 8, j * 8; c = p.c if r.random() < .3 else p.b; s.rect(x, y, 16, 8, c); s.rect(x, y + 7, 16, 1, p.a); s.rect(x + 15, y, 1, 8, p.a)
                if r.random() < .2: s.rect(x + 3, y + 1, 6, 1, p.d)
                if r.random() < (.1 if n < 2 else .22): s.rect(x + r.randint(0, 9), y + 6, 5, 2, p.l); s.px(x + 5, y + 5, p.l)
    elif t == 5:  # carpet: a wide lattice, woven low
        for y in range(64):
            for x in range(64):
                a, b = (x + y) % 32, (x - y) % 32
                if a == 0 or b == 0: s.px(x, y, p.c)
                elif (a in (2, 30) and b not in (1, 31)) and (x + y) % 2 == 0: s.px(x, y, p.a)
        for cx, cy in ((16, 0), (48, 0), (0, 16), (32, 16), (64, 16), (16, 32), (48, 32), (0, 48), (32, 48), (64, 48), (16, 64), (48, 64)):
            c = p.d if (cx + cy) // 16 % 2 else p.d
            if (cx // 16 + cy // 16) % 4 == 1 or cy in (0, 32, 64): s.grid(cx - 3, cy - 3, ["...X...", "..XXX..", ".XX.XX.", "XX...XX", ".XX.XX.", "..XXX..", "...X..."], {"X": p.d})
            else: s.grid(cx - 2, cy - 2, ["..X..", ".XXX.", "XXXXX", "..X..", ".XXX."], {"X": p.c})
    elif t == 6:  # moss and earth
        for k in range(7): blob(s, r.randint(0, 63), r.randint(0, 63), r.randint(6, 13), r.randint(4, 8), p.c if k % 2 else p.b, k + n * 9, .4)
        for _ in range(26 if n < 2 else 42):
            x, y = r.randint(1, 61), r.randint(3, 62); s.px(x, y, p.d); s.px(x + 1, y - 1, p.d); s.px(x, y + 1, p.a)
        dots(s, n, 40, (p.a, p.c))
    elif t == 7:  # one large deck plate, corners cut
        s.rect(0, 0, 64, 64, p.b)
        for a in (0, 63): s.rect(0, a, 64, 1, p.a); s.rect(a, 0, 1, 64, p.a)
        s.rect(1, 1, 61, 1, p.c); s.rect(1, 1, 1, 61, p.c)
        for x, y, i, j in ((0, 0, 1, 1), (63, 0, -1, 1), (0, 63, 1, -1), (63, 63, -1, -1)):
            for k in range(7): s.rect(min(x, x + i * (6 - k)), y + j * k, 7 - k, 1, p.a)
            s.px(x + i * 9, y + j * 9, p.d)
        if n == 0: s.rect(20, 20, 24, 24, p.c); ring(s, 31.5, 31.5, 9, 9, p.a); s.rect(20, 20, 24, 1, p.d); s.rect(20, 43, 24, 1, p.a)
        if n == 1: s.rect(31, 1, 1, 62, p.a); s.rect(32, 1, 1, 62, p.c)
        if n == 2: s.rect(1, 31, 62, 1, p.a); s.rect(1, 32, 62, 1, p.c); [s.rect(44 + k * 3, 48, 1, 7, p.a) for k in range(4)]
        if n == 3: s.rect(12, 26, 40, 12, p.a); [s.rect(14 + k * 5, 28, 3, 8, p.c) for k in range(8)]
    elif t == 8:  # sand ripples over buried slabs
        for y in range(64):
            for x in range(64):
                v = (y + 2.4 * math.sin(x * TAU / 64 + n) + 1.2 * math.sin(x * TAU / 32 + 1)) % 8
                if v < 1: s.px(x, y, p.c)
                elif 4 <= v < 5 and (x // 5 + y // 8) % 3: s.px(x, y, p.a if (x + y) % 2 else p.b)
        if n >= 2:
            q = random.Random(n); ox, oy = (6, 10) if n == 2 else (26, 22)
            s.box(ox, oy, 30, 24, p.c, p.d, p.a); s.rect(ox + 15, oy + 1, 1, 22, p.a); s.rect(ox + 1, oy + 12, 28, 1, p.a); blob(s, ox + 28, oy + 22, 13, 8, p.b, n, .3); blob(s, ox + 2, oy + 3, 8, 5, p.b, n + 1, .3)
    return s


########################################################### walls
def wall(t, n):
    """Back wall, 32x40: roof edge above, face below. Two plain variants; the props carry the detail."""
    p, s = P[t], new(32, 40)
    s.rect(0, 0, 32, 9, p.e); s.rect(0, 14, 32, 26, p.g); s.rect(0, 9, 32, 5, p.h); s.rect(0, 9, 32, 1, p.i); s.rect(0, 13, 32, 1, p.k)
    if t == 1:  # brick below, a steel beam on top
        s.rect(0, 9, 32, 5, p.u); s.rect(0, 9, 32, 1, p.v); s.rect(0, 13, 32, 1, p.k); [s.px(x, 11, p.t) for x in range(3, 32, 8)]
        for j in range(5):
            y = 14 + j * 5; s.rect(0, y + 4, 32, 1, p.f)
            for x in range(0, 32, 16): X = (x + j % 2 * 8) % 32; s.rect(X, y, 1, 4, p.f); s.rect(X + 1, y, 6, 1, p.h if (j + x // 16 + n) % 3 == 0 else p.g)
        s.rect(0, 36, 32, 4, p.t); s.rect(0, 36, 32, 1, p.u)
        if n: s.rect(0, 20, 32, 5, p.u); s.rect(0, 20, 32, 1, p.v); s.rect(0, 24, 32, 1, p.t); s.box(13, 18, 6, 9, p.u, p.v, p.t)
    elif t == 2:  # insulated panels under frost
        for x in (0, 16): s.rect(x, 14, 1, 26, p.f); s.rect(x + 1, 14, 1, 26, p.h)
        s.rect(0, 30, 32, 2, p.f); s.rect(0, 32, 32, 8, p.f); s.rect(0, 33, 32, 1, p.m if n else p.l)
        for x in range(32): h = int(2 + 3 * abs(math.sin(x * .9)) + 3 * abs(math.sin(x * TAU / 32 * 2.5))); s.rect(x, 13, 1, h, p.i if h < 6 else p.n)
        if n: s.box(20, 20, 8, 7, p.f, p.e, p.h); [s.rect(21, 21 + k * 2, 6, 1, p.e) for k in range(3)]
    elif t == 3:  # dark brick block, a cable of light along the kerb
        for j in range(6):
            y = 14 + j * 4; s.rect(0, y + 3, 32, 1, p.f); [s.rect((x + j % 2 * 4) % 32, y, 1, 3, p.f) for x in range(0, 32, 8)]
        s.rect(0, 14, 32, 3, p.f); s.rect(0, 37, 32, 3, p.t); s.rect(0, 37, 32, 1, p.u)
        if n: s.box(6, 18, 9, 13, p.e, p.t, p.t); s.rect(7, 19, 7, 5, p.z); s.rect(10, 19, 1, 11, p.t); s.box(18, 18, 9, 13, p.e, p.t, p.t); s.rect(22, 19, 1, 11, p.t)
    elif t == 4:  # big mossy blocks, a tide line
        for j in range(3):
            y = 14 + j * 8; s.rect(0, y + 7, 32, 1, p.f); s.rect(0, y, 32, 1, p.h)
            for x in (0, 16): s.rect((x + j % 2 * 8) % 32, y, 1, 8, p.f)
        for x in range(32): h = int(5 + 2 * math.sin(x * TAU / 32 + n) + 2 * math.sin(x * TAU / 16)); s.rect(x, 40 - h, 1, h, p.l if (x + h) % 5 else p.m); s.rect(x, 40 - h + 2, 1, max(0, h - 2), p.l)
        for x in range(0, 32, 5): s.rect(x + n, 12, 2, 3 + (x * 7 + n) % 5, p.l)
        if n: s.rect(12, 22, 7, 6, p.e); [s.rect(13 + k * 2, 22, 1, 6, p.h) for k in range(3)]
    elif t == 5:  # buttoned velvet between gold
        s.rect(0, 9, 32, 5, p.u); s.rect(0, 9, 32, 1, p.v); s.rect(0, 13, 32, 1, p.t)
        for y in range(14, 34):
            for x in range(32):
                a, b = (x + y) % 8, (x - y) % 8
                if a == 0 or b == 0: s.px(x, y, p.f)
                elif a == 1: s.px(x, y, p.h)
                if a == 0 and b == 0: s.px(x, y, p.u)
        s.rect(0, 33, 32, 7, p.t); s.rect(0, 33, 32, 1, p.v); s.rect(0, 34, 32, 1, p.u); [s.box(x + 1, 36, 14, 3, p.t, p.u, p.f) for x in (0, 16)]
    elif t == 6:  # glass between white bars, brick below, sky behind
        s.rect(0, 14, 32, 18, p.f)
        for x in range(0, 32, 16):
            for k in range(9): s.px(x + 4 + k, 29 - k, p.g); s.px(x + 5 + k, 29 - k, p.g)
        [blob(s, x, 33, 6, 5, p.l, x, .4, lambda a, b: b < 32) for x in (6, 24)]
        for x in (0, 16): s.rect(x, 14, 2, 18, p.i); s.rect(x + 1, 14, 1, 18, p.h)
        s.rect(0, 9, 32, 4, p.i); s.rect(0, 12, 32, 1, p.h); s.rect(0, 22, 32, 1, p.h); s.rect(0, 32, 32, 8, p.u); s.rect(0, 32, 32, 1, p.v); s.rect(0, 36, 32, 1, p.t); [s.rect(x, 33, 1, 3, p.t) for x in range(4, 32, 8)]; [s.rect(x, 37, 1, 3, p.t) for x in range(0, 32, 8)]
        if n:
            for k in range(17): x = 22 + round(math.sin(k * .7) * 2); s.px(x, 10 + k, p.l); (s.rect(x + (1 if k % 4 else -2), 10 + k, 2, 2, p.m) if k % 2 == 0 else 0)
    elif t == 7:  # white hull plating, ribs and a light line
        s.rect(0, 14, 32, 17, p.h); s.rect(0, 14, 32, 1, p.g)
        for x in (0, 16): s.rect(x, 14, 1, 17, p.g); s.rect(x + 1, 14, 1, 17, p.i)
        s.rect(0, 30, 32, 1, p.k); s.rect(0, 31, 32, 2, p.m); s.rect(0, 31, 32, 1, p.n); s.rect(0, 33, 32, 7, p.t); s.rect(0, 33, 32, 1, p.u); [s.rect(x, 35, 5, 3, p.e) for x in (2, 10, 18, 26)]
        s.box(4, 18, 9, 8, p.h, p.g, p.i) if not n else (s.rect(20, 18, 8, 9, p.g), [s.rect(21, 19 + k * 2, 6, 1, p.f) for k in range(4)])
    elif t == 8:  # sandstone courses, a tiled band
        for j in range(3):
            y = 14 + j * 7; s.rect(0, y, 32, 1, p.h); s.rect(0, y + 6, 32, 1, p.f); [s.rect((x + j % 2 * 8) % 32, y, 1, 6, p.f) for x in (5, 21)]
        s.rect(0, 35, 32, 5, p.u); s.rect(0, 35, 32, 1, p.h); s.rect(0, 39, 32, 1, p.t); [(s.rect(x, 36, 2, 3, p.y), s.rect(x + 4, 36, 2, 3, p.t)) for x in range(1, 32, 8)]
        if n: s.grid(8, 17, ["..XX....X...", ".X..X..XXX..", "XXXXXX..X...", ".X..X..X.X..", "..XX...X.X..", "............", "X.XXX.X..XXX", "X.X...XX.X.X", "X.XXX.X..XXX"], {"X": p.f})
    return s


def face(t):
    """Front of a wall that stands inside the room, 32x16, period 16."""
    p, s = P[t], new(32, 16); s.paste(wall(t, 0).im.crop((0, 24, 32, 40)), 0, 0)
    if t == 3: s.rect(0, 9, 32, 2, p.m); s.rect(0, 9, 32, 1, p.n)
    s.rect(0, 0, 32, 1, p.k); return s


def edge(t, side):
    """Tops of the walls you look over: a 64x16 strip for the front, 16x64 for the sides. Both repeat every 32."""
    p, s = P[t], new(16, 64) if side else new(64, 16)
    def r(a, b, w, h, c): s.rect(b, a, h, w, c) if side else s.rect(a, b, w, h, c)  # along, across
    top, hi, lo = {1: (p.t, p.u, p.x), 2: (p.f, p.h, p.e), 3: (p.f, p.g, p.e), 4: (p.f, p.g, p.e), 5: (p.f, p.g, p.e), 6: (p.t, p.u, p.a), 7: (p.g, p.i, p.f), 8: (p.f, p.g, p.e)}[t]
    if t == 1: lo = p.z
    r(0, 0, 64, 16, p.e); r(0, 2, 64, 12, top); r(0, 2, 64, 1, hi); r(0, 13, 64, 1, lo); r(0, 0, 64, 1, p.k); r(0, 15, 64, 1, p.k)
    for a in range(0, 64, 32):
        if t == 1: r(a, 2, 1, 12, lo); r(a + 1, 3, 1, 10, hi); [r(a + q, 7, 2, 2, hi) for q in (5, 26)]; [(r(a + 11 + q, 6, 2, 4, p.y)) for q in (0, 4, 8)]
        elif t == 2: r(a, 2, 1, 12, lo); r(a + 1, 3, 1, 10, hi); r(a + 6, 6, 20, 1, p.e); r(a + 6, 9, 20, 1, p.e); r(a + 22, 3, 7, 2, p.i); r(a + 24, 5, 3, 1, p.i)
        elif t == 3: r(a, 2, 1, 12, lo); r(a + 4, 7, 24, 2, p.l); r(a + 6, 7, 20, 1, p.m)
        elif t == 4: r(a, 2, 1, 12, lo); r(a + 16, 2, 1, 12, lo); r(a + 6, 4, 6, 3, p.l); r(a + 7, 5, 3, 1, p.m); r(a + 20, 9, 8, 3, p.l)
        elif t == 5: r(a, 2, 32, 2, p.u); r(a, 12, 32, 2, p.u); [(r(a + q, 7, 2, 2, p.v if q % 16 else p.m)) for q in range(3, 32, 8)]
        elif t == 6: [(r(a + q, 4 + q % 3, 5, 4, p.l), r(a + q + 1, 4 + q % 3, 2, 2, p.m)) for q in (3, 13, 24)]; r(a, 2, 1, 12, p.a); r(a + 18, 9, 3, 3, p.x); r(a + 19, 9, 1, 1, p.y)
        elif t == 7: r(a, 2, 1, 12, p.f); r(a + 1, 3, 1, 10, p.i); r(a + 8, 6, 16, 4, p.f); r(a + 9, 7, 6, 2, p.m); r(a + 17, 7, 6, 2, p.l)
        elif t == 8: r(a, 2, 1, 12, lo); r(a + 16, 2, 1, 12, lo); r(a + 5, 6, 7, 4, p.e); r(a + 6, 7, 5, 2, p.u); r(a + 22, 6, 3, 4, p.h); r(a + 24, 11, 6, 2, p.h)
    return s


########################################################### cover: 16 frames, one per combination of neighbors, so boxes join into one shape
def cover(t, m):
    """16x24: 16 of top, 8 of front. m: which neighbors are cover too, 1 north, 2 east, 4 south, 8 west."""
    p, s = P[t], new(16, 24); N, E, S, O = m & 1, m & 2, m & 4, m & 8
    top, hi, lo, front, dark = {1: (p.t, p.v, p.z, p.z, p.k), 2: (p.h, p.i, p.g, p.f, p.e), 3: (p.t, p.v, p.f, p.f, p.e), 4: (p.g, p.i, p.f, p.f, p.e), 5: (p.y, p.v, p.x, p.t, p.e),
                                6: (p.l, p.m, p.a, p.t, p.k), 7: (p.h, p.i, p.g, p.f, p.e), 8: (p.h, p.i, p.g, p.f, p.e)}[t]
    s.rect(0, 0, 16, 16, top)
    # what is on top
    if t == 1: [s.line(x, y + 1, x + 2, y - 1, p.u) for x, y in ((3, 4), (11, 4), (7, 8), (3, 12), (11, 12))]
    if t == 2: s.rect(3, 5, 10, 1, p.g); s.rect(3, 8, 10, 1, p.g); s.rect(3, 11, 10, 1, p.g); s.rect(3, 6, 10, 1, p.i)
    if t == 3: dots(s, 5, 16, (p.u, p.f), 0, 0, 16, 16)
    if t == 4: s.rect(0, 7, 16, 1, p.f); s.rect(7, 0, 1, 7, p.f); s.rect(1, 1, 5, 1, p.h); s.rect(9, 1, 5, 1, p.h); s.rect(1, 8, 12, 1, p.h); blob(s, 11, 11, 4, 2.4, p.l, m)
    if t == 5: dots(s, 3, 6, (p.x,), 2, 2, 12, 12)
    if t == 6:
        r = random.Random(8)
        for _ in range(16): x, y = r.randint(0, 13), r.randint(0, 13); s.rect(x, y, 3, 2, p.m); s.px(x, y, p.n); s.rect(x, y + 2, 3, 1, p.a)
        [s.px((4, 12, 9)[k], (5, 9, 13)[k], p.y) for k in range(3 if m in (5, 10, 15) else 1)]
    if t == 7: s.rect(4, 4, 8, 8, p.g); s.rect(5, 5, 6, 6, p.h); s.rect(4, 11, 8, 1, p.i)
    if t == 8: s.rect(4, 4, 8, 8, p.g); s.rect(5, 5, 7, 7, p.h); s.rect(7, 7, 2, 2, p.g); dots(s, 4, 5, (p.g, p.i))
    # rim along the open sides
    w = 3 if t in (5,) else 1
    rim = p.u if t == 5 else hi
    if not N: s.rect(0, 1, 16, w, rim); s.rect(0, 1, 16, 1, hi)
    if not O: s.rect(1, 0, w, 16, rim); s.rect(1, 0, 1, 16, hi)
    if not E: s.rect(15 - w, 0, w, 16, p.t if t == 5 else lo)
    if not S: s.rect(0, 15 - w + 1, 16, w, p.u if t == 5 else lo)
    if not S:
        s.rect(0, 16, 16, 8, front); s.rect(0, 16, 16, 1, dark)
        if t == 1:
            for x in range(16):
                for y in range(18, 22): s.px(x, y, p.y if (x + y) % 8 < 4 else p.k)
        if t == 2: s.rect(2, 18, 5, 1, p.m); s.rect(2, 20, 3, 1, p.l); s.rect(9, 18, 5, 4, p.e); s.px(10, 19, p.m); s.px(12, 20, p.z)
        if t == 3: s.rect(0, 18, 16, 2, p.m); s.rect(0, 18, 16, 1, p.n); s.rect(0, 20, 16, 1, p.l)
        if t == 4: s.rect(7, 16, 1, 7, dark); s.rect(1, 17, 5, 1, p.g); s.rect(9, 17, 6, 1, p.g); s.rect(10, 16, 2, 5, p.l); s.rect(12, 16, 1, 3, p.m)
        if t == 5: s.rect(0, 17, 16, 1, p.u); [s.box(x, 19, 6, 4, p.f, p.g, p.e) for x in (1, 9)]
        if t == 6: s.rect(0, 16, 16, 1, p.a); s.rect(0, 17, 16, 3, p.u); s.rect(0, 17, 16, 1, p.v); s.rect(0, 20, 16, 1, p.a); s.rect(0, 21, 16, 2, p.u); [s.rect(x, 15, 2, h, p.l) for x, h in ((2, 4), (9, 3), (13, 5))]
        if t == 7: s.rect(0, 18, 16, 2, p.m); s.rect(0, 18, 16, 1, p.n); s.rect(6, 21, 4, 2, p.g)
        if t == 8: s.rect(0, 17, 16, 1, p.g); s.rect(2, 19, 2, 3, p.u); s.rect(6, 19, 4, 1, p.g); s.rect(6, 21, 4, 1, p.g); s.rect(12, 19, 2, 3, p.u)
    # black outline and cut corners
    b = "#000000"; end = 24 if not S else 16
    if not N: s.rect(0, 0, 16, 1, b)
    if not O: s.rect(0, 0, 1, 24, b)
    if not E: s.rect(15, 0, 1, 24, b)
    if not S: s.rect(0, 23, 16, 1, b)
    if S: [s.px(x, y, top) for x in range(0 if O else 1, 16 if E else 15) for y in range(16, 24)]
    def cut(x, y, i, j):
        for a, c in ((0, 0), (1, 0), (0, 1)): s.p[x + a * i, y + c * j] = (0, 0, 0, 0)
        s.px(x + i, y + j, b); s.px(x + 2 * i, y, b); s.px(x, y + 2 * j, b)
    if not N and not O: cut(0, 0, 1, 1)
    if not N and not E: cut(15, 0, -1, 1)
    if not S and not O: cut(0, 23, 1, -1)
    if not S and not E: cut(15, 23, -1, -1)
    if t == 6 and not N:  # hedges have a ragged top
        for x in (3, 7, 12): s.px(x, 0, p.m); s.px(x + 1, 0, p.l)
    return s


########################################################### what lies on the floor
def strip(t, f):
    """64x24 band that runs through the whole room, wall to wall. Turned 90 degrees for north-south."""
    p, s = P[t], new(64, 24)
    if t == 1:  # rails on sleepers
        for x in range(0, 64, 16): s.rect(x + 4, 2, 8, 20, p.a); s.rect(x + 4, 2, 8, 1, p.d); s.rect(x + 5, 3, 6, 18, p.f); s.px(x + 7, 5, p.t); s.px(x + 7, 18, p.t)
        for y in (6, 15): s.rect(0, y, 64, 3, p.t); s.rect(0, y, 64, 1, p.u); s.rect(0, y + 3, 64, 1, p.a)
    elif t == 2:  # coolant pipe under glass, light running along it
        s.rect(0, 4, 64, 16, p.a); s.rect(0, 4, 64, 1, p.t); s.rect(0, 19, 64, 1, p.d); s.rect(0, 8, 64, 8, p.x); s.rect(0, 8, 64, 1, p.l); s.rect(0, 15, 64, 1, p.a)
        for x in range(0, 64, 32): X = (x + f * 8) % 64; s.rect(X, 11, 10, 2, p.l); s.rect(X + 10, 11, 4, 2, p.m)
        for x in range(0, 64, 16): s.rect(x, 5, 2, 14, p.t); s.rect(x, 5, 1, 14, p.d)
    elif t == 3:  # the middle of the road
        r = random.Random(4)
        for x in range(64):
            for y in (9, 10, 13, 14):
                if r.random() > .16: s.px(x, y, p.t if r.random() < .25 else "#8a7434")
    elif t == 4:  # gutter with a slow green stream
        s.rect(0, 1, 64, 22, p.d); s.rect(0, 1, 64, 1, p.g); s.rect(0, 22, 64, 1, p.a); s.rect(0, 4, 64, 16, p.k); s.rect(0, 7, 64, 13, p.z); [s.rect(x, 1, 1, 3, p.a) for x in range(0, 64, 8)]; [s.rect(x + 4, 20, 1, 3, p.a) for x in range(0, 64, 8)]
        for x in range(64):
            for y in range(8, 19):
                if (x + f * 8 + 5 * math.sin(y * 1.3)) % 32 < 7 and y % 3 == 0: s.px(x, y, p.l if y % 2 else p.g)
        for x, y in ((6, 10), (29, 16), (50, 12)): X = (x - f * 8) % 62; s.rect(X, y, 2, 1, p.i)
    elif t == 5:  # runner with gold edges
        s.rect(0, 0, 64, 24, p.f); s.rect(0, 1, 64, 1, p.t); s.rect(0, 22, 64, 1, p.t); s.rect(0, 3, 64, 1, p.u); s.rect(0, 20, 64, 1, p.u)
        for x in range(0, 64, 16): [s.px(x + 8 + a, 12 + b, p.g if abs(a) + abs(b) == 6 else p.t) for a in range(-6, 7) for b in range(-6, 7) if abs(a) + abs(b) in (2, 6)]; s.px(x, 12, p.u)
    elif t == 6:  # stepping stones, worn into the grass
        blob(s, 32, 12, 60, 9, p.a, 2, .1)
        for i, (x, y, a, b) in enumerate(((8, 11, 7, 6), (24, 13, 7, 6), (40, 11, 8, 6), (56, 13, 6, 6))): blob(s, x, y + 1, a, b, p.k, i, .2); blob(s, x, y, a, b, p.f, i, .2); blob(s, x - 1, y - 1, a - 2, b - 2, p.d, i, .2); s.rect(x - 3, y - 3, 4, 1, p.g)
    elif t == 7:  # walkway: arrows of light
        s.rect(0, 2, 64, 20, p.a); s.rect(0, 2, 64, 1, p.d); s.rect(0, 21, 64, 1, p.d); s.rect(0, 4, 64, 1, p.l); s.rect(0, 19, 64, 1, p.l)
        for i in range(4):
            c = p.m if i == f else p.l if i == (f - 1) % 4 else p.c
            for k in range(5): s.rect(i * 16 + 4 + k, 7 + k, 3, 1, c); s.rect(i * 16 + 4 + k, 16 - k, 3, 1, c)
    elif t == 8:  # buried frieze, the sand has most of it
        s.rect(0, 3, 64, 18, p.d); s.rect(0, 3, 64, 1, p.g); s.rect(0, 20, 64, 1, p.a); s.rect(0, 5, 64, 1, p.t); s.rect(0, 18, 64, 1, p.t)
        for x in range(0, 64, 32):
            s.box(x + 1, 7, 14, 10, p.c, p.g, p.a); ring(s, x + 7.5, 11.5, 3.4, 3.4, p.t); s.px(x + 7, 11, p.x); s.box(x + 17, 7, 14, 10, p.c, p.g, p.a); s.line(x + 20, 14, x + 24, 9, p.x); s.line(x + 24, 9, x + 28, 14, p.x)
        for i, (x, y, a) in enumerate(((10, 3, 12), (38, 22, 14), (58, 5, 8), (22, 21, 7))): blob(s, x, y, a, 5, p.b, i, .3)
    return s


def big(t):
    """Top left quarter (64x48) of the piece in the middle of a room; mirrored for the rest."""
    p, s, X, Y = P[t], new(64, 48), 63.5, 47.5
    def el(rx, c, w=0): (ring(s, X, Y, rx, rx * .75, c, w) if w else s.oval(X, Y, rx, rx * .75, c))
    if t == 1:  # a grate over the melt
        el(58, p.a); el(56, p.t); el(54, p.k); el(52, p.d); el(46, p.k)
        for y in range(48):
            for x in range(64):
                d = math.hypot(x - X, (y - Y) / .75)
                if d < 44 and (y % 6 < 2 or x % 16 < 2): s.px(x, y, p.t if y % 6 != 0 else p.u)
                elif d < 44: s.px(x, y, p.x if y % 6 > 3 and d < 36 else p.f if d < 40 else p.k)
        el(12, p.k); el(11, p.t); el(9, p.u, 1); el(5, p.k)
        for a in (.35, .8, 1.25): s.rect(X - math.cos(a) * 50, Y - math.sin(a) * 37, 2, 2, p.u)
    elif t == 2:  # snowflake cut into the tiles
        el(56, p.a); el(54, p.x); el(50, p.a, 1); el(48, p.b); el(46, p.l, 1)
        for a in (0, TAU / 6, ):
            for q in range(6, 42):
                x, y = X - math.cos(a) * q, Y - math.sin(a) * q * .75; s.rect(x, y, 2, 2 if a == 0 else 1, p.l)
                if q in (16, 26, 36): [s.line(x, y, x - math.cos(a + b) * 8, y - math.sin(a + b) * 6, p.l) for b in (-1, 1)]
        el(6, p.l); el(3, p.m)
    elif t == 3:  # faded paint: a star in a ring
        r = random.Random(1); el(56, p.g, 3); el(50, p.t, 1)
        for y in range(48):
            for x in range(64):
                a, d = math.atan2((Y - y) / .75, X - x), math.hypot(X - x, (Y - y) / .75); q = abs((a % (TAU / 8)) - TAU / 16) / (TAU / 16)
                if d < 18 + 26 * q ** 1.6 and d > 9: s.px(x, y, p.x)
        for y in range(48):
            for x in range(64):
                if s.p[x, y][3] and r.random() < .3: s.im.putpixel((x, y), (0, 0, 0, 0))
    elif t == 4:  # round basin
        el(58, p.a); el(57, p.d); el(56, p.g, 1); el(50, p.k); el(44, p.z); el(36, p.g, 1); el(24, p.g, 1); el(43, p.l, 1)
        for a in [k * .26 + .1 for k in range(6)]: s.line(X - math.cos(a) * 51, Y - math.sin(a) * 38, X - math.cos(a) * 56, Y - math.sin(a) * 42, p.a)
        el(12, p.k); el(11, p.d); [s.rect(x, 40, 1, 8, p.k) for x in (54, 57, 60, 63)]
    elif t == 5:  # medallion rug
        s.rect(2, 2, 62, 46, p.t); s.rect(3, 3, 61, 45, p.u); s.rect(5, 5, 59, 43, p.f); s.rect(8, 8, 56, 40, p.x); s.rect(9, 9, 55, 39, p.f)
        for k in range(0, 60, 8): s.rect(8 + k, 6, 3, 1, p.u); s.rect(6, 8 + k, 1, 3, p.u)
        for k in range(16): s.rect(10, 10 + k, 16 - k, 1, p.x)
        ring(s, 10, 10, 10, 10, p.u, 1); el(40, p.t); el(38.5, p.x); el(35, p.u, 1); el(32, p.g); el(20, p.t); el(18.5, p.f)
        for k in range(1, 7):
            a = k * TAU / 24; s.line(X - math.cos(a) * 20, Y - math.sin(a) * 15, X - math.cos(a) * 32, Y - math.sin(a) * 24, p.f)
        for y in range(48): [s.px(x, y, p.u) for x in range(64) if abs(x - X) + abs(y - Y) * 1.3 < 12 and abs(x - X) + abs(y - Y) * 1.3 > 9]
    elif t == 6:  # ring of flowers around old stone
        el(57, p.a); el(55, p.l)
        for k in range(30): a, q = k * TAU / 4 / 29, 50 + (k * 7) % 5; s.rect(X - math.cos(a) * q, Y - math.sin(a) * q * .75, 3, 2, p.m if k % 2 else p.d)
        for k in range(5): a = k * .34 + .1; x, y = X - math.cos(a) * 51, Y - math.sin(a) * 38; [s.px(x + i, y + j, p.x) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))]; s.px(x, y, p.z)
        el(46, p.k); el(45, p.f); el(44, p.g, 1); el(34, p.a, 1); el(33, p.d); el(20, p.a, 1); el(19, p.f)
        for k in range(5): a = k * .37 + .06; s.line(X - math.cos(a) * 20, Y - math.sin(a) * 15, X - math.cos(a) * 45, Y - math.sin(a) * 33, p.a)
        for a in (.4, 1.17):  # a flower laid in stone
            x, y = X - math.cos(a) * 11, Y - math.sin(a) * 8.4; s.oval(x, y, 5, 3.6, p.a); s.oval(x, y, 4, 2.7, p.x)
        el(6, p.a); el(4.5, p.z)
    elif t == 7:  # a window in the floor
        el(58, p.t); el(57, p.u, 1); el(54, p.k); el(52, p.a); el(52, p.l, 1)
        for x, y, c in ((40, 20, p.m), (52, 12, p.n), (30, 34, p.n), (56, 30, p.l), (24, 42, p.m), (46, 38, p.l), (34, 26, p.l), (60, 22, p.m)): s.px(x, y, c)
        for a in (.3, .78, 1.27): s.rect(X - math.cos(a) * 55 - 1, Y - math.sin(a) * 41 - 1, 3, 2, p.m)
        s.rect(0, 47, 14, 1, p.m); s.rect(63, 0, 1, 9, p.m); s.rect(62, 9, 2, 39, p.t); s.rect(10, 46, 54, 2, p.t); s.rect(10, 46, 54, 1, p.d)
    elif t == 8:  # sun mosaic
        el(58, p.a); el(56, p.t); el(53, p.d); el(52, p.a, 1)
        for y in range(48):
            for x in range(64):
                a, d = math.atan2((Y - y) / .75, X - x), math.hypot(X - x, (Y - y) / .75); q = abs((a % (TAU / 12)) - TAU / 24) / (TAU / 24)
                if 23 < d < 26 + 22 * (1 - q): s.px(x, y, p.x if (x + y) % 4 else p.t)
        el(22, p.a); el(20, p.x); el(17, p.t); el(13, p.x); el(11, p.y, 1)
        s.oval(56, 47, 3, 2, p.k); r = random.Random(3)
        for _ in range(140): x, y = r.randrange(64), r.randrange(48); (s.px(x, y, p.b) if s.p[x, y][3] else 0)
        blob(s, 14, 30, 13, 7, p.b, 3, .4); blob(s, 48, 5, 12, 4, p.b, 5, .4)
    return s


def patch(t, n):
    """48x32, three per zone."""
    p, s = P[t], new(48, 32)
    if t == 1:
        if n == 0: blob(s, 24, 16, 20, 11, p.a, 3, .3); blob(s, 21, 15, 11, 6, p.k, 4, .3); blob(s, 17, 13, 4, 2, p.t, 5)
        if n == 1: s.box(4, 4, 40, 24, p.d, p.t, p.a); [s.rect(8 + k * 6, 8, 3, 16, p.k) for k in range(6)]; [s.rect(8 + k * 6, 20, 3, 4, p.x) for k in range(6)]; [s.rect(8 + k * 6, 22, 3, 2, p.l) for k in range(1, 5)]
        if n == 2: [[s.px(x, y, p.y if (x + y) % 12 < 6 else p.k) for x in range(4, 44)] for y in (5, 6, 7, 24, 25, 26)]; dots(s, 2, 60, (p.b, p.c), 4, 5, 40, 22); [[s.im.putpixel((x, y), (0, 0, 0, 0)) for x in range(4, 44)] for y in range(8, 24)]
    elif t == 2:
        if n < 2: blob(s, 24, 16, 20, 11, p.d, 2 + n, .35); blob(s, 23, 15, 17, 9, p.t, 2 + n, .35); s.line(12, 17, 22, 9, p.u); s.line(16, 18, 24, 11, p.d); s.line(28, 21, 36, 13, p.u); [s.px(x, y, p.v) for x, y in ((12, 12), (30, 9), (35, 19))]
        else: [s.rect(4, y, 40, 2, p.x) for y in (6, 24)]; [s.line(x, 22, x + 8, 9, p.x, 2) for x in range(6, 40, 8)]
    elif t == 3:
        if n < 2:
            blob(s, 24, 16, 21, 11, p.a, 7 + n, .3); blob(s, 24, 16, 19, 9, p.e, 7 + n, .3); c = p.l if n == 0 else p.x
            for y in range(9, 24, 3):
                w = 9 - abs(y - 15); s.rect(23 - w + y % 2 * 2, y, w * 2, 1, c)
            s.rect(18, 13, 9, 1, p.m if n == 0 else p.y); s.px(35, 11, p.v)
        else: [s.rect(4 + k * 9, 3, 5, 26, p.d) for k in range(5)]; dots(s, 5, 170, (p.b, p.a))
    elif t == 4:
        if n < 2: blob(s, 24, 17, 21, 11, p.a, 11 + n, .35); blob(s, 24, 16, 19, 9.6, p.z, 11 + n, .35); s.line(13, 14, 20, 12, p.h); s.line(15, 17, 19, 16, p.g); [ring(s, x, y, 2.4, 2, p.g) for x, y in ((33, 18), (27, 21))]; s.px(24, 11, p.i)
        else: s.box(6, 3, 36, 26, p.t, p.u, p.k); s.rect(9, 6, 30, 20, p.k); s.rect(9, 18, 30, 8, p.z); [s.rect(9 + k * 5, 6, 2, 20, p.t) for k in range(1, 6)]; s.rect(9, 15, 30, 2, p.t); s.rect(9, 15, 30, 1, p.u)
    elif t == 5:
        if n == 0: blob(s, 24, 16, 19, 10, p.a, 3, .4); blob(s, 27, 17, 11, 5, p.c, 5, .4)
        if n == 1: s.oval(23.5, 15.5, 20, 13, p.t); s.oval(23.5, 15.5, 18.6, 11.8, p.f); ring(s, 23.5, 15.5, 15, 9, p.t); s.grid(19, 11, ["...XX...", "..XXXX..", ".XXXXXX.", "XXXXXXXX", "XXXXXXXX", "XX.XX.XX", "...XX...", "..XXXX.."], {"X": p.u})
        if n == 2: [(s.rect(x, y, 5, 7, p.k), s.rect(x, y, 4, 6, p.z), s.px(x + 1, y + 2, c)) for x, y, c in ((8, 8, p.g), (15, 14, p.k), (30, 9, p.g), (24, 19, p.k))]; [(s.oval(x, y, 2.4, 2, p.k), s.oval(x, y - 1, 2.2, 1.6, c)) for x, y, c in ((22, 9, p.g), (36, 18, p.y), (12, 22, p.u), (39, 11, p.g))]
    elif t == 6:
        r = random.Random(n); blob(s, 24, 18, 20, 10, p.a, n + 2, .35); blob(s, 24, 17, 18, 8.5, p.c, n + 2, .35)
        for _ in range(30):
            a, q = r.uniform(0, TAU), r.random() ** .5; x, y, h = 24 + math.cos(a) * 17 * q, 19 + math.sin(a) * 8 * q, r.randint(3, 6); s.rect(x, y - h, 1, h, p.l); s.px(x, y - h, p.m); s.px(x + 1, y - h + 1, p.l)
        if n: [([s.px(x + i, y + j, p.x if n == 1 else p.h) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))], s.px(x, y, p.z)) for x, y in ((12, 14), (24, 20), (34, 12), (29, 9))]
    elif t == 7:
        if n == 0: s.box(3, 3, 42, 26, p.c, p.d, p.a); s.box(8, 7, 32, 18, p.a, p.k, p.d); [s.rect(11 + k * 7, 10, 5, 12, p.t) for k in range(4)]; [s.rect(12 + k * 7, 11 + k * 2, 3, 1, p.m) for k in range(4)]
        if n == 1: s.oval(23.5, 15.5, 21, 13.5, p.t); s.oval(23.5, 15.5, 19, 12, p.k); s.oval(23.5, 15.5, 18, 11, p.a); s.oval(29, 19, 6, 5, p.x, lambda x, y: ((x - 23.5) / 17) ** 2 + ((y - 15.5) / 10) ** 2 < 1); s.oval(28, 18, 3, 2, p.y); [s.px(x, y, c) for x, y, c in ((12, 12, W), (18, 8, p.m), (15, 19, p.n), (24, 10, p.n), (20, 21, p.l), (33, 10, p.m))]
        if n == 2: s.rect(2, 13, 44, 6, p.a); s.rect(2, 13, 44, 1, p.d); [s.rect(4 + k * 8, 15, 5, 2, p.y if k % 2 else p.l) for k in range(5)]
    elif t == 8:
        if n < 2:  # a drift: lit crest, shaded lee
            blob(s, 24, 18, 21, 10, p.a, 5 + n, .25); blob(s, 24, 16, 21, 9.4, p.c, 5 + n, .25); blob(s, 22, 14, 15, 5, p.d, 5 + n, .25)
            for x in range(8, 38): y = 14 + 2 * math.sin(x * .3 + n); s.px(x, y, p.g)
        else: s.box(5, 4, 38, 24, p.d, p.g, p.a); s.line(24, 4, 20, 13, p.a); s.line(20, 13, 30, 19, p.a); s.line(20, 13, 8, 17, p.a); s.line(30, 19, 28, 27, p.a); s.oval(33, 11, 5, 3.4, p.a); s.oval(33, 11, 2, 2, p.t); blob(s, 8, 27, 14, 6, p.b, 3, .3); blob(s, 41, 25, 9, 6, p.b, 4, .3)
    return s


def litter(t, n):
    """Bits of floor rubbish, 14x10, darker than anything you can pick up."""
    p, s = P[t], new(14, 10)
    A = {
        1: (lambda: (ring(s, 6, 5, 3.4, 3, p.t), s.px(6, 1, p.t), s.px(2, 5, p.t), s.px(10, 5, p.t)), lambda: [s.oval(x, y, 2, 1.6, p.k) for x, y in ((3, 6), (7, 4), (10, 7))], lambda: (s.line(2, 7, 9, 3, p.t), s.rect(9, 2, 3, 2, p.t))),
        2: (lambda: [s.line(x, 8, x + 2, y, p.u) for x, y in ((3, 3), (6, 1), (9, 4))], lambda: (blob(s, 6, 6, 5, 2.4, p.u, 1), blob(s, 5, 5, 3, 1, p.v, 1)), lambda: (s.line(1, 3, 6, 6, p.t), s.line(6, 6, 11, 5, p.t), s.rect(10, 3, 3, 4, p.t))),
        3: (lambda: (s.rect(3, 3, 7, 4, p.t), s.rect(3, 3, 2, 4, p.u), s.rect(6, 3, 2, 4, p.l)), lambda: (s.rect(2, 2, 7, 6, p.t), s.rect(3, 3, 5, 1, p.u), s.rect(3, 5, 3, 1, p.u)), lambda: (s.rect(2, 5, 6, 2, p.x), s.rect(8, 5, 3, 1, p.x))),
        4: (lambda: (s.line(2, 5, 10, 5, p.u), [s.line(x, 3, x, 7, p.u) for x in (4, 6, 8)], s.rect(10, 4, 2, 3, p.u)), lambda: (s.rect(4, 5, 2, 3, p.u), s.oval(4.5, 4, 3, 1.8, p.x), s.rect(9, 6, 1, 2, p.u), s.oval(9, 5, 1.8, 1.2, p.x)), lambda: (s.rect(2, 4, 7, 3, p.g), s.rect(9, 5, 3, 1, p.g))),
        5: (lambda: (s.rect(3, 2, 5, 7, p.t), s.rect(3, 2, 4, 6, "#a89e94")), lambda: [(s.oval(x, y, 2.4, 1.8, p.f), s.px(x, y, p.t)) for x, y in ((3, 5), (9, 6), (7, 3))], lambda: (s.rect(4, 3, 5, 5, p.f), s.px(5, 4, p.t), s.px(7, 6, p.t))),
        6: (lambda: (s.line(2, 7, 9, 3, p.l), s.line(4, 7, 9, 4, p.l), s.px(5, 5, p.m)), lambda: [s.px(x, y, p.x) for x, y in ((3, 4), (4, 3), (7, 7), (8, 6), (11, 4))], lambda: (s.oval(5, 6, 3, 2, p.f), s.oval(10, 7, 2, 1.4, p.f), s.rect(4, 5, 2, 1, p.g))),
        7: (lambda: (s.rect(3, 3, 5, 4, p.t), s.rect(4, 4, 3, 2, p.c)), lambda: (s.line(1, 6, 5, 3, p.t), s.line(5, 3, 9, 7, p.t), s.px(10, 7, p.l)), lambda: [s.rect(x, y, 2, 1, p.t) for x, y in ((2, 3), (6, 6), (9, 4))]),
        8: (lambda: (s.oval(5, 4, 3.4, 3, "#a8987c"), s.rect(4, 7, 3, 2, "#a8987c"), s.px(4, 4, p.k), s.px(6, 4, p.k)), lambda: (s.line(2, 7, 10, 3, "#a8987c"), s.rect(9, 2, 3, 2, "#a8987c"), s.rect(1, 6, 2, 3, "#a8987c")), lambda: (s.rect(3, 4, 5, 4, p.g), s.rect(3, 4, 5, 1, p.t), s.rect(9, 6, 3, 2, p.g))),
    }
    A[t][n](); return s


########################################################### the wall comes alive
def prop_a(t, f):
    """48x40, the zone's big wall piece, four frames. Bottom sits on the floor line."""
    p, s = P[t], new(48, 40)
    if t == 1:  # furnace
        s.box(3, 6, 42, 34, p.g, p.i, p.f); s.rect(3, 6, 42, 4, p.t); s.rect(3, 6, 42, 1, p.v); [s.px(x, 8, p.v) for x in range(6, 45, 6)]; s.box(18, 0, 12, 6, p.t, p.u, p.k)
        for y in range(13, 38, 5): s.rect(4, y, 40, 1, p.f)
        s.oval(23.5, 24, 14, 12, p.t, lambda x, y: y < 38); s.rect(10, 24, 28, 14, p.t); s.oval(23.5, 24, 12, 10, p.k, lambda x, y: y < 38); s.rect(12, 24, 24, 14, p.k); s.rect(13, 34, 22, 4, p.l)
        for k, h in ((-7, 11), (6, 12), (0, 17)): flame(s, 23 + k, 36, h, (f + k) % 4, p, 5)
        s.rect(11, 36, 26, 2, p.t); [s.rect(x, 33, 2, 4, p.u) for x in (13, 19, 26, 33)]
    elif t == 2:  # cryo tank with a guest
        s.box(7, 2, 34, 38, p.t, p.u, p.k); s.box(11, 5, 26, 29, p.e, p.k, p.u); s.rect(12, 6, 24, 27, p.x); s.rect(12, 6, 5, 27, p.l)
        s.oval(24, 14, 4.4, 4.6, p.a); s.rect(19, 18, 11, 13, p.a); s.rect(17, 19, 2, 9, p.a); s.rect(30, 19, 2, 9, p.a); s.px(22, 14, p.m); s.px(26, 14, p.m)
        for k in range(7): y = 31 - (k * 9 + f * 3 + k * k) % 25; s.rect(14 + (k * 5) % 20, y, 1 + k % 2, 1 + k % 2, p.n)
        s.line(31, 7, 34, 14, p.n); s.rect(11, 35, 26, 3, p.k); [s.rect(13 + k * 4, 36, 2, 1, p.m if (k + f) % 4 else p.z) for k in range(6)]
        for x in range(8, 40): h = 2 + int(2.5 * abs(math.sin(x * .8))); s.rect(x, 1, 1, h, p.v)
    elif t == 3:  # club front with a flickering sign
        on = f != 2; c, d = (p.m, p.n) if on else (p.l, p.l)
        s.box(2, 4, 44, 36, p.e, p.t, p.k); s.rect(4, 14, 40, 12, p.k); s.box(15, 28, 18, 12, p.f, p.h, p.k); s.rect(17, 30, 14, 10, p.x if f != 1 else p.e); s.rect(23, 28, 2, 12, p.h); s.rect(17, 30, 14, 1, p.y); [s.rect(x, 6, 6, 5, p.z if x != 20 or f % 2 else p.x) for x in (6, 13, 20, 29, 36)]
        for i, g in enumerate((["XXXX", "X...", "XXX.", "X...", "XXXX"], [".XX.", "X..X", "XXXX", "X..X", "X..X"], ["XXXX", ".XX.", ".XX.", ".XX.", ".XX."])):
            q = c if not (f == 1 and i == 1) else p.l
            for j, row in enumerate(g): [s.rect(8 + i * 11 + a * 2, 15 + j * 2, 2, 2, q) for a, ch in enumerate(row) if ch == "X"]; [s.px(8 + i * 11 + a * 2, 15 + j * 2, d if q == c else q) for a, ch in enumerate(row) if ch == "X"]
        for x in (5, 36): s.box(x, 28, 8, 9, p.k, p.t, p.t); s.rect(x + 1, 29, 6, 7, p.z if (x + f) % 7 else p.y); s.rect(x + 3, 29, 1, 7, p.k)
        s.rect(4, 26, 40, 1, p.y if f % 2 else p.x)
    elif t == 4:  # outflow
        s.oval(23.5, 20, 17, 17, p.k); s.oval(23.5, 20, 16, 16, p.g); s.oval(22.5, 19, 14.6, 14.6, p.h); s.oval(23.5, 20, 13, 13, p.k); s.oval(23.5, 20, 11, 11, p.e)
        for a in range(8): s.rect(23 + math.cos(a * .785 + .4) * 14.6, 20 + math.sin(a * .785 + .4) * 14.6, 2, 2, p.i)
        s.rect(15, 22, 17, 18, p.l)
        for x in range(15, 32):
            for y in range(22, 40):
                v = (y - f * 4.5 + 4 * math.sin(x * 1.7)) % 18
                if v < 5 and x % 4 < 2: s.px(x, y, p.m)
                if v < 1.5 and x % 4 == 0: s.px(x, y, p.n)
        s.rect(15, 22, 17, 1, p.m); s.oval(23.5, 38, 14, 2, p.l); [s.rect(12 + (k * 7 + f * 3) % 24, 37 + k % 2, 3, 1, p.n) for k in range(4)]; [s.rect(x, 9, 2, 13, p.t) for x in (17, 23, 29)]
    elif t == 5:  # two slot machines
        for i, x in enumerate((2, 25)):
            s.box(x, 5, 21, 35, p.g, p.i, p.f); s.rect(x + 2, 2, 17, 4, p.u); s.rect(x + 2, 2, 17, 1, p.v); [s.px(x + 3 + k * 3, 3, p.n if (k + f + i) % 2 else p.l) for k in range(6)]
            s.rect(x + 3, 8, 15, 5, p.k); s.rect(x + 4, 9, 13, 3, p.m if (f // 2 + i) % 2 else p.l); s.box(x + 2, 15, 17, 11, p.t, p.v, p.k)
            for k in range(3):
                X = x + 4 + k * 5; s.rect(X, 17, 4, 7, p.z); v = (f + k * 2 + i) % 4 if i == 0 or f < 3 else k
                [s.rect(X + 1, 17 + (v * 2 + j * 4) % 7, 2, 2, (p.g, p.y, p.k)[(j + k) % 3]) for j in range(2)]
            s.rect(x + 3, 28, 15, 3, p.f); s.rect(x + 5, 29, 3, 1, p.m); s.rect(x + 11, 29, 3, 1, p.n); s.box(x + 4, 33, 13, 5, p.k, p.t, p.u); s.rect(x + 6, 36, 6, 1, p.u)
    elif t == 6:  # broken pane, vines swaying out of it
        s.box(4, 6, 40, 28, p.f, p.i, p.h); s.rect(6, 8, 36, 24, p.g); blob(s, 24, 18, 15, 10, p.h, 3, .3); blob(s, 24, 17, 8, 6, p.i, 4, .3); s.rect(23, 8, 2, 24, p.i); [s.line(23, 19, a, b, p.k) for a, b in ((12, 10), (34, 13), (15, 28), (33, 27))]
        for i, (x, h) in enumerate(((7, 28), (14, 20), (21, 13), (30, 18), (37, 30), (42, 22))):
            for k in range(h):
                X = x + round(math.sin(k * .35 + i) + math.sin(f * TAU / 4 + i) * k / 14); s.rect(X, 4 + k, 2, 1, p.l)
                if k % 4 == 1: s.rect(X + (2 if k % 8 == 1 else -2), 4 + k, 2, 2, p.m)
            X = x + round(math.sin(h * .35 + i) + math.sin(f * TAU / 4 + i) * h / 14)
            if i % 2 == 0: s.oval(X, 5 + h, 2.4, 2.2, p.y); s.px(X, 5 + h, p.z)
            else: s.px(X, 5 + h, p.n)
        for k in range(12): s.oval(2 + k * 4, 5 + k % 3, 3, 2.4, p.l); s.rect(1 + k * 4, 3 + k % 3, 3, 1, p.m)
    elif t == 7:  # the view
        s.box(0, 3, 48, 32, p.t, p.i, p.k); s.box(3, 6, 42, 26, p.k, p.k, p.u); s.rect(4, 7, 40, 24, p.e)
        inside = lambda x, y: 4 <= x < 44 and 7 <= y < 31
        for k in range(16): x = 4 + (k * 17 + f * (1 + k % 2)) % 40; s.px(x, 7 + (k * 7) % 24, (W, p.m, p.l)[k % 3])
        s.oval(31, 27, 14, 13, p.x, inside); s.oval(29, 24, 10, 9, p.y, lambda x, y: inside(x, y) and (y + (x // 5)) % 5 < 2); s.oval(38, 32, 14, 13, p.e, lambda x, y: inside(x, y) and (x - 31) ** 2 + (y - 27) ** 2 * 1.16 < 196 and (x + y) % 2 == 0)
        for x in range(8, 44): y = 24 - (x - 8) * .36; (s.px(x, y, p.n) if inside(x, int(y)) and x % 3 else 0)
        s.rect(23, 7, 2, 24, p.t); s.rect(23, 7, 1, 24, p.u); s.line(6, 14, 11, 9, p.l); s.rect(2, 36, 44, 3, p.t); [s.rect(4 + k * 6, 37, 3, 1, (p.y, p.m, p.z)[(k + f) % 3]) for k in range(7)]
    elif t == 8:  # serpent stone between two torches
        s.box(11, 3, 26, 34, p.h, p.i, p.f); s.box(13, 6, 22, 24, p.g, p.f, p.i); s.oval(24, 12, 5, 4.6, p.y); s.oval(24, 12, 3, 2.8, p.n)
        for i in range(17): y = 27 - round(math.sin(i * .62) * 2.4) - i // 6; s.rect(15 + i, y, 2, 3, p.t); s.px(15 + i, y, p.u if i % 3 else p.v)
        s.rect(31, 18, 3, 4, p.t); s.px(32, 19, p.n); s.rect(13, 32, 22, 3, p.u); [s.rect(14 + k * 4, 32, 2, 3, p.y) for k in range(6)]
        for i, x in enumerate((5, 42)): s.rect(x - 1, 22, 3, 12, p.f); s.box(x - 4, 19, 9, 4, p.x, p.y, p.f); flame(s, x, 18, 13, (f + i * 2) % 4, p, 3)
    return s


def prop_b(t, f):
    """32x40, the smaller wall piece, four frames."""
    p, s = P[t], new(32, 40)
    if t == 1:  # gears and a dial
        def gear(cx, cy, r, a, c, d):
            for k in range(8): b = a + k * TAU / 8; s.rect(round(cx + math.cos(b) * r) - 1, round(cy + math.sin(b) * r) - 1, 3, 3, c)
            s.oval(cx, cy, r, r, p.k); s.oval(cx, cy, r - 1, r - 1, c); s.oval(cx, cy, r - 3, r - 3, d); s.oval(cx, cy, 1.6, 1.6, p.k)
        s.box(1, 12, 30, 24, p.z, p.t, p.k); gear(11, 23, 8, f * TAU / 32, p.u, p.t); gear(23, 29, 5, -f * TAU / 32 + .39, p.y, p.x)
        s.oval(24, 17, 4, 4, p.k); s.oval(24, 17, 3, 3, p.v); s.line(24, 17, 24 + (f % 3) - 1, 15, p.l)
    elif t == 2:  # screens
        s.box(2, 13, 28, 23, p.t, p.u, p.k); s.rect(4, 15, 24, 12, p.e); y = 0
        for x in range(23): v = 21 + round(4 * math.sin((x + f * 6) * TAU / 24) * (1 if x % 12 < 8 else .3)); s.rect(5 + x, v, 1, 2, p.m); s.px(5 + x, v - 1, p.l)
        [s.rect(4 + k * 5, 29, 3, 2, p.z if (k * 3 + f) % 5 == 0 else p.m if (k + f) % 2 else p.x) for k in range(5)]; s.rect(4, 33, 24, 1, p.k)
        for x in range(2, 30): s.rect(x, 12, 1, 1 + int(2 * abs(math.sin(x))), p.v)
    elif t == 3:  # an arrow of bulbs over a drinks machine
        s.box(6, 14, 20, 26, p.x, p.y, p.k); s.rect(8, 16, 11, 15, p.k); [s.rect(9 + k % 3 * 3, 18 + k // 3 * 5, 2, 3, (p.m, p.z, p.y, p.v)[k % 4]) for k in range(9)]; s.rect(21, 17, 3, 8, p.k); s.px(22, 19, p.m); s.rect(8, 33, 14, 4, p.k)
        for k, (x, y) in enumerate(((4, 5), (8, 5), (12, 5), (16, 5), (20, 5), (24, 5), (21, 2), (21, 8))): s.oval(x + 1, y + 1, 1.6, 1.6, p.n if (k + f) % 4 == 0 else p.m if (k + f) % 4 == 1 else p.l)
    elif t == 4:  # valve on a sweating pipe
        s.rect(0, 14, 32, 8, p.k); s.rect(0, 15, 32, 6, p.g); s.rect(0, 15, 32, 2, p.i); s.rect(0, 20, 32, 1, p.f); s.box(3, 13, 5, 10, p.h, p.i, p.f); s.box(24, 13, 5, 10, p.h, p.i, p.f)
        s.rect(14, 21, 4, 5, p.g); ring(s, 15.5, 26, 6.5, 6.5, p.k, 3); ring(s, 15.5, 26, 6, 6, p.x, 2); s.rect(10, 25, 12, 2, p.x); s.rect(15, 20, 2, 12, p.x); s.rect(14, 24, 4, 4, p.y)
        y = (0, 4, 9, 14)[f]; s.rect(26, 23, 2, 2 if f else 3, p.m); s.rect(26, 24 + y, 2, 3, p.m); s.px(26, 24 + y, p.n); s.oval(26, 38, 2 + f, 1, p.l)
    elif t == 5:  # curtain, painting and running lights
        for x in range(32): c = (p.g, p.h, p.g, p.f)[x // 2 % 4]; h = 38 if x < 7 or x > 24 else 17 + abs(x - 16) // 2; s.rect(x, 12, 1, h - 12, c)
        s.rect(0, 11, 32, 3, p.t); [s.oval(2 + k * 4, 12, 1.4, 1.4, p.n if (k + f) % 4 == 0 else p.m if (k + f) % 4 == 1 else p.l) for k in range(8)]
        s.box(9, 18, 14, 16, p.u, p.v, p.t); s.rect(11, 20, 10, 12, p.x); s.oval(15.5, 25, 3.4, 4, p.z); s.px(14, 24, p.k if f != 3 else p.g); s.px(17, 24, p.k if f != 3 else p.g); s.rect(14, 27, 4, 1, p.k); s.rect(12, 30, 8, 2, p.h); s.rect(0, 28, 7, 2, p.u); s.rect(25, 28, 7, 2, p.u)
    elif t == 6:  # hanging pots
        for i, (x, y) in enumerate(((8, 20), (23, 15))):
            X = x + round(math.sin(f * TAU / 4 + i * 2) * 1.2); s.line(x, 9, X - 4, y, p.t); s.line(x, 9, X + 4, y, p.t); s.box(X - 5, y, 11, 7, p.u, p.v, p.t)
            for k in range(-2, 3): h = 5 + (k * 3 + f) % 3 + (4 if abs(k) == 2 else 0); s.line(X + k * 2, y, X + k * 3, y + h if abs(k) == 2 else y - 5, p.m if k % 2 else p.l); s.px(X + k * 3, y - 5, p.y if abs(k) < 2 else p.m)
        s.rect(0, 8, 32, 2, p.t)
    elif t == 7:  # console
        s.box(1, 14, 30, 24, p.g, p.i, p.k); s.box(3, 16, 26, 12, p.e, p.k, p.u); ring(s, 10, 21.5, 5, 5, p.x); s.line(10, 21, 10 + round(math.cos(f * TAU / 4) * 4), 21 + round(math.sin(f * TAU / 4) * 4), p.y); s.px(12, 19, p.z)
        [s.rect(18, 18 + k * 2, 2 + (k * 3 + f * 2) % 8, 1, p.m if k % 2 else p.y) for k in range(4)]
        for k in range(12): s.rect(4 + k % 6 * 4, 31 + k // 6 * 3, 2, 2, (p.y, p.m, p.z, p.f)[(k * 5 + f * (k % 3)) % 4])
    elif t == 8:  # sand pouring from a carved mouth
        s.box(4, 12, 24, 26, p.h, p.i, p.f); s.rect(7, 15, 18, 3, p.f); [s.rect(x, 19, 5, 3, p.k) for x in (8, 19)]; s.px(10 + (f == 2), 20, p.n); s.px(21 + (f == 2), 20, p.n); s.rect(14, 19, 4, 5, p.g); s.box(9, 26, 14, 6, p.k, p.f, p.i); [s.rect(x, 26, 2, 2, p.i) for x in (10, 14, 19)]
        for x in range(12, 20):
            for y in range(28, 40): s.px(x, y, p.i if (x * 5 + y - f * 3) % 12 < 3 else p.y if (x + y - f * 3) % 6 < 3 else p.h)
        s.oval(15.5, 38, 9, 2, p.h); s.oval(15.5, 37, 6, 1.4, p.i)
    return s


def foot(t, f):
    """26x32, stands in the corners by the back wall. Two frames."""
    p, s = P[t], new(26, 32)
    if t == 1: blob(s, 12, 25, 11, 6, p.k, 2, .2); [s.oval(x, y, 3, 2.6, c) for x, y, c in ((6, 26, p.z), (12, 27, p.t), (18, 26, p.z), (9, 22, p.t), (15, 21, p.z), (12, 18, p.z))]; [s.rect(x, y, 2, 1, p.m if (k + f) % 2 else p.l) for k, (x, y) in enumerate(((8, 24), (14, 25), (12, 20), (18, 24)))]; s.line(20, 27, 23, 6, p.y, 2); s.rect(19, 3, 6, 5, p.u)
    elif t == 2: [(s.box(x, y, 8, 30 - y, c, d, p.a), s.rect(x + 2, y - 3, 4, 3, p.t), s.rect(x + 1, y + 5, 6, 2, p.v)) for x, y, c, d in ((3, 9, p.y, p.m), (15, 9, p.y, p.m), (9, 13, p.z, p.v))]; s.rect(8, 6 + f, 2, 1, p.v)
    elif t == 3: blob(s, 9, 24, 8, 7, p.k, 2, .2); blob(s, 9, 24, 7, 6, p.t, 2, .2); s.line(6, 21, 9, 19, p.u); s.rect(8, 15, 3, 3, p.t); blob(s, 18, 25, 7, 6, p.k, 3, .2); blob(s, 18, 25, 6, 5, p.f, 3, .2); s.line(15, 22, 18, 21, p.i); s.rect(17, 18, 3, 2, p.f); (s.px(22, 12, p.u), s.px(4, 10, p.u)) if f else (s.px(20, 9, p.u), s.px(6, 13, p.u))
    elif t == 4:
        for x, y, r, h in ((9, 14, 8, 15), (19, 20, 5, 9), (4, 23, 3.4, 6)): s.rect(x - 1, y, 4, h, p.v); s.rect(x + 1, y, 2, h, p.u); s.oval(x + .5, y, r, r * .6, p.k); s.oval(x + .5, y - 1, r - .6, r * .6, p.x); s.oval(x - 1, y - 2, r * .6, r * .3, p.y); [s.rect(x + a, y - 1 + a % 2, 2, 1, p.n if f else p.m) for a in (-4, 0, 4) if abs(a) < r - 1]
    elif t == 5:  # palm in a gold pot
        s.box(7, 21, 12, 9, p.u, p.v, p.t); s.rect(7, 24, 12, 1, p.t); s.rect(12, 12, 2, 9, p.t)
        for a in range(7): b = math.pi + a * math.pi / 6; [s.rect(12.5 + math.cos(b) * q + (f if q > 6 else 0) * (1 if a % 2 else 0), 12 + math.sin(b) * q * .8 + q * q * .055, 2, 2, p.y if a % 2 else p.x) for q in range(1, 13)]
    elif t == 6:
        for a in range(9): b = math.pi + a * math.pi / 8; [s.rect(12.5 + math.cos(b) * q + (f if q > 8 else 0), 28 + math.sin(b) * q * 1.4 + q * q * .07, 2, 1, p.m if a % 2 else p.l) for q in range(1, 14)]
        s.oval(7 + f, 9, 2.6, 2.6, p.y); s.px(7 + f, 9, p.z); s.line(7 + f, 12, 11, 26, p.l)
    elif t == 7: s.box(4, 12, 18, 17, p.h, p.i, p.g); s.box(6, 14, 14, 8, p.e, p.k, p.i); [s.rect(x, 17 if f else 16, 3, 2 if not f else 1, p.y) for x in (8, 14)]; s.rect(12, 5, 2, 7, p.t); s.oval(12.5, 4, 1.6, 1.6, p.z if f else p.l); s.rect(5, 28, 5, 3, p.t); s.rect(16, 28, 5, 3, p.t); s.rect(8, 25, 10, 1, p.m)
    elif t == 8: s.oval(9, 21, 7, 8, p.k); s.oval(9, 21, 6.4, 7.4, p.g); s.oval(7, 19, 3, 5, p.h); s.box(5, 10, 9, 4, p.h, p.i, p.f); s.rect(3, 20, 13, 2, p.t); s.rect(4, 23, 11, 1, p.y); s.oval(19, 25, 5, 5, p.k); s.oval(19, 25, 4.4, 4.4, p.x); s.rect(16, 19, 6, 2, p.y); s.rect(17, 20, 4, 1, p.k)
    return s.outline("#000000")


########################################################### cover with a shape of its own
def solo(t, n):
    """20x34, stands on one 16x16 tile (its bottom row is the front of the tile)."""
    p, s = P[t], new(20, 34)
    if t == 1:
        if n: s.box(3, 12, 14, 21, p.t, p.v, p.z); s.oval(9.5, 12, 7, 4, p.u); s.oval(9.5, 11, 5, 2.6, p.k); s.oval(9.5, 11.5, 4, 1.8, p.m); s.rect(3, 18, 14, 2, p.z); s.rect(3, 26, 14, 2, p.z); s.rect(7, 21, 6, 4, p.y); s.rect(9, 22, 2, 2, p.k)
        else: s.box(3, 22, 14, 11, p.g, p.i, p.f); s.rect(3, 27, 14, 1, p.f); s.rect(7, 16, 6, 7, p.t); s.box(2, 9, 16, 7, p.u, p.v, p.t); s.rect(0, 10, 3, 3, p.u); s.rect(5, 19, 10, 3, p.u); s.rect(8, 10, 6, 2, p.l); s.rect(9, 10, 4, 1, p.m)
    elif t == 2:
        if n: s.box(3, 8, 14, 25, p.t, p.u, p.a); s.box(5, 11, 10, 14, p.e, p.k, p.u); [s.rect(6, 12 + k * 3, 6, 1, (p.m, p.l, p.y)[k % 3]) for k in range(4)]; s.px(13, 12, p.z); s.px(13, 18, p.m); s.rect(5, 28, 10, 1, p.a); s.rect(5, 30, 10, 1, p.a); [s.rect(x, 7, 1, 2 + x % 3, p.v) for x in range(3, 17)]
        else: s.box(2, 11, 16, 22, p.l, p.n, p.x); s.rect(3, 12, 14, 7, p.m); s.rect(4, 13, 6, 2, p.n); s.line(4, 30, 8, 21, p.m); s.line(13, 29, 15, 23, p.m); s.oval(10, 25, 3, 3, p.x); s.rect(9, 27, 3, 4, p.x)
    elif t == 3:
        if n: s.box(3, 5, 14, 28, p.x, p.y, p.a); s.rect(5, 2, 10, 4, p.m); s.rect(5, 2, 10, 1, p.n); s.box(5, 9, 10, 8, p.k, p.k, p.y); s.rect(6, 11, 3, 2, p.m); s.rect(11, 13, 2, 2, p.z); s.box(4, 19, 12, 4, p.t, p.v, p.a); s.px(7, 20, p.m); s.px(12, 20, p.z); s.rect(6, 26, 8, 5, p.k)
        else: s.box(3, 27, 14, 6, p.t, p.u, p.a); s.oval(9.5, 16, 6.6, 11, p.l, lambda x, y: y < 28); [s.rect(3, y, 14, 3, p.v) for y in (14, 21)]; s.rect(5, 14, 3, 3, W); s.rect(7, 5, 5, 3, p.m)
    elif t == 4:
        if n: s.oval(9.5, 28, 8, 5, p.k); s.rect(6, 14, 8, 17, p.v); s.rect(11, 14, 3, 17, p.u); s.oval(9.5, 14, 9, 6.4, p.x); s.oval(8, 11.6, 6, 3, p.y); [s.oval(x, y, 1.6, 1.2, p.n) for x, y in ((5, 15), (11, 12), (14, 16))]; s.rect(3, 19, 13, 1, p.k)
        else: s.box(3, 14, 14, 19, p.g, p.i, p.f); s.box(1, 9, 18, 7, p.h, p.i, p.f); s.oval(9.5, 11, 6, 2.4, p.k); s.oval(9.5, 11.6, 4.6, 1.6, p.m); s.rect(12, 13, 4, 12, p.l); s.rect(13, 13, 1, 9, p.m); s.rect(4, 26, 12, 1, p.f)
    elif t == 5:
        if n: s.box(3, 27, 14, 6, p.t, p.v, p.f); s.box(5, 12, 10, 16, p.u, p.v, p.t); [s.rect(x, 14, 1, 13, p.t) for x in (8, 11)]; s.box(3, 8, 14, 5, p.u, p.v, p.t); s.ball(9.5, 4, 4, 4, p.h); s.rect(7, 2, 2, 1, W)
        else:
            s.box(2, 22, 16, 11, p.t, p.v, p.f)
            for i, (x, h) in enumerate(((6, 15), (13, 11))): [(s.rect(x - 4, 24 - k * 2, 8, 2, (p.h, p.z, p.y, p.u)[(k // 2 + i) % 4]), s.rect(x - 4, 25 - k * 2, 8, 1, p.k)) for k in range(h // 2 + 1)]; s.oval(x - .5, 23 - h // 2 * 2, 4, 1.8, p.z)
    elif t == 6:
        # not in clay pots: the flytraps live in those
        if n: s.box(2, 17, 16, 16, p.u, p.v, p.t); s.rect(2, 24, 16, 1, p.t); s.rect(9, 18, 1, 14, p.t); s.box(5, 9, 9, 8, p.h, p.i, p.g); s.line(13, 13, 17, 9, p.h, 2); s.rect(16, 8, 3, 3, p.i); s.rect(6, 5, 6, 4, p.g); s.rect(7, 7, 4, 2, p.a)
        else: s.box(4, 24, 12, 9, p.h, p.i, p.g); s.rect(2, 20, 16, 4, p.h); s.rect(2, 20, 16, 1, p.i); s.rect(2, 23, 16, 1, p.g); s.rect(6, 27, 8, 2, p.g); s.oval(9.5, 11, 8.4, 8.4, p.a); s.oval(9.5, 11, 7.6, 7.6, p.l); [s.rect(x, y, 3, 2, p.m) for x, y in ((5, 5), (10, 4), (3, 10), (12, 9), (8, 12), (6, 8))]; [s.px(x, y, p.n) for x, y in ((6, 5), (11, 4), (4, 10))]; [s.rect(x, y, 2, 2, p.y) for x, y in ((8, 7), (13, 13), (5, 14))]
    elif t == 7:
        if n: s.box(3, 24, 14, 9, p.g, p.i, p.f); s.rect(5, 27, 10, 2, p.y); s.oval(9.5, 23, 6, 2.4, p.y); s.rect(6, 7, 8, 15, p.x); s.oval(9.5, 11, 3, 3, p.y); [s.rect(6, y, 8, 1, p.y) for y in (8, 16, 20)]; s.rect(5, 5, 10, 2, p.h); s.rect(5, 5, 10, 1, p.i)
        else: s.box(2, 10, 16, 23, p.h, p.i, p.g); s.rect(2, 17, 16, 1, p.k); s.box(4, 20, 12, 10, p.g, p.f, p.i); s.rect(5, 22, 10, 2, p.z); s.rect(6, 26, 6, 1, p.f); s.rect(5, 12, 10, 3, p.g)
    elif t == 8:
        if n: s.oval(9.5, 23, 8, 9.6, p.g); s.oval(7.5, 20, 4, 6, p.h); s.box(5, 9, 10, 5, p.h, p.i, p.f); s.rect(6, 9, 8, 2, p.k); s.rect(2, 22, 16, 3, p.u); [s.rect(x, 22, 2, 3, p.y) for x in (4, 9, 14)]; s.rect(3, 27, 14, 1, p.f)
        else: s.box(1, 28, 18, 5, p.h, p.i, p.f); s.box(3, 9, 14, 20, p.h, p.i, p.f); [s.rect(x, 12, 1, 16, p.g) for x in (6, 9, 12, 14)]; s.rect(3, 9, 6, 3, p.i); s.rect(9, 7, 4, 4, p.h); s.rect(3, 17, 14, 2, p.u); s.rect(3, 17, 14, 1, p.v)
    return s.outline("#000000")


def block(t, f):
    """36x46, stands on 32x32. The landmark of a room, two frames."""
    p, s = P[t], new(36, 46)
    if t == 1:  # crucible full of melt
        s.box(3, 18, 30, 26, p.t, p.v, p.z); s.oval(17.5, 18, 15, 9, p.u); s.oval(17.5, 17, 13, 7.4, p.k); s.oval(17.5, 18, 12, 6.2, p.l); s.oval(17.5 + f, 18, 9, 4.2, p.m); s.oval(14 + f * 5, 17, 3.4, 1.6, p.n); s.rect(3, 28, 30, 3, p.z); s.rect(3, 40, 30, 4, p.z); [s.px(x, y, p.v) for x in range(5, 32, 5) for y in (29, 41)]
        s.box(12, 32, 12, 8, p.k, p.z, p.u); s.rect(13, 35, 10, 4, p.l); s.rect(14 + f * 2, 34, 4, 5, p.m); s.rect(27, 20, 3, 11, p.m); s.rect(28, 21, 1, 9, p.n)
    elif t == 2:  # chiller with a fan
        s.box(2, 6, 32, 38, p.h, p.i, p.g); s.rect(2, 30, 32, 14, p.f); s.rect(2, 30, 32, 1, p.k); s.oval(17.5, 18, 13, 10, p.g); s.oval(17.5, 18, 12, 9, p.e)
        for k in range(4):
            a = k * TAU / 4 + f * TAU / 8
            for q in range(2, 11): [s.px(17.5 + math.cos(a + d) * q, 18 + math.sin(a + d) * q * .75, p.u if d else p.v) for d in (0, .16, .32)]
        s.oval(17.5, 18, 2.4, 2, p.t); s.rect(5, 33, 12, 8, p.e); [s.rect(6, 34 + k * 2, (8, 5, 9)[k] - f * 2, 1, p.m) for k in range(3)]; [s.rect(20 + k * 4, 34, 2, 6, p.k) for k in range(3)]; s.rect(30, 33, 2, 2, p.z if f else p.k)
        for x in range(2, 34): s.rect(x, 5, 1, 1 + int(3 * abs(math.sin(x * .7))), p.v)
    elif t == 3:  # billboard cube
        s.box(2, 5, 32, 39, p.t, p.v, p.a); s.box(4, 7, 28, 18, p.f, p.u, p.a); s.oval(17.5, 15.5, 10, 7, p.k); s.oval(17.5, 15.5, 7, 4.6, p.l); s.rect(16, 11, 4, 9, p.m); s.rect(2, 26, 32, 18, p.a); s.box(3, 27, 30, 13, p.k, p.x, p.x)
        glyph = ["..X..", ".XXX.", "XXXXX", "..X..", "..X.."] if f else ["..X..", "..X..", "XXXXX", ".XXX.", "..X.."]
        for i in range(3): s.grid(6 + i * 9, 31, glyph, {"X": (p.m, p.y, p.z)[(i + f) % 3]})
        s.rect(3, 41, 30, 1, p.m); s.rect(3, 42, 30, 1, p.l)
    elif t == 4:  # settling tank
        s.box(3, 16, 30, 28, p.g, p.i, p.f); s.oval(17.5, 16, 15, 9, p.h); s.oval(17.5, 15, 13, 7.4, p.k); s.oval(17.5, 16, 12, 6.4, p.l); s.oval(15 + f * 3, 15, 5, 2.4, p.m); [ring(s, x, y, 2 + f, 1.6, p.n) for x, y in ((10, 17), (24, 17))]; s.rect(3, 26, 30, 2, p.t); s.rect(3, 26, 30, 1, p.v); s.rect(3, 39, 30, 2, p.t); s.rect(3, 39, 30, 1, p.v)
        s.box(7, 30, 9, 7, p.k, p.f, p.i); s.rect(8, 33 - f, 7, 3 + f, p.m); s.rect(24, 21, 5, 17, p.l); s.rect(25, 21, 2, 12 + f * 2, p.m); s.px(25, 23, p.n)
    elif t == 5:  # roulette table
        s.box(2, 8, 32, 36, p.y, p.v, p.x); s.rect(2, 8, 32, 3, p.u); s.rect(2, 8, 32, 1, p.v); s.rect(2, 8, 3, 28, p.u); s.rect(31, 8, 3, 28, p.t); s.rect(2, 33, 32, 3, p.u); s.rect(2, 36, 32, 8, p.f); s.rect(2, 36, 32, 1, p.k); [s.box(x, 38, 8, 5, p.g, p.h, p.k) for x in (4, 14, 24)]
        s.oval(17.5, 21, 12, 10, p.t); s.oval(17.5, 21, 11, 9, p.u)
        for y in range(10, 33):
            for x in range(5, 31):
                d = math.hypot((x - 17.5) / 10, (y - 21) / 8)
                if d < 1: s.px(x, y, (p.g if int((math.atan2((y - 21) / 8, (x - 17.5) / 10) + f * TAU / 24) / (TAU / 12)) % 2 else p.k) if d > .55 else p.t if d > .28 else p.v)
        s.rect(24 - f * 8, 14 + f, 2, 2, W)
    elif t == 6:  # fountain
        s.box(2, 14, 32, 30, p.g, p.i, p.f); s.oval(17.5, 21, 15, 11, p.h); s.oval(17.5, 21, 13, 9.4, p.f); s.oval(17.5, 21.6, 12, 8.4, p.g); ring(s, 17.5, 21.6, 8 + f * 2, 5.4 + f * 1.4, p.h); s.rect(2, 34, 32, 1, p.k); [s.rect(x, 36, 1, 7, p.f) for x in (10, 18, 26)]
        s.rect(15, 11, 6, 11, p.h); s.rect(15, 11, 2, 11, p.i); s.oval(17.5, 11, 8, 3.4, p.h); s.oval(17.5, 10, 7, 2.6, p.i); s.oval(17.5, 10, 5, 1.6, p.g); s.rect(16, 3 + f, 4, 7, p.i); [s.rect(x, 12 + (k * 3 + f * 2) % 5, 1, 5, p.i) for k, x in enumerate((10, 13, 23, 25))]
        [s.oval(x, y, 3, 1.8, p.m) for x, y in ((9, 25), (27, 23))]; s.oval(27, 22, 1.4, 1.2, p.y); [s.rect(x, 33, 3, h, p.l) for x, h in ((3, 6), (8, 3), (29, 8), (24, 4))]
    elif t == 7:  # reactor
        s.box(2, 24, 32, 20, p.h, p.i, p.g); s.oval(17.5, 24, 15, 9, p.i); s.oval(17.5, 24, 13, 7.4, p.t); s.oval(17.5, 24, 11, 6, p.x)
        s.rect(9, 5, 17, 19, p.x); s.rect(11, 5, 13, 19, p.y); s.rect(14 - f, 5, 7 + f * 2, 19, W if f else p.n); s.oval(17.5, 24, 8, 4, p.y); s.rect(6, 2, 24, 5, p.h); s.rect(6, 2, 24, 1, p.i); s.rect(6, 6, 24, 1, p.f); [s.rect(x, 7, 2, 17, p.g) for x in (7, 27)]
        s.rect(2, 34, 32, 1, p.k); [s.rect(5 + k * 7, 37, 4, 3, p.z if (k + f) % 4 == 0 else p.m) for k in range(4)]; s.rect(2, 42, 32, 1, p.l)
    elif t == 8:  # cat guardian
        s.box(2, 28, 32, 16, p.h, p.i, p.f); s.rect(2, 33, 32, 1, p.f); s.rect(4, 36, 28, 4, p.t); [s.rect(5 + k * 5, 36, 3, 4, p.y if k % 2 else p.u) for k in range(6)]
        s.rect(8, 16, 20, 14, p.h); s.rect(8, 16, 3, 14, p.i); s.rect(25, 16, 3, 14, p.g); s.rect(12, 22, 3, 9, p.i); s.rect(20, 22, 3, 9, p.i); s.rect(16, 24, 3, 7, p.g)
        s.rect(8, 6, 20, 13, p.h); s.rect(8, 6, 20, 1, p.i); [s.rect(x, 2, 4, 5, p.h) for x in (8, 24)]; [s.rect(x, 3, 2, 3, p.x) for x in (9, 25)]; s.rect(8, 15, 20, 1, p.g); [(s.rect(x, 10, 5, 3, p.k), s.rect(x + 1 + f, 10, 2, 2, p.u if f else p.v)) for x in (10, 21)]; s.rect(16, 13, 4, 2, p.t); s.rect(15, 16, 6, 1, p.g); s.rect(9, 19, 18, 3, p.y); [s.rect(10 + k * 3, 19, 1, 3, p.t) for k in range(6)]; s.rect(16, 6, 4, 3, p.y)
    return s.outline("#000000")


########################################################### pits
def pit(t, n, f):
    """16x16 of whatever is down there. n: which quarter of a 32x32 pattern, f: frame. Dark, so nobody walks in by mistake."""
    p, s = P[t], new(32); s.rect(0, 0, 32, 32, p.k)
    if t == 1:  # melt under a black crust
        s.rect(0, 0, 32, 32, p.l)
        for i, (x, y, a, b) in enumerate(((7, 6, 7, 5), (23, 9, 8, 6), (12, 21, 9, 6), (28, 25, 6, 5), (0, 14, 5, 4), (32, 14, 5, 4), (4, 30, 6, 4), (18, 31, 5, 4), (4, -2, 6, 4), (18, -1, 5, 4))): blob(s, x + (f if i in (1, 2) else 0), y, a, b, p.x if i % 3 == 0 else p.f, i, .2); blob(s, x + (f if i in (1, 2) else 0), y - 1, a - 1, b - 1, p.e, i, .2)
        [s.rect(x, y, 2, 1, p.m) for x, y in ((15 + f, 13), (2, 24 - f), (24, 17), (14, 3 + f))]
    elif t == 2:  # fog over ice
        s.rect(0, 0, 32, 32, p.e); [s.line(x, y, x + 6, y + 5, p.x) for x, y in ((2, 3), (18, 12), (6, 22))]
        for y in range(32):
            for x in range(32):
                if math.sin(x * TAU / 32 + f * TAU / 2 + y * .4) + math.sin(y * TAU / 16) > 1.1: s.px(x, y, p.a if (x + y) % 2 else p.f)
        [s.px(x, y, p.m) for x, y in ((9, 8 + f), (25, 20 - f), (14, 28))]
    elif t == 3:  # the city, far below
        s.rect(0, 0, 32, 32, p.e)
        for i, (x, y, w, h) in enumerate(((1, 3, 9, 13), (12, 0, 7, 10), (21, 5, 10, 12), (3, 19, 12, 12), (18, 20, 11, 11))): s.rect(x, y, w, h, p.a); s.rect(x, y, w, 1, p.f); [s.px(a, b, (p.z, p.l, p.x)[(a * 7 + b * 3 + i) % 3]) for a in range(x + 1, x + w - 1, 2) for b in range(y + 2, y + h - 1, 3) if (a * 5 + b * 11 + i + (f if (a + b) % 7 == 0 else 0)) % 5 < 2]
        s.rect(0, 17, 32, 1, p.l); s.rect((f * 9 + 4), 17, 3, 1, p.n)
    elif t == 4:  # sludge
        s.rect(0, 0, 32, 32, "#1f3a14")
        for y in range(32):
            for x in range(32):
                v = math.sin(x * TAU / 32 + math.sin(y * TAU / 32 + f * 1.4) * 2) + math.sin(y * TAU / 16 + f * .8)
                if v > .9: s.px(x, y, p.l)
        [ring(s, x, y, 2 + f, 1.6 + f * .6, p.m) for x, y in ((8, 9), (23, 22))]; s.rect(18, 6, 6, 2, p.t); s.px(18, 6, p.u)
    elif t == 5:  # everything the house ever won
        s.rect(0, 0, 32, 32, "#3a2010")
        for i in range(34): x, y = (i * 13) % 32, (i * 7 + i // 5) % 32; s.oval(x, y, 3, 2, p.k); s.oval(x, y - 1, 2.4, 1.4, p.t)
        [s.rect((x + 0) % 32, y, 2, 1, p.v if (k + f) % 3 == 0 else p.u) for k, (x, y) in enumerate(((4, 5), (14, 11), (25, 3), (20, 19), (8, 24), (29, 27)))]; [s.rect(x, y, 2, 2, p.g) for x, y in ((11, 17), (26, 13))]
    elif t == 6:  # pond
        s.rect(0, 0, 32, 32, "#17343a"); [s.rect((x + f * 3) % 27, y, 5, 1, p.f) for x, y in ((2, 4), (17, 9), (7, 15), (21, 27))]
        for x, y, a in ((8, 9, 5), (24, 19, 6), (6, 26, 4)): s.oval(x, y + 1, a, a * .7, p.k); s.oval(x, y, a, a * .7, p.l); s.oval(x - 1, y - 1, a * .6, a * .35, p.m); s.line(x, y, x + a, y - 1, p.k)
        s.oval(24, 17, 2, 1.6, p.y); s.px(24, 17, p.z); s.px(15, 21, p.h)
    elif t == 7:  # nothing at all
        s.rect(0, 0, 32, 32, "#05060f"); r = random.Random(4)
        for k in range(20): x, y = r.randrange(32), r.randrange(32); s.px(x, y, (p.l, p.m, W)[k % 3] if (k + f) % 5 else p.t)
        blob(s, 16, 16, 10, 5, p.e, 3, .5); s.rect(20, 9, 1, 3, p.m); s.rect(19, 10, 3, 1, p.m)
    elif t == 8:  # sand running down into the dark
        s.rect(0, 0, 32, 32, p.e)
        for y in range(32):
            for x in range(32):
                if (x * 3 + y * 2 + (y + f * 4) // 8 * 5) % 16 < 2 and (y + f * 4) % 8 < 5: s.px(x, y, p.f)
        s.line(6, 20, 14, 17, "#8a7a62", 2); s.rect(4, 19, 3, 3, "#8a7a62"); s.oval(23, 10, 3, 3, "#8a7a62"); s.px(22, 10, p.k); s.px(24, 10, p.k); s.rect(22, 13, 3, 1, "#8a7a62")
    return s.im.crop((n % 2 * 16, n // 2 * 16, n % 2 * 16 + 16, n // 2 * 16 + 16))


def pitwall(t):
    """The far side of a pit, 16x10: what the floor is made of, fading down."""
    p, s = P[t], new(16, 10); a, b, c = {1: (p.t, p.z, p.k), 6: (p.t, p.a, p.k), 7: (p.g, p.f, p.k), 5: (p.t, p.f, p.e)}.get(t, (p.g, p.f, p.e))
    s.rect(0, 0, 16, 4, a); s.rect(0, 4, 16, 3, b); s.rect(0, 7, 16, 3, c); s.rect(0, 0, 16, 1, {5: p.u, 1: p.v}.get(t, p.i)); s.rect(0, 1, 1, 5, c); s.rect(8, 4, 1, 4, c)
    [s.px(x, 7 + x % 2, b) for x in range(0, 16, 3)]
    if t in (4, 6): [s.rect(x, 1, 2, h, p.l) for x, h in ((2, 6), (6, 3), (11, 7))]; s.px(2, 6, p.m); s.px(11, 7, p.m)
    if t == 1: [s.rect(x, 2, 3, 2, p.y) for x in (2, 10)]
    if t == 2: [s.rect(x, 1, 1, 2 + x * 5 % 6, p.i) for x in range(1, 16, 2)]
    if t == 8: s.rect(5, 1, 3, 9, p.h); s.rect(6, 1, 1, 9, p.i)
    if t in (3, 7): s.rect(0, 4, 16, 1, p.m)
    return s


########################################################### doorways
def arch(t):
    """56x46 frame around the door in the back wall. The hole is 32x26 at (12, 20)."""
    p, s = P[t], new(56, 46); a, hi, lo = {1: (p.t, p.v, p.z), 2: (p.g, p.i, p.f), 3: (p.t, p.v, p.f), 4: (p.g, p.i, p.f), 5: (p.g, p.i, p.f), 6: (p.u, p.v, p.t), 7: (p.h, p.i, p.g), 8: (p.h, p.i, p.g)}[t]
    if t in (4, 6, 8): s.box(2, 12, 52, 34, a, hi, lo); s.box(5, 5, 46, 10, a, hi, lo)
    elif t == 5: s.oval(27.5, 16, 25, 14, p.u, lambda x, y: y < 20); s.oval(27.5, 17, 23, 12, p.g, lambda x, y: y < 20); s.box(2, 16, 52, 30, a, hi, lo)
    else: s.box(2, 6, 52, 40, a, hi, lo)
    if t == 1: [[s.px(x, y, p.y if (x + y) % 10 < 5 else p.k) for x in range(4, 52)] for y in (15, 16, 17)]; [s.px(x, y, p.v) for x in (5, 50) for y in (22, 30, 38)]; [s.rect(x, 0, 6, 8, p.u) for x in (6, 44)]
    if t == 2: [s.rect(x, 5, 1, 2 + int(5 * abs(math.sin(x * .8))), p.v) for x in range(2, 54)]; [s.rect(x, 22, 2, 20, p.m) for x in (6, 48)]
    if t == 3: s.rect(4, 8, 48, 2, p.m); s.rect(4, 8, 48, 1, p.n); s.rect(6, 10, 2, 34, p.m); s.rect(48, 10, 2, 34, p.m); s.rect(6, 10, 1, 34, p.n); s.rect(48, 10, 1, 34, p.n)
    if t == 4: [s.rect(x, y, 9, 1, p.f) for x in (3, 44) for y in (20, 28, 36)]; [s.rect(x, 13, 3, h, p.l) for x, h in ((4, 12), (9, 6), (46, 9), (50, 17))]; [s.rect(x, 13, 1, h, p.m) for x, h in ((4, 8), (50, 12))]
    if t == 5: s.rect(2, 16, 52, 3, p.u); s.rect(2, 16, 52, 1, p.v); [s.rect(x, 19, 2, 27, p.u) for x in (3, 9, 45, 51)]; [s.px(8 + k * 4, 17, p.n) for k in range(11)]
    if t == 6: [(blob(s, x, y, 5, 4, p.l, i, .3), s.rect(x - 2, y - 2, 3, 2, p.m)) for i, (x, y) in enumerate(((6, 8), (15, 5), (26, 4), (38, 5), (49, 8), (4, 18), (52, 20), (52, 31)))]; [(s.oval(x, y, 2, 2, p.y), s.px(x, y, p.z)) for x, y in ((11, 7), (45, 6), (5, 25))]
    if t == 7: s.rect(4, 16, 48, 2, p.m); s.rect(4, 16, 48, 1, p.n); [s.rect(x, 24, 4, 3, p.y) for x in (5, 47)]; [s.rect(x, 30, 4, 10, p.g) for x in (5, 47)]
    if t == 8: [s.rect(5 + k * 6, 11, 3, 3, p.u if k % 2 else p.y) for k in range(8)]; [s.rect(x, y, 6, 1, p.g) for x in (4, 46) for y in (22, 29, 36)]; [s.rect(x, 41, 8, 3, p.u) for x in (3, 45)]
    s.rect(11, 19, 34, 27, p.k)
    s = s.outline("#000000")
    for y in range(20, 46):
        for x in range(12, 44): s.p[x, y] = (0, 0, 0, 0)
    return s


def posts(t):
    """48x16: the two sides of a gap in the other walls."""
    p, s = P[t], new(48, 16)
    a, hi, lo, c = {1: (p.t, p.v, p.z, p.y), 2: (p.g, p.i, p.f, p.m), 3: (p.t, p.v, p.f, p.m), 4: (p.g, p.i, p.f, p.m), 5: (p.u, p.v, p.t, p.h), 6: (p.u, p.v, p.t, p.m), 7: (p.h, p.i, p.g, p.y), 8: (p.h, p.i, p.g, p.u)}[t]
    for x in (0, 40): s.rect(x, 0, 8, 16, "#000000"); s.box(x + 1, 1, 6, 14, a, hi, lo); s.rect(x + 3, 5, 2, 6, c)
    return s


for t in P:
    add(f"floor{t}", *[floor(t, i) for i in range(4)]); add(f"wall{t}", wall(t, 0), wall(t, 1)); add(f"face{t}", face(t)); add(f"edge{t}", edge(t, False)); add(f"side{t}", edge(t, True))
    add(f"cover{t}", *[cover(t, m) for m in range(16)]); add(f"solo{t}", solo(t, 0), solo(t, 1)); add(f"block{t}", block(t, 0), block(t, 1))
    add(f"strip{t}", *[strip(t, f) for f in range(4 if t in (2, 4, 7) else 1)]); add(f"big{t}", big(t)); add(f"patch{t}", *[patch(t, i) for i in range(3)]); add(f"litter{t}", *[litter(t, i) for i in range(3)])
    add(f"propa{t}", *[prop_a(t, f) for f in range(4)]); add(f"propb{t}", *[prop_b(t, f) for f in range(4)]); add(f"foot{t}", foot(t, 0), foot(t, 1))
    add(f"pit{t}", *[pit(t, n, f) for f in range(2) for n in range(4)]); add(f"pitwall{t}", pitwall(t)); add(f"arch{t}", arch(t)); add(f"posts{t}", posts(t))
