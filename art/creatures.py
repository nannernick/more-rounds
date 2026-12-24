"""Every regular enemy and the bosses of the later zones, at twice the resolution (see heroes.py for the shading).
<Kind>_move x4 and <Kind>_wind x2, facing right. Small ones: 64x64, feet at y 58. Bosses: 160x160, feet at y 150."""
import random
from heroes import Fine, tones, TAU
from kit import *
S, C = math.sin, math.cos
MET, DK, LT, W = "#8c94a8", "#3a3448", "#d8deec", "#ffffff"


def small(): return Fine(64, 64, 6)
def leg2(s, x, y, fx, fy, c, r=2.2): s.limb(x, y, (x + fx) / 2 + (fx - x) * .25, (y + fy) / 2 - 3, r, r, c); s.limb((x + fx) / 2 + (fx - x) * .25, (y + fy) / 2 - 3, fx, fy, r, r * .6, c)
def eye(s, x, y, r, c, look=1, angry=0): s.blob(x, y, r, r, "#ffffff", .4); s.blob(x + look, y, r * .55, r * .6, c, .1); s.px(x + look, y - 1, W); (s.line(x - r, y - r - angry * .2, x + r, y - r + angry, INK, 2) if angry else None)


# ---------------------------------------------------------------- foundry crew, redrawn
def Chaser(t, wind):  # crab on six legs, claws first
    s = small(); b = abs(S(t * TAU * 2)) * 2; R = "#d8405c"
    for k, x in enumerate((18, 26, 38)): a = S(t * TAU * 2 + k * 2.1); leg2(s, x + 4, 42 + b, x - 7 + k * 8 + a * 4, 57 - max(0, C(t * TAU * 2 + k * 2.1)) * 5, "#6d7388")
    s.blob(30, 38 + b, 20, 13, "#7a2a44"); s.blob(30, 34 + b, 19, 12, R); s.blob(25, 29 + b, 9, 4.5, "#ff9aa6", .1)
    for x, y in ((15, 36), (22, 42), (34, 43), (43, 38)): s.rect(x, y + b, 2, 2, "#ffc0c8")
    s.rect(30, 36 + b, 19, 6, INK); g = "#ffffff" if wind else "#ffe27a"; s.rect(35, 37 + b, 4, 3, g); s.rect(43, 37 + b, 4, 3, g); s.line(33, 34 + b, 40, 36 + b, INK, 2); s.line(48, 33 + b, 43, 36 + b, INK, 2)
    for sd, (x, y) in ((1, (50, 30)), (0, (54, 45))):  # claws
        o = 5 if wind else 1.5 + S(t * TAU + sd); y += b - (4 if wind else 0); s.limb(42, 40 + b, x - 3, y + 2, 3, 2.6, "#6d7388"); s.blob(x, y, 5.5, 5, R); s.limb(x + 1, y - 2, x + 9, y - 3 - o, 2.6, .8, LT); s.limb(x + 1, y + 2, x + 9, y + 2 + o, 2.6, .8, MET)
    s.line(18, 26 + b, 14, 15 + b + S(t * TAU) * 2, MET, 2); s.blob(14, 14 + b + S(t * TAU) * 2, 2.4, 2.4, "#ffe27a", .3)
    return s
def Shooter(t, wind):  # bucket trooper, arm cannon
    s = small(); b = abs(S(t * TAU)) * 2; f = S(t * TAU) * 6; Y = "#e8ae38"
    for d, dark in ((-f, 1), (f, 0)): c = "#5a566e" if dark else "#7d7a98"; s.limb(28 + (0 if dark else 4), 42 + b, 26 + d + (0 if dark else 6), 54, 3, 2.6, c); s.plate(22 + d + (0 if dark else 6), 53, 11, 5, "#4a4560" if dark else "#6d6890")
    s.plate(17, 27 + b, 6, 14, "#5a566e"); s.blob(30, 36 + b, 12, 11, "#5d5878"); s.plate(20, 28 + b, 21, 6, Y); s.plate(25, 37 + b, 9, 6, "#ff4d5e" if wind else "#7a3b4a")
    s.plate(20, 7 + b, 24, 19, Y); s.rect(21, 8 + b, 22, 2, "#ffe9a8"); s.rect(28, 13 + b, 17, 7, INK); s.blob(39 if not wind else 40, 16.5 + b, 3.4, 3.2, "#ff4d5e", .3); s.px(39, 15 + b, W); s.rect(22, 21 + b, 20, 1, "#a8741e"); [s.rect(24 + k * 5, 23 + b, 3, 2, "#a8741e") for k in range(4)]; s.line(24, 7 + b, 21, 1 + b, MET, 2); s.blob(21, 1 + b, 2, 2, "#ff4d5e")
    k = 3 if wind else 0; s.limb(33, 36 + b, 43 - k, 38 + b, 4, 4, "#7d7a98"); s.plate(42 - k, 33 + b, 14, 10, MET); s.plate(54 - k, 31 + b, 5, 14, "#5d6272"); [s.rect(45 - k + j * 3, 35 + b, 1, 6, "#5d6272") for j in range(3)]
    if wind: s.blob(59 - k, 38 + b, 4.5, 4.5, "#ff8a96", .5); s.blob(59 - k, 38 + b, 2, 2, W, .5)
    return s
def Charger(t, wind):  # rhino truck with a drill for a horn
    s = small(); b = abs(S(t * TAU * 2)); P = "#8f5be0"
    for x in (15, 40): s.blob(x, 50, 9, 9, "#4a4d5e"); s.blob(x, 50, 5, 5, "#8a8f9e"); [s.line(x, 50, x + C(t * TAU + k * 2.09) * 6, 50 + S(t * TAU + k * 2.09) * 6, "#2b2e3b") for k in range(3)]
    s.blob(26, 34 + b, 22, 16, "#3f3154"); s.blob(25, 28 + b, 20, 13, P); s.limb(12, 20 + b, 32, 17 + b, 3.5, 2.5, "#c9a8ff", .15); s.rect(6, 37 + b, 38, 3, "#2c2140"); [s.rect(9 + k * 7, 38 + b, 3, 1, "#ffc93c") for k in range(5)]
    for k in range(3): s.plate(3 - k % 2, 19 + b + k * 6, 6, 5, MET); (s.poly("#ffb03b", (2 - k % 2, 20 + b + k * 6), (-5 - k * 2, 22 + b + k * 6), (2 - k % 2, 24 + b + k * 6)) if wind else None)
    s.rect(33, 27 + b, 13, 7, INK); s.blob(41, 30.5 + b, 3, 2.6, "#ff4d5e" if wind else "#ffe27a", .3); s.line(33, 24 + b, 46, 28 + b, "#2c2140", 3)
    sp = t * 8
    for i in range(17): h = 15 - i * .85; x = 45 + i; s.rect(x, 38 + b - h / 2, 1, h, LT if int(i + sp) // 2 % 2 else MET); s.rect(x, 38 + b + h / 2 - 1, 1, 1, "#4a4d5e")
    s.plate(42, 29 + b, 5, 18, "#ffc93c")
    return s
def Exploder(t, wind):  # a bomb with legs and no doubts
    s = small(); b = abs(S(t * TAU)) * 3; f = S(t * TAU) * 7; G = "#ff5a4a" if wind and int(t * 4) % 2 else "#46c768"
    for d, c in ((-f, "#33293f"), (f, "#5a5270")): s.limb(31, 44 + b, 30 + d, 55, 2.6, 2.4, c); s.limb(29 + d, 56, 35 + d, 56, 2.4, 2.4, c)
    s.blob(31, 33 + b, 18, 17.5, G); s.blob(24, 25 + b, 6, 4, "#ffffff", -.4); s.rect(13, 34 + b, 36, 5, "#33293f"); s.rect(13, 34 + b, 36, 1, "#6d6486"); [s.rect(16 + k * 7, 36 + b, 2, 2, "#ffc93c") for k in range(5)]
    for x in (33, 42): s.rect(x, 22 + b, 6, 10, "#fff6d0"); s.rect(x + 3, 25 + b, 3, 6, INK); s.px(x + 4, 26 + b, W)
    s.line(32, 21 + b, 39, 23 + b, INK, 2); s.line(48, 20 + b, 42, 23 + b, INK, 2); s.rect(30, 41 + b, 16, 5, INK); [s.rect(31 + k * 4, 41 + b, 3, 2 + k % 2, "#fff6d0") for k in range(4)]
    s.plate(25, 11 + b, 10, 6, MET); s.line(30, 11 + b, 36, 5 + b, "#d8c8a0", 2); r = 3.4 if int(t * 8) % 2 else 2.4; s.blob(37, 4 + b, r, r, "#ffb03b", .4); s.px(37, 4 + b, W)
    return s


# ---------------------------------------------------------------- the sewer
def Sludge(t, wind):  # slime with things floating in it
    s = small(); q = S(t * TAU) * 3; G = "#7fc93a"; w = 23 + q; h = 17 - q * .8 + (5 if wind else 0)
    s.blob(32, 57, w + 4, 3.4, "#4a7a22"); s.blob(32, 58 - h, w, h, G, 0, lambda x, y: y < 58); s.rect(32 - w, 56, w * 2, 2, "#3a661c"); [s.blob(x, 57, 4, 3, G) for x in (12 - q, 24, 42, 52 + q)]
    s.limb(20, 50, 28, 46, 1.4, 1.4, "#f4ecd6"); s.blob(19, 50, 2.2, 2, "#f4ecd6"); s.blob(29, 45, 2.2, 2, "#f4ecd6"); s.blob(44, 52, 3, 3, "#c8e89a", .1)
    y = 58 - h * 1.25; eye(s, 33, y, 5.5, "#2a4a10", 1.5, 2); eye(s, 45, y + 1, 4.8, "#2a4a10", 1.5, -2)
    s.poly("#2a4a10", (30, y + 9), (50, y + 9), (47, y + (19 if wind else 13)), (33, y + (19 if wind else 13))); [s.poly("#f4ecd6", (31 + k * 5, y + 9), (35 + k * 5, y + 9), (33 + k * 5, y + 12)) for k in range(4)]
    for k in range(3): a = (t + k * .33) % 1; s.blob(18 + k * 13, 54 - a * h * 1.6, 2 * (1 - a) + .8, 2 * (1 - a) + .8, "#d8f5a0", .3)
    s.limb(20, 58 - h * 1.7, 28, 58 - h * 1.85, 2.4, 1.6, "#e8ffc0", .4)
    return s
def Spitter(t, wind):  # sewer rat in a gas mask, tank on the back
    s = small(); b = abs(S(t * TAU)) * 2; f = S(t * TAU) * 6; F = "#8a7a86"
    p = (16, 48 + b)
    for k in range(1, 9): q = (16 - k * 1.7, 48 + b + S(t * TAU + k * .7) * 3 - k * .8); s.limb(*p, *q, 1.8 - k * .1, 1.7 - k * .1, "#d88a96"); p = q
    for d, c in ((-f, "#5a4e5a"), (f, F)): s.limb(27, 46 + b, 27 + d, 55, 3.4, 2.4, c); s.limb(26 + d, 57, 33 + d, 57, 1.6, 1.4, "#d88a96")
    s.blob(26, 40 + b, 13, 12, F); s.blob(31, 42 + b, 7, 8, "#b8a8ae"); s.plate(8, 24 + b, 11, 20, "#3f8f4a"); s.rect(10, 28 + b, 7, 11, "#1c3a1c"); h = 7 + S(t * TAU) * 2; s.rect(10, 39 + b - h, 7, h, "#b4ff4a"); s.plate(10, 20 + b, 7, 4, MET)
    s.blob(37, 26 + b, 12, 10, F); s.blob(29, 14 + b, 6, 7, F); s.blob(29, 15 + b, 3.4, 4.4, "#d88a96"); s.blob(41, 14 + b, 5, 6, "#76687a")
    s.blob(40, 25 + b, 4.6, 4.6, "#2b2e3b"); s.blob(40, 25 + b, 3.2, 3.2, "#b4ff4a" if not wind else "#ff5a4a", .3); s.blob(49, 25 + b, 3.4, 4, "#2b2e3b"); s.blob(49.5, 25 + b, 2, 2.6, "#b4ff4a" if not wind else "#ff5a4a", .3)
    s.limb(46, 32 + b, 54 + (4 if wind else 0), 34 + b, 5, 4, "#4a4d5e"); s.plate(53 + (4 if wind else 0), 30 + b, 4, 9, MET); s.limb(40, 34 + b, 18, 36 + b, 1.2, 1.2, "#2b2e3b")
    if wind: s.blob(62, 34 + b, 4, 4, "#b4ff4a", .4)
    return s


# ---------------------------------------------------------------- the casino
def Dealer(t, wind):  # a playing card in a waistcoat
    s = small(); b = abs(S(t * TAU)) * 2; f = S(t * TAU) * 6
    for d, c in ((-f, "#17152a"), (f, "#2c2848")): s.limb(30, 48 + b, 29 + d, 55, 2.4, 2.2, c); s.limb(28 + d, 57, 35 + d, 57, 2, 1.8, "#8a1c34")
    s.plate(15, 11 + b, 31, 38, "#f4ecd6"); s.rect(17, 13 + b, 27, 34, "#fffaf0"); s.rect(17, 13 + b, 27, 1, "#d0405a"); s.rect(17, 46 + b, 27, 1, "#d0405a")
    def heart(x, y, c="#e0244a"): s.grid(x, y, [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."], {"X": c})
    heart(18, 16 + b); s.poly("#2c2848", (17, 34 + b), (44, 34 + b), (44, 46 + b), (17, 46 + b)); s.poly("#fffaf0", (26, 34 + b), (36, 34 + b), (31, 42 + b)); s.poly("#e0244a", (25, 33 + b), (31, 36 + b), (37, 33 + b), (37, 38 + b), (31, 36 + b), (25, 38 + b))
    for x in (29, 38): s.rect(x, 21 + b, 4, 6, INK); s.px(x + 2, 22 + b, W)
    s.line(27, 18 + b, 33, 20 + b, INK, 2); s.line(43, 17 + b, 38, 20 + b, INK, 2); s.line(29, 30 + b, 41, 29 + b, INK, 2); s.rect(33, 30 + b, 2, 2, "#ffc93c")
    s.poly("#1f6b46", (20, 11 + b), (44, 9 + b), (52, 13 + b), (24, 14 + b)); s.rect(20, 9 + b, 25, 3, "#2f9b6a")  # dealer's visor
    s.limb(17, 32 + b, 10, 40 + b, 2.6, 2.2, "#2c2848"); s.blob(9, 41 + b, 3, 3, "#f4ecd6"); ay = 26 if wind else 36; s.limb(44, 33 + b, 52, ay + b, 2.6, 2.2, "#2c2848"); s.blob(53, ay + b, 3, 3, "#f4ecd6")
    for k in range(3): a = -.9 + k * .45 + (0 if wind else .5); x, y = 54 + C(a) * 8, ay + b + S(a) * 8; s.poly("#fffaf0", (x - 3, y - 4), (x + 3, y - 5), (x + 4, y + 3), (x - 2, y + 4)); s.rect(x, y - 1, 2, 2, "#e0244a" if k != 1 else INK)
    return s
def Roller(t, wind):  # an angry die
    s = small(); b = 0 if wind else abs(S(t * TAU)) * 5; R = "#e02a4a"; rt = tones(R); y = 14 - b + 3
    s.poly(rt[3], (12, y + 6), (28, y - 2), (54, y + 3), (40, y + 12)); s.poly(rt[1], (40, y + 12), (54, y + 3), (53, y + 30), (40, y + 40)); s.poly(rt[2], (12, y + 6), (40, y + 12), (40, y + 40), (13, y + 33)); s.line(12, y + 6, 40, y + 12, "#ffc0c8"); s.line(40, y + 12, 40, y + 40, "#ffc0c8"); s.line(40, y + 12, 54, y + 3, "#ffc0c8")
    [s.blob(x, y + v, 2.6, 1.6, W, .5) for x, v in ((25, 2), (33, 5), (41, 7), (31, 1), (43, 3))]
    for x, v in ((45, 20), (49, 26)): s.blob(x, y + v, 1.8, 2.6, W, .3)
    for x in (19, 30): s.blob(x, y + 17 + (x - 19) * .2, 4, 4.4, W, .5); s.rect(x, y + 16 + (x - 19) * .2, 3, 4, INK)
    s.line(14, y + 9, 22, y + 14, INK, 2); s.line(36, y + 13, 28, y + 16, INK, 2); m = 8 if wind else 5; s.poly(INK, (17, y + 26), (35, y + 29), (34, y + 29 + m), (18, y + 26 + m)); [s.poly(W, (18 + k * 4, y + 26 + k), (21 + k * 4, y + 27 + k), (19 + k * 4, y + 30 + k)) for k in range(4)]
    for x in (18, 36): s.limb(x, y + 36, x + S(t * TAU + x) * 3, 55, 2.4, 2.2, "#5a1424"); s.limb(x - 1 + S(t * TAU + x) * 3, 57, x + 6 + S(t * TAU + x) * 3, 57, 2, 2, "#17152a")
    if wind: [s.line(4 + k * 2, 26 + k * 9, 10 + k, 26 + k * 9, "#ffd0d8", 2) for k in range(3)]
    return s


# ---------------------------------------------------------------- the greenhouse
def Thorn(t, wind):  # flytrap in a cracked pot
    s = small(); sw = S(t * TAU) * 3; G = "#3fa84a"
    s.poly("#7a3a20", (17, 44), (47, 44), (43, 58), (21, 58)); s.poly("#c0683a", (18, 45), (36, 45), (34, 58), (22, 58)); s.plate(14, 40, 36, 6, "#d8814a"); s.line(26, 46, 29, 51, "#5a2412"); s.line(29, 51, 27, 57, "#5a2412"); s.blob(32, 41, 14, 3, "#3a2418")
    s.limb(32, 41, 28 + sw * .5, 30, 3, 3, G); s.limb(28 + sw * .5, 30, 32 + sw, 22, 3, 3.4, G); [s.poly("#c8f07a", (x, y), (x + d * 5, y - 2), (x, y + 3)) for x, y, d in ((29, 35, -1), (31, 31, 1), (29, 27, -1))]
    for d, a in ((-1, .2), (1, -.2)): s.poly(tones(G)[1 if d < 0 else 3], (32, 40), (32 + d * 12, 31 + sw * a), (32 + d * 22, 37 + sw * a), (32 + d * 10, 39))
    o = 11 if wind else 5 + S(t * TAU * 2) * 1.5; x, y = 34 + sw, 17
    s.blob(x, y + o * .5, 15, 8, "#c02a50", 0, lambda X, Y: Y > y); s.blob(x, y - o * .5, 15, 10, G, .05, lambda X, Y: Y < y - o * .2); s.blob(x, y + o * .6 + 1, 14, 7.5, G, -.1, lambda X, Y: Y > y + o * .4 + 2); s.poly("#7a1030", (x - 13, y - o * .3), (x + 14, y - o * .3), (x + 13, y + o * .5), (x - 11, y + o * .5))
    for k in range(6): X = x - 11 + k * 4.6; s.poly("#fff6d0", (X, y - o * .35 - 1), (X + 3, y - o * .35 - 1), (X + 1.5, y - o * .35 + 5)); s.poly("#fff6d0", (X + 1, y + o * .5 + 2), (X + 4, y + o * .5 + 2), (X + 2.5, y + o * .5 - 3))
    for X in (x - 4, x + 6): s.blob(X, y - o * .5 - 5, 2.6, 2.6, "#ffe27a" if not wind else "#ff4a4a", .4); s.px(X, y - o * .5 - 5, INK)
    return s
def Buzzer(t, wind):  # wasp
    s = small(); b = S(t * TAU) * 3; Y = "#ffc62e"; f = int(t * 8) % 2
    for k in range(2): s.blob(24 - k * 5, 16 + b + (6 if f else -2) + k * 3, 13, 5 if f else 8, "#d8f0ff", .2) if not k else s.blob(20, 20 + b + (4 if f else -4), 10, 4, "#a8d0f0", .1)
    tail = (8, 46 + b) if not wind else (46, 52 + b)
    m = (20, 38 + b) if not wind else (26, 45 + b); s.limb(30, 32 + b, *m, 8, 8.5, Y); s.limb(*m, *tail, 8, 2.6, Y); dx, dy = tail[0] - m[0], tail[1] - m[1]
    for k in range(4): X, Y2 = m[0] + dx * k * .27, m[1] + dy * k * .27; n = math.hypot(dx, dy); r = 7.6 - k * 1.6; s.line(X - dy / n * r, Y2 + dx / n * r, X + dy / n * r, Y2 - dx / n * r, "#2a1c10", 3)
    n = math.hypot(dx, dy); s.limb(*tail, tail[0] + dx / n * 9, tail[1] + dy / n * 9, 2, .6, LT)
    s.blob(36, 30 + b, 8, 7, "#3a2a18"); s.blob(46, 27 + b, 9, 8.4, Y); s.blob(50, 25 + b, 4.4, 5, "#c0203a", .1); s.px(51, 23 + b, W); s.px(52, 23 + b, W); s.line(45, 20 + b, 53, 22 + b, "#2a1c10", 2); s.line(46, 19 + b, 50, 10 + b, "#2a1c10"); s.line(42, 19 + b, 42, 10 + b, "#2a1c10"); s.poly("#2a1c10", (52, 31 + b), (58, 34 + b), (51, 34 + b)); [s.line(34 + k * 4, 36 + b, 32 + k * 5, 43 + b, "#2a1c10") for k in range(3)]
    return s


# ---------------------------------------------------------------- the space station
def Drifter(t, wind):  # jellyfish in a diving bowl
    s = small(); b = S(t * TAU) * 3 + 2; V = "#a05af0"
    for k in range(5):
        p = (20 + k * 6, 36 + b)
        for j in range(1, 7): q = (20 + k * 6 + S(t * TAU + j * .8 + k) * 3, 36 + b + j * (3.4 - (1 if wind else 0))); s.limb(*p, *q, 2.4 - j * .28, 2.2 - j * .28, ("#ff7ad8", V, "#6ae8ff")[k % 3]); p = q
    s.blob(32, 25 + b, 19, 17, "#24305a", -.2); s.blob(32, 27 + b, 13, 10, V); s.blob(32, 32 + b, 11, 5, "#ff7ad8"); [s.blob(x, 27 + b, 3.4, 4.4, "#ffffff", .5) for x in (30, 40)]; [s.rect(x + 1, 26 + b, 2, 4, INK) for x in (30, 40)]
    s.line(27, 21 + b, 33, 23 + b, INK, 2); s.line(45, 21 + b, 39, 23 + b, INK, 2)
    for a in range(200, 268, 4): r = math.radians(a); s.px(32 + C(r) * 16, 25 + b + S(r) * 14, W); s.px(32 + C(r) * 15, 25 + b + S(r) * 13, "#c8e8ff")
    s.plate(12, 38 + b, 40, 5, MET); [s.rect(15 + k * 7, 39 + b, 3, 2, "#6ae8ff" if (k + int(t * 4)) % 2 else "#ff7ad8") for k in range(5)]
    if wind: [s.line(32, 25 + b, 32 + C(a) * 20, 25 + b + S(a) * 18, "#6ae8ff") for a in (t * 9, t * 9 + 2.1, t * 9 + 4.2)]
    return s
def Orbiter(t, wind):  # surveillance satellite, one lens
    s = small(); b = S(t * TAU) * 2
    for d in (-1, 1): s.limb(32, 32 + b, 32 + d * 14, 32 + b, 2, 2, MET); x = 32 + d * 22 - 8; s.plate(x, 20 + b, 16, 24, "#1f3f8a"); [s.rect(x + 1, 21 + b + k * 6, 14, 1, "#6aa8ff") for k in range(4)]; s.rect(x + 7, 21 + b, 1, 22, "#6aa8ff"); s.poly("#9ac8ff", (x + 2, 22 + b), (x + 6, 22 + b), (x + 2, 28 + b))
    s.plate(21, 14 + b, 22, 8, "#e8ecf6"); s.blob(32, 32 + b, 14, 14, "#e8ecf6"); s.blob(33, 33 + b, 9.5, 9.5, "#2b2e3b"); c = "#ff3d55" if wind else "#ffb03b"; r = 7.5 if wind else 6; s.blob(34, 33 + b, r, r, c, .1); s.blob(35, 33 + b, r * .45, r * .45, "#fff6d0", .5); s.px(31, 29 + b, W); s.px(32, 29 + b, W)
    s.limb(28, 14 + b, 24, 5 + b, 1.2, 1, MET); s.blob(24, 5 + b, 2.6, 2.6, "#ff3d55" if int(t * 4) % 2 else "#7a1424", .2); s.limb(36, 14 + b, 41, 7 + b, 1.2, 1.2, MET); s.poly(LT, (37, 6 + b), (47, 4 + b), (43, 11 + b))
    s.plate(27, 46 + b, 10, 5, MET); a = 5 + (int(t * 8) % 2) * 3; s.poly("#6ae8ff", (28, 51 + b), (36, 51 + b), (32, 51 + a + b)); s.poly(W, (30, 51 + b), (34, 51 + b), (32, 49 + a + b))
    return s


# ---------------------------------------------------------------- bosses
def big(): return Fine(160, 160, 8)
def Warden(t, wind):  # a walking jail, someone is still inside
    s = big(); b = abs(S(t * TAU)) * 3; f = S(t * TAU) * 7; M, R = "#8c94a8", "#ff3d55"
    for d, x, c in ((-f, 56, "#4d5263"), (f, 96, M)): s.limb(x, 112 + b, x + d, 136, 11, 9, c); s.plate(x + d - 13, 134, 30, 9, "#5a566e"); s.plate(x + d - 15, 142, 34, 9, "#3a3448"); [s.rect(x + d - 11 + k * 9, 145, 4, 3, "#ffc93c") for k in range(3)]
    a = -30 if wind else 0; s.blob(24, 62 + b, 15, 13, "#5d6272"); s.limb(22, 68 + b, 20, 92 + b, 8, 9, "#4d5263"); s.blob(20, 104 + b, 13, 13, "#5d6272")  # far arm
    s.plate(34, 50 + b, 92, 72, "#3f3a52"); s.plate(40, 56 + b, 80, 60, "#57516e"); [s.rect(x, y + b, 4, 4, "#c3cad8") for x in (42, 114) for y in (58, 110)]; s.rect(34, 116 + b, 92, 6, "#2b2836"); [s.rect(38 + k * 11, 117 + b, 6, 3, "#ffc93c") for k in range(8)]
    s.rect(56, 64 + b, 52, 42, INK); s.blob(82, 85 + b, 18, 18, R if not wind else "#ffb0bc", .15); s.blob(82, 85 + b, 9, 9, "#ffd0d8", .5)  # the core
    for x, h in ((74, 9), (92, 9)): s.limb(x, 96 + b, x, 88 + b, 3, 3, "#1a1020", -1)  # hands on the bars
    [s.limb(60 + k * 9, 63 + b, 60 + k * 9, 107 + b, 1.8, 1.8, "#c3cad8") for k in range(6)]; s.rect(54, 62 + b, 56, 3, "#c3cad8"); s.rect(54, 105 + b, 56, 3, "#8a92a5"); s.plate(101, 80 + b, 9, 12, "#ffc93c"); s.rect(104, 84 + b, 3, 5, INK)
    s.blob(136, 60 + b, 19, 16, M); [s.limb(124 + k * 12, 52 + b, 122 + k * 14, 36 + b, 3.4, .6, "#e6ebf5") for k in range(3)]; [s.limb(12 + k * 11, 54 + b, 9 + k * 12, 40 + b, 3, .6, "#aab2c4") for k in range(3)]
    s.limb(138, 68 + b, 140, 90 + b + a * .6, 9, 10, "#6d7486"); s.blob(141, 104 + b + a, 16, 16, "#5d6272"); [s.limb(141 + C(q) * 13, 104 + b + a + S(q) * 13, 141 + C(q) * 21, 104 + b + a + S(q) * 21, 3, .6, LT) for q in [k * .785 for k in range(8)]]; s.blob(143, 105 + b + a, 6, 6, R if wind else "#2b2836", .2)  # wrecking ball fist
    s.plate(52, 18 + b, 60, 36, M); s.limb(56, 18 + b, 106, 17 + b, 4, 4, "#c3cad8"); s.rect(56, 28 + b, 54, 13, INK); g = "#ffffff" if wind else "#ffd0d6"; s.rect(66, 31 + b, 42, 7, R); q = int(S(t * TAU) * 12); s.rect(84 + q, 32 + b, 12, 5, g); s.plate(58, 43 + b, 48, 8, "#4d5263"); [s.rect(62 + k * 6, 45 + b, 3, 4, INK) for k in range(7)]
    f2 = int(t * 4) % 2; s.plate(64, 7 + b, 34, 9, "#2b2836"); s.blob(73, 8 + b, 7, 6, "#3d7dff" if f2 else "#1c3a7a", .3 if f2 else -.3); s.blob(89, 8 + b, 7, 6, "#7a1424" if f2 else R, -.3 if f2 else .3)
    return s
def Grinder(t, wind):  # scrapyard compactor with a buzzsaw arm and a mouth
    s = big(); b = 2 if int(t * 4) % 2 else 0; O, M = "#ee8a26", "#8c94a8"; ot = tones(O)
    s.plate(10, 112, 120, 38, "#2b2836"); s.rect(14, 118, 112, 26, "#1c1826")
    for k in range(14): x = 12 + (k * 9 + t * 36) % 118; s.plate(x, 111, 6, 5, "#6d7486"); s.plate(x, 146, 6, 5, "#5d6272")
    for x in (28, 54, 80, 108): s.blob(x, 131, 11, 11, "#5d6272"); s.blob(x, 131, 4, 4, LT); [s.line(x, 131, x + C(t * 6 + k * 2.09) * 9, 131 + S(t * 6 + k * 2.09) * 9, "#3a3f4e", 2) for k in range(3)]
    for y in range(48, 114): k = (y - 48) / 66; [s.dot(x, y + b, ((x - 60) / 56, -.35 + k * .7, .62), ot) for x in range(12, 108)]
    s.rect(12, 48 + b, 96, 2, ot[4]); [s.poly("#2a1c18", (14 + k * 16, 113 + b), (22 + k * 16, 113 + b), (30 + k * 16, 102 + b), (22 + k * 16, 102 + b)) for k in range(6)]; [s.rect(x, y + b, 3, 3, "#ffe0b0") for x in (16, 101) for y in (53, 96)]
    s.line(20, 60 + b, 26, 74 + b, ot[0], 2); s.line(92, 88 + b, 98, 98 + b, ot[0], 2); s.rect(30, 88 + b, 6, 9, "#a8541a")
    for x in (24, 38): s.plate(x, 2 + b, 9, 28, "#5d6272"); s.rect(x - 1, 2 + b, 11, 3, M); [s.blob(x + 4 - a * 5, 2 + b - a * 8, 2 + a * 4, 2 + a * 3, "#8a8794", .1) for a in ((t + .2) % 1, (t + .7) % 1)]; (s.poly("#ffb03b", (x, 2 + b), (x + 9, 2 + b), (x + 4, -9 + b)) if wind else None)
    s.plate(22, 22 + b, 58, 30, O); s.rect(22, 22 + b, 58, 3, "#ffd09a"); s.rect(34, 29 + b, 44, 15, INK); e = "#ffffff" if wind else "#ffe27a"
    s.poly(e, (40, 31 + b), (54, 35 + b), (54, 42 + b), (41, 42 + b)); s.poly(e, (75, 31 + b), (61, 35 + b), (61, 42 + b), (74, 42 + b)); s.rect(48, 36 + b, 4, 6, "#c41e1e"); s.rect(67, 36 + b, 4, 6, "#c41e1e"); s.limb(36, 27 + b, 55, 33 + b, 3, 2, ot[1]); s.limb(79, 27 + b, 60, 33 + b, 3, 2, ot[1])
    o = 5 if wind else 0; s.rect(22, 62 + b, 66, 32 + o, INK); s.rect(26, 72 + b, 58, 12 + o, "#ff5a1c" if wind else "#5a1a10"); [s.poly("#e6ebf5", (23 + k * 11, 62 + b), (33 + k * 11, 62 + b), (28 + k * 11, 76 + b - o)) for k in range(6)]; [s.poly("#aab2c4", (23 + k * 11, 94 + o + b), (33 + k * 11, 94 + o + b), (28 + k * 11, 82 + b + o * 2)) for k in range(6)]; s.rect(20, 59 + b, 70, 3, "#5d6272")
    cx, cy = 126, 76 + b; s.limb(98, 66 + b, cx, cy, 8, 7, "#6d7486"); r = t * TAU / 6
    for k in range(14): a = r + k * TAU / 14; s.poly("#e6ebf5", (cx + C(a) * 23, cy + S(a) * 23), (cx + C(a + .1) * 33, cy + S(a + .1) * 33), (cx + C(a + .42) * 24, cy + S(a + .42) * 24))
    s.blob(cx, cy, 26, 26, "#c3cad8" if not wind else "#ffb0a0"); [s.px(cx + C(q / 20) * 19, cy + S(q / 20) * 19, "#8a92a5") for q in range(126)]; s.blob(cx, cy, 12, 12, M); [s.blob(cx + C(r + k * 1.57) * 17, cy + S(r + k * 1.57) * 17, 3, 3, "#4a4f62") for k in range(4)]; s.blob(cx, cy, 6, 6, "#ff3d55", .2)
    return s
def Motherboard(t, wind):  # an old monitor that learned to float
    s = big(); b = S(t * TAU) * 3; G, T = "#1f8a5e", "#4dffb0" if not wind else "#ff5a6e"
    for k in range(6):  # cables with plugs
        c = ("#ff5a6e", "#ffc93c", "#5fa8ff", "#b78bff", "#ff8a1f", "#4dffb0")[k]; p = (44 + k * 14, 108 + b)
        for j in range(1, 8): q = (44 + k * 14 + (k - 2.5) * j * .9 + S(t * TAU + j * .7 + k) * 4, 108 + b + j * 5); s.limb(*p, *q, 2.2, 2.2, c); p = q
        s.plate(p[0] - 3, p[1], 7, 6, "#c3cad8"); s.rect(p[0] - 2, p[1] + 6, 1, 3, LT); s.rect(p[0] + 2, p[1] + 6, 1, 3, LT)
    for d in (-1, 1):  # circuit wings
        x = 80 + d * 60; fl = S(t * TAU + .6) * 4 * 1; s.poly("#0f4a34", (80 + d * 40, 46 + b), (80 + d * 76, 38 + b + fl), (80 + d * 78, 92 + b + fl), (80 + d * 40, 98 + b)); s.poly(G, (80 + d * 40, 48 + b), (80 + d * 74, 40 + b + fl), (80 + d * 74, 86 + b + fl), (80 + d * 40, 94 + b))
        for k in range(5): y = 54 + k * 8 + b; s.line(80 + d * 42, y, 80 + d * (54 + k * 3), y + fl * .5, T if (k + int(t * 8)) % 3 else W); s.rect(80 + d * (54 + k * 3) - 1, y - 1 + fl * .5, 3, 3, "#ffc93c")
        s.plate(80 + d * 62 - 7, 52 + b + fl * .8, 14, 11, "#1c1a2c"); [s.rect(80 + d * 62 - 6 + k * 4, 50 + b + fl * .8, 2, 2, "#ffc93c") for k in range(4)]; s.plate(80 + d * 62 - 5, 70 + b + fl * .8, 9, 9, "#5fa8ff")
    for x, d in ((60, -1), (100, 1)): s.limb(x, 16 + b, x + d * 13, 2 + b, 2, 1.4, "#8a92a5"); s.blob(x + d * 13, 1 + b, 4, 4, T, .3)
    s.plate(32, 14 + b, 96, 84, "#cfc6ac"); s.rect(33, 15 + b, 94, 3, "#fbf4e0"); s.rect(33, 92 + b, 94, 5, "#a39a80"); s.plate(40, 22 + b, 80, 60, "#5a5446"); s.rect(43, 25 + b, 74, 54, "#0a2c22" if not wind else "#3a0a14")
    [s.rect(43, 25 + b + y, 74, 1, "#061c16" if not wind else "#28060e") for y in range(0, 54, 3)]; s.blob(80, 53 + b, 27, 17, T, .2); s.blob(80, 53 + b, 24, 14, "#eafff5", .4); lx = S(t * TAU) * 6 if not wind else 0; s.blob(80 + lx, 53 + b, 11, 11, "#12a06e" if not wind else "#d01c34", .2); s.blob(80 + lx, 53 + b, 5, 7 if not wind else 9, INK, -1); s.blob(76 + lx, 48 + b, 2.6, 2.6, W, .6)
    s.limb(50, 32 + b, 76, 41 + b, 3, 2.4, T, .2); s.limb(110, 32 + b, 84, 41 + b, 3, 2.4, T, .2); [s.rect(46 + k * 7, 72 + b - (k * 5 + int(t * 16)) % 9, 5, (k * 5 + int(t * 16)) % 9 + 2, T) for k in range(3)]; s.line(46, 28 + b, 62, 28 + b, "#d8fff0"); s.line(46, 29 + b, 50, 29 + b, "#d8fff0")
    s.poly("#e8f0f4", (100, 26 + b), (108, 26 + b), (104, 34 + b), (110, 40 + b), (102, 36 + b)) if wind else None
    s.rect(46, 86 + b, 26, 3, "#7a725c"); s.blob(104, 88 + b, 3, 3, "#ff3d55", .3); s.blob(114, 88 + b, 3, 3, "#4dffb0", .3); s.plate(52, 98 + b, 56, 11, "#a39a80"); [s.rect(57 + k * 6, 101 + b, 3, 6, "#4d483c") for k in range(8)]
    s.poly("#f4e08a", (86, 84 + b), (98, 83 + b), (99, 92 + b), (87, 93 + b)); s.line(88, 87 + b, 96, 86 + b, "#8a7a3a"); s.line(88, 89 + b, 94, 89 + b, "#8a7a3a")  # sticky note
    return s
def RatKing(t, wind):  # crowned, enormous, wrapped in pipework
    s = big(); b = abs(S(t * TAU)) * 3; F = "#7d6a78"; f = S(t * TAU) * 7
    for j in range(3):  # a knot of tails
        p = (34, 118 + b)
        for k in range(1, 14): q = (34 - k * 2.6 + S(k * .6 + j) * 3, 118 + b + S(t * TAU + k * .5 + j * 2) * 7 - k * (j - 1) * 2.4); s.limb(*p, *q, 4 - k * .24, 3.8 - k * .24, ("#d88a96", "#b86a7a", "#f0a8b0")[j]); p = q
    for d, c in ((-f, "#4e4250"), (f, F)): s.limb(66, 128 + b, 64 + d, 142, 11, 8, c); s.limb(58 + d, 146, 82 + d, 147, 5, 4, "#d88a96"); [s.limb(80 + d, 145 + k * 2, 87 + d, 146 + k * 2, 1.6, .6, LT) for k in range(3)]
    s.blob(68, 100 + b, 40, 42, F); s.blob(80, 106 + b, 25, 31, "#b8a6ac"); [s.line(66 + k * 4, 90 + b + k * 9, 92 + k, 88 + b + k * 9, "#9a8890", 2) for k in range(5)]
    for (x0, y0, x1, y1) in ((30, 84, 106, 72), (34, 118, 104, 126)): s.limb(x0, y0 + b, x1, y1 + b, 6, 6, "#5f8a5a"); [s.plate(x0 + (x1 - x0) * k - 4, y0 + (y1 - y0) * k - 8 + b, 8, 16, "#8ab07a") for k in (.05, .5, .95)]
    s.blob(70, 118 + b, 10, 10, "#e8862a"); s.blob(70, 118 + b, 6.6, 6.6, "#3a2c3a", -1); [s.limb(70, 118 + b, 70 + C(a) * 8, 118 + b + S(a) * 8, 1.6, 1.6, "#ffb04a") for a in (.3, 1.56, 2.8, 4.1, 5.3)]; s.blob(70, 118 + b, 2.6, 2.6, "#ffe0a0")
    s.blob(92, 54 + b, 31, 27, F); s.blob(68, 32 + b, 14, 16, F); s.blob(68, 33 + b, 9, 11, "#d88a96"); s.blob(104, 26 + b, 12, 14, "#6a5866"); s.blob(105, 28 + b, 7, 9, "#b86a7a"); s.limb(104, 60 + b, 130, 66 + b, 15, 8, "#9a8890"); s.blob(138, 63 + b, 6, 5, "#ff8a9a"); s.px(136, 61 + b, W)
    m = 13 if wind else 4; s.poly("#3a1420", (100, 72 + b), (134, 71 + b), (128, 74 + m + b), (104, 77 + m + b)); s.poly("#fff6d0", (118, 71 + b), (131, 71 + b), (129, 84 + b), (120, 84 + b)); s.line(124, 72 + b, 124, 83 + b, "#c8b890"); [s.line(116, 66 + k * 4 + b, 146, 60 + k * 9 + b, "#d8d0d8") for k in range(3)]
    for x, r in ((94, 9), (114, 8)): s.blob(x, 49 + b, r, r, "#ffe27a" if not wind else "#ff5a4a", .4); s.blob(x + 3, 50 + b, 3.4, 5, INK, -1); s.px(x + 1, 46 + b, W)
    s.line(82, 36 + b, 102, 44 + b, "#3a2c3a", 4); s.line(126, 36 + b, 108, 44 + b, "#3a2c3a", 4)
    G = "#ffc93c"; y = 12 + b; s.poly(tones(G)[1], (72, y + 18), (70, y - 6), (80, y + 5), (90, y - 10), (100, y + 4), (112, y - 7), (112, y + 16)); s.poly(G, (74, y + 17), (73, y), (81, y + 8), (90, y - 5), (99, y + 7), (109, y - 2), (110, y + 15)); s.rect(72, y + 13, 41, 6, "#ffe9a0"); s.rect(72, y + 18, 41, 2, "#a8700f"); [s.blob(x, y + 15, 3, 3, c, .2) for x, c in ((80, "#ff3d55"), (92, "#4dffb0"), (104, "#5fa8ff"))]
    a = -24 if wind else 0; s.limb(98, 92 + b, 122, 100 + b + a, 9, 7, F); s.blob(125, 100 + b + a, 7, 7, "#d88a96"); s.limb(125, 124 + b + a, 128, 74 + b + a, 3, 3, "#a86a3a"); s.blob(129, 66 + b + a, 14, 11, "#e04a3a", 0, lambda x, y: y < 70 + b + a); s.plate(116, 68 + b + a, 27, 5, "#a02a20")  # royal plunger
    return s
def LadyLuck(t, wind):  # slot machine with a grudge
    s = big(); b = abs(S(t * TAU * 2)) * 2; R = "#c41e4a"; G = "#ffc93c"; f = S(t * TAU) * 6
    for d, x, c in ((-f, 58, "#7a1030"), (f, 92, R)): s.limb(x, 124 + b, x + d, 140, 6, 5, "#f4d0c0" if c == R else "#c09a90"); s.poly(c, (x + d - 6, 138), (x + d + 6, 138), (x + d + 16, 150), (x + d - 6, 150)); s.limb(x + d - 5, 142, x + d - 6, 150, 1.6, 1.2, INK)
    s.poly(tones(R)[0], (26, 40 + b), (122, 40 + b), (128, 130 + b), (20, 130 + b)); s.plate(26, 38 + b, 94, 90, R); s.rect(29, 41 + b, 88, 3, "#ff8aa0"); s.plate(20, 118 + b, 108, 12, G); s.plate(32, 104 + b, 84, 12, "#5a0c24"); [s.blob(38 + k * 9, 110 + b, 3, 3, G, .2) for k in range(9)]
    s.plate(32, 62 + b, 82, 38, G); s.rect(36, 66 + b, 74, 30, INK)
    for k in range(3):  # reels: her eyes and mouth
        x = 38 + k * 24.5; s.rect(x, 67 + b, 22, 28, "#fffaf0"); s.rect(x, 67 + b, 22, 4, "#c8bfae"); s.rect(x, 91 + b, 22, 4, "#c8bfae")
        if wind: [s.rect(x + 3, 68 + b + ((j * 9 + int(t * 40)) % 26), 16, 3, c) for j, c in enumerate(("#ff3d55", G, "#4dc0ff"))]
        else:
            if k != 1: s.blob(x + 11, 81 + b, 8, 9, "#3dbb6a", .1); s.blob(x + 12, 81 + b, 4, 5, INK, -1); s.px(x + 10, 77 + b, W); s.px(x + 11, 77 + b, W); [s.line(x + 5 + j * 4, 71 + b, x + 3 + j * 5, 67 + b, INK) for j in range(4)]
            else: s.grid(x + 4, 74 + b, ["RRRRRRRRRRRRRR", "RRRRRRRRRRRRRR", ".........RRRR.", "........RRRR..", ".......RRRR...", "......RRRR....", ".....RRRR.....", ".....RRRR.....", ".....RRRR.....", ".....RRRR.....", ".....RRRR.....", ".....RRRR....."], {"R": "#e0244a"})
    s.poly("#8a1034", (56, 113 + b), (92, 113 + b), (84, 125 + b + (7 if wind else 0)), (64, 125 + b + (7 if wind else 0))); s.line(56, 113 + b, 74, 116 + b, "#ff5a7a", 3); s.line(74, 116 + b, 92, 113 + b, "#ff5a7a", 3); s.rect(62, 117 + b, 24, 3, W)
    s.blob(73, 26 + b, 48, 20, "#ffe08a", -.05, lambda x, y: y < 40 + b); [s.blob(28 + k * 15, 30 + b - S(k / 6 * math.pi) * 14, 9, 9, "#ffd05a", .05) for k in range(7)]; s.limb(40, 22 + b, 60, 12 + b, 3, 2, "#fff6d0", .3)  # hair
    s.plate(34, 34 + b, 78, 16, "#2a1030"); [s.blob(39 + k * 8, 37 + b + (k % 2) * 9, 2.4, 2.4, "#ffe27a" if (k + int(t * 8)) % 2 else "#8a6a1a", .3) for k in range(10)]; s.grid(56, 39 + b, ["X...X.X.XX.X.X", "X...X.X.X..XX.", "X...X.X.X..XX.", "XXX.XXX.XX.X.X"], {"X": "#ff5ad0"})
    ly = 60 if not wind else 88; s.limb(120, 96 + b, 134, 92 + b, 5, 4, MET); s.limb(134, 92 + b, 137, ly + b, 3, 3, LT); s.blob(137, ly - 5 + b, 8, 8, "#ff2a4a", .15)
    s.limb(26, 82 + b, 10, 92 + b - (14 if wind else 0), 5, 4, "#f4d0c0"); s.blob(8, 93 + b - (14 if wind else 0), 5, 5, "#f4d0c0"); [s.poly(c, (0 + k * 4, 78 + b - (14 if wind else 0) + k), (8 + k * 4, 76 + b - (14 if wind else 0) + k), (9 + k * 4, 90 + b - (14 if wind else 0)), (2 + k * 4, 91 + b - (14 if wind else 0))) for k, c in enumerate(("#fffaf0", "#e8dfd0", "#fffaf0"))]
    return s
def MotherThorn(t, wind):  # a rose that eats people
    s = big(); sw = S(t * TAU) * 3; G = "#2f8f45"; P = "#e0387a"
    for k, (x0, d) in enumerate(((60, -1), (72, -1), (92, 1), (104, 1), (82, 0))):  # roots
        p = (x0, 124)
        for j in range(1, 9): q = (x0 + d * j * (5 + k % 2 * 2) + S(t * TAU + j + k) * 2, 124 + j * 3 + S(j + k) * 2); s.limb(*p, *q, 6 - j * .55, 5.6 - j * .55, G if k % 2 else "#24703a"); p = q
    for d in (-1, 1):  # vine arms with snapping heads
        p = (82, 104)
        for j in range(1, 11): a = j / 10; q = (82 + d * (a * 56 + S(t * TAU + j * .5) * 3), 104 - S(a * 2.6) * 34 - (18 * a if wind else 0) + a * 16); s.limb(*p, *q, 5.4 - a * 2, 5.2 - a * 2, G); (s.poly("#d8f08a", (q[0], q[1] - 3), (q[0] + d * 3, q[1] - 10), (q[0] + 3, q[1] - 2)) if j % 3 == 0 else None); p = q
        o = 8 if wind else 4; s.blob(p[0] + d * 5, p[1] - o * .5, 11, 7, "#4fc05a", .05, lambda X, Y, y=p[1]: Y < y); s.blob(p[0] + d * 5, p[1] + o * .5 + 1, 10, 6, "#c02a50", 0, lambda X, Y, y=p[1]: Y > y + 1); [s.poly("#fff6d0", (p[0] + d * 5 - 8 + k * 5, p[1] - 1), (p[0] + d * 5 - 5 + k * 5, p[1] - 1), (p[0] + d * 5 - 6.5 + k * 5, p[1] + 4)) for k in range(4)]
    s.limb(82, 132, 80 + sw, 84, 13, 10, G); [s.poly("#d8f08a", (x + sw * .5, y), (x + d * 9 + sw * .5, y - 5), (x + sw * .5, y + 5)) for x, y, d in ((70, 118, -1), (94, 110, 1), (71, 100, -1), (92, 94, 1))]
    cx, cy = 80 + sw, 54
    for ring, (n, r, pr) in enumerate(((9, 34, 19), (7, 24, 16))):  # petals
        for k in range(n): a = k / n * TAU + ring * .4 + t * .5; s.blob(cx + C(a) * r, cy + S(a) * r * .88, pr, pr * .9, (P, "#ff6aa0")[ring] if k % 2 else ("#c0246a", "#f04a8a")[ring], .02 - S(a) * .12)
    s.blob(cx, cy, 25, 23, "#5a1030"); o = 5 if wind else 0; s.blob(cx + 2, cy + 6, 17 + o * .4, 11 + o, "#2a0414", -.5)
    for k in range(9): a = math.pi * (.08 + k * .105); s.poly("#fff6d0", (cx + 2 + C(a) * (17 + o * .4) - 3, cy + 6 - S(a) * (11 + o)), (cx + 2 + C(a) * (17 + o * .4) + 3, cy + 6 - S(a) * (11 + o)), (cx + 2 + C(a) * 9, cy + 6 - S(a) * 3)); s.poly("#e8d8a8", (cx + 2 + C(a) * (17 + o * .4) - 3, cy + 6 + S(a) * (11 + o)), (cx + 2 + C(a) * (17 + o * .4) + 3, cy + 6 + S(a) * (11 + o)), (cx + 2 + C(a) * 9, cy + 6 + S(a) * 4))
    for x, y, r in ((-14, -12, 5), (-2, -17, 6), (11, -14, 5), (19, -6, 3.6)): s.blob(cx + x, cy + y, r, r, "#d8ff5a" if not wind else "#ff4a4a", .35); s.blob(cx + x + 1, cy + y, r * .35, r * .7, INK, -1)
    s.limb(cx + 6, cy + 12, cx + 12 + (8 if wind else 0), cy + 22 + (6 if wind else 0), 5, 3, "#ff5a7a")
    return s
def Stowaway(t, wind):  # a brain that grew until the helmet cracked
    s = big(); b = S(t * TAU) * 4; V = "#c05ae8"
    for k in range(7):  # tentacles
        p = (52 + k * 9.5, 100 + b); long = 11
        for j in range(1, long): q = (52 + k * 9.5 + (k - 3) * j * 1.7 + S(t * TAU + j * .55 + k * 1.3) * 4, 100 + b + j * 4.6 - (j * 1.6 if wind and k % 2 else 0)); s.limb(*p, *q, 7 - j * .58, 6.6 - j * .58, (V, "#8a3ac0", "#e07af0")[k % 3]); (s.blob(q[0], q[1] + 1, 1.6, 1.6, "#ffc0f0", .3) if j % 2 and k % 2 == 0 else None); p = q
    s.blob(80, 56 + b, 54, 48, "#1c2850", -.25)
    for k, (x, y, rx, ry) in enumerate(((56, 46, 21, 19), (80, 36, 22, 18), (104, 46, 21, 19), (66, 62, 20, 15), (94, 62, 20, 15), (80, 52, 18, 16))): s.blob(x, y + b, rx, ry, "#ff8ab8" if k % 2 else "#ff9ec4", .02)  # brain folds
    for x0, y0, x1, y1 in ((80, 20, 80, 56), (60, 34, 48, 46), (62, 46, 70, 34), (100, 34, 112, 46), (98, 46, 90, 34), (56, 58, 66, 52), (104, 58, 94, 52), (74, 44, 68, 54), (86, 44, 92, 54)): s.line(x0, y0 + b, x1, y1 + b, "#c0406a", 2)
    s.blob(80, 74 + b, 25, 17, V); eye_c = "#ff3d55" if wind else "#5affc8"
    for x, r in ((70, 8), (92, 8), (81, 5)): y = 74 if x != 81 else 62; s.blob(x, y + b, r, r * .9, "#101428", -.6); s.blob(x + 1, y + b, r * .72, r * .62, eye_c, .3); s.blob(x + 2, y + b, r * .25, r * .5, INK, -1); s.px(x - 1, y - 3 + b, W)
    s.poly("#2a0a38", (72, 84 + b), (92, 84 + b), (88, 89 + b + (4 if wind else 0)), (76, 89 + b + (4 if wind else 0))); [s.poly(W, (73 + k * 5, 84 + b), (76 + k * 5, 84 + b), (74.5 + k * 5, 87 + b)) for k in range(4)]
    for a in range(0, 360, 1): r = math.radians(a); [s.px(80 + C(r) * (54 - w), 56 + b + S(r) * (48 - w), "#a8c8f0" if w else "#e8f4ff") for w in range(2)]  # the glass
    for a in range(196, 262, 1): r = math.radians(a); [s.px(80 + C(r) * (47 - w), 56 + b + S(r) * (41 - w), W) for w in range(3)]
    for pts in (((118, 24), (108, 34), (114, 42), (102, 52)), ((108, 34), (98, 30)), ((114, 42), (124, 48))): [s.line(*pts[i], *pts[i + 1], W) for i in range(len(pts) - 1)]
    s.plate(34, 96 + b, 92, 13, "#d8deec"); s.plate(30, 105 + b, 100, 7, "#8c94a8"); [s.rect(42 + k * 11, 100 + b, 6, 4, ("#ff3d55", "#ffc93c", "#5affc8")[(k + int(t * 4)) % 3]) for k in range(8)]
    if wind: [s.line(80, 20 + b, 80 + C(a) * 34, 14 + b + S(a) * 12, "#5affc8", 2) for a in (t * 20, t * 20 + 2, t * 20 + 4)]
    return s


SMALL = [Chaser, Shooter, Charger, Exploder, Sludge, Spitter, Dealer, Roller, Thorn, Buzzer, Drifter, Orbiter]
BOSSES = [Warden, Grinder, Motherboard, RatKing, LadyLuck, MotherThorn, Stowaway]
NAMES = [f.__name__ for f in SMALL + BOSSES]
for f in SMALL + BOSSES:
    add(f.__name__ + "_move", *[f(i / 4, False).edge() for i in range(4)]); add(f.__name__ + "_wind", *[f(i / 4 + .125, True).edge() for i in range(2)])

if __name__ == "__main__":
    preview([f.__name__ + a for f in SMALL for a in ("_move", "_wind")], "/tmp/small.png", 2, 12)
    out = Image.new("RGBA", (7 * 180, 2 * 180), rgb("#3a3f55"))
    for i, f in enumerate(BOSSES): out.alpha_composite(SHEET[f.__name__ + "_move"][0], (i * 180, 0)); out.alpha_composite(SHEET[f.__name__ + "_wind"][0], (i * 180, 180))
    out.resize((7 * 360, 720), 0).save("/tmp/bosses.png")
