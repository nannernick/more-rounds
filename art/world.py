"""Doors, special rooms and room objects. The look of each zone is in zones.py."""
import random
from kit import *
import zones

SIGN = {"combat": "#8a92a5", "boss": "#ff3d55", "item": "#ffc93c", "shop": "#4fd06b"}
STEEL, STEEL_HI, STEEL_LO = "#5a6070", "#8c94a8", "#343846"


def door(kind, f):
    """32x26, what is inside the frame of a back wall door. f: 0 shut to 4 open. The frame itself is `arch` in zones.py."""
    c, s = SIGN[kind], Spr(32, 26)
    s.rect(0, 0, 32, 26, "#0d0a12")
    for i in range(6): s.rect(i, 26 - (i + 1) * 3, 32 - i * 2, 3, mix("#0d0a12", c, .5 - i * .08)); s.rect(i, 26 - (i + 1) * 3, 32 - i * 2, 1, mix("#0d0a12", c, .7 - i * .1))
    gap = (0, 4, 9, 13, 14)[f]
    for side in (0, 1):
        x = -gap if side == 0 else 16 + gap; leaf = Spr(16, 26)
        leaf.box(0, 0, 16, 26, STEEL, STEEL_HI, STEEL_LO); leaf.box(3, 3, 10, 8, STEEL_LO, INK, STEEL_HI); leaf.rect(0, 14, 16, 4, c); leaf.rect(0, 14, 16, 1, mix(c, "#ffffff", .4)); leaf.rect(0, 17, 16, 1, INK); leaf.box(3, 20, 10, 4, STEEL_LO, INK, STEEL_HI); leaf.rect(15 if side == 0 else 0, 0, 1, 26, INK)
        s.paste(leaf, x, 0)
    s.rect(0, 0, 32, 2, "#0d0a12"); return s


def gate(kind, f):
    """32x16, the same door seen from above, for the other three walls. The top edge faces the room."""
    c, s = SIGN[kind], Spr(32, 16); s.rect(0, 0, 32, 16, "#0d0a12")
    for i in range(5): s.rect(0, i * 3, 32, 3, mix("#0d0a12", c, .5 - i * .11))
    gap = (0, 5, 10, 14, 15)[f]
    for side in (0, 1):
        leaf = Spr(16, 12); leaf.box(0, 0, 16, 12, STEEL, STEEL_HI, STEEL_LO); leaf.rect(0, 4, 16, 4, c); leaf.rect(0, 4, 16, 1, mix(c, "#ffffff", .4)); leaf.rect(0, 7, 16, 1, INK); leaf.rect(15 if side == 0 else 0, 0, 1, 12, INK); leaf.rect(0, 11, 16, 1, INK)
        s.paste(leaf, -gap if side == 0 else 16 + gap, 2)
    return s


def sign(kind):
    """Hangs over the door: what waits behind it."""
    s = Spr(20, 14)
    if kind == "combat": s.box(5, 4, 10, 6, STEEL_LO); s.rect(7, 6, 6, 2, "#d8deec")
    if kind == "boss": s.grid(3, 1, ["...WWWWWWWW...", "..WWWWWWWWWW..", ".WWWWWWWWWWWW.", ".WWIIIWWIIIWW.", ".WWIRIWWIRIWW.", ".WWIIIWWIIIWW.", ".DWWWWIIWWWWD.", "..DWWWWWWWWD..", "..WIWIWWIWIW..", "..DIWIWWIWID..", "...D.D..D.D..."], {"W": "#ffe4e0", "D": "#b8707a", "I": "#3a0c18", "R": "#ff3d55"})
    if kind == "item": s.grid(4, 1, [".....XX.....", ".....YY.....", "....YYYY....", "XYYYYYYYYYYX", ".XYYYYYYYYX.", "..XYYYYYYX..", "...YYYYYY...", "..YYYYYYYY..", "..YYX..XYY..", ".XX......XX."], {"Y": "#ffc93c", "X": "#fff0b0"})
    if kind == "shop": s.oval(9.5, 6.5, 6.4, 6, "#b8801a"); s.oval(9, 6, 5.6, 5.2, "#ffc93c"); s.grid(7, 2, ["..I..", ".IIII", "I.I..", ".III.", "..I.I", "IIII.", "..I.."], {"I": "#7a5210"})
    return s.outline("#000000")


for k in SIGN:
    add("door_" + k, *[door(k, f) for f in range(5)]); add("gate_" + k, *[gate(k, f) for f in range(5)]); add("sign_" + k, sign(k))


########################################################### rooms with a purpose. Round pieces are one quarter, mirrored in code
def quarter(w, h, rings):
    """Top left quarter of stacked ovals: (radius, color) from the outside in."""
    s = Spr(w, h)
    for r, c in rings: s.oval(w - .5, h - .5, r, r * h / w, c)
    return s


def dais():  # under the chest
    s = quarter(52, 38, [(51, INK), (50, "#8a7a5c"), (49, "#5c5266"), (42, INK), (41, "#c9b88a"), (40, "#7a6f86"), (30, "#5c5266"), (29, "#6a6078")])
    for k in range(5): a = k * .34 + .1; s.line(51 - math.cos(a) * 31, 37 - math.sin(a) * 22, 51 - math.cos(a) * 39, 37 - math.sin(a) * 28, "#5c5266")
    for k in range(4): a = k * .42 + .15; s.rect(51 - math.cos(a) * 45, 37 - math.sin(a) * 33, 3, 2, "#ffc93c")
    return s


def lift():  # where a floor starts
    s = quarter(44, 33, [(43, INK), (42, STEEL), (41, STEEL_HI), (40, STEEL), (35, INK), (34, "#2a2d38"), (24, STEEL_LO), (22.5, "#2a2d38")])
    for k in range(4): a = k * .45 + .12; s.rect(43 - math.cos(a) * 38 - 1, 32 - math.sin(a) * 28.5 - 1, 3, 3, "#ffc93c")
    s.rect(30, 32, 14, 1, STEEL_HI); s.rect(43, 22, 1, 11, STEEL_HI); return s


def shoprug():
    s = Spr(72, 40); s.rect(1, 1, 71, 39, INK); s.rect(2, 2, 70, 38, "#1f5a40"); s.rect(4, 4, 68, 36, "#c9952c"); s.rect(5, 5, 67, 35, "#17402f"); s.rect(9, 9, 63, 31, "#1f5a40"); s.rect(10, 10, 62, 30, "#17402f")
    for k in range(9): s.rect(9 + k * 8, 6, 3, 2, "#2f7a56")
    for k in range(5): s.rect(6, 10 + k * 7, 2, 3, "#2f7a56")
    for k in range(3): s.line(71 - 14 - k * 12, 39, 71, 39 - 9 - k * 8, "#2f7a56" if k % 2 else "#1f5a40")
    return s


def awning():
    s = Spr(64, 22)
    for x in range(64):
        c = "#e0454e" if x // 8 % 2 else "#e8e2d4"; h = 17 + (2 if x % 8 in (2, 3, 4, 5) else 1 if x % 8 in (1, 6) else 0); s.rect(x, 3, 1, h, c); s.rect(x, 3, 1, 2, mix(c, "#ffffff", .3)); s.rect(x, 12, 1, h - 9, mix(c, INK, .25))
    s.rect(0, 1, 64, 2, "#5a6070"); return s.outline("#000000")


def shelf(n):
    s = Spr(44, 38); s.box(1, 4, 42, 33, "#6a4530", "#a8704a", "#3a2418")
    for y in (6, 17, 28): s.rect(3, y, 38, 8, "#2a1a14"); s.rect(3, y + 8, 38, 1, "#a8704a")
    r = random.Random(n + 3); C = ("#ff4d5e", "#ffc93c", "#4a9bff", "#4fd06b", "#c08aff", "#dfe5f0")
    for y in (6, 17, 28):
        x = 4
        while x < 37:
            c, w, h = r.choice(C), r.choice((3, 4, 5)), r.choice((4, 5, 6)); s.rect(x, y + 8 - h, w, h, c); s.rect(x, y + 8 - h, w, 1, mix(c, "#ffffff", .5)); s.rect(x + w - 1, y + 8 - h, 1, h, mix(c, INK, .4)); x += w + r.choice((1, 1, 2))
    return s.outline("#000000")


def arena():  # white, tinted by zone and drawn see-through
    s = Spr(132, 88); X, Y = 131.5, 87.5; 
    def band(r, w): ring_(s, X, Y, r, r * 88 / 132, w)
    band(130, 3); band(118, 1); band(92, 2)
    for k in range(19):
        a = k * math.tau / 72; q = 6 if k % 3 else 11
        for d in range(q): s.rect(X - math.cos(a) * (117 - d), Y - math.sin(a) * (117 - d) * 88 / 132, 1 if k % 3 else 2, 1, "#ffffff")
    for k in range(3):
        a = .3 + k * .48; x, y = X - math.cos(a) * 104, Y - math.sin(a) * 104 * 88 / 132
        for d in range(6): s.rect(x - d, y - 5 + d, d * 2 + 1, 1, "#ffffff"); s.rect(x - d, y + 5 - d, d * 2 + 1, 1, "#ffffff")
    return s


def ring_(s, cx, cy, rx, ry, w): s.oval(cx, cy, rx, ry, "#ffffff", lambda x, y: ((x - cx) / (rx - w)) ** 2 + ((y - cy) / (ry - w)) ** 2 > 1)


def banner():  # cloth in the boss's colors: white, tinted
    s = Spr(24, 36); s.rect(3, 3, 18, 26, "#d8d8d8"); s.rect(3, 3, 5, 26, "#ffffff"); s.rect(16, 3, 5, 26, "#a0a0a0")
    for k in range(9): s.rect(3 + k, 29, 1, 6 - k * 6 // 9, "#d8d8d8"); s.rect(20 - k, 29, 1, 6 - k * 6 // 9, "#a0a0a0")
    s.rect(5, 5, 14, 1, "#787878"); s.rect(1, 1, 22, 2, "#606060"); return s.outline("#000000")


add("dais", dais()); add("lift", lift()); add("shoprug", shoprug()); add("awning", awning()); add("shelf", shelf(0), shelf(1)); add("arena", arena()); add("banner", banner())


def chest(is_open):
    s = Spr(34, 32)
    s.box(3, 14, 28, 15, "#a8653a", "#d99a62", "#5a2c18"); s.rect(3, 20, 28, 2, "#ffc93c"); [s.rect(x, 14, 3, 15, "#ffc93c") for x in (6, 25)]
    if is_open:
        s.box(3, 3, 28, 8, "#7a4426", "#a8653a", "#5a2c18"); s.rect(5, 11, 24, 4, "#2a1410")
    else:
        s.box(3, 6, 28, 10, "#bf7a48", "#f0b478", "#6b3a20"); [s.rect(x, 6, 3, 10, "#ffc93c") for x in (6, 25)]; s.box(14, 13, 6, 7, "#ffc93c", "#fff0b0", "#b8801a"); s.rect(16, 16, 2, 2, INK)
    return s.outline()


def keeper(i):
    """The shopkeeper: a vending machine with a face."""
    s = Spr(48, 52)
    s.box(6, 5, 36, 42, "#2f9b6a", "#8af0bf", "#14553a"); s.rect(9, 45, 6, 4, "#3a3448"); s.rect(33, 45, 6, 4, "#3a3448")
    s.box(10, 9, 28, 13, INK); s.rect(12, 11, 24, 9, "#123f33")
    e = "#fff36b"
    if i == 1: s.rect(16, 15, 5, 1, e); s.rect(27, 15, 5, 1, e)
    else: s.rect(17, 13, 3, 4, e); s.rect(28, 13, 3, 4, e)
    s.rect(20, 18, 8, 1, e); s.px(19, 17, e); s.px(28, 17, e)
    s.box(10, 25, 20, 13, "#16262e", "#8af0bf"); [s.rect(12 + k * 6, 28, 4, 7, c) for k, c in enumerate(("#ff4d5e", "#ffc93c", "#4a9bff"))]; s.rect(11, 35, 18, 1, "#dfe5f0")
    s.box(32, 25, 6, 13, "#ffc93c"); s.rect(34, 27, 2, 4, INK); s.box(12, 40, 22, 4, INK)
    s.rect(12, 0, 24, 5, "#ff4d5e"); [s.rect(12 + k * 8, 0, 4, 5, "#ffffff") for k in range(3)]
    return s.outline()


def hatch(i):
    s = Spr(40, 32); s.oval(19.5, 15.5, 18, 14, "#5d6272"); s.oval(19.5, 14.5, 17, 13, "#8a92a5"); s.oval(19.5, 15.5, 14, 10.5, "#0d0a12")
    for k in range(4): s.oval(19.5, 17 + k, 11 - k * 2, 7 - k * 1.5, mix("#0d0a12", "#66ffb3", .16 + k * .13 + i * .05))
    s.rect(15, 5, 2, 16, "#c8cfdd"); s.rect(23, 5, 2, 16, "#c8cfdd"); [s.rect(15, 7 + k * 4, 10, 1, "#c8cfdd") for k in range(4)]
    for a in range(8): s.rect(19 + math.cos(a * .785) * 16, 15 + math.sin(a * .785) * 12, 2, 2, "#ffc93c")
    return s.outline()


def big_chest(stage):
    """100x84 chest for the opening animation. 0 closed, 1 straining open, 2 burst open."""
    s = Spr(100, 84); W1, W2, W3, Y, y, yl = "#a8562c", "#d98a50", "#5e2a16", "#ffc93c", "#b8801a", "#fff3b8"
    def bands(top, h, c=Y):
        for x in (14, 78): s.box(x, top, 8, h, c, yl, y); [s.rect(x + 3, top + 4 + k * 10, 2, 2, y) for k in range(max(1, h // 11))]
    if stage == 2:
        s.box(10, 2, 80, 20, W3, W1, "#3a170c"); s.rect(14, 5, 72, 13, "#7a3a1e"); bands(2, 20, "#d99a2b")
        s.rect(12, 22, 76, 26, "#fffbe0"); s.rect(12, 22, 76, 5, Y)
        for k in range(9): s.ball(17 + k * 8, 44 - (k * 5) % 4, 5, 4, Y)
        s.box(47, 34, 9, 9, "#4fe0c0", "#ffffff", "#1a7a68"); s.box(28, 36, 7, 7, "#ff5a8a", "#ffd0e0", "#8a1a40"); s.box(68, 36, 7, 7, "#6ab0ff", "#e0f0ff", "#2050a0")
    else:
        lift = 5 if stage == 1 else 0
        if stage == 1: s.rect(12, 34, 76, 14, "#fffbe0")
        s.oval(49.5, 34 - lift, 40, 24, W1, lambda x, yy: yy <= 38 - lift); s.oval(46, 24 - lift, 32, 11, W2, lambda x, yy: yy <= 22 - lift)
        for yy in (20, 28): s.rect(14, yy - lift, 72, 1, W3)
        for x in (14, 78): s.box(x, 19 - lift, 8, 21, Y, yl, y)
        s.rect(10, 37 - lift, 80, 4, Y); s.rect(10, 37 - lift, 80, 1, yl); s.rect(10, 40 - lift, 80, 1, y)
    s.box(10, 44, 80, 34, W1, W2, W3); [s.rect(12, yy, 76, 1, W3) for yy in (55, 66)]; [s.rect(12, yy + 1, 76, 1, W2) for yy in (55, 66)]
    bands(44, 34); s.rect(10, 44, 80, 4, Y); s.rect(10, 44, 80, 1, yl); s.rect(10, 74, 80, 4, y)
    if stage < 2:
        s.box(41, 36, 18, 20, Y, yl, y); s.oval(49.5, 43, 3, 3, INK); s.rect(48, 44, 4, 7, INK)
    else: s.box(41, 46, 18, 12, Y, yl, y); s.oval(49.5, 51, 2, 2, INK)
    return s.outline().thick()


add("bigchest", *[big_chest(i) for i in range(3)])
# one beam of light, brightest at the bottom center, rotated around that point in code
s = Spr(48, 200)
for yy in range(200):
    half = 1 + (199 - yy) * 22 / 199
    for x in range(48):
        if abs(x - 23.5) <= half: s.p[x, yy] = (255, 255, 255, int(255 * (yy / 199) ** 1.3) // 32 * 32)
add("ray", s)
add("chest", chest(False), chest(True)); add("keeper", keeper(0), keeper(1)); add("hatch", hatch(0), hatch(1))

def barrel(lit):
    s = Spr(20, 26); R = "#ff6a4a" if lit else "#d83a34"; t = "#ffd0b0" if lit else "#ff8a78"
    s.oval(9.5, 21, 7, 3, "#7a1c20"); s.rect(3, 6, 14, 15, R); s.rect(4, 6, 3, 15, t); s.rect(14, 6, 3, 15, "#8a2024"); s.oval(9.5, 5.5, 7, 3, "#f08a6a"); s.oval(9.5, 5.5, 5, 1.8, "#5a1418")
    for y in (9, 18): s.rect(3, y, 14, 1, "#5a1418")
    s.rect(6, 11, 8, 6, "#ffc93c"); s.grid(7, 11, ["..X...", ".XXX..", "XX.XX.", ".XXX..", "..X..."], {"X": INK}); s.rect(9, 1, 2, 3, "#5d6272")
    return s.outline()
def vent(hot):
    s = Spr(34, 24); s.oval(16.5, 11.5, 15.5, 10.5, "#17121f"); s.oval(16.5, 11, 14.5, 9.6, "#5d6272"); s.oval(16.5, 11.5, 12, 7.8, "#ffffff" if hot else "#0c0a12")
    for k in range(6): s.rect(6 + k * 4, 4, 2, 15, "#8c94a8"); s.rect(7 + k * 4, 4, 1, 15, "#4a4f62")
    s.oval(16.5, 11, 14.5, 9.6, "#5d6272", ) if False else None
    for a in range(8): s.px(16.5 + math.cos(a * .785) * 13.4, 11 + math.sin(a * .785) * 8.8, "#d8deec")
    return s
add("barrel", barrel(False), barrel(True)); add("vent", vent(False), vent(True))


def slime(f):
    """42x42 puddle that slows whoever stands in it. Bright on purpose: this one matters."""
    s = Spr(42); zones.blob(s, 20.5, 21.5, 19.5, 18.5, "#22380f", 4, .12); zones.blob(s, 20.5, 20, 18.5, 17.5, "#4f8a1e", 4, .12); zones.blob(s, 18.5, 18, 13, 11, "#6cab2a", 7, .3)
    for k, (x, y) in enumerate(((11, 14), (27, 12), (20, 26), (31, 25), (11, 28))):
        q = (f + k * 3) % 4
        if q < 3: s.oval(x, y, 1.6 + q * .9, 1.4 + q * .8, "#22380f"); s.oval(x, y - .5, 1 + q * .9, .9 + q * .8, "#9fdc48"); s.px(x - q / 2, y - 1 - q / 2, "#e6ffb0")
        else: [s.px(x + a, y + b, "#c8f58a") for a, b in ((-4, 0), (4, 0), (0, -4), (0, 3))]
    s.oval(14, 11, 4, 1.6, "#c8f58a"); return s


def sink(f):
    """42x42 quicksand, rings going down the middle."""
    s = Spr(42)
    for y in range(42):
        for x in range(42):
            d, a = math.hypot(x - 20.5, y - 20.5), math.atan2(y - 20.5, x - 20.5)
            if d < 20.5:
                v = (d / 5 + a / math.tau * 2 + f / 4) % 1; s.px(x, y, "#2a1a10" if d < 3 else "#4a321c" if d > 19.3 or d < 5 else "#c99a5c" if v < .22 else "#8a6236" if v < .62 else "#6e4c2a")
    return s


def emitter(f):
    s = Spr(14, 18); s.box(1, 1, 12, 16, "#5a6070", "#aab2c0", "#2a2d38"); s.rect(3, 5, 8, 8, INK); s.oval(6.5, 8.5, 2.6, 2.6, "#ff4d5e" if f else "#5a1a2a"); s.px(6, 8, "#ffd0d6" if f else "#8a3a4a"); [s.px(x, y, "#ffc93c") for x in (2, 11) for y in (3, 14)]
    return s.outline("#000000")


add("slime", *[slime(f) for f in range(4)]); add("sink", *[sink(f) for f in range(4)]); add("emitter", emitter(0), emitter(1))
