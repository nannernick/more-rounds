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


# Every creature is f(t, w, k): t = where it is in its cycle (0-1), w = how far it has wound up (0-1), k = how fresh its strike is (1-0).
def lean(s, px, base):  # tips the body over its feet: rows slide sideways, more the higher they are
    src = s.im.copy(); s.im.paste((0, 0, 0, 0), (0, 0, s.w, s.h))
    for y in range(s.h): s.im.paste(src.crop((0, y, s.w, y + 1)), (round(px * max(0, base + s.pad - y) / base), y))
    s.p = s.im.load(); return s
def foot(t, ph, reach, lift): a = (t + ph) * TAU; return C(a) * reach, max(0, -S(a)) * lift  # slides back on the ground, lifts coming forward
def walker(s, t, hip, hy, reach, lift, r, cloth, boot, ln=9, gap=3, still=False):  # two legs with knees and boots, far one first
    for ph, off, dark in ((.5, -gap, 1), (0, gap, 0)):
        dx, up = (off * .8, 0) if still else foot(t, ph, reach, lift); x, y = hip + off + dx, 56 - up; c, bt = (mix(cloth, INK, .4), mix(boot, INK, .4)) if dark else (cloth, boot)
        mx, my = (hip + off + x) / 2 + 2.4, (hy + y) / 2; s.limb(hip + off, hy, mx, my, r, r * .9, c); s.limb(mx, my, x, y - 3, r * .9, r * .8, c); s.plate(x - 3, y - 3, ln, 5, bt); s.rect(x - 3, y + 1, ln, 1, INK)
def spark(s, x, y, t, c="#ffb03b", n=6, r=6):
    for k in range(n): a = k / n * TAU + t * 5; q = r * (.5 + .5 * ((k * 7 + int(t * 12)) % 5) / 4); s.line(x + C(a) * 2, y + S(a) * 2, x + C(a) * q, y + S(a) * q, c)
    s.blob(x, y, 2.4, 2.4, "#fff6d0", .6)


# ---------------------------------------------------------------- foundry crew
def Chaser(t, w, k):  # crab: legs arch over its back, eyes on stalks, one claw too many
    s = small(); b = abs(S(t * TAU * 2)) * 1.6 - w * 2; R = "#d8405c"
    def crableg(hx, ph, tx, dark):
        dx, up = foot(t, ph, 4, 6) if not (w or k) else (0, 0); c = "#4a4d62" if dark else "#8c94a8"; kx, ky = (hx + tx) / 2 + (tx - hx) * .25, 33 + b - (3 if dark else 0); fx, fy = tx + dx, 57 - up
        s.limb(hx, 40 + b, kx, ky, 2.6, 2.2, c); s.limb(kx, ky, fx, fy, 2.2, .7, c); s.blob(kx, ky, 2.4, 2.4, "#ffc93c" if not dark else "#a8741e")
    for hx, ph, tx in ((20, .5, 8), (28, .15, 24), (38, .8, 47)): crableg(hx, ph, tx, 1)
    o = 7 * w + (1.5 + S(t * TAU) * 1.2) * (1 - w) * (1 - k)
    def claw(x, y, big, c):
        s.blob(x, y, 6 * big, 5.4 * big, c); s.limb(x + 1, y - 3 * big, x + 11 * big, y - 2 * big - o, 3.4 * big, 1, c); s.limb(x + 1, y + 2 * big, x + 10 * big, y + 2 * big + o, 2.6 * big, .8, mix(c, INK, .2)); [s.px(x + 5 * big + q * 2, y - o * .5 - .5, W) for q in range(3)]; s.blob(x - 2, y - 2 * big, 2, 1.4, "#ffc0c8", .3)
    far = (50 + 6 * k - 3 * w, 33 + b - 12 * w); s.limb(38, 34 + b, far[0] - 4, far[1] + 2, 2.6, 2.4, "#4a4d62"); claw(*far, .8, "#a02c48")
    s.blob(29, 40 + b, 20, 11, "#6a2440"); s.blob(29, 36 + b, 19, 11, R)
    for q in range(3): x = 16 + q * 11; s.blob(x, 30 + b - (q == 1) * 2, 7, 5, mix(R, "#ff9aa6", .25), .1); s.line(x + 5, 27 + b, x + 6, 33 + b, "#8a2440"); s.poly("#ffe0a8", (x - 2, 26 + b - (q == 1) * 2), (x + 3, 26 + b - (q == 1) * 2), (x - 1, 20 + b - (q == 1) * 3))
    s.rect(28, 41 + b, 18, 5, INK); [s.poly("#fff0d0", (29 + q * 4, 41 + b), (32 + q * 4, 41 + b), (30.5 + q * 4, 45 + b)) for q in range(4)]
    for x, d in ((29, -2), (37, 1)): s.limb(x, 32 + b, x + d, 21 + b + S(t * TAU + x), 1.6, 1.6, "#a02c48"); eye(s, x + d, 19 + b + S(t * TAU + x), 4, "#ff2a3a" if w else "#2a1020", 1.4)
    for hx, ph, tx in ((17, 0, 3), (25, .62, 17), (36, .3, 41)): crableg(hx, ph, tx, 0)
    near = (49 - 5 * w + 6 * k, 43 + b - 15 * w); s.limb(42, 42 + b, near[0] - 5, near[1] + 1, 3.2, 3, "#8c94a8"); claw(*near, 1, R)
    return lean(s, 5 * k - 4 * w, 57)
def Shooter(t, w, k):  # bucket trooper: ammo drum on the back, belt into an arm cannon
    s = small(); b = abs(S(t * TAU)) * 1.8 * (0 if w or k else 1); Y = "#e8ae38"; walker(s, t, 27, 44 + b, 7, 6, 3.2, "#7d7a98", "#6d6890", still=w or k)
    s.blob(15, 34 + b, 8, 10, "#3f4258"); s.blob(14, 34 + b, 5, 7, "#6d7388"); [s.line(14, 34 + b, 14 + C(t * 3 + q * 2.09) * 6, 34 + b + S(t * 3 + q * 2.09) * 8, "#2b2e3b") for q in range(3)]
    s.blob(28, 37 + b, 11, 10, "#5d5878"); s.plate(19, 28 + b, 21, 7, Y); s.rect(19, 33 + b, 21, 2, "#3a3448"); [s.poly(Y, (20 + q * 5, 35 + b), (23 + q * 5, 35 + b), (21 + q * 5, 33 + b), (19 + q * 5, 33 + b)) for q in range(4)]; s.plate(23, 38 + b, 9, 6, "#ff4d5e" if w else "#7a3b4a")
    hx = -2 * w + 2 * k; s.plate(18 + hx, 8 + b, 25, 19, Y); s.rect(19 + hx, 9 + b, 23, 2, "#ffe9a8"); s.rect(18 + hx, 24 + b, 25, 3, "#a8741e"); s.rect(26 + hx, 14 + b, 18, 7, INK); ex = 38 + hx if w or k else 34 + hx + S(t * TAU) * 4; r = 3.4 + w; s.blob(ex, 17.5 + b, r, 3.4, "#ff4d5e", .3); s.px(ex - 1, 16 + b, W); s.line(20 + hx, 12 + b, 23 + hx, 20 + b, "#8a5a14"); s.px(23 + hx, 21 + b, "#8a5a14"); s.grid(19 + hx, 13 + b, ["X.X", ".X.", "X.X"], {"X": "#c41e1e"})
    ay = S(t * TAU) * 1.5; s.line(22 + hx, 8 + b, 18 + hx - ay, 1 + b, MET, 2); s.blob(18 + hx - ay, 1 + b, 2.2, 2.2, "#ff4d5e" if int(t * 6) % 2 or w else "#7a1424", .2)
    x = 42 - 4 * w - 7 * k; s.limb(32, 37 + b, x + 2, 39 + b, 4.4, 4.4, "#7d7a98"); s.blob(31, 34 + b, 5.4, 5, Y)
    for q in range(6): a = q / 5; s.rect(18 + a * (x - 16), 40 + b + S(a * 3.14) * 7 + (S(t * TAU * 2 + q) if not w else 0), 3, 4, "#ffc93c" if q % 2 else "#c98a2a")
    s.plate(x, 33 + b, 14, 12, MET); s.plate(x + 12, 31 + b, 6, 16, "#5d6272"); s.rect(x + 13, 34 + b, 5, 10, "#ff7a5a" if w or k else INK); [s.rect(x + 3 + q * 3, 35 + b, 1, 8, "#ffb03b" if w else "#5d6272") for q in range(3)]; s.rect(x, 33 + b, 14, 2, LT)
    if w: s.blob(x + 18, 39 + b, 2 + 4 * w, 2 + 4 * w, "#ff8a96", .4); s.blob(x + 18, 39 + b, 1 + 2 * w, 1 + 2 * w, W, .6)
    if k > .4: s.poly("#ffb03b", (x + 18, 32 + b), (x + 27, 30 + b), (x + 24, 37 + b), (x + 31, 39 + b), (x + 24, 41 + b), (x + 27, 48 + b), (x + 18, 46 + b)); s.poly("#fff6d0", (x + 18, 35 + b), (x + 26, 39 + b), (x + 18, 43 + b))
    return lean(s, -3 * w - 5 * k, 57)
def Charger(t, w, k):  # rhino dragster: drill horn, engine out in the open
    s = small(); b = abs(S(t * TAU * 2)) + (S(t * 40) if w else 0); P = "#8f5be0"; a0 = t * TAU
    for x, r in ((46, 7),): s.blob(x, 50, r, r, "#2b2e3b")
    s.blob(26, 36 + b, 21, 14, "#3f3154"); s.blob(25, 30 + b, 20, 13, P); s.limb(12, 22 + b, 32, 19 + b, 3.4, 2.4, "#c9a8ff", .15)
    for q in range(3): x = 11 + q * 9; s.poly("#5a3a9a", (x - 4, 24 + b), (x + 6, 21 + b), (x - 4, 12 + b)); s.line(x - 3, 23 + b, x - 3, 14 + b, "#c9a8ff")
    s.rect(6, 38 + b, 38, 4, "#2c2140"); [s.poly("#ffc93c", (8 + q * 7, 42 + b), (11 + q * 7, 42 + b), (14 + q * 7, 38 + b), (11 + q * 7, 38 + b)) for q in range(5)]
    f = 5 + 5 * w + 11 * k + ((int(t * 12) % 2) * 3)
    for q in range(2):
        y = 25 + b + q * 8; s.plate(1, y, 8, 6, MET); s.rect(0, y + 1, 1, 4, INK)
        if w or k: s.poly("#ff7a2b", (0, y), (-f, y + 3), (0, y + 6)); s.poly("#ffe27a", (0, y + 1), (-f * .5, y + 3), (0, y + 5))
        else: s.blob(-2 - (t * 4 + q) % 1 * 4, y + 2 - (t * 4 + q) % 1 * 4, 2, 2, "#8a8794", .1)
    s.rect(32, 27 + b, 14, 7, INK); e = "#ff3d4e" if w or k else "#ffe27a"; s.poly(e, (37, 29 + b), (45, 31 + b), (45, 33 + b), (38, 33 + b)); s.line(32, 25 + b, 47, 30 + b, "#2c2140", 3)
    s.limb(38, 44 + b, 50, 47 + b, 2.6, 1, "#fff0d0"); sp = t * 16 if not (w or k) else t * 40
    for i in range(18): h = 16 - i * .86; x = 45 + i; s.rect(x, 37 + b - h / 2, 1, h, LT if int(i * 1.2 + sp) // 2 % 2 else MET); s.rect(x, 37 + b + h / 2 - 1, 1, 1, "#4a4d5e"); s.rect(x, 37 + b - h / 2, 1, 1, W)
    s.plate(42, 28 + b, 5, 19, "#ffc93c"); s.blob(44.5, 37 + b, 1.6, 1.6, INK)
    for x, r in ((16, 9.5), (38, 7.5)): s.blob(x, 57.5 - r, r, r, "#33364a"); [s.rect(x + C(a0 * 1 + q * .785) * r - 1, 57.5 - r + S(a0 + q * .785) * r - 1, 2, 2, "#5d6272") for q in range(8)]; s.blob(x, 57.5 - r, r * .55, r * .55, "#c3cad8"); [s.line(x, 57.5 - r, x + C(a0 + q * 1.57) * r * .5, 57.5 - r + S(a0 + q * 1.57) * r * .5, "#5d6272") for q in range(4)]; s.px(x, 57.5 - r, "#ff3d55")
    return lean(s, 5 * k - 5 * w, 57)
def Exploder(t, w, k):  # a bomb with legs, arms and no doubts
    s = small(); b = abs(S(t * TAU)) * 3 * (1 - w); g = 1 + .13 * w * (.6 + .4 * S(t * 25)); hot = w > 0 and int(t * 6) % 2 == 0; G = "#ff5a4a" if hot else "#46c768"
    walker(s, t, 29, 45 + b, 8, 7, 2.6, "#5a5270", "#c8502a", still=w > 0)
    al = 9 * w; [s.limb(x0, 36 + b, x1, y1, 2.4, 2.2, "#5a5270") for x0, x1, y1 in ((15, 7, 42 + b - al * 2 + S(t * TAU) * 3), )]; s.blob(6, 42 + b - al * 2 + S(t * TAU) * 3, 3.6, 3.4, "#fff6d0")
    s.blob(30, 34 + b, 18 * g, 17 * g, G); s.blob(23, 25 + b, 6, 4, W, -.4); s.rect(12, 38 + b, 37, 5, "#33293f"); s.rect(12, 38 + b, 37, 1, "#6d6486"); [s.rect(15 + q * 7, 40 + b, 2, 2, "#ffc93c") for q in range(5)]
    if w: [s.line(x0, y0 + b, x1, y1 + b, "#fff0a0") for x0, y0, x1, y1 in ((17, 24, 21, 31), (21, 31, 17, 35), (40, 45, 36, 50), (22, 45, 26, 51))]
    for x in (32, 41): r = 1 + int(2 * w); s.rect(x, 22 + b - r, 7, 10 + r, "#fff6d0"); s.rect(x + (3 if not w else 2), 25 + b, 3 if not w else 2, 5 if not w else 2, INK); s.px(x + 4, 25 + b, W)
    s.line(31, 20 + b, 38, 23 + b, INK, 2); s.line(48, 19 + b, 42, 23 + b, INK, 2); s.rect(30, 33 + b, 17, 5, INK); [s.rect(31 + q * 4, 33 + b, 3, 2 + q % 2, "#fff6d0") for q in range(4)]; [s.rect(33 + q * 4, 36 + b, 3, 2, "#fff6d0") for q in range(3)]
    s.limb(46, 38 + b, 53, 42 + b - al * 2 - S(t * TAU) * 3, 2.4, 2.2, "#5a5270"); s.blob(54, 42 + b - al * 2 - S(t * TAU) * 3, 3.6, 3.4, "#fff6d0")
    s.plate(24, 12 + b, 11, 6, MET); s.rect(25, 12 + b, 9, 1, W); ln = 9 * (1 - .75 * w); s.line(29, 12 + b, 29 + ln * .8, 12 + b - ln, "#d8c8a0", 2); spark(s, 30 + ln * .8, 11 + b - ln, t, "#ff7a2b" if int(t * 12) % 2 else "#ffd76a", 6, 6 + 3 * w)
    return s


# ---------------------------------------------------------------- the sewer
def Sludge(t, wu, kk):  # slime with things floating in it
    wind = wu > .3 or kk > .5; s = small(); q = S(t * TAU) * 4 * (1 - wu); G = "#7fc93a"; w = 23 + q - 5 * wu + 6 * kk; h = 17 - q * .9 + 7 * wu - 5 * kk
    s.blob(32, 57, w + 4, 3.4, "#4a7a22"); s.blob(32, 58 - h, w, h, G, 0, lambda x, y: y < 58); s.rect(32 - w, 56, w * 2, 2, "#3a661c"); [s.blob(x, 57, 4, 3, G) for x in (12 - q, 24, 42, 52 + q)]
    s.limb(20, 50, 28, 46, 1.4, 1.4, "#f4ecd6"); s.blob(19, 50, 2.2, 2, "#f4ecd6"); s.blob(29, 45, 2.2, 2, "#f4ecd6"); s.blob(44, 52, 3, 3, "#c8e89a", .1)
    y = 58 - h * 1.25; eye(s, 33, y, 5.5, "#2a4a10", 1.5, 2); eye(s, 45, y + 1, 4.8, "#2a4a10", 1.5, -2)
    s.poly("#2a4a10", (30, y + 9), (50, y + 9), (47, y + (19 if wind else 13)), (33, y + (19 if wind else 13))); [s.poly("#f4ecd6", (31 + k * 5, y + 9), (35 + k * 5, y + 9), (33 + k * 5, y + 12)) for k in range(4)]
    for k in range(3): a = (t + k * .33) % 1; s.blob(18 + k * 13, 54 - a * h * 1.6, 2 * (1 - a) + .8, 2 * (1 - a) + .8, "#d8f5a0", .3)
    s.limb(20, 58 - h * 1.7, 28, 58 - h * 1.85, 2.4, 1.6, "#e8ffc0", .4); s.blob(24, 58 - h * .7, 4, 4, "#a8e85a", .1); s.blob(23, 58 - h * .75, 1.4, 1.4, W, .5)
    for q2 in range(3): a = (t + q2 * .33) % 1; X = 32 + (q2 - 1) * w * .62; s.limb(X, 58 - h * (1.9 - abs(q2 - 1) * .5) + 3, X, 58 - h * (1.9 - abs(q2 - 1) * .5) - 2 + a * 5, 2.6, 1.6, G)
    if kk: [s.limb(50, 44 + q2 * 5, 58 + 5 * kk, 42 + q2 * 7, 3 * kk, 1.4, G) for q2 in range(3)]
    return lean(s, -5 * wu + 11 * kk, 57)
def Spitter(t, w, k):  # sewer rat in a gas mask, tank on the back, hose for a nose
    s = small(); b = abs(S(t * TAU)) * 1.8 * (0 if w or k else 1); F = "#8a7a86"; p = (15, 48 + b)
    for q in range(1, 11): n = (15 - q * 1.5, 48 + b + S(t * TAU + q * .7) * 4 - q * q * .1); s.limb(*p, *n, 2.1 - q * .13, 2 - q * .13, "#d88a96" if q % 2 else "#e8a0a8"); p = n
    walker(s, t, 25, 45 + b, 7, 6, 3.6, F, "#d88a96", 9, still=w or k)
    s.blob(25, 40 + b, 12, 11, F); s.blob(30, 42 + b, 7, 8, "#b8a8ae"); s.line(18, 32 + b, 32, 48 + b, "#3a2c3a", 2)
    s.plate(6, 22 + b, 13, 23, "#3f8f4a"); s.rect(8, 27 + b, 9, 14, "#1c3a1c"); h = 9 + S(t * TAU) * 2 - 6 * k; s.rect(8, 41 + b - h, 9, h, "#b4ff4a"); s.rect(8, 41 + b - h, 9, 1, W); [s.px(9 + q * 3, 40 + b - (t * 12 + q * 4) % max(1, h), "#e8ffc0") for q in range(3)]; s.plate(8, 18 + b, 9, 4, MET); s.rect(6, 24 + b, 13, 2, "#ffc93c")
    hx = -3 * w + 4 * k; er = S(t * TAU * 2) * .8
    s.blob(28 + hx, 13 + b + er, 7, 8, F); s.blob(28 + hx, 14 + b + er, 4, 5.4, "#d88a96"); s.blob(37 + hx, 26 + b, 12, 10, F); s.blob(42 + hx, 13 + b - er, 6, 7, "#76687a"); s.blob(42.5 + hx, 14 + b - er, 3.4, 4.6, "#b86a7a"); s.rect(37 + hx, 9 + b - er, 0, 0, F)
    s.line(29 + hx, 20 + b, 49 + hx, 19 + b, "#3a2c3a", 2); lens = "#ff5a4a" if w or k else "#b4ff4a"
    s.blob(39 + hx, 24 + b, 5.6, 5.6, "#2b2e3b"); s.blob(39 + hx, 24 + b, 4, 4, lens, .3); s.px(37 + hx, 22 + b, W); s.px(38 + hx, 22 + b, W); s.blob(49 + hx, 24 + b, 4, 4.8, "#2b2e3b"); s.blob(49.5 + hx, 24 + b, 2.6, 3.4, lens, .3)
    g = 6 + 3 * w; s.blob(44 + hx, 34 + b, g, g * .8, "#4a4d5e"); s.limb(45 + hx, 33 + b, 53 + hx + 4 * k, 35 + b, 5, 3.6, "#5d6272"); [s.rect(48 + hx + q * 3 + 2 * k, 30 + b, 1, 9, "#3a3d4e") for q in range(2)]; s.plate(53 + hx + 4 * k, 30 + b, 4, 11, LT); s.limb(39 + hx, 38 + b, 17, 37 + b, 1.4, 1.4, "#b4ff4a" if w else "#2b2e3b")
    if w: s.blob(58 + hx, 35 + b, 1.5 + 3 * w, 1.5 + 3 * w, "#b4ff4a", .4)
    if k: [s.blob(61 + hx + C(q * 1.3) * 5 * (1.4 - k), 35 + b + S(q * 1.7) * 7 * (1.4 - k), 1.8 * k + .5, 1.8 * k + .5, "#d8ff8a", .3) for q in range(5)]
    return lean(s, -4 * w + 6 * k, 57)


# ---------------------------------------------------------------- the casino
def Dealer(t, w, k):  # a playing card in a waistcoat
    wind = w > .3; s = small(); b = abs(S(t * TAU)) * 2 * (0 if w or k else 1); walker(s, t, 30, 47 + b, 8, 6, 2.5, "#2c2848", "#c02a4a", 9, still=w or k)
    s.plate(15, 11 + b, 31, 38, "#f4ecd6"); s.rect(17, 13 + b, 27, 34, "#fffaf0"); s.rect(17, 13 + b, 27, 1, "#d0405a"); s.rect(17, 46 + b, 27, 1, "#d0405a")
    def heart(x, y, c="#e0244a"): s.grid(x, y, [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."], {"X": c})
    heart(18, 16 + b); s.poly("#2c2848", (17, 34 + b), (44, 34 + b), (44, 46 + b), (17, 46 + b)); s.poly("#fffaf0", (26, 34 + b), (36, 34 + b), (31, 42 + b)); s.poly("#e0244a", (25, 33 + b), (31, 36 + b), (37, 33 + b), (37, 38 + b), (31, 36 + b), (25, 38 + b))
    for x in (29, 38): s.rect(x, 21 + b, 4, 6, INK); s.px(x + 2, 22 + b, W)
    s.line(27, 18 + b, 33, 20 + b, INK, 2); s.line(43, 17 + b, 38, 20 + b, INK, 2); s.line(29, 30 + b, 41, 29 + b, INK, 2); s.rect(33, 30 + b, 2, 2, "#ffc93c")
    s.poly("#1f6b46", (20, 11 + b), (44, 9 + b), (52, 13 + b), (24, 14 + b)); s.rect(20, 9 + b, 25, 3, "#2f9b6a")  # dealer's visor
    s.poly("#e0244a", (19, 9 + b), (24, 9 + b), (21, 1 + b)); s.line(21, 3 + b, 21, 8 + b, "#ff8aa0")  # feather in the visor
    s.limb(17, 34 + b, 9 + 3 * k, 41 + b - 5 * k + S(t * TAU) * 2, 2.8, 2.4, "#2c2848"); s.rect(8 + 3 * k, 38 + b - 5 * k + S(t * TAU) * 2, 4, 3, "#fffaf0"); s.blob(8 + 3 * k, 42 + b - 5 * k + S(t * TAU) * 2, 3, 3, "#f4ecd6")
    ax, ay = 52 - 12 * w + 7 * k, 37 + b - 21 * w - 7 * k + S(t * TAU) * 1.5; mx, my = (44 + ax) / 2 + 4 * w, (34 + ay) / 2 + 4; s.limb(44, 34 + b, mx, my, 2.8, 2.6, "#2c2848"); s.limb(mx, my, ax, ay, 2.6, 2.2, "#2c2848"); s.blob(ax + 1, ay, 3.2, 3.2, "#f4ecd6")
    if k < .5:
        for q in range(5 if w else 4): a = -1.5 + q * (.42 + .16 * w) - .5 * w; x, y = ax + 2 + C(a) * 8, ay + S(a) * 9; s.poly(INK, (x - 4, y - 5), (x + 4, y - 6), (x + 5, y + 4), (x - 3, y + 5)); s.poly("#fffaf0", (x - 3, y - 4), (x + 3, y - 5), (x + 4, y + 3), (x - 2, y + 4)); s.rect(x, y - 1, 2, 2, "#e0244a" if q % 2 else INK)
    else: [s.line(ax + 4, ay + q * 5, ax + 15, ay + q * 7, "#ffd0d8") for q in (-1, 0, 1)]
    return lean(s, -5 * w + 8 * k, 57)
def Roller(t, w, k):  # an angry die. It walks when calm and tumbles when it charges
    def die(face):
        s = small(); R = "#e02a4a"; rt = tones(R); y = 15
        s.poly(rt[3], (12, y + 6), (28, y - 2), (54, y + 3), (40, y + 12)); s.poly(rt[1], (40, y + 12), (54, y + 3), (53, y + 30), (40, y + 40)); s.poly(rt[2], (12, y + 6), (40, y + 12), (40, y + 40), (13, y + 33)); s.poly(rt[1], (13, y + 28), (40, y + 35), (40, y + 40), (13, y + 33))
        [s.line(*l, "#ffc0c8") for l in ((12, y + 6, 40, y + 12), (40, y + 12, 40, y + 40), (40, y + 12, 54, y + 3))]; s.line(13, y + 7, 14, y + 32, "#ff6a80"); [s.blob(x, y + v, 2.6, 1.6, W, .5) for x, v in ((25, 2), (33, 5), (41, 7), (31, 1), (43, 3))]
        for x, v in ((45, 17), (49, 25), (45, 31)): s.blob(x, y + v, 1.8, 2.6, W, .3)
        if face:
            for x in (19, 30): v = y + 17 + (x - 19) * .2; s.blob(x, v, 4.4, 4.8 - 1.4 * w, W, .5); s.rect(x, v - 1, 3, 4, INK); s.px(x + 1, v - 1, W)
            s.line(13, y + 9, 22, y + 14, INK, 3); s.line(37, y + 13, 28, y + 16, INK, 3); m = 5 + 4 * w; s.poly(INK, (16, y + 25), (36, y + 29), (35, y + 29 + m), (17, y + 25 + m)); [s.poly(W, (17 + q * 4, y + 25 + q), (20 + q * 4, y + 26 + q), (18 + q * 4, y + 29 + q)) for q in range(5)]; [s.poly(W, (19 + q * 4, y + 25 + m + q), (22 + q * 4, y + 26 + m + q), (20 + q * 4, y + 22 + m + q)) for q in range(4)]
        return s
    if k:  # mid tumble
        s = small(); im = die(True).im.rotate(-90 * t * 4 - 25, 0, center=(33 + 6, 33 + 6)); s.im.alpha_composite(im, (0, 2)); s.p = s.im.load(); [s.line(-2 + q * 2, 24 + q * 9, 7 - q, 24 + q * 9, "#ffd0d8", 2) for q in range(4)]; return s
    s = small(); b = abs(S(t * TAU)) * 5 * (1 - w); sq = 3 * w
    for x, ph in ((18, 0), (36, .5)): dx, up = foot(t, ph, 5, 7) if not w else (0, 0); s.limb(x, 48 - b, x + dx, 54 - up, 2.6, 2.4, "#5a1424"); s.plate(x - 3 + dx, 54 - up, 10, 4, "#2c2848")
    d = die(True); s.im.alpha_composite(d.im, (0, round(1 - b + sq))) if 1 - b + sq >= 0 else s.im.alpha_composite(d.im.crop((0, round(b - 1 - sq), d.w, d.h)), (0, 0)); s.p = s.im.load()
    for x, y0, d2 in ((11, 40, -1), (52, 38, 1)): h = S(t * TAU * (1 if d2 > 0 else -1)) * 4 - 12 * w; s.limb(x, y0 - b, x + d2 * 6, y0 + 3 - b + h, 2, 1.8, "#5a1424"); s.blob(x + d2 * 7, y0 + 3 - b + h, 3.4, 3.4, W)
    return lean(s, -6 * w, 57)


# ---------------------------------------------------------------- the greenhouse
def Thorn(t, w, k):  # flytrap in a cracked pot
    wind = w > .3; s = small(); sw = S(t * TAU) * 3 - 6 * w + 9 * k; dn = 8 * k - 2 * w; G = "#3fa84a"
    s.poly("#7a3a20", (17, 44), (47, 44), (43, 58), (21, 58)); s.poly("#c0683a", (18, 45), (36, 45), (34, 58), (22, 58)); s.plate(14, 40, 36, 6, "#d8814a"); s.line(26, 46, 29, 51, "#5a2412"); s.line(29, 51, 27, 57, "#5a2412"); s.blob(32, 41, 14, 3, "#3a2418")
    s.limb(32, 41, 28 + sw * .5, 30, 3, 3, G); s.limb(28 + sw * .5, 30, 32 + sw, 22 + dn, 3, 3.4, G); [s.poly("#c8f07a", (x, y), (x + d * 5, y - 2), (x, y + 3)) for x, y, d in ((29, 35, -1), (31, 31, 1), (29, 27, -1))]
    for d, a in ((-1, .2), (1, -.2)): s.poly(tones(G)[1 if d < 0 else 3], (32, 40), (32 + d * 12, 31 + sw * a), (32 + d * 22, 37 + sw * a), (32 + d * 10, 39))
    o = 5 + S(t * TAU * 2) * 1.8 + 8 * w - 4 * k; x, y = 34 + sw, 17 + dn
    s.blob(x, y + o * .5, 15, 8, "#c02a50", 0, lambda X, Y: Y > y); s.blob(x, y - o * .5, 15, 10, G, .05, lambda X, Y: Y < y - o * .2); s.blob(x, y + o * .6 + 1, 14, 7.5, G, -.1, lambda X, Y: Y > y + o * .4 + 2); s.poly("#7a1030", (x - 13, y - o * .3), (x + 14, y - o * .3), (x + 13, y + o * .5), (x - 11, y + o * .5))
    for k in range(6): X = x - 11 + k * 4.6; s.poly("#fff6d0", (X, y - o * .35 - 1), (X + 3, y - o * .35 - 1), (X + 1.5, y - o * .35 + 5)); s.poly("#fff6d0", (X + 1, y + o * .5 + 2), (X + 4, y + o * .5 + 2), (X + 2.5, y + o * .5 - 3))
    for X in (x - 4, x + 6): s.blob(X, y - o * .5 - 5, 2.6, 2.6, "#ffe27a" if not wind else "#ff4a4a", .4); s.px(X, y - o * .5 - 5, INK)
    [s.blob(x - 8 + q * 5, y - o * .5 - 4 - (q % 2) * 2, 1.4, 1, "#c8f07a", .2) for q in range(4)]; s.limb(x + 8, y + o * .2, x + 15 + 4 * w, y + o * .5 + 4 + S(t * TAU) * 2, 2, 1.2, "#ff7a9a") if o > 5 else None
    [s.blob(22 + q * 10, 41, 2.4, 1.6, "#5a8a3a", .1) for q in range(3)]; s.limb(18, 42, 10, 46 + S(t * TAU), 1.8, 1, G); s.poly("#5fc060", (11, 45), (4, 43 + S(t * TAU)), (7, 50))
    return s
def Buzzer(t, w, k):  # hornet: two pairs of beating wings, a stinger it brings around to the front
    s = small(); b = S(t * TAU) * 2.4; Y = "#ffc62e"; beat = int(t * 12 + .01) % 3
    def wing(x, y, ln, wd, a, c): ex, ey = x - C(a) * ln, y - S(a) * ln; s.limb((x + ex) / 2, (y + ey) / 2, ex, ey, wd * .8, wd, c, .1); s.limb(x, y, (x + ex) / 2, (y + ey) / 2, 1.4, wd * .8, c, .1); s.line(x, y, ex - 2, ey, "#8ab8e0"); s.line((x + ex) / 2, (y + ey) / 2, ex, ey + wd * .7, "#8ab8e0")
    aa = (1.35, .75, .1)[beat]; wing(30, 25 + b, 20, 5, aa + .35, "#9cc4ec"); 
    q = w if not k else 1; tail = (8 + 38 * q + 9 * k, 46 + b + 6 * q - 5 * k); m = (20 + 8 * q, 38 + b + 8 * q); s.limb(30, 32 + b, *m, 7.6, 8.8, Y); s.limb(*m, *tail, 8.4, 2.6, Y); dx, dy = tail[0] - m[0], tail[1] - m[1]; n = math.hypot(dx, dy) or 1
    for i in range(4): X, Y2 = m[0] + dx * i * .26, m[1] + dy * i * .26; r = 8 - i * 1.6; s.line(X - dy / n * r, Y2 + dx / n * r, X + dy / n * r, Y2 - dx / n * r, "#2a1c10", 3)
    s.limb(*tail, tail[0] + dx / n * (9 + 4 * k), tail[1] + dy / n * (9 + 4 * k), 2.2, .6, "#ff6a5a" if w or k else LT)
    [s.line(33 + i * 4, 36 + b, 30 + i * 5, 41 + b, "#2a1c10") or s.line(30 + i * 5, 41 + b, 33 + i * 5 + S(t * TAU + i), 46 + b, "#2a1c10") for i in range(3)]
    s.blob(36, 30 + b, 8.4, 7.4, "#3a2a18"); [s.px(31 + i * 2, 25 + b + i % 2, "#a8843a") for i in range(6)]; s.blob(46, 27 + b, 9, 8.6, Y); s.blob(50, 25 + b, 4.8, 5.6, "#c0203a" if not (w or k) else "#ff3a4a", .1); s.px(51, 22 + b, W); s.px(52, 22 + b, W); s.px(51, 23 + b, W); s.line(44, 19 + b, 54, 22 + b, "#2a1c10", 3)
    for x0, x1 in ((47, 53), (43, 47)): s.line(x0, 19 + b, x1, 11 + b + S(t * TAU * 2), "#2a1c10"); s.blob(x1, 10 + b + S(t * TAU * 2), 1.4, 1.4, "#2a1c10")
    j = 2 if w else 0; s.poly("#2a1c10", (52, 30 + b), (59, 31 + b - j), (54, 34 + b)); s.poly("#5a3a1a", (50, 32 + b), (57, 36 + b + j), (49, 35 + b))
    wing(33, 24 + b, 22, 6, aa, "#e0f2ff")
    return s


# ---------------------------------------------------------------- the space station
def Drifter(t, w, k):  # jellyfish in a diving bowl
    wind = w > .3; s = small(); b = S(t * TAU) * 3 + 2; pu = max(0, C(t * TAU)); V = "#a05af0"
    for n in range(5):
        p = (20 + n * 6, 36 + b)
        for j in range(1, 7): q = (20 + n * 6 + S(t * TAU + j * .8 + n) * 3 * (1 - w) + (n - 2) * j * (1.7 * k - .9 * w + .3 * pu), 36 + b + j * (3.6 - 1.8 * w - .8 * k + .3 * pu)); s.limb(*p, *q, 2.4 - j * .28, 2.2 - j * .28, ("#ff7ad8", V, "#6ae8ff")[n % 3]); (s.px(q[0], q[1], W) if j == 6 else None); p = q
    s.blob(32, 25 + b, 19, 17, "#24305a", -.2); s.blob(32, 27 + b, 13, 10, V); s.blob(32, 32 + b, 11, 5, "#ff7ad8"); [s.blob(x, 27 + b, 3.4, 4.4, "#ffffff", .5) for x in (30, 40)]; [s.rect(x + 1, 26 + b, 2, 4, INK) for x in (30, 40)]
    s.line(27, 21 + b, 33, 23 + b, INK, 2); s.line(45, 21 + b, 39, 23 + b, INK, 2)
    for a in range(200, 268, 4): r = math.radians(a); s.px(32 + C(r) * 16, 25 + b + S(r) * 14, W); s.px(32 + C(r) * 15, 25 + b + S(r) * 13, "#c8e8ff")
    s.plate(12, 38 + b, 40, 5, MET); [s.rect(15 + k * 7, 39 + b, 3, 2, "#6ae8ff" if (k + int(t * 4)) % 2 else "#ff7ad8") for k in range(5)]
    if wind: [s.line(32, 25 + b, 32 + C(a) * 20, 25 + b + S(a) * 18, "#6ae8ff") for a in (t * 9, t * 9 + 2.1, t * 9 + 4.2)]
    s.poly("#e8ecf6", (28, 8 + b), (36, 8 + b), (34, 3 + b), (30, 3 + b)); s.blob(32, 2 + b, 2.4, 2.4, "#ff3d55" if int(t * 4) % 2 or w else "#7a1424", .3)
    if k: [s.line(32 + C(a) * 21, 25 + b + S(a) * 19, 32 + C(a) * (24 + 6 * k), 25 + b + S(a) * (22 + 6 * k), "#6ae8ff", 2) for a in [q * .785 for q in range(8)]]
    return s
def Orbiter(t, w, k):  # surveillance satellite: wings of glass, one eye that closes to a point before it burns
    s = small(); b = S(t * TAU) * 2; sp = S(t * TAU) * 2 - 5 * w + 3 * k
    for d in (-1, 1):
        s.limb(32, 32 + b, 32 + d * (15 - w * 3), 32 + b, 2.2, 2.2, MET); x = 32 + d * (23 - w * 3); h = 13 - abs(sp) * .6; pts = ((x - 8, 32 + b - h + d * sp), (x + 8, 32 + b - h - d * sp), (x + 8, 32 + b + h - d * sp), (x - 8, 32 + b + h + d * sp)); s.poly("#c3cad8", *pts); s.poly("#1f3f8a", *[(px + (1 if q in (0, 3) else -1), py + (1 if q < 2 else -1)) for q, (px, py) in enumerate(pts)])
        for q in range(1, 4): yy = 32 + b - h + q * h / 2; s.line(x - 7, yy + d * sp, x + 7, yy - d * sp, "#6aa8ff")
        s.line(x, 33 + b - h, x, 31 + b + h, "#6aa8ff"); g = int(t * 6) % 4; s.poly("#bfe0ff", (x - 6, 33 + b - h + g * 4 + d * sp), (x - 3, 33 + b - h + g * 4 + d * sp), (x - 6, 38 + b - h + g * 4 + d * sp))
    s.limb(28, 15 + b, 23, 6 + b, 1.2, 1, MET); s.blob(23, 5 + b, 2.8, 2.8, "#ff3d55" if int(t * 6) % 2 or w else "#7a1424", .2); a = t * TAU; s.limb(37, 15 + b, 41, 8 + b, 1.2, 1.2, MET); q = C(a) * 6; s.poly(LT, (41 - q, 5 + b), (41 + q, 3 + b), (41, 10 + b)); s.line(41, 6 + b, 41 + q * .5, 1 + b, MET)
    s.plate(21, 14 + b, 22, 8, "#e8ecf6"); [s.rect(23 + z * 5, 17 + b, 3, 2, "#ffc93c") for z in range(4)]; s.blob(32, 32 + b, 14.5, 14.5, "#e8ecf6"); s.line(20, 38 + b, 44, 38 + b, "#a8b0c8"); s.blob(33, 32 + b, 10.4, 10.4, "#2b2e3b"); s.blob(33, 32 + b, 9, 9, "#15161f", -.3)
    lx = 0 if w or k else C(t * TAU) * 2.4; c = "#ff3d55" if w or k else "#ffb03b"; r = 6.4 - 3.8 * w + 2 * k; s.blob(33.5 + lx, 32 + b, r, r, c, .2); s.blob(34 + lx, 32 + b, r * .45, r * .45, "#fff6d0", .6); s.px(29, 27 + b, W); s.px(30, 27 + b, W); s.px(29, 28 + b, W)
    if w: [s.line(33 + C(z) * 9, 32 + b + S(z) * 9, 33 + C(z) * (r + 1), 32 + b + S(z) * (r + 1), "#ff8a96") for z in [y * TAU / 6 + t * 6 for y in range(6)]]
    if k: s.blob(33, 32 + b, 9 * k + 2, 9 * k + 2, "#ffd0d8", .5); s.blob(33, 32 + b, 5 * k + 1, 5 * k + 1, W, .6)
    s.plate(26, 46 + b, 12, 5, MET); a = 5 + (int(t * 12) % 2) * 3 + 4 * k; s.poly("#6ae8ff", (27, 51 + b), (37, 51 + b), (32, 51 + a + b)); s.poly(W, (30, 51 + b), (34, 51 + b), (32, 49 + a + b))
    return s


# ---------------------------------------------------------------- the desert
def Scarab(t, w, k):  # tomb beetle: shovel horn, wing cases that crack open before it rushes
    s = small(); b = abs(S(t * TAU * 2)) * 1.4 - w; T = "#1fa0a0"; G = "#ffc93c"
    for hx, ph, tx, dark in ((20, .5, 9, 1), (28, .15, 26, 1), (36, .8, 44, 1), (18, 0, 5, 0), (27, .62, 20, 0), (36, .3, 40, 0)):
        if hx == 18: s.blob(27, 41 + b, 21, 9, "#0f3a4a")
        dx, up = foot(t, ph, 4, 5) if not (w or k) else (0, 0); c = "#143a48" if dark else "#c98a2a"; kx = (hx + tx) / 2; s.limb(hx, 43 + b, kx, 41 + b - 3, 2.4, 2, c); s.limb(kx, 41 + b - 3, tx + dx, 57 - up, 2, .8, c); s.line(kx, 48 + b, kx - 3, 47 + b, c)
    o = 9 * w + 5 * k
    if o > 2: s.limb(24, 32 + b, 7, 20 + b - o * .8, 4, 6, "#ffe9c0", .1); s.line(24, 32 + b, 6, 19 + b - o * .8, "#e0a83a"); s.line(20, 30 + b, 5, 24 + b, "#e0a83a")
    s.blob(25, 36 + b, 21, 13, "#0f5a66"); s.blob(24 - o * .3, 34 + b - o * .7, 20, 12, T); s.line(7, 34 + b - o * .5, 42, 30 + b - o * .7, "#0f4a56", 2); s.limb(12, 28 + b - o * .7, 27, 25 + b - o * .7, 2.6, 2, "#a8fff0", .3)
    for x, y in ((14, 38), (22, 41), (31, 40)): s.blob(x, y + b - o * .4, 2.2, 1.8, G, .2)
    s.blob(42, 37 + b, 8, 10, "#c98a2a"); s.rect(40, 29 + b, 2, 17, "#7a4a12"); s.blob(49, 40 + b, 7, 7, "#0f5a66"); s.blob(51, 38 + b, 2.8, 2.8, "#ff5a3a" if w or k else "#ffe27a", .4); s.px(51, 37 + b, INK)
    hy = -5 * w + 3 * k; s.limb(52, 38 + b, 60, 32 + b + hy, 3.6, 2.8, G); s.limb(60, 32 + b + hy, 63, 22 + b + hy, 2.8, .8, G); s.limb(59, 33 + b + hy, 68, 31 + b + hy, 2.4, .7, "#ffe9a0"); s.limb(53, 45 + b, 59, 47 + b, 1.6, .6, "#143a48")
    s.poly("#ffffff", (17, 33 + b - o * .7), (24, 29 + b - o * .7), (31, 32 + b - o * .7), (24, 35 + b - o * .7)); s.blob(24, 32 + b - o * .7, 2.2, 2.2, "#e0244a", .1)  # painted eye
    return lean(s, 6 * k - 4 * w, 57)
def Stinger(t, w, k):  # scorpion: the tail does the talking
    s = small(); b = abs(S(t * TAU * 2)) * 1.4; O = "#d8783a"
    for hx, ph, tx, dark in ((18, .5, 8, 1), (26, .15, 21, 1), (34, .8, 38, 1), (17, 0, 3, 0), (24, .62, 14, 0), (32, .3, 34, 0)):
        if hx == 17: s.blob(24, 46 + b, 17, 7, "#7a3a24")
        dx, up = foot(t, ph, 4, 5) if not (w or k) else (0, 0); c = "#7a3a24" if dark else "#b85a2a"; kx = (hx + tx) / 2 - 1; s.limb(hx, 46 + b, kx, 41 + b, 2.2, 1.8, c); s.limb(kx, 41 + b, tx + dx, 57 - up, 1.8, .7, c)
    # tail: seven beads from the back, up and over
    pts = []; x, y, a = 10, 42 + b, 2.6 + S(t * TAU) * .08 + .25 * w - .75 * k; turn = .52 + S(t * TAU) * .03 - .06 * w - .23 * k
    for q in range(8): pts.append((x, y)); x += C(a) * 7.4; y -= S(a) * 7.4; a -= turn
    for q, (X, Y) in enumerate(pts): s.blob(X, Y, 6 - q * .34, 5.6 - q * .3, O if q % 2 else "#e89048"); s.px(X - 1, Y - 3, "#ffd8a8")
    s.blob(x, y, 5.4, 5.4, "#b4ff4a" if w or k else "#8a3a5a", .2); s.limb(x, y, x + C(a - .3) * 11, y - S(a - .3) * 11, 2.6, .5, "#fff0d0")
    if w: s.blob(x + C(a - .3) * 12, y - S(a - .3) * 12, 1 + 2 * w, 1 + 2 * w, "#d8ff8a", .5)
    s.blob(24, 42 + b, 17, 8, O); [s.line(12 + q * 6, 36 + b + (q in (0, 3)) * 2, 13 + q * 6, 47 + b, "#8a4424") for q in range(4)]; s.limb(14, 37 + b, 30, 36 + b, 2, 1.6, "#ffc890", .2)
    s.blob(40, 42 + b, 9, 8, "#e89048"); [s.blob(x0, y0 + b, 2.2, 2.4, "#ff3a4a" if w else INK, .2) or s.px(x0, y0 - 1 + b, W) for x0, y0 in ((42, 38), (46, 40))]; s.limb(46, 46 + b, 49, 49 + b, 1.6, .8, "#fff0d0"); s.limb(42, 47 + b, 44, 50 + b, 1.6, .8, "#fff0d0")
    o = 1.6 + S(t * TAU) * 1.2 + 3 * w
    for cx, cy, c, m in ((52, 34 + b - 3 * w, "#a8502a", .8), (54 + 3 * k, 47 + b - 5 * w, O, 1)): s.limb(42, 43 + b, cx - 4, cy, 2.6, 2.2, c); s.blob(cx, cy, 6 * m, 5 * m, c); s.limb(cx + 2, cy - 2, cx + 11 * m, cy - 1 - o, 2.6 * m, .7, c); s.limb(cx + 2, cy + 2, cx + 10 * m, cy + 1 + o, 2.2 * m, .7, "#8a4424")
    return s
def Prickler(t, w, k):  # outlaw cactus: hat, bandolier, and it fires itself
    s = small(); b = abs(S(t * TAU)) * 1.6 * (0 if w or k else 1); G = "#4fa84a"; puff = 1 + .16 * w - .08 * k
    walker(s, t, 29, 47 + b, 6, 5, 3, "#3a7a3a", "#8a4a24", 10, still=w or k)
    sw = S(t * TAU) * 2; s.limb(20, 38 + b, 10, 38 + b, 4, 4, "#3a8a40"); s.limb(10, 38 + b, 8, 28 + b - sw - 7 * w, 4, 4.2, "#3a8a40"); s.blob(8, 26 + b - sw - 7 * w, 4, 4, "#ff7ac0", .1)
    for y in range(17, 53): r = 12 * puff * min(1, ((y - 14) / 7) ** .5) * (1 if y < 48 else .9); [s.dot(x, y + b, ((x - 30) / r, -.1, max(0, 1 - ((x - 30) / r) ** 2) ** .5), tones(G)) for x in range(int(30 - r), int(30 + r) + 1)]
    for q in range(4): x = 21 + q * 6; s.line(x, 20 + b, x, 50 + b, "#2f7a3a")
    [s.line(x, y + b, x + d * (2 + 3 * w), y - 1 + b - w, "#fff6d0") for x, y, d in ((18, 24, -1), (17, 33, -1), (18, 43, -1), (42, 22, 1), (43, 31, 1), (42, 44, 1), (24, 46, 1), (34, 48, -1))]
    s.poly("#7a4a24", (18, 34 + b), (22, 32 + b), (43, 46 + b), (41, 50 + b)); [s.rect(21 + q * 4, 34 + b + q * 2.7, 2, 4, "#ffc93c") for q in range(5)]
    s.limb(40, 40 + b, 48 + 4 * k, 40 + b, 4.4, 4.4, G); s.limb(48 + 4 * k, 40 + b, 53 + 5 * k, 33 + b + 4 * w, 4.4, 4.6, G); [s.line(53 + 5 * k + C(a) * 4, 32 + b + 4 * w + S(a) * 4, 53 + 5 * k + C(a) * (7 + 2 * w), 32 + b + 4 * w + S(a) * (7 + 2 * w), "#ff8a5a" if w else "#fff6d0") for a in (-2.2, -1.5, -.8, -.1, .5)]
    for x in (31, 39): s.blob(x, 27 + b, 3.6, 3.8, "#fff6d0", .4); s.rect(x + (0 if not w else -1), 26 + b, 3, 4, INK); s.px(x + 1, 26 + b, W)
    s.line(27, 22 + b, 34, 25 + b, "#1f4a24", 2); s.line(44, 21 + b, 38, 25 + b, "#1f4a24", 2); s.rect(31, 34 + b, 9, 2 + 3 * (w > .5), INK); s.line(39, 34 + b, 46, 33 + b, "#d8b060")
    hb = -2 * w - 3 * k; s.poly("#5a3218", (12, 19 + b + hb), (50, 17 + b + hb), (54, 14 + b + hb), (46, 21 + b + hb), (16, 23 + b + hb), (8, 16 + b + hb)); s.poly("#8a5228", (12, 18 + b + hb), (50, 16 + b + hb), (45, 19 + b + hb), (17, 21 + b + hb)); s.poly("#a8683a", (19, 18 + b + hb), (22, 5 + b + hb), (29, 8 + b + hb), (37, 4 + b + hb), (42, 17 + b + hb)); s.poly("#e0244a", (19, 18 + b + hb), (20, 14 + b + hb), (41, 13 + b + hb), (42, 17 + b + hb)); s.blob(31, 15 + b + hb, 2.4, 2.4, "#ffc93c", .3)
    return lean(s, -4 * w - 3 * k, 57)


# ---------------------------------------------------------------- cold storage
def Icebox(t, w, k):  # a fridge that has been left open too often. The door is its mouth
    s = small(); b = abs(S(t * TAU)) * 1.8 * (0 if w or k else 1) - 1.5 * w; M, IN, ICE = "#7fc8c4", "#d8f6ff", ["#4a86c8", "#8ad0f4", "#c8f0ff", "#ecfcff", "#ffffff"]; op = max(w, k ** .5 if k else 0)
    walker(s, t, 27, 47 + b, 5, 5, 3.4, "#5d6272", "#3a4a66", 11, 7, still=w or k)
    ay = S(t * TAU) * 2; s.limb(14, 31 + b, 7 - 2 * w, 38 + b + ay - 8 * w, 2.6, 2.4, MET); s.blob(6 - 2 * w, 40 + b + ay - 10 * w, 3.6, 3.6, "#c3cad8")  # far arm
    s.plate(11, 5 + b, 34, 45, mix(M, INK, .32)); s.plate(14, 5 + b, 31, 45, M); s.rect(15, 5 + b, 29, 2, "#e8fffa"); s.px(14, 5 + b, INK); s.px(44, 5 + b, INK)
    s.blob(19, 3 + b, 6, 2.6, ICE, .2); s.blob(28, 3 + b, 7, 3.4, ICE, .2); s.blob(39, 3 + b, 5, 2.4, ICE, .2); [s.poly("#c8f0ff", (x, 5 + b), (x + 4, 5 + b), (x + 2, 5 + b + h)) for x, h in ((16, 6), (22, 4), (36, 5), (41, 8))]  # snow on top
    for x, d in ((25, 1), (36, -1)):  # eyes on the freezer door
        s.blob(x, 14 + b, 4.4, 4.4 - 1.2 * w, "#ff8a96" if w or k else W, .4); s.rect(x + (0 if w else 1), 12.5 + b, 3, 4, INK); s.px(x + 1, 12 + b, W); s.line(x - 5, 9 + b + (d < 0) * 4 - (d < 0) * 0, x + 5, 9 + b + (d > 0) * 4, "#2a5a66", 3)
    s.rect(14, 20 + b, 31, 2, INK)
    if op < .2:
        s.plate(15, 22 + b, 29, 27, mix(M, W, .12)); s.line(19, 26 + b, 19, 40 + b, "#c8fff4", 2); s.plate(39, 26 + b, 3, 12, LT)
        s.poly(INK, (20, 34 + b), (37, 32 + b), (36, 39 + b), (22, 40 + b)); [s.poly(IN, (21 + q * 4, 34 + b - q * .4), (24 + q * 4, 34 + b - q * .4), (22.5 + q * 4, 38 + b - q * .4)) for q in range(4)]
        s.grid(23, 43 + b, ["X.X", "XXX", ".X."], {"X": "#ff4d5e"}); s.rect(30, 42 + b, 6, 5, "#ffe27a"); s.rect(31, 44 + b, 4, 1, "#a8741e")
    else:  # wide open: shelves, light, teeth
        s.rect(15, 22 + b, 29, 27, INK); s.rect(17, 23 + b, 25, 25, "#4aa8e0"); s.rect(19, 24 + b, 21, 22, "#a8e8ff"); s.blob(30, 33 + b, 8, 7, ICE, .5)
        s.rect(17, 40 + b, 25, 2, "#5d86b0"); s.blob(22, 38 + b, 3, 2.6, "#ff7a5a"); s.limb(33, 38 + b, 38, 38 + b, 2, 2, "#e0506a")
        for q in range(6): s.poly("#f0fcff", (17 + q * 4.3, 22 + b), (21 + q * 4.3, 22 + b), (19 + q * 4.3, 29 + b + (q % 2) * 3)); s.poly("#c8f0ff", (17 + q * 4.3, 49 + b), (21 + q * 4.3, 49 + b), (19 + q * 4.3, 43 + b - (q % 2) * 2))
        dx = 14 * op; s.poly(INK, (43, 20 + b), (47 + dx, 16 + b), (47 + dx, 54 + b), (43, 50 + b)); s.poly(mix(M, INK, .2), (44, 22 + b), (45 + dx, 18 + b), (45 + dx, 52 + b), (44, 48 + b)); s.poly("#d8f0f0", (46, 25 + b), (43 + dx, 22 + b), (43 + dx, 34 + b), (46, 33 + b)); s.poly("#d8f0f0", (46, 37 + b), (43 + dx, 38 + b), (43 + dx, 47 + b), (46, 45 + b)); s.plate(46 + dx, 28 + b, 3, 12, LT)
    if w: [s.blob(24 + q * 5, 51 + b + S(t * 9 + q) * 2, 4, 2.4, ICE, .1) for q in range(4)]  # cold air spills out
    if k:
        for q in range(9): a = -.62 + q * .155; r = 14 + (q * 5 % 7) + 10 * (1 - k); s.limb(36 + C(a) * 6, 36 + b + S(a) * 6, 36 + C(a) * r * 1.15, 36 + b + S(a) * r * 1.1, 3.4 * k + .6, 1.2, ICE, .25 * (q % 2))
        [s.rect(48 + (q * 7) % 16, 24 + b + (q * 11) % 25, 2, 2, W) for q in range(7)]
    ny = 38 + b - ay; s.limb(45, 32 + b, 50 - 2 * w, ny - 9 * w, 2.6, 2.4, MET) if op < .2 else None; (s.blob(51 - 2 * w, ny + 2 - 9 * w, 3.8, 3.8, "#c3cad8") if op < .2 else None)
    return lean(s, -4 * w + 5 * k, 57)


# ---------------------------------------------------------------- the strip
def Boombox(t, w, k):  # loud. Everyone near it moves faster while it plays
    s = small(); beat = abs(S(t * TAU * 2)); b = -2.4 * beat * (1 - w) * (1 - k) + 5 * w - 7 * k; P, CY = "#e0408a", "#4fe0ff"
    walker(s, t, 29, 45 + b, 6, 6, 3, "#3a3458", "#fff0d8", 11, 8, still=w or k); [s.rect(x, 55, 6, 1, P) for x in ((19, 36) if w or k else ())]
    for d in (-1, 1): x = 31 + d * 27; h = S(t * TAU * d) * 3 - 12 * k + 3 * w; s.limb(31 + d * 21, 35 + b, x, 39 + b + h, 2.4, 2.2, "#3a3458"); s.blob(x, 40 + b + h, 3.4, 3.2, "#fff0d8")
    s.limb(14, 20 + b, 18, 11 + b, 2, 2, MET); s.limb(18, 11 + b, 44, 11 + b, 2, 2, LT); s.limb(44, 11 + b, 48, 20 + b, 2, 2, MET); a = S(t * TAU) * 3; s.line(50, 19 + b, 56 + a, 3 + b, LT); s.blob(56 + a, 2 + b, 2, 2, "#ffc93c", .3)
    s.plate(7, 18 + b, 49, 28, mix(P, INK, .35)); s.plate(7, 18 + b, 49, 26, P); s.rect(8, 19 + b, 47, 2, "#ffb0d8"); s.rect(8, 40 + b, 47, 3, "#5a1a4a")
    [s.rect(10 + q * 4, 41 + b, 2, 1, CY if (q + int(t * 6)) % 3 else W) for q in range(11)]
    pop = 1.6 * beat * (1 - w) - 2 * w + 3.4 * k
    for x in (18, 45):  # the speakers are its eyes
        s.blob(x, 31 + b, 9.6 + max(0, pop) * .4, 9.6 + max(0, pop) * .4, "#2b2440"); s.blob(x, 31 + b, 7.6 + pop * .5, 7.6 + pop * .5, "#6a5a90" if not (w or k) else "#ff7a5a", -.1); s.blob(x + 1, 31 + b, 4.2 + pop * .4, 4.2 + pop * .4, W if not k else "#fff6a0", .4); s.rect(x + 1, 29.5 + b, 3, 4, INK); s.px(x + 1, 29 + b, W)
    s.line(9, 21 + b, 24, 25 + b + 2 * w, "#3a1030", 3); s.line(54, 21 + b, 39, 25 + b + 2 * w, "#3a1030", 3)
    s.plate(27, 21 + b, 10, 6, INK); [s.rect(28 + q * 3, 26 + b - h, 2, h, (CY, "#ffe27a", "#ff8a5a")[q]) for q, h in enumerate((1 + int(3 * beat), 1 + int(3 * abs(S(t * TAU * 2 + 1))), 1 + int(3 * abs(S(t * TAU * 2 + 2)))))]  # level meters
    o = 3 + 5 * k; s.rect(27, 31 + b, 10, 5 + o, INK); s.rect(28, 31 + b, 8, 2, "#fff6e0"); s.rect(28, 34 + b + o, 8, 1, "#fff6e0"); [s.rect(29 + q * 4, 32.5 + b + o * .4, 2, 2, CY) for q in range(2)]  # tape deck grin
    if w: [s.line(x0, y0 + b, x1, y1 + b, "#ffe27a", 2) for x0, y0, x1, y1 in ((4, 14, 9, 17), (58, 14, 53, 17), (31, 3, 31, 7))]
    if k:
        for d in (-1, 1):
            for q in range(2): r = 7 + q * 6 + 5 * (1 - k); [s.rect(31 + d * (24 + C(z / 9) * r * .8), 31 + b + S(z / 9) * r * 1.5, 2, 2, (CY, "#fff6a0")[q]) for z in range(-9, 10)]
    return s


# ---------------------------------------------------------------- bosses
def big(): return Fine(160, 160, 8)
def Warden(t, w, k):  # a walking jail, someone is still inside
    wind = w > .3; still = w or k; s = big(); b = (abs(S(t * TAU)) * 3 if not still else -3 * w + 4 * k); M, R = "#8c94a8", "#ff3d55"
    for ph, x, c in ((.5, 56, "#4d5263"), (0, 96, M)):
        d, up = foot(t, ph, 10, 9) if not still else (0, 0); s.limb(x, 112 + b, x + d * .6 + 4, 124 - up * .6, 11, 10, c); s.limb(x + d * .6 + 4, 124 - up * .6, x + d, 136 - up, 10, 9, c); s.blob(x + d * .6 + 6, 124 - up * .6, 6, 6, "#c3cad8"); s.plate(x + d - 13, 134 - up, 30, 9, "#5a566e"); s.plate(x + d - 15, 142 - up, 34, 9, "#3a3448"); [s.rect(x + d - 11 + q * 9, 145 - up, 4, 3, "#ffc93c") for q in range(3)]
    sw = S(t * TAU) * 5 * (0 if still else 1); s.blob(24, 62 + b, 15, 13, "#5d6272"); s.limb(22, 68 + b, 19 + sw, 92 + b, 8, 9, "#4d5263"); s.blob(18 + sw, 103 + b, 13, 13, "#5d6272"); [s.plate(15 + sw * (1 + q * .15) + S(t * TAU - q * .7) * q * 1.2, 114 + b + q * 6, 6 if q % 2 else 9, 7, "#aab2c4" if q % 2 else "#7d8498") for q in range(5)]  # far arm
    s.plate(34, 50 + b, 92, 72, "#3f3a52"); s.plate(40, 56 + b, 80, 60, "#57516e"); [s.rect(x, y + b, 4, 4, "#c3cad8") for x in (42, 114) for y in (58, 110)]; s.rect(34, 116 + b, 92, 6, "#2b2836"); [s.rect(38 + k * 11, 117 + b, 6, 3, "#ffc93c") for k in range(8)]
    s.rect(56, 64 + b, 52, 42, INK); pr = 17 + 1.5 * S(t * TAU * 2) + 3 * w; s.blob(82, 85 + b, pr, pr, R if not wind else "#ffb0bc", .15); s.blob(82, 85 + b, 9, 9, "#ffd0d8", .5)  # the core
    for x in (72, 90): s.limb(x + S(t * TAU * 2) * 1.5, 97 + b, x + S(t * TAU * 2) * 1.5, 88 + b, 3, 3, "#1a1020", -1)  # hands on the bars
    [s.limb(60 + k * 9, 63 + b, 60 + k * 9, 107 + b, 1.8, 1.8, "#c3cad8") for k in range(6)]; s.rect(54, 62 + b, 56, 3, "#c3cad8"); s.rect(54, 105 + b, 56, 3, "#8a92a5"); s.plate(101, 80 + b, 9, 12, "#ffc93c"); s.rect(104, 84 + b, 3, 5, INK)
    s.blob(136, 60 + b, 19, 16, M); [s.limb(124 + k * 12, 52 + b, 122 + k * 14, 36 + b, 3.4, .6, "#e6ebf5") for k in range(3)]; [s.limb(12 + k * 11, 54 + b, 9 + k * 12, 40 + b, 3, .6, "#aab2c4") for k in range(3)]
    # wrecking ball fist: hangs, goes up over the shoulder, comes down
    fx, fy = 141 + sw * -1 - 7 * w + 4 * k, 104 + b - 74 * w + 26 * k; ex, ey = 142 - 2 * w, 84 + b - 34 * w + 12 * k; s.limb(137, 64 + b, ex, ey, 9, 9.5, "#6d7486"); s.limb(ex, ey, fx, fy, 9, 10, "#6d7486"); s.blob(ex, ey, 7, 7, "#8c94a8"); s.plate(ex - 9, ey - 3, 18, 5, "#ffc93c")
    ro = t * TAU * .25 * (0 if still else 1); s.blob(fx, fy, 16, 16, "#5d6272"); [s.limb(fx + C(q) * 13, fy + S(q) * 13, fx + C(q) * 21, fy + S(q) * 21, 3.4, .6, LT) for q in [z * .785 + ro for z in range(8)]]; s.blob(fx + 1, fy + 1, 7, 7, R if still else "#2b2836", .2); s.blob(fx - 5, fy - 6, 3, 2, W, .2)
    if k > .5: [s.line(fx + C(q) * 22, 146 + S(q) * 4, fx + C(q) * 30, 144 + S(q) * 12, "#ffe0a8", 2) for q in (3.3, 3.9, 5.4, 6.0)]
    hx = -3 * w + 4 * k
    s.plate(52, 18 + b, 60, 36, M); s.poly("#4d5263", (52, 18 + b), (60, 10 + b), (104, 10 + b), (112, 18 + b)); s.line(98, 24 + b, 104, 30 + b, "#4d5263", 2); s.limb(56, 18 + b, 106, 17 + b, 4, 4, "#c3cad8"); s.rect(56, 28 + b, 54, 13, INK); g = "#ffffff" if wind else "#ffd0d6"; s.rect(66, 31 + b, 42, 7, R); q = int(S(t * TAU) * 12); s.rect(84 + q, 32 + b, 12, 5, g); s.plate(58, 43 + b, 48, 8, "#4d5263"); [s.rect(62 + k * 6, 45 + b, 3, 4, INK) for k in range(7)]
    f2 = int(t * 4) % 2; s.plate(64, 7 + b, 34, 9, "#2b2836"); s.blob(73, 8 + b, 7, 6, "#3d7dff" if f2 else "#1c3a7a", .3 if f2 else -.3); s.blob(89, 8 + b, 7, 6, "#7a1424" if f2 else R, -.3 if f2 else .3)
    return lean(s, 6 * k - 6 * w, 142)
def Grinder(t, w, k):  # scrapyard compactor with a buzzsaw arm and a mouth
    wind = w > .3 or k > 0; s = big(); b = (1 + S(t * TAU * 2)) if not w else S(t * 60) * 1.4; run = t * (1 if not k else 3); O, M = "#ee8a26", "#8c94a8"; ot = tones(O)
    kk = k; s.plate(10, 112, 120, 38, "#2b2836"); s.rect(14, 118, 112, 26, "#1c1826")
    for k in range(14): x = 12 + (118 - (k * 9 + run * 36) % 118); s.plate(x, 111, 6, 5, "#6d7486"); s.plate(x, 146, 6, 5, "#5d6272")
    for x in (28, 54, 80, 108): s.blob(x, 131, 11, 11, "#5d6272"); s.blob(x, 131, 4, 4, LT); [s.line(x, 131, x + C(run * TAU / 3 + k * 2.09) * 9, 131 + S(run * TAU / 3 + k * 2.09) * 9, "#3a3f4e", 2) for k in range(3)]
    for y in range(48, 114): k = (y - 48) / 66; [s.dot(x, y + b, ((x - 60) / 56, -.35 + k * .7, .62), ot) for x in range(12, 108)]
    s.rect(12, 48 + b, 96, 2, ot[4]); [s.poly("#2a1c18", (14 + k * 16, 113 + b), (22 + k * 16, 113 + b), (30 + k * 16, 102 + b), (22 + k * 16, 102 + b)) for k in range(6)]; [s.rect(x, y + b, 3, 3, "#ffe0b0") for x in (16, 101) for y in (53, 96)]
    s.line(20, 60 + b, 26, 74 + b, ot[0], 2); s.line(92, 88 + b, 98, 98 + b, ot[0], 2); s.rect(30, 88 + b, 6, 9, "#a8541a")
    for x in (24, 38): s.plate(x, 2 + b, 9, 28, "#5d6272"); s.rect(x - 1, 2 + b, 11, 3, M); [s.blob(x + 4 - a * 5, 2 + b - a * 8, 2 + a * 4, 2 + a * 3, "#8a8794", .1) for a in ((t + .2) % 1, (t + .7) % 1)]; (s.poly("#ffb03b", (x, 2 + b), (x + 9, 2 + b), (x + 4, -9 + b)) if wind else None)
    s.plate(22, 22 + b, 58, 30, O); s.rect(22, 22 + b, 58, 3, "#ffd09a"); s.rect(34, 29 + b, 44, 15, INK); e = "#ffffff" if wind else "#ffe27a"
    s.poly(e, (40, 31 + b), (54, 35 + b), (54, 42 + b), (41, 42 + b)); s.poly(e, (75, 31 + b), (61, 35 + b), (61, 42 + b), (74, 42 + b)); s.rect(48, 36 + b, 4, 6, "#c41e1e"); s.rect(67, 36 + b, 4, 6, "#c41e1e"); s.limb(36, 27 + b, 55, 33 + b, 3, 2, ot[1]); s.limb(79, 27 + b, 60, 33 + b, 3, 2, ot[1])
    ch = (S(t * TAU) * .5 + .5) * 5 * (1 - w) * (1 - kk); o = 9 * w + ch + 2 * kk; s.rect(22, 62 + b, 66, 32 + o, INK); s.rect(26, 72 + b, 58, 12 + o, "#ff5a1c" if wind else "#5a1a10"); [s.poly("#e6ebf5", (23 + k * 11, 62 + b), (33 + k * 11, 62 + b), (28 + k * 11, 76 + b - o)) for k in range(6)]; [s.poly("#aab2c4", (23 + k * 11, 94 + o + b), (33 + k * 11, 94 + o + b), (28 + k * 11, 82 + b + o * 2)) for k in range(6)]; s.rect(20, 59 + b, 70, 3, "#5d6272")
    cx, cy = 126 - 10 * w + 7 * kk, 76 + b + S(t * TAU) * 3 * (1 - w) - 26 * w + 20 * kk; s.blob(98, 66 + b, 10, 10, "#5d6272"); s.limb(98, 66 + b, cx, cy, 8, 7, "#6d7486"); s.limb(96, 76 + b, cx - 8, cy + 6, 3, 3, "#c3cad8"); r = t * TAU / 14 * 2
    for k in range(14): a = r + k * TAU / 14; s.poly("#e6ebf5", (cx + C(a) * 23, cy + S(a) * 23), (cx + C(a + .1) * 33, cy + S(a + .1) * 33), (cx + C(a + .42) * 24, cy + S(a + .42) * 24))
    s.blob(cx, cy, 26, 26, "#c3cad8" if not wind else "#ffb0a0"); [s.px(cx + C(q / 20) * 19, cy + S(q / 20) * 19, "#8a92a5") for q in range(126)]; s.blob(cx, cy, 12, 12, M); [s.blob(cx + C(r + k * 1.57) * 17, cy + S(r + k * 1.57) * 17, 3, 3, "#4a4f62") for k in range(4)]; s.blob(cx, cy, 6, 6, "#ff3d55", .2)
    if wind: [s.line(cx + C(q) * 34, cy + S(q) * 34, cx + C(q + .5) * 34, cy + S(q + .5) * 34, "#ffd0b0", 2) for q in (t * 9, t * 9 + 2.1, t * 9 + 4.2)]
    [s.poly("#c3cad8", (24 + z * 12, 100 + b + o * .4 - (t * 2 + z * .4) % 1 * 0), (29 + z * 12, 98 + b + o * .4), (31 + z * 12, 103 + b + o * .4), (26 + z * 12, 104 + b + o * .4)) for z in range(0)]
    return lean(s, 7 * kk - 6 * w, 150)
def Motherboard(t, w, kk):  # an old monitor that learned to float
    wind = w > .3 or kk > 0; s = big(); b = S(t * TAU) * 3 - 3 * w; G, T = "#1f8a5e", "#4dffb0" if not wind else "#ff5a6e"
    for k in range(6):  # cables with plugs
        c = ("#ff5a6e", "#ffc93c", "#5fa8ff", "#b78bff", "#ff8a1f", "#4dffb0")[k]; p = (44 + k * 14, 108 + b)
        for j in range(1, 8): q = (44 + k * 14 + (k - 2.5) * j * (.9 + 1.1 * kk - .5 * w) + S(t * TAU + j * .7 + k) * 4, 108 + b + j * (5 - 1.6 * w - 1.2 * kk)); s.limb(*p, *q, 2.2, 2.2, c); p = q
        s.plate(p[0] - 3, p[1], 7, 6, "#c3cad8"); s.rect(p[0] - 2, p[1] + 6, 1, 3, LT); s.rect(p[0] + 2, p[1] + 6, 1, 3, LT)
    for d in (-1, 1):  # circuit wings
        x = 80 + d * 60; fl = S(t * TAU + .6) * 7 - 14 * w + 12 * kk; s.poly("#0f4a34", (80 + d * 40, 46 + b), (80 + d * 76, 38 + b + fl), (80 + d * 78, 92 + b + fl), (80 + d * 40, 98 + b)); s.poly(G, (80 + d * 40, 48 + b), (80 + d * 74, 40 + b + fl), (80 + d * 74, 86 + b + fl), (80 + d * 40, 94 + b))
        for k in range(5): y = 54 + k * 8 + b; s.line(80 + d * 42, y, 80 + d * (54 + k * 3), y + fl * .5, T if (k + int(t * 8)) % 3 else W); s.rect(80 + d * (54 + k * 3) - 1, y - 1 + fl * .5, 3, 3, "#ffc93c")
        s.plate(80 + d * 62 - 7, 52 + b + fl * .8, 14, 11, "#1c1a2c"); [s.rect(80 + d * 62 - 6 + k * 4, 50 + b + fl * .8, 2, 2, "#ffc93c") for k in range(4)]; s.plate(80 + d * 62 - 5, 70 + b + fl * .8, 9, 9, "#5fa8ff")
    for x, d in ((60, -1), (100, 1)): s.limb(x, 16 + b, x + d * 13, 2 + b, 2, 1.4, "#8a92a5"); s.blob(x + d * 13, 1 + b, 4, 4, T, .3); (spark(s, x + d * 13, 1 + b, t + d, T, 7, 9) if wind else None)
    s.plate(32, 14 + b, 96, 84, "#cfc6ac"); s.rect(33, 15 + b, 94, 3, "#fbf4e0"); s.rect(33, 92 + b, 94, 5, "#a39a80"); s.plate(40, 22 + b, 80, 60, "#5a5446"); s.rect(43, 25 + b, 74, 54, "#0a2c22" if not wind else "#3a0a14")
    [s.rect(43, 25 + b + y, 74, 1, "#061c16" if not wind else "#28060e") for y in range(0, 54, 3)]; ey = 17 - 8 * w + 5 * kk - (12 if 0 < t < .2 and not wind else 0); s.blob(80, 53 + b, 27, ey, T, .2); s.blob(80, 53 + b, 24, max(2, ey - 3), "#eafff5", .4); lx = S(t * TAU) * 6 if not wind else 0; s.blob(80 + lx, 53 + b, 11, min(11, max(2, ey - 3)), "#12a06e" if not wind else "#d01c34", .2); s.blob(80 + lx, 53 + b, 5 - 2 * w, min(7, max(2, ey - 5)), INK, -1); s.blob(76 + lx, 48 + b, 2.6, 2.6, W, .6)
    s.limb(50, 32 + b, 76, 41 + b, 3, 2.4, T, .2); s.limb(110, 32 + b, 84, 41 + b, 3, 2.4, T, .2); [s.rect(46 + k * 7, 72 + b - (k * 5 + int(t * 16)) % 9, 5, (k * 5 + int(t * 16)) % 9 + 2, T) for k in range(3)]; s.line(46, 28 + b, 62, 28 + b, "#d8fff0"); s.line(46, 29 + b, 50, 29 + b, "#d8fff0")
    if w: [s.rect(43 + (z * 23) % 40, 27 + b + (z * 11 + int(t * 9) * 7) % 48, 34, 3, ("#ff5a6e", "#ffd0d6", "#5a0f1c")[z % 3]) for z in range(5)]
    if kk: [s.line(80 + C(z) * 14, 53 + b + S(z) * 9, 80 + C(z) * 35, 53 + b + S(z) * 25, "#ffd0d6", 2) for z in [y * TAU / 10 for y in range(10)]]; s.grid(58, 30 + b, ["X"], {"X": W})
    s.poly("#e8f0f4", (100, 26 + b), (108, 26 + b), (104, 34 + b), (110, 40 + b), (102, 36 + b)) if wind else None
    s.rect(46, 86 + b, 26, 3, "#7a725c"); s.blob(104, 88 + b, 3, 3, "#ff3d55", .3); s.blob(114, 88 + b, 3, 3, "#4dffb0", .3); s.plate(52, 98 + b, 56, 11, "#a39a80"); [s.rect(57 + k * 6, 101 + b, 3, 6, "#4d483c") for k in range(8)]
    s.poly("#f4e08a", (86, 84 + b), (98, 83 + b), (99, 92 + b), (87, 93 + b)); s.line(88, 87 + b, 96, 86 + b, "#8a7a3a"); s.line(88, 89 + b, 94, 89 + b, "#8a7a3a")  # sticky note
    return s
def RatKing(t, w, kk):  # crowned, enormous, wrapped in pipework
    wind = w > .3 or kk > 0; still = w or kk; s = big(); b = (abs(S(t * TAU)) * 3 if not still else -3 * w + 4 * kk); F = "#7d6a78"
    for j in range(3):  # a knot of tails
        p = (34, 118 + b)
        for k in range(1, 14): q = (34 - k * 2.6 + S(k * .6 + j) * 3, 118 + b + S(t * TAU + k * .5 + j * 2) * 7 - k * (j - 1) * 2.4); s.limb(*p, *q, 4 - k * .24, 3.8 - k * .24, ("#d88a96", "#b86a7a", "#f0a8b0")[j]); p = q
    for ph, x, c, pk in ((.5, 54, "#4e4250", "#a8606c"), (0, 80, F, "#d88a96")):
        d, up = foot(t, ph, 9, 8) if not still else (0, 0); s.limb(x, 124 + b, x + d, 140 - up, 12, 8, c); s.limb(x - 6 + d, 146 - up, x + 17 + d, 147 - up, 5, 4, pk); [s.limb(x + 15 + d, 144 + z * 2 - up, x + 23 + d, 146 + z * 2 - up, 1.8, .6, LT) for z in range(3)]
    s.blob(68, 100 + b, 40, 42, F); s.blob(80, 106 + b, 25, 31, "#b8a6ac"); [s.line(66 + k * 4, 90 + b + k * 9, 92 + k, 88 + b + k * 9, "#9a8890", 2) for k in range(5)]
    for (x0, y0, x1, y1) in ((30, 84, 106, 72), (34, 118, 104, 126)): s.limb(x0, y0 + b, x1, y1 + b, 6, 6, "#5f8a5a"); [s.plate(x0 + (x1 - x0) * k - 4, y0 + (y1 - y0) * k - 8 + b, 8, 16, "#8ab07a") for k in (.05, .5, .95)]
    s.blob(70, 118 + b, 10, 10, "#e8862a"); s.blob(70, 118 + b, 6.6, 6.6, "#3a2c3a", -1); [s.limb(70, 118 + b, 70 + C(a) * 8, 118 + b + S(a) * 8, 1.6, 1.6, "#ffb04a") for a in (.3, 1.56, 2.8, 4.1, 5.3)]; s.blob(70, 118 + b, 2.6, 2.6, "#ffe0a0")
    s.blob(92, 54 + b, 31, 27, F); s.blob(68, 32 + b, 14, 16, F); s.blob(68, 33 + b, 9, 11, "#d88a96"); s.blob(104, 26 + b, 12, 14, "#6a5866"); s.blob(105, 28 + b, 7, 9, "#b86a7a"); s.limb(104, 60 + b, 130, 66 + b, 15, 8, "#9a8890"); s.blob(138, 63 + b, 6, 5, "#ff8a9a"); s.px(136, 61 + b, W)
    m = 4 + S(t * TAU * 2) * 2 + 9 * max(w, kk); s.poly("#3a1420", (100, 72 + b), (134, 71 + b), (128, 74 + m + b), (104, 77 + m + b)); s.poly("#fff6d0", (118, 71 + b), (131, 71 + b), (129, 84 + b), (120, 84 + b)); s.line(124, 72 + b, 124, 83 + b, "#c8b890"); [s.line(116, 66 + k * 4 + b, 146, 60 + k * 9 + b, "#d8d0d8") for k in range(3)]
    for x, r in ((94, 9), (114, 8)): s.blob(x, 49 + b, r, r, "#ffe27a" if not wind else "#ff5a4a", .4); s.blob(x + 3, 50 + b, 3.4, 5, INK, -1); s.px(x + 1, 46 + b, W)
    s.line(82, 36 + b, 102, 44 + b, "#3a2c3a", 4); s.line(126, 36 + b, 108, 44 + b, "#3a2c3a", 4)
    G = "#ffc93c"; y = 12 + b; s.poly(tones(G)[1], (72, y + 18), (70, y - 6), (80, y + 5), (90, y - 10), (100, y + 4), (112, y - 7), (112, y + 16)); s.poly(G, (74, y + 17), (73, y), (81, y + 8), (90, y - 5), (99, y + 7), (109, y - 2), (110, y + 15)); s.rect(72, y + 13, 41, 6, "#ffe9a0"); s.rect(72, y + 18, 41, 2, "#a8700f"); [s.blob(x, y + 15, 3, 3, c, .2) for x, c in ((80, "#ff3d55"), (92, "#4dffb0"), (104, "#5fa8ff"))]
    # royal plunger: swung back over the shoulder, then down on whoever is in front
    an = -.1 + S(t * TAU) * .06 - .75 * w + 1.15 * kk; hx, hy = 125 - 12 * w - 11 * kk, 100 + b - 30 * w + 4 * kk; s.limb(98, 92 + b, (98 + hx) / 2 + 3, (92 + b + hy) / 2 + 6, 9, 8, F); s.limb((98 + hx) / 2 + 3, (92 + b + hy) / 2 + 6, hx, hy, 8, 7, F)
    ux, uy = S(an), -C(an); s.limb(hx - ux * 24, hy - uy * 24, hx + ux * 28, hy + uy * 28, 3, 3, "#a86a3a"); s.blob(hx, hy, 7, 7, "#d88a96"); [s.limb(hx - 4 + z * 3, hy - 3, hx - 3 + z * 3, hy + 4, 1.6, 1.6, "#f0a8b0") for z in range(3)]
    cx, cy = hx + ux * 33, hy + uy * 33; vx, vy = -uy, ux
    for z in range(14): q = z / 13; rr = 6 + 9 * (1 - q) ** .5; s.limb(cx - vx * rr + ux * q * 12, cy - vy * rr + uy * q * 12, cx + vx * rr + ux * q * 12, cy + vy * rr + uy * q * 12, 1.2, 1.2, ("#a02a20", "#e04a3a", "#ff8a6a")[0 if q < .2 else 1 if q < .75 else 2])
    if kk > .5: [s.line(cx + C(q) * 16, cy + S(q) * 12, cx + C(q) * 25, cy + S(q) * 19, "#ffe0a8", 2) for q in (5.2, 5.9, .4, 1.1)]
    return lean(s, 8 * kk - 7 * w, 146)
def LadyLuck(t, w, kk):  # slot machine with a grudge. Her reels are left blank: World.luau puts eyes or numbers in them
    wind = w > .3; still = w or kk; b = 0; s = big(); R = "#c41e4a"; G = "#ffc93c"
    for ph, x, c in ((.5, 56, "#7a1030"), (0, 92, R)):
        d, up = foot(t, ph, 8, 7) if not still else (0, 0); s.limb(x, 124, x + d * .7 + 3, 134 - up * .5, 6.4, 5.6, "#f4d0c0" if c == R else "#c09a90"); s.limb(x + d * .7 + 3, 134 - up * .5, x + d, 141 - up, 5, 4.4, "#f4d0c0" if c == R else "#c09a90"); s.poly(c, (x + d - 6, 137 - up), (x + d + 6, 138 - up), (x + d + 17, 150 - up), (x + d - 6, 150 - up)); s.limb(x + d - 5, 142 - up, x + d - 6, 150 - up, 1.6, 1.2, INK); s.blob(x + d + 4, 142 - up, 2.4, 2.4, G, .3)
    s.poly(tones(R)[0], (26, 40 + b), (122, 40 + b), (128, 130 + b), (20, 130 + b)); s.plate(26, 38 + b, 94, 90, R); s.rect(29, 41 + b, 88, 3, "#ff8aa0"); s.plate(20, 118 + b, 108, 12, G); s.plate(32, 104 + b, 84, 12, "#5a0c24"); [s.blob(38 + k * 9, 110 + b, 3, 3, G, .2) for k in range(9)]
    s.plate(32, 62 + b, 82, 38, G); s.rect(36, 66 + b, 74, 30, INK)
    for k in range(3):  # reels: her eyes and mouth
        x = 38 + k * 24.5; s.rect(x, 67 + b, 22, 28, "#fffaf0"); s.rect(x, 67 + b, 22, 4, "#c8bfae"); s.rect(x, 91 + b, 22, 4, "#c8bfae")
    s.poly("#8a1034", (56, 113 + b), (92, 113 + b), (84, 125 + b + 8 * max(w, kk)), (64, 125 + b + 8 * max(w, kk))); s.line(56, 113 + b, 74, 116 + b, "#ff5a7a", 3); s.line(74, 116 + b, 92, 113 + b, "#ff5a7a", 3); s.rect(62, 117 + b, 24, 3, W)
    s.blob(73, 26 + b, 48, 20, "#ffe08a", -.05, lambda x, y: y < 40 + b); [s.blob(28 + k * 15, 30 + b - S(k / 6 * math.pi) * 14 + S(t * TAU + k) * 2, 9, 9, "#ffd05a", .05) for k in range(7)]; s.limb(40, 22 + b, 60, 12 + b, 3, 2, "#fff6d0", .3)  # hair
    s.plate(34, 34 + b, 78, 16, "#2a1030"); [s.blob(39 + k * 8, 37 + b + (k % 2) * 9, 2.4, 2.4, "#ffe27a" if (k + int(t * 8)) % 2 else "#8a6a1a", .3) for k in range(10)]; s.grid(56, 39 + b, ["X...X.X.XX.X.X", "X...X.X.X..XX.", "X...X.X.X..XX.", "XXX.XXX.XX.X.X"], {"X": "#ff5ad0"})
    for sd in (22, 124): s.limb(sd, 34, sd + S(t * TAU + sd) * 3, 58, 7, 3, "#ffd05a"); s.blob(sd + S(t * TAU + sd) * 3, 62, 4, 4, "#ffe9a0", .1)  # curls
    [s.poly("#ff8ad0" if z % 2 else "#c0246a", (118, 122), (124 + z * 7, 108 - z * 3 + S(t * TAU) * 2), (131 + z * 6, 116 - z * 2 + S(t * TAU) * 2)) for z in range(3)]  # boa
    ly = 60 + 34 * w - 4 * kk; s.limb(120, 96, 134, 92, 5, 4, MET); s.limb(134, 92, 138, ly, 3, 3, LT); s.blob(138, ly - 5, 8, 8, "#ff2a4a", .15); s.blob(135, ly - 8, 2.4, 2.4, W, .4)
    hy = 93 - 26 * w + 6 * kk + S(t * TAU) * 2 * (0 if still else 1); hx = 9 + 5 * w - 7 * kk; s.limb(26, 82, (26 + hx) / 2, (82 + hy) / 2 + 6, 5.4, 4.6, "#f4d0c0"); s.limb((26 + hx) / 2, (82 + hy) / 2 + 6, hx, hy, 4.6, 4, "#f4d0c0"); s.blob(hx, hy, 5, 5, "#f4d0c0"); s.blob(hx + 3, hy + 2, 2, 2, G, .3)
    if kk < .5: [s.poly(c, (hx - 8 + q * 4 - w * (2 - q) * 3, hy - 15 + q), (hx + q * 4 - w * (2 - q) * 3, hy - 17 + q), (hx + 1 + q * 4, hy - 3), (hx - 6 + q * 4, hy - 2)) for q, c in enumerate(("#fffaf0", "#e8dfd0", "#fffaf0"))]; s.rect(hx + 1, hy - 11, 3, 3, "#e0244a")
    if kk: [s.blob(44 + (z * 37) % 60 * 1.1, 131 + (z * 13) % 14 * (1.3 - kk), 3.6, 3, G, .1) for z in range(9)]
    return s
def petal(s, cx, cy, a, r0, ln, wd, c, curl=0.):  # one rose petal: narrow at the base, wide and notched at the tip, a crease down the middle
    base, tip, vein = mix(c, "#3a0420", .62), mix(c, "#ffe0ee", .42), mix(c, "#5a0830", .4); ca, sa = C(a), S(a); L = r0 + ln + 3
    for y in range(int(-L), int(L) + 1):
        for x in range(int(-L), int(L) + 1):
            u, v = (x * ca + y * sa - r0) / ln, -x * sa + y * ca
            if not 0 <= u <= 1: continue
            v += curl * u * u * wd; h = wd * (.34 + 1.25 * u - .28 * u * u) * (1 if u < .58 else max(0, 1 - ((u - .58) / .42) ** 2) ** .5); q = abs(v) / h if h > .6 else 2
            if q > 1 or (u > .97 - .11 * max(0, 1 - abs(v) / 3.4)): continue  # the notch at the tip
            lit = .02 + u * .58 + (.05 if -v * ca > 0 else -.04) - q ** 2 * .1 - sa * .13
            s.px(cx + x, cy + y, "#4a0a2a" if (1 - q) * h < 1.3 else vein if abs(v) < .8 and u < .72 else base if lit < .14 else mix(c, base, .45) if lit < .3 else c if lit < .47 else mix(c, tip, .5) if lit < .6 else tip)
def MotherThorn(t, w, kk):  # a rose that eats people
    wind = w > .3 or kk > 0; s = big(); sw = S(t * TAU) * 3 - 4 * w + 6 * kk; G = "#2f8f45"
    for k, (x0, d) in enumerate(((60, -1), (72, -1), (92, 1), (104, 1), (82, 0))):  # roots
        p = (x0, 124)
        for j in range(1, 9): q = (x0 + d * j * (5 + k % 2 * 2) + S(t * TAU + j + k) * 2, 124 + j * 3 + S(j + k) * 2); s.limb(*p, *q, 6 - j * .55, 5.6 - j * .55, G if k % 2 else "#24703a"); p = q
    for d in (-1, 1):  # vine arms with snapping heads
        p = (82, 104)
        for j in range(1, 11): a = j / 10; q = (82 + d * (a * (56 - 14 * w + 2 * kk) + S(t * TAU + j * .5) * 3), 104 - S(a * 2.6) * 34 - 26 * a * w + 14 * a * kk + a * 16); s.limb(*p, *q, 5.4 - a * 2, 5.2 - a * 2, G); (s.poly("#d8f08a", (q[0], q[1] - 3), (q[0] + d * 3, q[1] - 10), (q[0] + 3, q[1] - 2)) if j % 3 == 0 else None); p = q
        o = 4 + 2 * S(t * TAU * 2) + 6 * w; s.blob(p[0] + d * 5, p[1] - o * .5, 11, 7, "#4fc05a", .05, lambda X, Y, y=p[1]: Y < y); s.blob(p[0] + d * 5, p[1] + o * .5 + 1, 10, 6, "#c02a50", 0, lambda X, Y, y=p[1]: Y > y + 1); [s.poly("#fff6d0", (p[0] + d * 5 - 8 + k * 5, p[1] - 1), (p[0] + d * 5 - 5 + k * 5, p[1] - 1), (p[0] + d * 5 - 6.5 + k * 5, p[1] + 4)) for k in range(4)]
    s.limb(82, 132, 80 + sw, 84, 13, 10, G); [s.poly("#d8f08a", (x + sw * .5, y), (x + d * 9 + sw * .5, y - 5), (x + sw * .5, y + 5)) for x, y, d in ((70, 118, -1), (94, 110, 1), (71, 100, -1), (92, 94, 1))]
    cx, cy = 80 + sw, 54 + 7 * w + 5 * kk
    op = 1 + .05 * S(t * TAU) - .3 * w + .13 * kk
    for q in range(5): an = q / 5 * TAU + .3; s.poly("#24703a", (cx + C(an) * 30, cy + S(an) * 28), (cx + C(an + .16) * 50 * op, cy + S(an + .16) * 46 * op), (cx + C(an + .34) * 30, cy + S(an + .34) * 28))  # green behind the bloom
    for n, r0, ln, wd, col, off in ((6, 10, 47, 21, "#b01c58", .26), (6, 8, 37, 17, "#d62e74", .78), (5, 6, 28, 14, "#f55c98", .3)):
        for q in list(range(0, n, 2)) + list(range(1, n, 2)): petal(s, cx, cy, q / n * TAU + off + S(t * TAU + q) * .035 - .4 * w, r0, ln * op, wd, col, .22 * S(t * TAU + q * 1.7) + .3 * w)
    s.blob(cx, cy, 22, 20, "#5a1030"); o = (1.5 * S(t * TAU * 2) if not wind else 0) - 1 + 5 * max(w, kk); s.blob(cx + 2, cy + 6, 17 + o * .4, 11 + o, "#2a0414", -.5)
    for k in range(9): a = math.pi * (.08 + k * .105); s.poly("#fff6d0", (cx + 2 + C(a) * (17 + o * .4) - 3, cy + 6 - S(a) * (11 + o)), (cx + 2 + C(a) * (17 + o * .4) + 3, cy + 6 - S(a) * (11 + o)), (cx + 2 + C(a) * 9, cy + 6 - S(a) * 3)); s.poly("#e8d8a8", (cx + 2 + C(a) * (17 + o * .4) - 3, cy + 6 + S(a) * (11 + o)), (cx + 2 + C(a) * (17 + o * .4) + 3, cy + 6 + S(a) * (11 + o)), (cx + 2 + C(a) * 9, cy + 6 + S(a) * 4))
    for x, y, r in ((-14, -12, 5), (-2, -17, 6), (11, -14, 5), (19, -6, 3.6)): s.blob(cx + x, cy + y, r, r, "#d8ff5a" if not wind else "#ff4a4a", .35); s.blob(cx + x + 1, cy + y, r * .35, r * .7, INK, -1)
    s.limb(cx + 6, cy + 12, cx + 12 + (8 if wind else 0), cy + 22 + (6 if wind else 0), 5, 3, "#ff5a7a")
    return s
def Stowaway(t, w, kk):  # a brain that grew until the helmet cracked
    wind = w > .3 or kk > 0; s = big(); b = S(t * TAU) * 4 - 4 * w; pu = 1 + .045 * S(t * TAU * 2) + .08 * w; V = "#c05ae8"
    for k in range(7):  # tentacles
        p = (52 + k * 9.5, 100 + b); long = 11
        for j in range(1, long): q = (52 + k * 9.5 + (k - 3) * j * (1.7 - .8 * w + .6 * kk) + S(t * TAU + j * .55 + k * 1.3) * 5, 100 + b + j * (4.6 - (2.2 if k % 2 else .8) * w - .5 * kk) - (j * j * .34 * (w + .6 * kk) if k in (0, 6) else 0)); s.limb(*p, *q, 7 - j * .58, 6.6 - j * .58, (V, "#8a3ac0", "#e07af0")[k % 3]); (s.blob(q[0], q[1] + 1, 1.6, 1.6, "#ffc0f0", .3) if j % 2 and k % 2 == 0 else None); p = q
    s.blob(80, 56 + b, 54, 48, "#1c2850", -.25)
    for k, (x, y, rx, ry) in enumerate(((56, 46, 21, 19), (80, 36, 22, 18), (104, 46, 21, 19), (66, 62, 20, 15), (94, 62, 20, 15), (80, 52, 18, 16))): s.blob(80 + (x - 80) * pu, 52 + (y - 52) * pu + b, rx * pu, ry * pu, "#ff8ab8" if k % 2 else "#ff9ec4", .02 + .2 * kk)  # brain folds
    for x0, y0, x1, y1 in ((80, 20, 80, 56), (60, 34, 48, 46), (62, 46, 70, 34), (100, 34, 112, 46), (98, 46, 90, 34), (56, 58, 66, 52), (104, 58, 94, 52), (74, 44, 68, 54), (86, 44, 92, 54)): s.line(x0, y0 + b, x1, y1 + b, "#c0406a", 2)
    s.blob(80, 74 + b, 25, 17, V); eye_c = "#ff3d55" if wind else "#5affc8"
    for x, r in ((70, 8), (92, 8), (81, 5)): y = 74 if x != 81 else 62; s.blob(x, y + b, r, r * .9, "#101428", -.6); bl = .15 if 0 < t < .2 and not wind else 1; s.blob(x + 1, y + b, r * .72, r * .62 * bl, eye_c, .3); lk = S(t * TAU) * 1.4; s.blob(x + 1.5 + lk, y + b, r * .25, max(.6, r * .5 * bl), INK, -1); s.px(x - 1, y - 3 + b, W)
    s.poly("#2a0a38", (72, 84 + b), (92, 84 + b), (88, 89 + b + 5 * max(w, kk)), (76, 89 + b + 5 * max(w, kk))); [s.poly(W, (73 + k * 5, 84 + b), (76 + k * 5, 84 + b), (74.5 + k * 5, 87 + b)) for k in range(4)]
    for a in range(0, 360, 1): r = math.radians(a); [s.px(80 + C(r) * (54 - w), 56 + b + S(r) * (48 - w), "#a8c8f0" if w else "#e8f4ff") for w in range(2)]  # the glass
    for a in range(196, 262, 1): r = math.radians(a); [s.px(80 + C(r) * (47 - w), 56 + b + S(r) * (41 - w), W) for w in range(3)]
    for pts in (((118, 24), (108, 34), (114, 42), (102, 52)), ((108, 34), (98, 30)), ((114, 42), (124, 48))): [s.line(*pts[i], *pts[i + 1], W) for i in range(len(pts) - 1)]
    s.plate(34, 96 + b, 92, 13, "#d8deec"); s.plate(30, 105 + b, 100, 7, "#8c94a8"); [s.rect(42 + k * 11, 100 + b, 6, 4, ("#ff3d55", "#ffc93c", "#5affc8")[(k + int(t * 4)) % 3]) for k in range(8)]
    if wind: [s.line(80, 20 + b, 80 + C(a) * 34, 14 + b + S(a) * 12, "#5affc8", 2) for a in (t * 20, t * 20 + 2, t * 20 + 4)]
    if kk: [s.line(80 + C(z) * 57, 56 + b + S(z) * 51, 80 + C(z) * (60 + 8 * kk), 56 + b + S(z) * (54 + 8 * kk), "#5affc8", 2) for z in [y * TAU / 14 for y in range(14)]]
    [s.blob(48 + (z * 29) % 64, 90 + b - (t + z * .27) % 1 * 60, 1.6, 1.6, "#a8c8f0", .3) for z in range(4)]
    return s

WC, WP = "#c98a5a", "#7a4630"
def maw(s, x, y, a, r, op, t):  # the worm's mouth: four hooked jaws around rings of teeth. a = where it points
    ux, uy = C(a), S(a); sq = .62; pt = lambda q, m, f=0: (x + ux * f + (-uy * C(q) + ux * S(q) * .3) * r * m, y + uy * f + (ux * C(q) + uy * S(q) * .3) * r * m if abs(uy) > .8 else y + uy * f + S(q) * r * m * .95)
    pt = lambda q, m, f=0: (x + ux * f + C(q) * r * m * (1 - .32 * abs(ux)), y + uy * f + S(q) * r * m * (1 - .32 * abs(uy)))
    for q in (.785, 2.356, 3.927, 5.498):  # jaws
        o = .95 + .75 * op; b0, b1, tip, mid = pt(q - .62, .92), pt(q + .62, .92), pt(q, o + .62, 9 + 7 * (1 - op)), pt(q, o, 5); s.poly(tones(WC)[1], b0, mid, tip, b1); s.poly(tones(WC)[3 if S(q) < 0 else 2], b0, mid, tip); s.limb(*mid, *tip, 2.6, .8, "#fff0d0"); s.line(*b0, *tip, INK)
    for m, c in ((1, WP), (.9, "#e07a6a"), (.76, "#8a2430"), (.5, "#4a0c1c"), (.26, "#ff9a3d")):
        n = [pt(z * TAU / 28, m) for z in range(28)]; s.poly(c, *n)
    for ring, (m, n, ln) in enumerate(((.86, 14, .3), (.6, 10, .24))):
        for z in range(n): q = z / n * TAU + ring * .3 + t * .6 * (1 if ring else -1); s.poly("#fff6d0" if ring == 0 else "#e8d0a0", pt(q - .11, m), pt(q + .11, m), pt(q, m - ln * (1.15 - .4 * op)))
def ringseg(s, x, y, r, c, a):  # one armored ring of the body, a = direction the body runs
    s.blob(x, y, r, r, c); px, py = -S(a), C(a)
    for z in (-1, 1): s.line(x + px * r * .9 * z, y + py * r * .9 * z, x + px * r * .3 * z + C(a) * r * .5, y + py * r * .3 * z + S(a) * r * .5, WP, 2)
def SandWorm(t, w, k):  # it only shows you the part with teeth
    s = big(); sw = S(t * TAU)
    s.blob(66, 142, 60, 10, "#8a6236"); s.blob(66, 139, 50, 9, "#b88a50"); [s.blob(20 + z * 11, 141 + (z * 7) % 5 + S(t * TAU + z) * .8, 8, 4.5, ("#d8aa68", "#a87c46")[z % 2]) for z in range(9)]
    P0, P1, P2, P3 = (62, 138), (30 - 8 * w + 14 * k + sw * 2, 92), (48 - 20 * w + 22 * k + sw * 4, 18 - 6 * w + 24 * k), (100 - 26 * w + 12 * k + sw * 5, 50 - 8 * w + 42 * k + C(t * TAU) * 3)
    bz = lambda u: tuple((1 - u) ** 3 * P0[z] + 3 * u * (1 - u) ** 2 * P1[z] + 3 * u * u * (1 - u) * P2[z] + u ** 3 * P3[z] for z in (0, 1))
    N = 15
    for z in range(N):
        u = z / (N - 1); x, y = bz(u); x2, y2 = bz(min(1, u + .02)); a = math.atan2(y2 - y, x2 - x + 1e-6); r = 30 - 8 * u + 1.6 * S(t * TAU * 2 - z * .9) + (3 if w and z == int((t * 3 % 1) * N) else 0)
        if z % 2 == 0: bx, by = x + S(a) * r * .8, y - C(a) * r * .8; s.poly("#fff0d0", (bx - C(a) * 5, by - S(a) * 5), (bx + C(a) * 5, by + S(a) * 5), (bx + S(a) * 12 - C(a) * 6, by - C(a) * 12 - S(a) * 6)); s.line(bx - C(a) * 5, by - S(a) * 5, bx + S(a) * 12 - C(a) * 6, by - C(a) * 12 - S(a) * 6, "#c8a878")
        ringseg(s, x, y, r, WC if z % 2 else "#b87848", a)
        if z == 5: s.im.paste((0, 0, 0, 0), (0, 144 + s.pad, s.w, s.h)); s.p = s.im.load()
        bl = (x - S(a) * r * .55, y + C(a) * r * .55); s.blob(*bl, r * .32, r * .3, "#f0c890", .05); s.px(*bl, WP)
        if z in (4, 8, 11): s.blob(x + S(a) * r * .2, y - C(a) * r * .2, 3, 3, "#ffb84a", .4)
    hx, hy = bz(1); a = .3 - .75 * w + .75 * k; op = .3 + .2 * S(t * TAU) + .35 * w + .6 * k; s.blob(hx, hy, 29, 28, WC); s.limb(hx - 18, hy - 17, hx - 2, hy - 23, 4, 3, "#ffd8a0", .1)
    for z, (ex, ey) in enumerate(((-14, -14), (-4, -20), (-19, -4))): s.blob(hx + ex, hy + ey, 4 - z * .5, 4 - z * .5, INK, -.5); s.blob(hx + ex + 1, hy + ey, 2.6 - z * .3, 2.6 - z * .3, "#ff3a2a" if w or k else "#ffc93c", .4)
    maw(s, hx + C(a) * 15, hy + S(a) * 15, a, 28, op, t)
    if w: [s.line(hx + C(a) * 15 + C(z) * 34, hy + S(a) * 15 + S(z) * 34, hx + C(a) * 15 + C(z) * 27, hy + S(a) * 15 + S(z) * 27, "#ffe9c0") for z in [y * TAU / 7 + t * 4 for y in range(7)]]
    for z in range(11): q = (t + z * .37) % 1; X = 22 + z * 9; h = (14 + 16 * k) * (1 - (2 * q - 1) ** 2) * (.5 + (z * 5 % 7) / 9); s.rect(X + (z % 3 - 1) * q * 8, 138 - h, 3 if z % 2 else 2, 3 if z % 2 else 2, ("#ffe0a0", "#d8aa68")[z % 2])
    s.blob(64, 146, 50, 6, "#d8aa68"); [s.blob(24 + z * 13, 147 - (z % 2) * 2, 9, 4.4, "#e8c080" if z % 2 else "#c89858") for z in range(7)]
    return s
def worm_dive(t):  # breaching: out of the sand on the left, back in on the right, jaws first
    s = big(); N = 13
    for z in range(N):
        u = z / (N - 1); th = math.pi * (1.02 - 1.0 * u); x, y = 78 + C(th) * 52, 138 - S(th) * 84; a = math.atan2(-C(th) * -84, -S(th) * -52); r = 22 + 3 * S(u * 3.1) + S(t * TAU + z) * 1.2; q = (z + int(t * 4)) % 2
        nx, ny = C(th), -S(th); s.poly("#fff0d0", (x + nx * r * .8 - 5, y + ny * r * .8), (x + nx * r * .8 + 5, y + ny * r * .8), (x + nx * (r + 11) - 5, y + ny * (r + 11))) if q else None
        s.blob(x, y, r, r, WC if q else "#b87848"); s.blob(x - nx * r * .6, y - ny * r * .6, r * .3, r * .3, "#f0c890", .05)
        s.line(x + nx * r * .9, y + ny * r * .9, x - nx * r * .4, y - ny * r * .4, WP, 2)
    maw(s, 130, 118, 1.3, 20, .8, t); s.im.paste((0, 0, 0, 0), (0, 145 + s.pad, s.w, s.h)); s.p = s.im.load()
    for cx in (28, 130): s.blob(cx, 147, 30, 6, "#b88a50"); [s.blob(cx - 22 + z * 9, 146 - (z % 2) * 2, 7, 4, ("#e8c080", "#c89858")[z % 2]) for z in range(6)]; [s.rect(cx + C(z * 1.1) * (10 + 26 * ((t + z * .3) % 1)), 142 - 34 * S(((t + z * .3) % 1) * 3.14) * (.5 + z % 3 * .25), 3, 3, "#ffe0a0") for z in range(9)]
    return s
def worm_mound(t):  # something big moving just under the floor
    s = Fine(96, 48, 6); s.blob(48, 38, 44, 8, "#8a6236"); s.blob(46, 32, 34, 13, "#b88a50", 0, lambda x, y: y < 38); s.blob(52, 28, 22, 11, "#d8aa68", 0, lambda x, y: y < 36)
    [s.poly("#fff0d0", (36 + z * 12, 22 - (z == 1) * 3), (44 + z * 12, 22 - (z == 1) * 3), (36 + z * 12, 10 - (z == 1) * 4 + S(t * TAU + z) * 2)) for z in range(3)]
    [s.blob(10 + z * 10, 39 + S(t * TAU * 2 + z * 2) * 1.6, 6, 3.4, ("#e8c080", "#a87c46")[z % 2]) for z in range(8)]; [s.line(24 + z * 14, 30, 30 + z * 14, 36, "#8a6236", 2) for z in range(4)]
    [s.rect(8 + (z * 17 + t * 40) % 80, 24 - 14 * S((t + z * .23) % 1 * 3.14), 3, 3, "#ffe0a0") for z in range(7)]
    return s



# ---------------------------------------------------------------- the training floor
def Dummy(t, w, k):  # a sack on a stick that volunteered: painted target, button eyes, a smile somebody else stitched
    s = small(); a = S(t * TAU) * 1.2 - 5 * k; H, D, R = "#d8ac68", "#a87838", "#d8344a"; at = lambda y: 32 + a * (56 - y) / 34
    s.plate(18, 54, 28, 5, "#6a5a4a"); [s.rect(x, 55, 2, 2, "#c8b8a0") for x in (21, 41)]; s.limb(32, 55, at(40), 40, 2.6, 2.2, "#8a5a30")
    for d in (-1, 1):  # arms: a broomstick with straw for hands
        x, y = at(30) + d * 19, 27 + a * d * .6 + 3 * k; s.limb(at(31), 31, x, y, 2, 1.8, "#8a5a30"); [s.line(x, y, x + d * 5, y + q, ("#f0d070", "#c89a3a")[q % 2]) for q in (-4, -1, 2, 4)]; s.limb(at(31) + d * 7, 31, at(31) + d * 14, 29 + a * d * .4, 4, 4.4, "#4a6a9a")
    s.blob(at(35), 36, 12, 12, H); s.blob(at(35) + 1, 36, 8.6, 8.6, "#f4ecd6", .3); s.blob(at(35) + 1, 36, 6, 6, R, .1); s.blob(at(35) + 1, 36, 2.8, 2.8, "#f4ecd6", .3); s.rect(at(35), 35, 2, 2, R)
    [s.line(at(47) - 6 + q * 4, 46, at(47) - 8 + q * 5, 52, ("#f0d070", "#c89a3a")[q % 2]) for q in range(4)]
    x = at(15); s.blob(x, 16, 10, 9.6, H); s.rect(x - 7, 24, 14, 3, R); s.poly(R, (x - 7, 25), (x - 14, 28 + a), (x - 13, 23 + a)); [s.line(x - 8 + q * 5, 22, x - 7 + q * 5, 23, D) for q in range(4)]
    for d in (-3, 5): s.line(x + d - 2, 13, x + d + 2, 17, INK, 2); s.line(x + d + 2, 13, x + d - 2, 17, INK, 2)
    s.line(x - 3, 20, x + 7, 20, INK); [s.line(x - 2 + q * 3, 19, x - 2 + q * 3, 21, INK) for q in range(4)]
    s.blob(x, 9, 11, 3, "#5a6272"); s.blob(x, 6, 7.4, 6, "#8a94a8"); s.rect(x - 7, 7, 14, 2, "#5a6272"); s.limb(x - 7, 3, x + 7, 3, 1, 1, "#c3cad8")  # a bucket for a hat
    return s


SMALL = [Chaser, Shooter, Charger, Exploder, Sludge, Spitter, Dealer, Roller, Thorn, Buzzer, Drifter, Orbiter, Scarab, Stinger, Prickler, Icebox, Boombox, Dummy]
BOSSES = [Warden, Grinder, Motherboard, RatKing, LadyLuck, MotherThorn, Stowaway, SandWorm]
NAMES = [f.__name__ for f in SMALL + BOSSES]
MOVE, WIND = 6, ((0, .45), (.33, .85), (.66, 1))
def strikes(f): return (1, .7, .3) if f in BOSSES else (1, .8, .6, .4) if f is Roller else (1, .5)
def poses(f):  # _move: a full cycle. _wind: rearing back, then two frames to tremble between. _hit: letting go
    return dict(_move=[f(i / MOVE, 0, 0) for i in range(MOVE)], _wind=[f(t, w, 0) for t, w in WIND], _hit=[f(i / 4, 0, k) for i, k in enumerate(strikes(f))])
for f in SMALL + BOSSES:
    for a, fs in poses(f).items(): add(f.__name__ + a, *[x.edge() for x in fs])
add("SandWorm_dive", *[worm_dive(i / 4).edge() for i in range(4)]); add("SandWorm_mound", *[worm_mound(i / 4).edge() for i in range(4)])

# Lady Luck's reels, one window each: her eyes (open, looking, half shut), the numbers and a blur
def reel(what, i=0):
    s = Fine(22, 28, 0); s.rect(0, 0, 22, 28, "#fffaf0")
    if what == "eye":
        o = (1, 1, .35)[i]; s.blob(10.5, 14, 8, 9 * o, "#3dbb6a", .1); s.blob(11.5 + (i == 1) * 2, 14, 4, 5.4 * o, INK, -1); (s.rect(8, 10, 3, 3, W) if o == 1 else None); [s.line(4 + j * 4, 4 + (1 - o) * 7, 2 + j * 5, 0 + (1 - o) * 7, INK) for j in range(4)]; s.line(3, 5 + (1 - o) * 7, 18, 5 + (1 - o) * 7, "#d870a0", 2)
    elif what == "spin": [s.rect(3, (j * 10 + i * 4) % 30 - 2, 16, 5, c) for j, c in enumerate(("#ff8a96", "#ffe08a", "#8ad8ff"))]; [s.rect(3, (j * 10 + i * 4) % 30 + 3, 16, 2, "#f0e0d0") for j in range(3)]
    else:
        G5 = {1: ["..X..", ".XX..", "..X..", "..X..", "..X..", "..X..", ".XXX."], 2: [".XXX.", "X...X", "....X", "...X.", "..X..", ".X...", "XXXXX"], 3: ["XXXX.", "....X", "....X", ".XXX.", "....X", "....X", "XXXX."], 4: ["X..X.", "X..X.", "X..X.", "XXXXX", "...X.", "...X.", "...X."], 7: ["XXXXX", "....X", "...X.", "...X.", "..X..", "..X..", "..X.."]}[i]
        for dx, dy, c in ((1, 1, "#7a0c24"), (0, 0, "#e0244a")): [s.rect(3 + x * 3 + dx, 4 + y * 3 + dy, 3, 3, c) for y, r in enumerate(G5) for x, q in enumerate(r) if q == "X"]
        s.line(4, 4, 8, 4, "#ff8aa0")
    for y, c in ((0, "#8a7a6a"), (1, "#c8bfae"), (2, "#e8e0d0"), (25, "#e8e0d0"), (26, "#c8bfae"), (27, "#8a7a6a")): s.rect(0, y, 22, 1, c)
    return s
add("reel_eye", *[reel("eye", i) for i in range(3)]); add("reel_spin", *[reel("spin", i) for i in range(3)]); add("reel_num", *[reel("num", i) for i in (1, 2, 3, 4, 7)])

if __name__ == "__main__":  # python3 creatures.py 2 Chaser Dealer: contact sheet of those at twice the size, to /tmp/foes.png
    import sys
    rows = [[x for fs in poses(f).values() for x in fs] for f in SMALL + BOSSES if f.__name__ in sys.argv[2:]] or [[]]
    if "worm" in sys.argv: rows.append([worm_dive(i / 4).edge() for i in range(4)])
    n = int(sys.argv[1]); cw, ch = max(x.w for r in rows for x in r), max(x.h for r in rows for x in r); out = Image.new("RGBA", (cw * max(map(len, rows)), ch * len(rows)), rgb("#4a4450"))
    for j, r in enumerate(rows): [out.alpha_composite(x.im, (i * cw, j * ch)) for i, x in enumerate(r)]
    out.resize((out.width * n, out.height * n), 0).save("/tmp/foes.png")
