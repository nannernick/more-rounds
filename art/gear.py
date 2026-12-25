"""Second wave of gear: 18 gun parts, three items, five secondaries, and what they look like in the room."""
from kit import *
import big
from big import poly, tube, M, D, L, W, G, g, gl, R, r, rl

big.COLORS.update(Magnet="#d583ff", Ball="#aab6d4", Skates="#a8f4ff")

# ---------------------------------------------------------------- items, 40x40 for cards


def magnet(s):  # horseshoe magnet pulling two bullets in
    for y in range(4, 25):
        for x in range(40):
            d = math.hypot(x - 20, (y - 17) if y < 17 else 0)
            if 7 <= d <= 15: s.px(x, y, ("#ff4d5e" if x < 20 else "#4a7bff") if d < 13 else ("#ff9aa4" if x < 20 else "#2a469c"))
    for x, c in ((5, "#ff4d5e"), (28, "#4a7bff")): s.rect(x, 17, 8, 7, c); s.rect(x, 17, 2, 7, mix(c, W, .45)); s.box(x, 24, 8, 7, L, W, M)
    s.rect(9, 7, 5, 2, W); s.rect(7, 9, 3, 3, W)
    for x, y in ((9, 34), (31, 36)): s.rect(x - 2, y, 4, 4, G); s.rect(x - 2, y, 1, 4, gl); s.rect(x - 1, y - 1, 2, 1, "#e89a68")
    for x, y in ((17, 28), (22, 26), (19, 33), (24, 32)): s.line(x, y, x - 1 + (x > 20) * 2, y - 3, "#ffe27a")
def ball(s):  # spiked iron ball on a chain
    for a in range(10):
        t = a * math.tau / 10 + .2; c, d = math.cos(t), math.sin(t)
        poly(s, L if d < .2 else M, (24 + c * 18, 25 + d * 14.5), (24 + c * 10 - d * 4, 25 + d * 10 + c * 4), (24 + c * 10 + d * 4, 25 + d * 10 - c * 4))
    s.ball(24, 25, 11, 10.5, "#5c6688")
    for x, y in ((20, 21), (28, 22), (23, 29), (31, 29), (17, 28)): poly(s, L, (x - 2, y + 2), (x + 2, y + 2), (x, y - 3)); s.px(x + 1, y + 1, D)
    for k in range(4): x, y = 3 + k * 3, 3 + k * 3; s.oval(x, y, 2.6, 2.6, "#d8a04a" if k % 2 else M); s.px(x, y, INK); s.px(x - 1, y - 1, W)
    s.rect(33, 33, 3, 2, R); s.rect(31, 35, 2, 1, r)
def skates(s):  # figure skate throwing up ice
    B, b = "#e8f4ff", "#9cc4e8"
    s.box(9, 3, 13, 19, B, W, b); poly(s, B, (9, 18), (22, 17), (33, 22), (34, 28), (9, 28)); s.line(22, 17, 32, 22, W); s.rect(9, 27, 25, 2, b); s.rect(9, 3, 13, 4, "#5ac8f0"); s.rect(9, 3, 13, 1, W)
    for y in (9, 12, 15): s.line(17, y, 23, y + 1, "#ff6a8a")
    s.rect(8, 28, 4, 3, "#ff4d7a"); s.rect(8, 29, 27, 2, "#3a5a88")
    for x in (12, 28): s.rect(x, 31, 3, 3, M)
    s.rect(5, 34, 32, 2, L); s.rect(5, 36, 31, 1, M); s.px(37, 33, L); s.px(38, 32, L); s.rect(7, 34, 20, 1, W)
    for x, y in ((1, 30), (3, 26), (1, 36), (4, 22)): s.rect(x, y, 2, 2, "#a8f4ff" if y % 4 else W)
for n, f in (("Magnet", magnet), ("Ball", ball), ("Skates", skates)): s = Spr(40); f(s); add("big_" + n, s.outline().thick())

# ---------------------------------------------------------------- 20x20 icons


def i_magnet(s):
    for y in range(2, 11):
        for x in range(20):
            d = math.hypot(x - 9.5, y - 9.5)
            if 3.4 <= d <= 7.6: s.px(x, y, "#ff4d5e" if x < 10 else "#4a7bff")
    s.rect(2, 10, 4, 3, "#ff4d5e"); s.rect(14, 10, 4, 3, "#4a7bff"); s.rect(2, 13, 4, 4, L); s.rect(14, 13, 4, 4, L); s.rect(5, 13, 1, 4, M); s.rect(17, 13, 1, 4, M); s.rect(4, 4, 3, 1, "#ffb8c0"); s.rect(3, 5, 1, 4, "#ffb8c0"); s.rect(8, 14, 3, 4, G); s.rect(9, 13, 1, 1, gl)
def i_ball(s):
    for a in range(8): t = a * math.tau / 8; s.line(11 + math.cos(t) * 4, 11 + math.sin(t) * 4, 11 + math.cos(t) * 7.4, 11 + math.sin(t) * 7.4, L, 2 if a % 2 == 0 else 1)
    s.ball(11, 11, 5, 5, "#5c6688"); s.px(10, 13, L); s.px(13, 10, L); s.px(2, 2, G); s.rect(3, 3, 2, 2, G); s.px(4, 4, INK); s.px(5, 5, G)
def i_skates(s):
    s.rect(5, 2, 6, 11, "#e8f4ff"); s.rect(5, 2, 6, 2, "#5ac8f0"); s.rect(5, 9, 11, 4, "#e8f4ff"); s.rect(5, 12, 12, 1, "#9cc4e8"); s.rect(5, 13, 12, 1, "#3a5a88"); s.rect(9, 5, 3, 1, "#ff6a8a"); s.rect(9, 7, 3, 1, "#ff6a8a"); s.rect(6, 14, 1, 2, M); s.rect(14, 14, 1, 2, M); s.rect(3, 16, 15, 1, L); s.px(18, 15, L); s.px(1, 13, "#a8f4ff"); s.px(2, 11, "#a8f4ff")
def i_guitar(s):  # red, two horns, neck up to the right
    s.line(9, 10, 16, 3, "#6b3a20", 3); s.line(9, 9, 15, 3, "#e8c8a0"); s.rect(15, 1, 4, 4, "#2f2438"); s.px(18, 5, G); s.px(14, 1, G); s.px(16, 1, G)
    s.oval(5.5, 13.5, 4.6, 4.4, R); s.oval(9, 10, 3.4, 3.2, R); s.rect(6, 6, 2, 3, R); s.rect(11, 11, 3, 2, R); s.oval(4, 12, 1.6, 2, rl); s.line(4, 17, 9, 15, r); s.oval(7.5, 11.5, 2, 2, "#fff6d0"); s.rect(4, 14, 3, 2, INK); s.line(5, 14, 11, 8, W)
def i_gloves(s):
    s.oval(9, 7.5, 6.4, 5.6, R); s.oval(9, 6, 4.6, 3, "#ff7a88"); s.rect(6, 4, 3, 1, W); s.oval(15, 9, 2.6, 3, R); s.line(12, 8, 12, 11, r); s.rect(4, 11, 10, 2, r); s.box(4, 13, 10, 5, "#f4ecd6", W, "#b8a888"); s.rect(4, 15, 10, 1, R)
def i_watch(s):
    s.rect(6, 1, 8, 3, "#6b3a20"); s.rect(6, 16, 8, 3, "#6b3a20"); s.ball(9.5, 9.5, 7, 7, G); s.oval(9.5, 9.5, 5.2, 5.2, "#1c2a4a"); s.line(9, 9, 9, 6, W); s.line(9, 9, 12, 11, "#5ff0ff"); [s.px(x, y, "#5ff0ff") for x, y in ((9, 5), (14, 9), (9, 14), (5, 9))]; s.rect(16, 8, 2, 3, g)
def i_saw(s):
    for a in range(8): t = a * math.tau / 8; s.line(9.5 + math.cos(t) * 5, 9.5 + math.sin(t) * 5, 9.5 + math.cos(t + .35) * 8.6, 9.5 + math.sin(t + .35) * 8.6, L, 3)
    s.ball(9.5, 9.5, 6, 6, M); s.oval(9.5, 9.5, 2.2, 2.2, "#ff9a2b"); s.px(9, 9, INK); s.line(6, 6, 8, 5, W)
def i_mines(s):
    for x, y in ((5, 6), (14, 6), (9.5, 13)): s.oval(x, y + 1, 4.6, 3.6, "#2c3a24"); s.oval(x, y, 4.6, 3, "#6f8f4c"); s.oval(x, y - 1, 3, 1.4, "#a8cf80"); s.rect(x - 1, y - 2, 2, 2, R); s.px(x - 1, y - 2, rl)
def i_battery(s):  # a car battery, two terminals and a bolt on the front
    s.rect(4, 3, 3, 3, L); s.rect(13, 3, 3, 3, L); s.rect(4, 3, 3, 1, R); s.rect(13, 3, 3, 1, "#4a7bff"); s.box(2, 5, 16, 12, "#3a4258", "#6d7c9c", "#232838"); s.rect(2, 6, 16, 3, "#ffc93c"); s.rect(2, 8, 16, 1, "#c98a1c"); s.rect(4, 7, 3, 1, INK); s.rect(13, 7, 3, 1, INK); s.rect(14, 6, 1, 3, INK)
    s.line(11, 10, 8, 13, "#8af0ff", 2); s.line(8, 13, 12, 13, "#8af0ff"); s.line(12, 13, 9, 16, "#8af0ff", 2)
for n, f in dict(Battery=i_battery, Magnet=i_magnet, Ball=i_ball, Skates=i_skates, Guitar=i_guitar, Gloves=i_gloves, Watch=i_watch, Saw=i_saw, Mines=i_mines).items(): s = Spr(20); f(s); add("icon_" + n, s.outline())

# ---------------------------------------------------------------- gun parts. Barrels join at the left edge, mags and grips at the top


def p_long(s):  # slim, all the way across, with a front sight
    s.box(0, 8, 5, 8, D, M, INK); s.box(4, 9, 20, 5, "#6d7c9c", L, D); s.rect(5, 13, 18, 1, "#3a4258")
    for x in (8, 15): s.box(x, 7, 3, 9, "#38405a", M, INK)
    s.rect(20, 5, 2, 4, D); s.rect(20, 4, 2, 2, R); s.box(22, 8, 2, 7, D, L, INK)
def p_slayer(s):  # somebody mounted a horned skull on it
    s.box(0, 9, 23, 10, "#5a4a50", "#94808a", "#2f2529"); s.rect(20, 11, 2, 6, INK); s.rect(2, 16, 17, 1, "#2f2529")
    for m in (-1, 1): s.line(11 + m * 3, 8, 11 + m * 7, 6, "#e8c8a0", 3); s.line(11 + m * 7, 6, 11 + m * 8, 1, "#fff0d0", 2)
    s.oval(11, 9, 4.6, 4.6, "#f4ecd6"); s.rect(9, 12, 5, 5, "#f4ecd6"); s.rect(8, 9, 2, 3, R); s.rect(13, 9, 2, 3, R); [s.px(9 + k * 2, 16, INK) for k in range(3)]
def p_opener(s):  # brass trumpet of a muzzle
    s.box(0, 8, 8, 8, D, M, INK)
    for k in range(15): h = 6 + int((k / 14) ** 1.8 * 15); s.rect(7 + k, 12 - h // 2, 1, h, G); s.rect(7 + k, 12 - h // 2, 1, 2, gl); s.rect(7 + k, 12 - h // 2 + h - 2, 1, 2, g)
    s.box(21, 1, 3, 22, G, gl, g); s.rect(9, 11, 9, 1, gl); s.rect(4, 7, 2, 10, R)
def p_rifled(s):  # the groove shows
    s.box(1, 7, 21, 10, "#4a5a78", L, "#26304a")
    for k in range(5): x = 2 + k * 4; s.line(x, 15, x + 4, 8, "#4de0c8", 2); s.line(x + 1, 15, x + 5, 8, "#c8fff4")
    s.rect(0, 9, 2, 6, D); s.box(21, 6, 3, 12, M, L, D)
def p_rusty(s):  # plumbing
    c, h, d = "#b5622d", "#e8a060", "#6b3214"
    s.box(0, 9, 14, 7, c, h, d); s.box(12, 5, 7, 13, c, h, d); s.box(17, 7, 7, 7, c, h, d); s.rect(22, 9, 2, 3, INK); s.box(3, 7, 4, 11, "#8a4a22", h, d)
    for x, y in ((9, 11), (14, 8), (15, 14), (20, 9), (4, 13)): s.rect(x, y, 2, 2, "#5a7a45" if x % 2 else d)
    s.rect(14, 18, 2, 3, "#8ad0f0"); s.px(14, 22, "#c8f4ff")
def p_brake(s):  # ribs that let the blast out sideways
    s.box(0, 8, 24, 7, D, M, INK)
    for k in range(3): x = 5 + k * 7; s.box(x, 3, 4, 17, "#ffc93c" if k != 1 else "#e6ebf5", W, g if k != 1 else M); s.rect(x + 1, 10, 2, 3, INK)
    for x in (10, 17): s.px(x, 4, "#dfe3ea"); s.px(x + 1, 1, "#dfe3ea"); s.px(x, 19, "#dfe3ea"); s.px(x + 1, 22, "#dfe3ea")


def p_last(s):  # window: spent, spent, spent, and one that is not
    s.box(5, 1, 13, 21, "#3a3150", "#8a78b8", INK); s.rect(8, 4, 7, 15, INK)
    for k in range(3): s.rect(9, 5 + k * 3, 5, 1, "#5a5270")
    s.rect(8, 14, 7, 4, "#ff3d55"); s.rect(8, 14, 5, 1, rl); s.rect(13, 14, 3, 4, W); s.rect(4, 20, 15, 3, "#c062ff"); s.rect(4, 20, 15, 1, "#efd0ff")
def p_taped(s):  # one up, one down, a lot of tape
    s.box(3, 1, 8, 18, "#5a6480", "#94a2c4", INK); s.box(12, 5, 8, 18, "#5a6480", "#94a2c4", INK); s.rect(14, 21, 4, 2, G); s.rect(5, 1, 4, 2, G)
    s.box(1, 8, 21, 7, "#d8dee8", W, M); s.line(3, 13, 8, 9, M); s.line(12, 13, 17, 9, M); poly(s, "#d8dee8", (21, 9), (23, 14), (20, 14))
def p_hot(s):  # smoking hot
    for k, c in enumerate(("#8a1c14", "#c43324", "#ff5a1c", "#ff9a2b", "#ffd23c")): s.rect(7, 1 + k * 4, 10, 4, c)
    s.rect(7, 1, 1, 20, "#ffb08a"); s.rect(16, 1, 1, 20, "#6b1410"); s.rect(6, 20, 12, 3, INK); s.rect(7, 20, 10, 1, "#fff0a0")
    for x, y in ((3, 13), (19, 10)): s.oval(x + 1, y + 3, 2, 3, "#ff5a1c"); s.rect(x + 1, y - 1, 1, 3, "#ff9a2b"); s.oval(x + 1, y + 4, 1, 1.6, gl)
def p_box(s):  # ammo crate with the belt hanging in
    s.box(1, 6, 22, 16, "#5a7a45", "#a8cf80", "#31482a"); s.rect(1, 11, 22, 1, "#31482a"); s.rect(9, 9, 6, 5, G); s.rect(9, 9, 6, 1, gl); s.rect(11, 11, 2, 2, INK)
    for k in range(5): s.rect(2 + k * 4, 1, 3, 6, G); s.rect(2 + k * 4, 1, 1, 6, gl); s.rect(2 + k * 4, 0, 3, 2, "#c8643a")
    [s.rect(4 + k * 5, 17, 3, 3, "#a8cf80") for k in range(4)]
def p_panic(s):  # break glass
    s.box(4, 1, 16, 21, "#c8283c", "#ff8a96", "#6b1022"); s.box(6, 4, 12, 13, "#fff6d0", W, "#c8b890"); s.rect(11, 5, 3, 7, R); s.rect(11, 14, 3, 2, R); s.line(14, 5, 17, 8, "#8fd8f0"); s.line(15, 4, 17, 6, "#8fd8f0"); s.rect(6, 19, 12, 2, G); [s.rect(7 + k * 4, 19, 2, 2, INK) for k in range(3)]
def p_feeder(s):  # hopper with a gear stuck in it
    for k in range(9): s.rect(2 + k // 2 * 1, 5 + k, 20 - k // 2 * 2, 1, "#8a92a5" if k else L)
    s.oval(9, 4, 4, 4, "#ffb03b"); s.oval(9, 4, 1.4, 1.4, INK); [s.rect(x, y, 2, 2, "#ffb03b") for x, y in ((4, 3), (8, 0), (13, 3))]; s.rect(14, 2, 5, 4, "#6fd08a"); s.px(15, 3, "#d8ffe4")
    s.rect(2, 6, 20, 2, D); s.box(7, 13, 10, 9, "#8a92a5", L, D); s.rect(9, 16, 6, 3, INK); s.rect(10, 17, 4, 1, "#4dff7a"); s.rect(9, 22, 6, 1, G)


def p_rubber(s):  # fat soft ribs
    s.rect(6, 1, 12, 2, M)
    for k in range(5): x = 11 - k * .6; s.oval(x, 5 + k * 4, 7 - k * .3, 2.6, "#e8503c"); s.rect(x - 4, 3.6 + k * 4, 6, 1, "#ffa08a"); s.rect(x - 5, 6.4 + k * 4, 10, 1, "#8a2018")
def p_spring(s):
    s.box(4, 1, 16, 4, M, L, D); s.box(4, 19, 16, 4, M, L, D)
    for k in range(4): y = 5 + k * 3.6; s.line(6, y + 3, 17, y + 1.6, "#1f8a5a", 2); s.line(6, y, 17, y + 2, "#4dffa0", 2); s.line(7, y - .4, 13, y + .6, "#d8ffe8")
def p_charm(s):  # rabbit foot on a ring
    poly(s, "#4a3040", (5, 1), (14, 1), (12, 15), (3, 15)); s.rect(4, 1, 11, 2, G); s.line(6, 5, 11, 5, "#8a6070"); s.line(5, 9, 10, 9, "#8a6070")
    s.oval(16, 6, 2.6, 2.6, G); s.px(16, 6, INK); s.rect(16, 9, 1, 2, G); s.oval(16, 15, 3.6, 4.6, "#f4ecd6"); s.oval(17, 19, 4.4, 3.4, "#fffaf0"); s.oval(14, 13, 1.4, 2.4, W); s.rect(15, 21, 1, 2, "#c8b890"); s.rect(18, 21, 1, 2, "#c8b890"); s.rect(14, 10, 5, 2, "#4fd06b")
def p_bandage(s):
    poly(s, "#e8dcc4", (6, 2), (18, 2), (16, 22), (4, 22)); s.rect(6, 1, 13, 2, M)
    for k in range(4): s.line(5, 9 + k * 4, 17, 5 + k * 4, "#a8987c"); s.line(6, 7 + k * 4, 15, 4 + k * 4, W)
    s.oval(11, 12, 2.6, 2.6, "#d8233f"); s.oval(12, 15, 1.4, 1.6, "#d8233f"); s.line(16, 17, 21, 20, "#e8dcc4", 2); s.line(20, 20, 21, 22, W)
def p_weighted(s):  # a kettlebell for a handle
    s.rect(6, 1, 12, 2, M); s.box(9, 3, 6, 7, "#2f3448", "#7f8cac", INK); s.ball(12, 15, 8.4, 7.4, "#5a6078"); s.rect(6, 22, 12, 1, INK)
    s.rect(8, 13, 2, 5, W); s.px(7, 14, W); s.rect(12, 13, 4, 5, W); s.rect(13, 14, 2, 1, "#5a6078"); s.rect(13, 16, 2, 1, "#5a6078")
def p_split(s):  # two halves that never met
    poly(s, "#8a4fe0", (4, 2), (10, 2), (9, 22), (2, 22)); poly(s, "#ffb52e", (14, 2), (20, 2), (18, 22), (12, 22)); s.line(4, 3, 3, 21, "#d0a8ff"); s.line(14, 3, 13, 21, "#fff0a0"); s.line(20, 3, 18, 21, "#a8700f"); s.line(9, 3, 8, 21, "#4a2299")
    s.rect(3, 1, 18, 2, M); [s.rect(8, y, 8, 2, L) for y in (7, 14)]; [s.px(x, y, INK) for x in (8, 15) for y in (7, 14)]


PARTS = [n for n, p in ((n[2:].capitalize(), n) for n in list(globals()) if n.startswith("p_"))]
for name in PARTS: s = Spr(26); o = Spr(24); globals()["p_" + name.lower()](o); s.paste(o, 1, 1); add("part_" + name, s.outline().thick())
big.SECOND += ["part_" + n for n in PARTS] + ["big_Magnet", "big_Ball", "big_Skates"]

# ---------------------------------------------------------------- in the room


def axe(s):  # flying V. The neck points right, the strumming hand sits at the middle of the body
    s.rect(20, 8, 21, 3, "#6b3a20"); s.rect(20, 8, 21, 1, "#e8c8a0"); [s.rect(23 + k * 4, 8, 1, 3, G) for k in range(4)]
    poly(s, "#2f2438", (40, 6), (47, 4), (46, 9), (47, 13), (40, 12)); [s.rect(42 + k * 3, y, 1, 1, G) for k in range(2) for y in (4, 13)]
    poly(s, R, (24, 6), (24, 13), (17, 14), (3, 20), (1, 16), (9, 9), (1, 3), (3, 0), (17, 5)); poly(s, r, (24, 11), (17, 13), (3, 20), (2, 17), (16, 11)); s.line(4, 2, 17, 6, rl)
    s.rect(14, 8, 2, 4, INK); s.rect(18, 8, 2, 4, INK); s.rect(9, 8, 2, 4, G); s.rect(9, 9, 15, 1, "#8a8a98"); return s.outline("#000000", True)
add("guitar", axe(Spr(49, 23)))
s = Spr(11, 13); s.rect(4, 1, 2, 9, W); s.oval(3.4, 9.6, 2.6, 2, W); s.rect(6, 2, 2, 2, W); s.rect(8, 3, 1, 4, W); n1 = s.outline("#000000")
s = Spr(14, 13); s.rect(4, 1, 1, 9, W); s.rect(11, 1, 1, 8, W); s.rect(4, 1, 8, 3, W); s.oval(3, 9.6, 2.2, 1.8, W); s.oval(10, 8.6, 2.2, 1.8, W); n2 = s.outline("#000000")
add("note_1", n1); add("note_2", n2)
def blade(f):  # your own saw: steel, so it never reads as an enemy's
    s = Spr(32); m = 15.5; u = f * .262
    for t in range(8):
        a = u + t * math.tau / 8; poly(s, L, (m + math.cos(a - .3) * 9, m + math.sin(a - .3) * 9), (m + math.cos(a + .28) * 15, m + math.sin(a + .28) * 15), (m + math.cos(a + .5) * 9, m + math.sin(a + .5) * 9)); s.line(m + math.cos(a) * 10, m + math.sin(a) * 10, m + math.cos(a + .28) * 14, m + math.sin(a + .28) * 14, W)
    s.oval(m, m, 11, 11, "#8a96b4"); s.oval(m - 1, m - 1, 9.4, 9.4, "#aab6d4")
    for k in range(4): a = u * 3 + k * math.tau / 4; s.line(m + math.cos(a) * 4, m + math.sin(a) * 4, m + math.cos(a + .5) * 8, m + math.sin(a + .5) * 8, "#3a4258", 2)  # slots
    s.rect(m - 1.5, m - 1.5, 4, 4, "#3a4258"); s.rect(m - .5, m - .5, 2, 2, G); return s.outline("#000000", True)
add("blade", *[blade(f) for f in range(3)])
def mine(lit):
    s = Spr(18, 13); s.oval(8.5, 7, 7.4, 4.6, "#232e1c"); s.oval(8.5, 5.4, 7.4, 4, "#6f8f4c"); s.oval(8.5, 4.8, 5.4, 2.6, "#8fb06a"); [s.rect(x, y, 2, 1, "#c8e0a0") for x, y in ((3, 4), (12, 4), (5, 7), (10, 7))]
    s.rect(7, 2, 3, 3, "#ff3d55" if lit else "#5a1a26"); s.rect(7, 2, 3 if lit else 1, 1, W if lit else "#a05060"); return s.outline("#000000", True)
add("mine", mine(False), mine(True))
def mace(f):
    s = Spr(24); m = 11.5
    for a in range(8):
        t = a * math.tau / 8 + f * .39; c, d = math.cos(t), math.sin(t); poly(s, L if d < .3 else M, (m + c * 10.6, m + d * 10.6), (m + c * 5 - d * 3, m + d * 5 + c * 3), (m + c * 5 + d * 3, m + d * 5 - c * 3))
    s.ball(m, m, 6.4, 6.4, "#5c6688"); t = f * .39 + .4; [s.rect(m + math.cos(t + k * 2.1) * 3, m + math.sin(t + k * 2.1) * 3, 2, 2, L) for k in range(3)]; return s.outline("#000000", True)
add("mace", mace(0), mace(1))
s = Spr(6, 5); s.rect(1, 1, 4, 3, "#aab6d4"); s.rect(2, 2, 2, 1, INK); s.px(1, 1, W); add("link", s.outline("#000000"))
def dial(s):  # clock face laid over the room while time stands still
    m = s.w / 2 - .5
    for y in range(s.h):
        for x in range(s.w):
            d = math.hypot(x - m, y - m)
            if m - 5 < d < m - 1: s.px(x, y, W)
            elif m - 9 < d < m - 7: s.px(x, y, "#ffffffa0")
    for k in range(60):
        t = k * math.tau / 60; q, n = (5, 12) if k % 15 == 0 else (3, 8) if k % 5 == 0 else (1, 3)
        for i in range(n): d = m - 11 - i; s.rect(m + math.cos(t) * d - q // 2, m + math.sin(t) * d - q // 2, q, q, W)
    return s
add("dial", dial(Spr(150)))

if __name__ == "__main__":
    preview(["part_" + n for n in PARTS], "/tmp/parts.png", 7, 6)
    preview(["big_Magnet", "big_Ball", "big_Skates", "guitar", "blade", "mine", "mace", "note_1", "note_2", "link"], "/tmp/gear.png", 5, 6)
    preview(["icon_" + n for n in ("Magnet", "Ball", "Skates", "Guitar", "Gloves", "Watch", "Saw", "Mines", "Grenade", "Coin")], "/tmp/gicons.png", 9, 5)
    # every part on every gun
    import guns
    A = dict(Fire=(42, -3, 10, 14, -28, 14), Storm=(41, 0, -9, 15, -30, 14), Frost=(41, -4, 8, 14, -28, 14), Steel=(41, -3, -24, 15, 4, 16), Blood=(40, -2, -4, 14, -34, 16))
    out = Image.new("RGBA", (6 * 150, 5 * 84), rgb("#1d182a"))
    for j, (k, a) in enumerate(A.items()):
        for i in range(6):
            cx, cy = i * 150 + 68, j * 84 + 38
            for im, x, y in ((SHEET["hud_" + k][0], 0, 0), (SHEET["core_" + k][0], 0, 0), (SHEET["part_" + PARTS[12 + i]][0], a[4], a[5]), (SHEET["part_" + PARTS[6 + i]][0], a[2], a[3]), (SHEET["part_" + PARTS[i]][0], a[0], a[1])):
                out.alpha_composite(im, (max(0, cx + x - im.width // 2), max(0, cy + y - im.height // 2)))
    out.resize((1800, 840), 0).convert("RGB").save("/tmp/onguns.png")
