"""What each unique adds to your look. Layers share the canvas of what they sit on, so they line up by center:
u_<Id>_back (behind the character), u_<Id>_body (in front), u_<Id>_hud (on the gun)."""
import characters
from kit import *

OWNER = dict(Dragon="Fire", Phoenix="Fire", Meteor="Fire", Railgun="Storm", Tesla="Storm", Blink="Storm", Avalanche="Frost", Casket="Frost", Winter="Frost", Twin="Steel", Meltdown="Steel", RedHot="Steel", Vein="Blood", Colony="Blood", Noon="Blood", Moon="Samurai", Oni="Samurai", Mirror="Samurai")

ML, MET, MD = "#d3d9e6", "#7d8494", "#474c5c"


def body(name, w, h, fn, back=False, frames=2):
    fr = []
    for f in range(frames):
        s = Spr(w, h); fn(s, f); t = s.outline().thick()
        if not back:
            # Pieces worn on the front only need an outline where they stick out past the character.
            under = characters.BASE[OWNER[name]].load()
            for y in range(t.h):
                for x in range(t.w):
                    inner = 0 <= x - 2 < w and 0 <= y - 2 < h and s.im.getpixel((x - 2, y - 2)) not in ((0, 0, 0, 0), rgb(INK))
                    if t.p[x, y][3] and not inner and under[x, y][3]: t.p[x, y] = (0, 0, 0, 0)
        fr.append(t)
    add(f"u_{name}_{'back' if back else 'body'}", *fr)


def gun(name, w, h, fn, big=False):
    fr = []
    for f in range(2):
        s = Spr(w, h); fn(s, f); fr.append(s.outline().thick())
    add(f"u_{name}_{'hud' if big else 'gun'}", *fr)


def tri(s, c, *pts):
    from PIL import ImageDraw
    ImageDraw.Draw(s.im).polygon(pts, fill=rgb(c)); s.p = s.im.load()


def star(s, x, y, r, c, core="#ffffff"):
    for a in range(4):
        t = a * math.pi / 2; s.line(x, y, x + math.cos(t) * r, y + math.sin(t) * r, c, 1 if r < 4 else 2)
    s.px(x, y, core)


# ------------------------------------------------------------------ Cinder, 32x32
def dragon_body(s, f):  # horns, scales, glowing eyes
    tri(s, "#8a2018", (9, 6), (6, 0), (13, 4)); tri(s, "#d8432e", (10, 5), (7, 1), (13, 4)); tri(s, "#8a2018", (17, 5), (21, 0), (20, 6)); tri(s, "#d8432e", (18, 4), (21, 1), (20, 5))
    s.rect(14, 10, 3, 2, "#ffe27a"); s.rect(18, 10, 2, 2, "#ffe27a"); s.px(15, 10, INK); s.px(19, 10, INK)
    for x, y in ((11, 17), (13, 18), (11, 19), (18, 17), (20, 18), (19, 20), (12, 21), (20, 21)): s.rect(x, y, 2, 1, "#d8432e"); s.px(x, y, "#ff8a5a")
def dragon_back(s, f):  # small wings
    k = f * 2
    tri(s, "#8a2018", (13, 17), (1, 8 + k), (3, 15 + k), (0, 19 + k), (5, 20 + k), (6, 25)); tri(s, "#d8432e", (12, 17), (3, 11 + k), (5, 16 + k), (3, 19 + k), (7, 21)); s.line(13, 17, 2, 9 + k, "#ffb08a")
def phoenix_back(s, f):  # wings of fire
    for i, (x, y, l) in enumerate(((1, 3, 14), (0, 8, 12), (1, 13, 11), (3, 18, 8))):
        d = (f + i) % 2; s.line(14, 18, x, y + d, "#ff5a1c", 3); s.line(14, 18, x + 3, y + 3 + d, "#ffb02b", 2); s.px(x + 1, y + d, "#fff0a0")
    for i, (x, y) in enumerate(((31, 5), (31, 11), (29, 17))): d = (f + i) % 2; s.line(18, 18, x, y + d, "#ff5a1c", 3); s.line(18, 18, x - 3, y + 3 + d, "#ffb02b", 2)
def phoenix_body(s, f):  # heart burning in the chest, crest of flame
    s.grid(14, 18, [".O.O.", "OYOYO", "OYWYO", ".OYO.", "..O.."], {"O": "#ff5a1c", "Y": "#ffd23c", "W": "#ffffff"})
    for i, x in enumerate((10, 13, 16, 19)): n = 3 + (i + f) % 2 * 2; s.rect(x, 5 - n, 2, n, "#ff5a1c"); s.rect(x, 6 - n // 2, 2, n // 2, "#ffd23c")
def meteor_body(s, f):  # molten rock shoulders, orbiting stones
    for x in (9, 19): s.ball(x + 1, 17, 3, 3, "#6b4038"); s.px(x + 1, 17, "#ff9a2b"); s.px(x + 2, 18, "#ffd23c")
    star(s, 16, 20, 3, "#ffd23c")
    for i in range(3):
        a = i * 2.1 + f * .5; x, y = 15.5 + math.cos(a) * 13, 9 + math.sin(a) * 5; s.oval(x, y, 2, 2, "#6b4038"); s.px(x, y, "#ff7a2b")


# ------------------------------------------------------------------ Volt, 32x32
def railgun_back(s, f):  # spine of rail plates
    for i in range(5): y = 3 + i * 5; s.box(1 + i % 2, y, 9, 3, "#c4c0f0", "#ffffff", "#5a5788"); s.rect(2 + i % 2, y + 1, 7, 1, "#ffffff" if (i + f) % 2 else "#b06bff")
    s.line(10, 3, 10, 26, "#ffffff")
def railgun_body(s, f): s.rect(12, 8, 9, 3, "#1b1930"); s.rect(16, 7, 4, 5, "#ffffff"); s.rect(17, 8, 2, 3, "#b06bff" if f else "#ff5ad0"); s.rect(12, 16, 8, 1, "#ffffff")
def tesla_body(s, f):  # open chest coil and shoulder orbs
    s.oval(16, 20, 4, 4, "#1b1930"); s.oval(16, 20, 3, 3, "#ffffff" if f else "#e2c8ff"); s.oval(16, 20, 1.5, 1.5, "#b06bff")
    for x in (10, 22): s.rect(x, 14, 1, 3, "#e0a83a"); s.oval(x, 12, 2, 2, "#e2c8ff")
    pts = ((11, 11), (14, 8), (17, 12), (21, 11)) if f else ((11, 12), (13, 15), (18, 13), (21, 12)); [s.line(*a, *b, "#ffffff") for a, b in zip(pts, pts[1:])]
def blink_back(s, f):  # ghosted doubles trailing behind
    for i, c in ((2, "#3b1a80"), (1, "#7a45d0")): k = i * 4 + f; s.oval(16 - k, 8, 5, 5, c); s.rect(12 - k, 13, 7, 11, c); s.rect(12 - k, 24, 2, 5, c); s.rect(16 - k, 24, 2, 5, c)
def blink_body(s, f):  # split visor, jet boots
    s.rect(12, 8, 4, 3, "#5ff0ff"); s.rect(17, 9, 4, 2, "#ff5ad0"); s.line(16, 6, 15, 12, "#ffffff")
    for x in (12, 17): s.rect(x, 26, 3, 3, "#5ff0ff"); s.rect(x, 29, 2, 1 + f, "#ffffff")


# ------------------------------------------------------------------ Mortician, 32x36 (body shifted down 4)
def avalanche_body(s, f):  # frozen mantle and icicle hat
    for x, h in ((9, 6), (12, 4), (19, 4), (22, 6)): tri(s, "#a5e6fa", (x - 2, 24), (x + 2, 24), (x + (-1 if x < 16 else 1), 24 - h)); s.line(x, 24, x, 25 - h, "#ffffff")
    for i, x in enumerate((8, 21)): s.rect(x, 10, 2, 2 + (i * 2) % 3, "#c8f4ff"); s.px(x, 12 + (i * 2) % 3, "#ffffff")
    tri(s, "#8fe0fa", (11, 4), (13, 0), (15, 4)); tri(s, "#c8f4ff", (15, 4), (18, 0), (20, 4))
def casket_back(s, f):  # the coffin is open and something is home
    s.grid(0, 8, ["..tttttt..", ".tKKKKKKt.", "tKKKKKKKKt", "tKKKKKKKKt", "tKKKKKKKKt", "tKKKKKKKKt", ".tKKKKKKt.", ".tKKKKKKt.", ".tKKKKKKt.", ".tKKKKKKt.", "..tKKKKt..", "..tKKKKt..", "..tttttt.."], {"t": "#8a6f78", "K": "#0f2a3c"})
    y = 6 + f; s.oval(5, y + 3, 4, 4, "#c8f4ff"); s.rect(1, y + 3, 9, 6, "#c8f4ff"); s.rect(3, y + 2, 2, 3, INK); s.rect(6, y + 2, 2, 3, INK); s.rect(1, y + 9, 2, 2, "#8fd8f0"); s.rect(5, y + 9, 2, 2, "#8fd8f0")
def casket_body(s, f):  # skull tie and green-blue candle on the hat
    s.grid(15, 20, ["WWWW", "WIWI", "WWWW", ".WW."], {"W": "#f2fdff", "I": INK}); s.rect(19, 1, 2, 3, "#f4ecd6"); s.rect(19, 0 if f else 1, 2, 1, "#8fe6ff"); s.line(13, 4, 13, 9, "#8fe6ff")
def winter_back(s, f):  # white fur cape
    for j in range(16): w = 7 + j // 2; s.rect(15 - w + (f if j > 9 else 0), 17 + j, w + 2, 1, "#f2f8ff" if j % 4 else "#c3d8ec")
def winter_body(s, f):  # crown of ice, fur collar
    for x, h in ((9, 4), (12, 6), (15, 8), (18, 6), (21, 4)): s.rect(x, 10 - h, 2, h, "#8fe0fa"); s.px(x, 10 - h, "#ffffff")
    s.rect(9, 9, 14, 2, "#4aa8d8"); s.rect(15, 9, 2, 2, "#ffffff"); [s.oval(x, 20 + x % 2, 2, 2, "#f2f8ff") for x in (10, 13, 18, 21)]


# ------------------------------------------------------------------ Tetanus, 36x36
def twin_body(s, f):  # ammo drum on the back, crossed belts
    s.ball(6, 19, 5, 6, "#5a6a3a"); s.oval(6, 19, 2, 2, "#ffc93c")
    for i in range(7): s.rect(9 + i * 2, 15 + i * 2 - (1 if (i + f) % 2 else 0), 2, 3, "#e8b53a"); s.px(9 + i * 2, 15 + i * 2, "#fff1b8")
def meltdown_body(s, f):  # reactor window, toxic cracks
    g = "#8aff3c" if f else "#5fd82a"; s.oval(16.5, 20.5, 5, 5, INK); s.oval(16.5, 20.5, 4, 4, g); [s.line(16.5, 20.5, 16.5 + math.cos(a) * 3.4, 20.5 + math.sin(a) * 3.4, INK, 2) for a in (-1.57, .52, 2.62)]; s.px(16, 20, "#ffffff")
    s.line(9, 16, 12, 18, g); s.line(23, 23, 26, 26, g); s.line(23, 16, 25, 18, g); s.rect(21, 9, 4, 3, g); s.oval(9, 3 - f, 2, 2, g)
def redhot_body(s, f):  # glowing plates, chimney fire
    for y, c in ((25, "#fff0a0"), (24, "#ffc14d"), (23, "#ff9a2b"), (22, "#ff6a1c")): s.rect(8, y, 18, 1, c)
    for i, x in enumerate((7, 9, 11)): n = 3 + (i + f) % 2 * 2; s.rect(x, 5 - n, 2, n, "#ff5a1c"); s.px(x, 5, "#ffe27a")
    s.rect(21, 9, 4, 3, "#ff3d2b"); s.px(22, 9, "#ffffff"); s.rect(9, 16, 2, 4, "#ff6a1c")


# ------------------------------------------------------------------ Nocturne, 44x36
def vein_body(s, f):  # lit veins over the coat, eyes streaming red
    c = "#ff3a5a" if f else "#c8142e"
    for a in (((21, 20), (18, 24), (16, 29)), ((21, 20), (24, 24), (25, 28)), ((21, 20), (17, 17)), ((21, 20), (25, 17))): [s.line(*a[i], *a[i + 1], c) for i in range(len(a) - 1)]
    s.oval(21.5, 20, 2, 2, "#ff6a84"); s.px(21, 19, "#ffffff"); s.rect(26, 12, 4 + f * 2, 1, "#ff3a5a"); s.rect(24, 14, 1, 3 + f, "#ff3a5a")
def vein_back(s, f):  # blood rising in ribbons
    for i, (x, h) in enumerate(((8, 13), (13, 18), (31, 16), (35, 11))):
        for y in range(h): s.rect(x + math.sin(y * .5 + i + f * 1.5) * 2, 31 - y, 2, 1, "#8a1028" if y < h * .4 else "#d8183c" if y < h * .8 else "#ff6a84")
def colony_back(s, f):  # great bat wings
    k = f * 3
    for m in (-1, 1):
        X = 21 + m * 2; tri(s, "#2f1a40", (X, 19), (X + m * 9, 8 + k), (X + m * 19, 9 + k), (X + m * 17, 21 + k), (X + m * 12, 19 + k), (X + m * 9, 26), (X + m * 5, 22), (X, 27)); tri(s, "#7a0f26", (X + m * 2, 19), (X + m * 9, 11 + k), (X + m * 16, 11 + k), (X + m * 14, 17 + k), (X + m * 7, 20)); s.line(X, 18, X + m * 17, 9 + k, "#6a4a84")
def colony_body(s, f):  # two of them ride along
    for x, y in ((8 + f, 4 + f), (36 - f, 6)): s.oval(x, y, 1.5, 1.5, "#5a3470"); s.line(x - 4, y - 2 + f * 2, x, y, "#5a3470", 2); s.line(x + 4, y - 2 + f * 2, x, y, "#5a3470", 2); s.px(x, y, "#ff3a5a")
def noon_back(s, f):  # an eclipse behind the hat
    s.oval(21, 10, 13, 10 - .1, "#ff8a2b"); s.oval(21, 10, 11.4, 8.6, "#ffc93c"); s.oval(21, 10, 9, 7, "#2a0a18"); [s.line(21 + math.cos(a * .785 + f * .39) * 13, 10 + math.sin(a * .785 + f * .39) * 9, 21 + math.cos(a * .785 + f * .39) * 16, 10 + math.sin(a * .785 + f * .39) * 11, "#ffe27a") for a in range(8)]
def noon_body(s, f):  # striped poncho and a star
    tri(s, "#a8401c", (15, 17), (27, 17), (30, 24), (22, 27), (12, 24)); s.line(14, 21, 29, 21, "#ffc93c"); s.line(13, 23, 28, 24, "#f4ecd6"); star(s, 24, 19, 2, "#ffe27a"); s.px(24 + f, 18, "#ffffff")


# ------------------------------------------------------------------ Ronin, 44x36
def moon_back(s, f):  # a cold moon hangs behind him
    s.oval(20, 12, 16, 11.9, "#e9fff2"); s.oval(25, 9, 14, 10.4, "#00000000"); [s.oval(x, y, 1.6, 1.2, "#a8dcc0") for x, y in ((9, 14), (13, 19), (10, 8))]; [star(s, x, y, 1 + f, "#a8ffc4") for x, y in ((37, 5), (33, 14))]
def moon_body(s, f):  # silver crescent on the hat, pale trim
    s.oval(21, 6, 3, 3, "#ffffff"); s.oval(22.4, 5.2, 2.4, 2.4, "#58e08a"); s.line(12, 10, 31, 10, "#e9fff2"); s.rect(16, 18, 9, 1, "#e9fff2"); s.px(14 + f, 25, "#a8ffc4"); s.px(28 - f, 26, "#a8ffc4")
def oni_body(s, f):  # the mask covers what the scarf did not
    s.grid(14, 9, ["RRRRRRRRRRRRRR", "RrrRRRRRRRrrRR", "RIIrRRRRRrIIRR", "RIGGIRRRIGGIRR", "RRIIRRRRRIIRR.", ".RRWIWIWIWRRR.", "..RWWWWWWWRR..", "...RRRRRRR...."], {"R": "#d8283a", "r": "#8a1420", "I": INK, "G": "#a8ffc4" if f else "#58e08a", "W": "#ffffff"})
    tri(s, "#e8d8b0", (15, 9), (11, 1), (19, 7)); tri(s, "#e8d8b0", (24, 7), (32, 0), (28, 9)); s.line(12, 3, 16, 8, "#fff8e0"); s.line(31, 2, 27, 7, "#fff8e0")
def oni_back(s, f):  # a wild white mane
    for i in range(8): y = 9 + i * 2.6; x = 7 - (3 - abs(i - 3.5)) - (i + f) % 2 * 2; tri(s, "#c9bfd0" if i % 2 else "#f4eef8", (18, 10 + i * 1.4), (18, 14 + i * 1.4), (x, y + 3))
def mirror_body(s, f):  # a mirror for a breastplate
    s.grid(16, 17, ["SWWWSSB", "WWWSSSB", "WWSSSBB", ".SSSBB.", "..BBB.."], {"W": "#ffffff", "S": "#b8d4f0", "B": "#5a7a9c"}); s.line(17 + f * 2, 21, 20 + f * 2, 17, "#ffffff")
def mirror_back(s, f):  # shards that follow him, each with a bit of the room in it
    for i, (x, y) in enumerate(((5, 7), (2, 17), (7, 26), (37, 5), (40, 15), (36, 24))): d = (i + f) % 2; tri(s, "#5a7a9c", (x, y - 4 + d), (x + 3, y + d), (x - 1, y + 4 + d)); tri(s, "#d8ecff", (x, y - 4 + d), (x + 1, y + d), (x - 1, y + 3 + d)); s.px(x, y - 1 + d, "#ffffff")


for n, w, h, fb, fk in (("Moon", 44, 36, moon_body, moon_back), ("Oni", 44, 36, oni_body, oni_back), ("Mirror", 44, 36, mirror_body, mirror_back), ("Vein", 44, 36, vein_body, vein_back), ("Colony", 44, 36, colony_body, colony_back), ("Noon", 44, 36, noon_body, noon_back),
                        ("Dragon", 32, 32, dragon_body, dragon_back), ("Phoenix", 32, 32, phoenix_body, phoenix_back), ("Meteor", 32, 32, meteor_body, None),
                        ("Railgun", 32, 32, railgun_body, railgun_back), ("Tesla", 32, 32, tesla_body, None), ("Blink", 32, 32, blink_body, blink_back),
                        ("Avalanche", 32, 36, avalanche_body, None), ("Casket", 32, 36, casket_body, casket_back), ("Winter", 32, 36, winter_body, winter_back),
                        ("Twin", 36, 36, twin_body, None), ("Meltdown", 36, 36, meltdown_body, None), ("RedHot", 36, 36, redhot_body, None)):
    body(n, w, h, fb)
    if fk: body(n, w, h, fk, True)


# ------------------------------------------------------------------ guns: k scales between hand size and panel size
def dragon_hud(s, f):
    j = f * 2; s.box(74, 7, 14, 24, "#d8432e", "#ff8a5a", "#8a2018"); tri(s, "#d8432e", (86, 6), (97, 11 - j), (97, 17 - j), (84, 18)); tri(s, "#a82a1c", (84, 24), (96, 24 + j), (93, 30 + j), (84, 31))
    for x in (88, 92, 95): s.rect(x, 17 - j, 1, 3, "#ffffff"); s.rect(x - 1, 22 + j, 1, 3, "#ffffff")
    s.rect(78, 11, 5, 4, "#ffe27a"); s.rect(80, 11, 2, 4, INK); s.line(77, 10, 84, 12, "#8a2018", 2); s.line(76, 7, 66, 0, "#ffe0b8", 3); s.line(80, 6, 73, 0, "#ffe0b8", 2); s.px(95, 12 - j, INK)
    for x in range(46, 72, 6): tri(s, "#d8432e", (x, 10), (x + 6, 10), (x + 1, 4)); s.line(x + 1, 5, x + 1, 9, "#ff8a5a")
    for x in range(48, 72, 6): s.rect(x + 3, 24, 3, 2, "#d8432e")
def phoenix_hud(s, f):
    for i in range(6): c = ("#c42a10", "#ff5a1c", "#ff8a1c", "#ffa52b", "#ffd23c", "#fff0a0")[i]; s.line(48, 10, 50 + i * 5, 1 + (i + f) % 2 - (i < 3) + i // 2, c, 3)
    s.rect(46, 10, 38, 2, "#ffd23c"); s.rect(46, 26, 38, 2, "#ffd23c"); s.box(88, 5, 6, 28, "#ffd23c", "#fffbe0", "#b8801a"); tri(s, "#ffd23c", (94, 14), (98, 19), (94, 24))
    s.grid(75, 14, [".O.O.", "OYOYO", "OYWYO", ".OYO.", "..O.."], {"O": "#ff5a1c", "Y": "#ffd23c", "W": "#ffffff"})
def meteor_hud(s, f):
    s.ball(80, 19, 15, 14, "#6b4038"); g = "#ffd23c" if f else "#ff8a2b"
    for a, b in (((68, 14), (77, 18)), ((77, 18), (83, 10)), ((77, 18), (80, 28)), ((80, 28), (90, 25)), ((83, 10), (91, 14))): s.line(*a, *b, g, 2)
    for x, y in ((72, 24), (86, 18), (76, 11)): s.oval(x, y, 2, 2, "#3f2420")
    star(s, 56, 6, 5, "#ffd23c"); s.oval(50, 34, 2, 2, "#6b4038"); s.oval(62, 36, 2.5, 2.5, "#6b4038"); s.px(62, 36, g)
def railgun_hud(s, f):
    for y in (11, 28): s.box(49, y, 49, 8, "#eef0ff", "#ffffff", "#8a86c0"); [s.box(x, y - 2, 5, 12, "#b06bff", "#f0e0ff", "#5a2ab0") for x in (56, 68, 80)]
    s.rect(50, 21, 46, 5, "#b06bff"); s.rect(50, 22, 46, 3, "#ffffff" if f else "#f0d0ff"); s.rect(17, 22, 30, 3, "#ffffff")
def tesla_hud(s, f):
    for x in (58, 80): s.rect(x - 2, 9, 5, 6, "#8a8f9e"); [s.rect(x - 4, 9 + k * 2, 9, 1, "#e0a83a") for k in range(3)]; s.ball(x, 4, 5, 4, "#c79bff")
    y = 3
    for x in range(63, 76): ny = 3 + (x * 5 + f * 7) % 7 - 1; s.line(x, y, x, ny, "#ffffff"); y = ny
    s.box(29, 24, 18, 8, "#1b1930", "#e0a83a"); [s.rect(31 + k * 3, 25, 1, 6, "#ffffff" if (k + f) % 3 == 0 else "#b06bff") for k in range(5)]
def blink_hud(s, f):
    for i, (x, y, c) in enumerate(((52, 11, "#5ff0ff"), (64, 11, "#ff5ad0"), (76, 11, "#5ff0ff"), (58, 36, "#ff5ad0"), (70, 36, "#5ff0ff"))): d = -8 if y < 20 else 8; k = (i + f) % 2; tri(s, c, (x, y), (x + 10, y), (x + 3 + k * 3, y + d)); s.line(x + 2, y, x + 3 + k * 3, y + d * 3 // 4, "#ffffff")
    s.rect(88 + f, 13, 7, 4, "#5ff0ff"); s.rect(86 - f, 17, 7, 3, "#ff5ad0"); s.rect(86 - f, 28, 7, 4, "#5ff0ff"); s.rect(88 + f, 32, 7, 3, "#ff5ad0")
def avalanche_hud(s, f):
    tri(s, "#8fe0fa", (62, 8), (62, 32), (97, 20)); tri(s, "#c8f4ff", (62, 8), (62, 18), (97, 20)); tri(s, "#4aa8d8", (62, 27), (62, 32), (90, 22))
    for x, h in ((56, 11), (64, 9), (72, 7)): tri(s, "#a5e6fa", (x, 13), (x + 8, 13), (x + 5, 13 - h)); s.line(x + 5, 13 - h, x + 4, 12, "#ffffff")
    for x, h in ((58, 9), (67, 7)): tri(s, "#a5e6fa", (x, 28), (x + 8, 28), (x + 4, 28 + h))
    star(s, 74 + f * 6, 17, 3, "#ffffff")
def casket_hud(s, f):
    tri(s, "#8a6f78", (52, 20), (60, 9), (88, 12), (88, 29), (60, 32)); tri(s, "#6b545f", (55, 20), (61, 12), (85, 14), (85, 27), (61, 29)); s.rect(62, 19, 18, 3, "#8fe6ff"); s.rect(67, 15, 3, 11, "#8fe6ff")
    for x in (58, 78): s.rect(x, 4, 4, 7, "#f4ecd6"); s.rect(x + 1, 1 + f, 2, 3, "#8fe6ff"); s.px(x + 1, 1 + f, "#ffffff")
    s.grid(82, 16, ["WWWWW", "WIWIW", "WWWWW", ".WIW."], {"W": "#f2fdff", "I": INK})
def winter_hud(s, f):
    for x in range(52, 86, 4): s.oval(x, 14 - (x % 3), 3.5, 3.5, "#ffffff"); s.px(x, 16, "#c3d8ec")
    for x in range(20, 28, 4): s.oval(x, 10, 3, 3, "#ffffff")
    for x in range(56, 72, 4): s.oval(x, 28, 4, 5, "#f2f8ff"); s.line(x, 30, x + 1, 33, "#c3d8ec")
    for a in range(6): t = a * math.pi / 3 + f * .26; s.line(88, 20, 88 + math.cos(t) * 8, 20 + math.sin(t) * 8, "#c8f4ff", 2)
    s.oval(88, 20, 2, 2, "#ffffff")
def twin_hud(s, f): s.box(34, 0, 14, 7, "#ffc93c", "#fff3b8", "#b8801a"); s.grid(37, 1, ["X.X.22", ".X...2", "X.X.22", "....2."], {"X": INK, "2": INK}); s.box(37, 38, 8, 7, "#ffc93c", "#fff3b8", "#b8801a")
def meltdown_hud(s, f):
    g = "#8aff3c" if f else "#66e030"; s.oval(20, 21, 11, 11, INK); s.oval(20, 21, 9.5, 9.5, g); [s.line(20 + math.cos(a) * 4, 21 + math.sin(a) * 4, 20 + math.cos(a) * 7.5, 21 + math.sin(a) * 7.5, INK, 5) for a in (-1.57, .52, 2.62)]; s.oval(20, 21, 2, 2, INK); s.line(13, 16, 16, 13, "#ffffff")
    for x in (62, 85): [s.rect(x, y, 5, 3, g) for y in (10, 18, 26, 34)]
    s.line(31, 26, 36, 31, g, 2); s.line(5, 14, 9, 11, g, 2); s.oval(28, 2 + f, 2, 2, g); s.oval(12, 3 - f, 2, 2, g)
def redhot_hud(s, f):
    for i in range(5): y = 9 + i * 6; s.rect(46, y, 44, 4, "#ff4a1c" if (i + f) % 2 else "#ff7a1c"); s.rect(46, y, 44, 1, "#ffe27a")
    s.box(85, 7, 7, 32, "#ffc14d", "#fff6d0", "#ff6a1c"); s.box(62, 7, 4, 32, "#c43a1c", "#ffa52b")
    for i, x in enumerate((4, 9, 14, 24, 29)): n = 5 + (i + f) % 2 * 3; s.rect(x, 36 - n, 3, n, "#ff5a1c"); s.rect(x, 36 - n // 2, 3, n // 2, "#ffd23c")


def vein_hud(s, f):  # glass tubes from the core to the muzzle
    c = "#ff3a5a" if f else "#d8183c"
    for y, d in ((14, 1), (25, -1)): x0 = 34; [s.line(x0 + k * 8, y + (k % 2) * 2 * d, x0 + 8 + k * 8, y + ((k + 1) % 2) * 2 * d, c, 2) for k in range(5)]
    for k in range(3): x = 48 + k * 12; s.rect(x, 27, 2, 4 + (k + f) % 3 * 2, c); s.oval(x + .5, 32 + (k + f) % 3 * 2, 1.6, 2, "#ff6a84")
    tri(s, "#ffe0e6", (82, 12), (92, 14), (84, 17)); tri(s, "#ffe0e6", (82, 26), (92, 24), (84, 21))
def colony_hud(s, f):  # wings for sights
    k = f * 2
    for x in (44, 66): tri(s, "#2f1a40", (x, 14), (x - 4, 2 + k), (x + 4, 6 + k), (x + 10, 1 + k), (x + 14, 7 + k), (x + 20, 5 + k), (x + 14, 14)); s.line(x, 13, x + 10, 2 + k, "#d8183c"); s.line(x + 4, 13, x + 19, 6 + k, "#d8183c")
    s.oval(86, 19, 6, 6, "#5a3470"); tri(s, "#5a3470", (82, 15), (81, 8), (86, 13)); tri(s, "#5a3470", (90, 15), (92, 8), (87, 13)); s.rect(84, 18, 2, 2, "#ff3a5a"); s.rect(88, 18, 2, 2, "#ff3a5a"); s.rect(84, 23, 1, 3, "#ffffff"); s.rect(88, 23, 1, 3, "#ffffff")
def noon_hud(s, f):  # gold plated, a sun on the muzzle
    s.box(44, 14, 34, 9, "#ffc93c", "#fff3b8", "#a8700f"); [s.line(48 + k * 7, 21, 51 + k * 7, 16, "#a8700f") for k in range(4)]
    for a in range(8): t = a * .785 + f * .39; s.line(86 + math.cos(t) * 5, 18 + math.sin(t) * 5, 86 + math.cos(t) * 10, 18 + math.sin(t) * 10, "#ff8a2b", 2)
    s.oval(86, 18, 6, 6, "#ffe27a"); s.oval(86, 18, 3.6, 3.6, "#2a0a18")


def moon_hud(s, f):  # crescent guard, a cut already leaving the edge
    s.oval(30, 17, 12, 13, "#e9fff2"); s.oval(35, 13, 11, 12, "#00000000"); [s.px(x, y, "#a8dcc0") for x, y in ((21, 17), (23, 22), (27, 27))]
    for k in range(3):
        x0 = 52 + k * 13 + f * 3
        for y in range(-9, 10): q = y / 9; s.rect(x0 + 6 - 7 * q * q, 34 + y * .7, 3 if abs(q) < .6 else 2, 1, "#a8ffc4" if k == 2 else "#58e08a")
def oni_hud(s, f):  # the mask on the guard, its breath along the blade
    for i in range(12): x = 42 + i * 4.4; n = 4 + (i * 3 + f * 2) % 5; y = 11 - 5 * ((x - 30) / 65) ** 2; s.rect(x, y - n, 3, n, "#d8283a"); s.rect(x + 1, y - n // 2, 1, n // 2 + 1, "#ffb0b0")
    tri(s, "#e8d8b0", (24, 9), (17, 0), (28, 6)); tri(s, "#e8d8b0", (34, 6), (43, 0), (38, 10)); s.box(22, 7, 18, 20, "#d8283a", "#ff7a80", "#8a1420"); s.rect(24, 12, 5, 4, INK); s.rect(33, 12, 5, 4, INK); g = "#f2fff4" if f else "#58e08a"; s.rect(25, 13, 3, 2, g); s.rect(34, 13, 3, 2, g)
    s.rect(24, 20, 14, 5, INK); [s.rect(25 + k * 3, 20, 2, 2, "#ffffff") for k in range(4)]; [s.rect(26 + k * 3, 23, 2, 2, "#ffffff") for k in range(4)]; tri(s, "#ffc93c", (23, 26), (26, 26), (24, 19)); tri(s, "#ffc93c", (36, 26), (39, 26), (38, 19))
def mirror_hud(s, f):  # the flat of the blade shows the whole room
    for x in range(40, 90): y = 14 - round(5 * ((x - 30) / 65) ** 2); c = "#ffffff" if (x + f * 7) % 17 < 5 else "#a9d4f4" if (x + f * 7) % 17 < 11 else "#6f9cc8"; s.rect(x, y, 1, 5, c)
    for x, y, r in ((52, 15, 2), (68, 13, 1.6)): s.oval(x, y, r, r, "#ff3d55"); s.px(x, y, "#ffffff")
    for i, (x, y) in enumerate(((48, 3), (62, 1), (78, 0), (92, 22), (56, 28), (72, 27))): d = (i + f) % 2 * 2; tri(s, "#6f9cc8", (x, y + d), (x + 5, y + 3 + d), (x + 1, y + 6 + d)); s.line(x + 1, y + 1 + d, x + 1, y + 4 + d, "#ffffff")


G = globals()
for i in OWNER: gun(i, 98, 48, G[i.lower() + "_hud"], True)
