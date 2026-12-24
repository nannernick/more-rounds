"""Explosions, bullets, status effects, ghosts, turrets and other animated bits."""
import random
from kit import *
import big

STYLES = {
    "Fire": ("#fff6c0", "#ffc14d", "#ff6a2b", "#8a2a18"), "Frost": ("#ffffff", "#b8f0ff", "#5fc4f0", "#2f6fa8"),
    "Samurai": ("#f2fff4", "#a8ffc4", "#58e08a", "#0f4a34"), "Blood": ("#ffe0e6", "#ff6a84", "#d8183c", "#5a0a1c"), "Toxic": ("#f4ffd0", "#c8f56a", "#7fc93a", "#2f5a18"), "shock": ("#ffffff", "#e2c8ff", "#a86bff", "#4a2299"), "boom": ("#ffffff", "#ffe27a", "#ff9a2b", "#5a4a50"),
    "enemy": ("#ffffff", "#ffb0b8", "#ff3d55", "#7a1a30"),
}


def star(s, x, y, pts, r, q, c, turn=0.0):  # solid spiky star
    for j in range(s.h):
        for i in range(s.w):
            d, a = math.hypot(i - x, j - y), (math.atan2(j - y, i - x) + turn) * pts / math.tau % 1
            if d <= q + (r - q) * abs(a * 2 - 1) ** 1.6: s.px(i, j, c)


def boom(style, f):
    """A burst, then a rolling ball of lit lobes, then a ring of separate smoking puffs."""
    rng = random.Random(4); s = Spr(64); c = STYLES[style]; m = 31.5
    if f == 0:
        for r, q, k in ((25, 13, "#000000"), (23, 11, c[2]), (18, 9, c[1]), (13, 7, c[0])): star(s, m, m, 8, r, q, k, .4)
        return s
    reach, size = (0, 12, 17, 20, 23, 25)[f], (0, 10, 11, 9, 7.4, 4.6)[f]
    lobes = []
    for i in range(11):
        a, k = i * math.tau / 11 + rng.random() * .25, .84 + rng.random() * .2
        lobes.append((m + math.cos(a) * reach * k, m + math.sin(a) * reach * k - f * .5, size * ((.72 + rng.random() * .45) if f < 3 else (.45 + rng.random() * .75))))
    if f < 4: lobes += [(m + math.cos(i * 2.1) * reach * .42, m + math.sin(i * 2.1) * reach * .42, size * (1.05, 1, .8)[f - 1]) for i in range(3)]
    lobes.sort(key=lambda b: b[1])
    for x, y, r in lobes: s.oval(x, y, r + 1.6, r + 1.6, "#000000" if f < 5 else c[3])
    tone = ((c[2], c[1], c[0]), (mix(c[3], c[2], .6), c[2], c[1]), (c[3], c[2], c[1]), (c[3], c[2], c[1]), (c[3], mix(c[3], c[2], .5), c[2]))[f - 1]
    for x, y, r in lobes: s.oval(x, y, r, r, tone[0])
    for x, y, r in lobes:
        if r > 2: s.oval(x - r * .16, y - r * .18, r * .72, r * .72, tone[1])
    for x, y, r in lobes:
        if r > 3: s.oval(x - r * .26, y - r * .3, r * (.42 if f < 3 else .32), r * (.42 if f < 3 else .32), tone[2])
    if f > 2:  # the middle burns out first, which leaves curling wisps
        for x, y, r in lobes: s.oval(m + (x - m) * (.62, .72, .8)[f - 3], m + (y - m) * (.62, .72, .8)[f - 3], r * (.55, .85, .9)[f - 3], r * (.55, .85, .9)[f - 3], "#00000000")
        s.oval(m, m, (9, 14, 18)[f - 3], (8, 13, 17)[f - 3], "#00000000")
    return s


for k in STYLES: add("boom_" + k, *[boom(k, f) for f in range(6)])


def bullet(kind, f):
    s = Spr(20, 10)
    if kind == "Fire": s.oval(12, 4.5, 4, 3, "#ff6a2b"); s.oval(13, 4.5, 2.6, 2, "#ffc14d"); s.rect(13, 4, 2, 1, "#ffffff"); s.rect(3 + f, 4, 5, 2, "#ff6a2b"); s.px(1 + f * 2, 3, "#ff9a2b")
    elif kind == "Storm": s.rect(4, 4, 13, 2, "#ffffff"); s.rect(2, 3 + f, 6, 1, "#c79bff"); s.rect(8, 5 + f, 7, 1, "#c79bff"); s.rect(10, 3, 6, 1, "#c79bff")
    elif kind == "Frost": s.grid(2, 2, ["....bbbbbWW.....", ".bbbbWWWWWWWWb..", "bbWWWWWWWWWWWWWb", ".bbbbbWWWWWWbb..", "....bbbbbbb....."], {"b": "#5fc4f0", "W": "#e9fbff"})
    elif kind == "Samurai": [s.rect(13 - abs(y - 4.5) * 1.1 - (3 + f), y, 4 + f, 1, "#58e08a") or s.rect(14 - abs(y - 4.5) * 1.1, y, 2, 1, "#f2fff4") for y in range(1, 9)]
    elif kind == "Blood": s.rect(7, 3, 8, 4, "#d8183c"); s.rect(15, 4, 2, 2, "#ff8aa0"); s.rect(8, 3, 7, 1, "#ffb0c0"); s.rect(2 + f, 4, 6, 2, "#8a1028"); s.px(4 - f * 2, 6 + f, "#d8183c"); s.px(1 + f, 3, "#d8183c")
    else: s.rect(8, 3, 7, 4, "#ffc93c"); s.rect(15, 4, 2, 2, "#fff6c0"); s.rect(8, 3, 7, 1, "#fff0b0"); s.rect(3 + f, 4, 5, 1, "#ff9a2b")
    return s


for k in ("Fire", "Storm", "Frost", "Steel", "Blood", "Samurai"): add("shot_" + k, bullet(k, 0), bullet(k, 1))
def orb(f): s = Spr(16); s.oval(7.5, 7.5, 6, 6, "#7a1a30"); s.oval(7.5, 7.5, 4.8, 4.8, "#ff6a7e" if f else "#ff3d55"); s.oval(7.5, 7.5, 3, 3, "#ffffff"); return s.outline("#000000")
add("orb", orb(0), orb(1))


def saw(f):
    s = Spr(28)
    for t in range(8):
        a = f * .26 + t * math.pi / 4
        s.line(13.5 + math.cos(a) * 8, 13.5 + math.sin(a) * 8, 13.5 + math.cos(a + .25) * 11.5, 13.5 + math.sin(a + .25) * 11.5, "#ffd0d6", 3)
    s.ball(13.5, 13.5, 9, 9, "#ff6a7e"); s.oval(13.5, 13.5, 3, 3, INK)
    return s.outline("#7a1a30")


add("saw", saw(0), saw(1), saw(2))


def muz(core, f):  # points right, the barrel end is the left edge
    s = Spr(32, 24); y = 11.5; c = STYLES[{"Storm": "shock", "Steel": "boom"}.get(core, core)]; k = (1, .72, .42)[f]
    def spike(a, ln, w, col): [s.oval(2 + math.cos(a) * ln * i / 12, y + math.sin(a) * ln * i / 12, max(.6, w * (1 - i / 12)), max(.6, w * (1 - i / 12)), col) for i in range(13)]
    if core == "Fire":  # a ragged tongue of flame
        for ln, w, col, o in ((28, 8, c[2], 0), (22, 5.6, c[1], 1), (14, 3.6, c[0], 1)):
            for a in (-.42, 0, .42): spike(a, ln * k * (1 if a == 0 else .72), w * (.55 + .45 * k), col)
        if f: s.oval(5, y, 2 + f * 2, 2 + f, "#00000000")
    elif core == "Storm":  # forked bolt
        rng = random.Random(f + 2)
        for a in (-.7, 0, .7):
            x0, y0 = 2, y
            for i in range(4 if a == 0 else 3):
                x1, y1 = x0 + 6.5 * k * math.cos(a), y0 + 6.5 * k * math.sin(a) + rng.choice((-3, 3)) * k
                s.line(x0, y0, x1, y1, c[2], 4 if f == 0 else 3); s.line(x0, y0, x1, y1, c[0], 2 if f == 0 else 1); x0, y0 = x1, y1
        s.oval(4, y, 4.5 * k, 4.5 * k, c[0])
    elif core == "Frost":  # long flat blast with ice needles
        for a, ln in ((-.95, 13), (.95, 13), (-.45, 19), (.45, 19), (0, 30)): spike(a, ln * k, 3.6 * k + 1, c[2])
        for a, ln in ((-.45, 14), (.45, 14), (0, 26)): spike(a, ln * k, 2.2 * k + .5, c[0])
    elif core == "Blood":  # crossed slash
        for a, ln in ((-1.1, 12), (1.1, 12), (0, 24)): spike(a, ln * k, 4.4 * k, c[2])
        for a, ln in ((-1.1, 7), (1.1, 7), (0, 17)): spike(a, ln * k, 2.4 * k, c[0])
        for i in range(3): s.rect(18 + i * 4 - f * 2, y - 6 + i * 5, 2, 2, c[2])
    else:  # short, square and dirty
        s.oval(8 * k + 1, y, 9 * k, 7 * k, c[2]); star(s, 8 * k + 1, y, 6, 14 * k, 6 * k, c[1], f * .5); s.oval(7 * k + 1, y, 5 * k, 4 * k, c[0])
    return s.outline("#000000") if f < 2 else s


for k in ("Fire", "Storm", "Frost", "Steel", "Blood"): add("muz_" + k, *[muz(k, f) for f in range(3)])


def hit(kind, f):  # where a shot lands
    s = Spr(28); m = 13.5; c = STYLES[{"Storm": "shock", "Steel": "boom", "crit": "boom"}.get(kind, kind)]; r = (7, 11, 12, 12)[f]
    if kind == "Fire":
        for i in range(6 if f else 1): a = i * 1.05 + .3; d = (0, 5, 8, 10)[f]; w = (6, 4, 2.6, 1.3)[f]; s.oval(m + math.cos(a) * d, m + math.sin(a) * d - f, w, w, c[2]); s.oval(m + math.cos(a) * d, m + math.sin(a) * d - f, w * .55, w * .55, c[1 if f else 0])
    elif kind == "Storm":
        rng = random.Random(f)
        for i in range(5):
            a = i * 1.257 + f; x, y = m + math.cos(a) * (0, 2, 5, 8)[f], m + math.sin(a) * (0, 2, 5, 8)[f]
            for _ in range(2): a2 = a + rng.choice((-.7, .7)); x1, y1 = x + math.cos(a2) * r * .45, y + math.sin(a2) * r * .45; s.line(x, y, x1, y1, c[1 if f < 2 else 2], 2 if f < 2 else 1); x, y = x1, y1
        if f < 2: s.oval(m, m, 4 - f, 4 - f, c[0])
    elif kind == "Frost":
        for i in range(6):
            a = i * 1.047 + .26; d = (0, 3, 7, 10)[f]; ln = (6, 7, 4, 2)[f]
            s.line(m + math.cos(a) * d, m + math.sin(a) * d, m + math.cos(a) * (d + ln), m + math.sin(a) * (d + ln), c[1], 3 if f < 2 else 2); s.line(m + math.cos(a) * d, m + math.sin(a) * d, m + math.cos(a) * (d + ln * .5), m + math.sin(a) * (d + ln * .5), c[0], 1)
    elif kind == "Samurai":  # one clean cut, then it opens
        ln, w = (13, 13, 12, 9)[f], (3.4, 2.4, 1.4, .7)[f]
        for i in range(-24, 25): q = i / 24; ww = max(.5, w * (1 - q * q)); s.oval(m + q * ln, m - q * ln * .3, ww * .7, ww, c[2] if f > 1 else c[1])
        for i in range(-18, 19): q = i / 18; ww = max(.4, w * .5 * (1 - q * q)); s.oval(m + q * ln, m - q * ln * .3, ww, ww, c[0]) if f < 3 else None
        for i in range(4 if f else 0): a = i * 1.6 + .5; d = (0, 5, 8, 11)[f]; s.rect(m + math.cos(a) * d, m + math.sin(a) * d, 2, 2, c[1])
    elif kind == "Blood":
        for i in range(7): a = i * .9 + .2; d = (1, 5, 8, 10)[f] * (.7 + i % 3 * .2); w = (3.4, 2.6, 1.8, 1)[f]; s.oval(m + math.cos(a) * d, m + math.sin(a) * d + f, w, w, c[2]); s.px(m + math.cos(a) * d - 1, m + math.sin(a) * d + f - 1, c[1])
    else:
        big = kind == "crit"; star(s, m, m, 4, (9, 13, 13, 9)[f] if big else (7, 9, 8, 5)[f], (3.4, 3, 1.6, .8)[f] if big else (2.6, 2, 1.2, .6)[f], c[1], math.pi / 4 * 0 if big else .8)
        if f < 3: star(s, m, m, 4, (6, 9, 7)[f], (2.4, 1.8, 1)[f], c[0], 0 if big else .8)
    return s.outline("#000000") if f < 2 and kind != "Storm" else s


for k in ("Fire", "Storm", "Frost", "Steel", "Blood", "Samurai", "crit"): add("hit_" + k, *[hit(k, f) for f in range(4)])


def smoke(f):  # white and gray, tinted in the game
    s = Spr(26); m = 12.5; r = (8, 8.5, 7.5, 5, 2.6)[f]; lobes = [(m - r * .55, m + r * .2, r * .62), (m + r * .6, m + r * .15, r * .55), (m + r * .1, m - r * .4, r * .7), (m, m + r * .35, r * .6)]
    if f > 2: lobes = [(m + (x - m) * 1.5, m + (y - m) * 1.5, q * .8) for x, y, q in lobes]
    for x, y, q in lobes: s.oval(x, y, q + 1, q + 1, "#6a6a72")
    for x, y, q in lobes: s.oval(x, y, q, q, "#b4b4bc")
    for x, y, q in lobes: s.oval(x - q * .25, y - q * .3, q * .55, q * .55, "#ffffff") if q > 2 else None
    return s


add("smoke", *[smoke(f) for f in range(5)])
def gob(f): s = Spr(13); r = (4.6, 3.4, 2.4)[f]; s.oval(6, 6, r, r, "#a8a8a8"); s.oval(5.6, 5.4, r * .72, r * .72, "#ffffff"); return s.outline("#000000")
add("gob", gob(0), gob(1), gob(2))  # wet lump, tinted
def leaf(f): s = Spr(13, 9); s.oval(6, 4, 4.6, 2.6 - f * .8, "#4fa84a"); s.oval(5, 3.4, 2.4, 1.1, "#9be07a"); s.line(2, 4, 10, 4, "#2a6a30"); return s.outline("#000000")
add("leaf", leaf(0), leaf(1))


for n, r in (("puff", 6),):
    fr = []
    for f in range(4):
        s = Spr(16); k = r - f * 1.4; s.oval(7.5 - f, 7.5 + f * .5, k, k, "#ffffff"); s.oval(9 + f, 7 - f, k * .6, k * .6, "#ffffff"); fr.append(s)
    add(n, *fr)
s = Spr(4); s.rect(0, 0, 4, 4, "#ffffff"); add("px", s)
s = Spr(28, 12); s.oval(13.5, 5.5, 13, 5, "#000000"); add("shadow", s)
s = Spr(64); s.oval(31.5, 31.5, 31.5, 31.5, "#ffffff"); add("disc", s)
s = Spr(64); s.oval(31.5, 31.5, 31.5, 31.5, "#ffffff"); s.oval(31.5, 31.5, 29, 29, "#00000000"); add("ring", s)


def flame(f):
    s = Spr(14, 16); w = [0, 1, 0, -1][f]
    s.grid(1, 1, ["......R.....", "..R..RR.....", "..RR.RRR....", ".RRRRROR..R.", ".RROROORR.R.", "RRROOOOORRR.", "RROOOYOOORR.", "RROOYYYOORR.", "RROYYWYYOR..", ".RROYWWYRR..", "..RROYYRR..."], {"R": "#ff4a1c", "O": "#ff9a2b", "Y": "#ffe27a", "W": "#ffffff"})
    return s if w == 0 else s.flip() if w == 1 else s


add("flame", flame(0), flame(1))


def ghost(f):
    s = Spr(22, 24); s.oval(10.5, 9, 8, 8, "#c8f4ff"); s.rect(3, 9, 16, 9, "#c8f4ff")
    for i in range(4): s.rect(3 + i * 4, 18, 4, 2 + (i + f) % 2 * 2, "#8fd8f0")
    s.rect(7, 8, 3, 4, INK); s.rect(13, 8, 3, 4, INK); s.oval(11, 14, 1.6, 1.6, INK); s.rect(4, 5, 2, 5, "#ffffff")
    return s.outline("#2f6fa8")


add("ghost", ghost(0), ghost(1))


def bat(f):
    s = Spr(26, 18); c, d, k = "#4a2a5c", "#2a1638", 0 if f else 5
    for x, m in ((12, -1), (13, 1)): [s.line(x + m * 2, 8, x + m * (4 + i * 3), 3 + k + abs(i - 1) * 3, d if i % 2 else c, 3) for i in range(3)]; s.rect(x + m * 9, 5 + k, 2, 3, "#d8183c")
    s.oval(12.5, 9, 4, 4, c); s.rect(9, 3, 2, 4, c); s.rect(15, 3, 2, 4, c); s.rect(10, 8, 2, 2, "#ff3a5a"); s.rect(14, 8, 2, 2, "#ff3a5a"); s.px(11, 11, "#ffffff"); s.px(14, 11, "#ffffff")
    return s.outline()


add("bat", bat(0), bat(1))
t = Spr(16); t.ball(7.5, 7.5, 6, 6, "#7fc93a"); t.oval(5, 5, 1.6, 1.2, "#f4ffd0"); t.oval(10, 10, 1.4, 1.4, "#3a661c"); add("goo", t.outline())
def card(f): s = Spr(12, 14); w = (8, 3)[f]; s.rect(6 - w // 2, 1, w, 11, "#fffaf0"); s.rect(6 - w // 4, 4, max(1, w // 2), 4, "#ff3d55"); return s.outline("#7a1a30")
add("card", card(0), card(1))
def chip(f): s = Spr(13); s.oval(6, 6, 5, 5, "#fffaf0"); [s.rect(6 + math.cos(a * 1.05 + f * .5) * 4.4 - .5, 6 + math.sin(a * 1.05 + f * .5) * 4.4 - .5, 2, 2, "#ff3d55") for a in range(6)]; s.oval(6, 6, 2.4, 2.4, "#ff3d55"); return s.outline("#7a1a30")
add("chip", chip(0), chip(1))
def petal(f): s = Spr(12, 9); s.oval(5.5, 4, 4.6, 3 - f * .6, "#ff8ac0"); s.oval(4.5, 3.4, 2, 1.2, "#ffe0f0"); s.rect(8, 4, 3, 1, "#ff3d85"); return s.outline("#7a1a50")
add("petal", petal(0), petal(1))
def needle(f): s = Spr(15, 7); s.rect(2, 2, 9, 3, "#ffe9b0" if f else "#fff6d8"); s.rect(2, 4, 9, 1, "#c98a4a"); s.rect(11, 3, 3, 1, "#ffffff"); s.rect(1, 2, 1, 3, "#4fa84a"); return s.outline("#5a2a10")
add("needle", needle(0), needle(1))
def clod(f): s = Spr(14); s.ball(6.5, 6.5, 5, 5, "#d8a45a"); [s.px(6 + math.cos(a * 1.3 + f) * 3.4, 6 + math.sin(a * 1.3 + f) * 3.4, "#8a5a2a") for a in range(5)]; s.rect(4, 3, 2, 2, "#ffe9b8"); return s.outline("#5a2a10")
add("clod", clod(0), clod(1))
def rat(f):  # from above, running right
    s = Spr(19, 11); [s.rect(x, y, 2, 1, "#ff9aa6") for x, y in (((5, 2), (11, 8)) if f else ((5, 8), (11, 2)))]; s.oval(8, 5, 4.6, 2.6, "#8a7484"); s.oval(8, 4.4, 3, 1.2, "#b8a0b0"); s.oval(13.4, 5, 2.4, 2, "#8a7484"); s.rect(12, 2, 2, 2, "#ff9aa6"); s.rect(12, 7, 2, 2, "#ff9aa6"); s.px(15, 4, "#ff3d55"); s.px(15, 6, "#ff3d55"); s.px(16, 5, "#ffd0d8")
    [s.px(x, 5 + (x + f) % 2, "#ff9aa6") for x in range(1, 4)]; return s.outline("#3a1420")
add("rat", rat(0), rat(1))
def bar(f): s = Spr(9, 19); s.rect(2, 1, 5, 17, "#8c94a8"); s.rect(3, 1, 1, 17, "#ffffff" if f else "#e6ebf5"); s.rect(6, 1, 1, 17, "#4d5263"); s.rect(1, 8, 7, 3, "#ff3d55"); s.rect(2, 8, 3, 1, "#ff9aa6"); return s.outline("#2a0a14")
add("bar", bar(0), bar(1))
def die(n):  # seen from above
    s = Spr(20); s.box(2, 2, 16, 16, "#fffaf0", "#ffffff", "#c8bfae"); [s.rect(x, y, 3, 3, "#e0244a") for x, y in {3: ((4, 4), (8, 8), (13, 13)), 4: ((4, 4), (13, 4), (4, 13), (13, 13)), 5: ((4, 4), (13, 4), (8, 8), (4, 13), (13, 13)), 6: ((4, 4), (13, 4), (4, 8), (13, 8), (4, 13), (13, 13))}[n]]; return s.outline()
add("die", *[die(n) for n in (3, 4, 5, 6)])


def drone(f):
    s = Spr(20, 16); w = 7 if f else 4
    s.rect(5 - w // 2, 2, w, 1, "#dfe5f0"); s.rect(15 - w // 2, 2, w, 1, "#dfe5f0"); s.rect(4, 3, 2, 3, "#5d6272"); s.rect(14, 3, 2, 3, "#5d6272")
    s.box(4, 6, 12, 6, "#e0913f", "#ffd08a", "#7a3b1f"); s.rect(7, 8, 6, 2, INK); s.rect(10, 8, 2, 2, "#66ffb3"); s.rect(9, 12, 2, 2, "#5d6272")
    return s.outline()


add("drone", drone(0), drone(1))
s = Spr(24); s.line(4, 20, 11, 12, "#5d6272", 3); s.line(19, 20, 12, 12, "#5d6272", 3); s.ball(11.5, 11, 7, 6, "#4a78c8"); s.oval(11.5, 10, 3, 3, "#9cc0ff"); add("turret", s.outline())
s = Spr(24, 10); s.box(8, 2, 14, 5, "#8a92a5"); s.rect(20, 1, 2, 7, "#5d6272"); add("turret_gun", s.outline())
s = Spr(12); s.ball(5.5, 5.5, 4, 4, "#7a9e5a"); s.rect(4, 0, 4, 2, "#8a92a5"); add("nade", s.outline())
m = Spr(40); m.line(38, 2, 20, 20, "#ff6a2b", 11); m.line(38, 2, 20, 20, "#ffc14d", 6); m.ball(14, 26, 10, 10, "#8a4a35"); [m.oval(x, y, 2, 2, "#4d2615") for x, y in ((11, 26), (17, 30), (16, 21))]; add("meteor", m.outline())
s = Spr(13); [s.rect(x, y, w, h, "#ffffff") for x, y, w, h in ((6, 1, 1, 3), (6, 9, 1, 3), (1, 6, 3, 1), (9, 6, 3, 1))]; add("cross", s.outline("#000000", True))
s = Spr(9, 7); s.grid(1, 1, ["YYYYYYY", ".YYYYY.", "..YYY..", "...Y..."], {"Y": "#ffffff"}); add("arrow", s.outline())
s = Spr(9, 5); s.oval(4, 2, 4, 2, "#ffc93c"); add("casing", s)

# Blackout rooms: darkness with a dithered hole around you
D = Spr(120, 120); BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
for y in range(120):
    for x in range(120):
        d = math.hypot(x - 59.5, y - 59.5) / 59
        if (d - .45) / .5 > (BAYER[y % 4][x % 4] + .5) / 16: D.px(x, y, "#05030c")
add("dark", D)

# ---------------------------------------------------------------- boxing gloves: on the hands, and hung up in the HUD while the gun is away
def glove(f, s=None, x=0, y=0, k=1.):  # knuckles to the right. f 1: fury
    c = ("#d8283a", "#ff7a80", "#8a1424") if not f else ("#ff8a1c", "#fff0a0", "#c42a10"); s = s or Spr(17, 14); o = lambda cx, cy, rx, ry, t: s.oval(x + cx * k, y + cy * k, rx * k, ry * k, t)
    s.rect(x + 1 * k, y + 4 * k, 4 * k, 7 * k, "#f4ecd6"); s.rect(x + 1 * k, y + 9 * k, 4 * k, 2 * k, "#b0a48c"); s.rect(x + 2 * k, y + 6 * k, 2 * k, max(1, k), c[2])
    o(10, 7, 5.6, 5.4, c[2]); o(10, 6.4, 5.4, 4.8, c[0]); o(8.4, 3.6, 3.4, 1.9, c[1]); o(7.4, 9.8, 3.4, 2.2, c[2]); o(7.4, 9.2, 3, 1.8, c[0]); s.rect(x + 7 * k, y + 8 * k, 3 * k, max(1, round(k * .6)), c[1]); return s
add("glove", *[glove(f).outline("#000000") for f in range(2)])
def hud_gloves(f):
    s = Spr(98, 48); s.line(22, 4, 49, 9, "#f4ecd6", 2); s.line(49, 9, 76, 4, "#f4ecd6", 2); s.oval(49, 9, 3, 3, "#ffc93c")
    a = Spr(98, 48); glove(f, a, 50, 7, 2.7); s.paste(a, 0, 0); s.im.alpha_composite(a.flip().im); s.p = s.im.load(); return s.outline().thick()
add("hud_Gloves", *[hud_gloves(f) for f in range(2)])

big.SECOND += [n for n in SHEET if n.startswith(("boom_", "muz_", "hit_"))] + ["smoke", "gob", "leaf"]


if __name__ == "__main__":
    preview([n for n in big.SECOND if n in SHEET and n.startswith(("boom_", "muz_", "hit_", "smoke", "gob", "leaf"))] + ["orb"], "/tmp/fx.png", 3, 12)
