"""World guns (rotate around the grip) and the big HUD guns. The energy core is a separate animated layer:
core_Fire = furnace window, core_Storm = battery, core_Frost = ice, core_Steel = heat gauge (frame = heat)."""
from kit import *

SKIN = "#e8a878"
MET, MD, ML = "#7d8494", "#474c5c", "#d3d9e6"
FLAME = (((0, 5), (1, 3), (2, 6), (3, 4), (4, 7), (5, 3), (6, 5)), ((0, 3), (1, 6), (2, 4), (3, 7), (4, 4), (5, 6), (6, 3)),
         ((0, 6), (1, 4), (2, 7), (3, 3), (4, 5), (5, 7), (6, 4)), ((0, 4), (1, 7), (2, 3), (3, 6), (4, 3), (5, 5), (6, 6)))


def fire_fill(s, x, y, w, h, f, bg="#5a1408"):
    """Burning inside a box: three stacked flame tones."""
    s.rect(x, y, w, h, bg)
    for i in range(w):
        t = FLAME[f % 4][i % 7][1] / 7
        n = max(2, int(h * (.35 + .65 * t)))
        s.rect(i + x, y + h - n, 1, n, "#ff5a1c")
        s.rect(i + x, y + h - n * 2 // 3, 1, n * 2 // 3, "#ffa52b")
        s.rect(i + x, y + h - n // 3, 1, max(1, n // 3), "#fff0a0")


# ---------------------------------------------------------------- in the room
def fire(f):  # fat perforated flamethrower with a tank
    s = Spr(36, 20)
    s.rect(1, 8, 4, 5, "#6b3a20"); s.box(4, 5, 12, 9, "#5a4a50"); fire_fill(s, 7, 7, 6, 5, f)
    s.box(16, 5, 14, 7, MET, ML, MD)
    for x in range(18, 29, 4):
        s.rect(x, 6, 2, 2, "#ff8a2b"); s.rect(x, 9, 2, 2, "#ff5a1c")
    s.box(30, 4, 4, 9, MD); s.rect(33, 6, 1, 5, "#ffb03b"); s.box(17, 13, 10, 4, "#d23b2e", "#ff8a7a", "#7a1a18"); s.rect(6, 14, 3, 3, SKIN)
    return s


def storm(f):  # long two-pronged rail with a battery on top
    s = Spr(42, 20)
    s.rect(1, 10, 5, 3, "#1b1930"); s.box(5, 8, 13, 6, "#2d2b45", "#5a5788")
    s.box(6, 2, 11, 6, "#ffd23c", "#fff3b0", "#b07a10"); s.rect(6, 2, 4, 6, "#1b1930"); s.rect(17, 4, 2, 2, ML)
    s.box(18, 6, 21, 3, "#5a5788", "#b9b4e8"); s.box(18, 13, 21, 3, "#5a5788", "#b9b4e8")
    for x in range(19, 38):
        s.px(x, 10 + ((x * 3 + f * 5) % 7) // 3, "#ffffff" if (x + f) % 3 else "#c79bff")
    s.rect(8, 14, 3, 4, "#1b1930")
    if f % 2: s.px(4, 1, "#ffffff"); s.px(19, 1, "#e2c8ff"); s.px(20, 2, "#ffffff")
    return s


def frost(f):  # slim long steel rifle with a frosted core
    s = Spr(44, 18)
    s.line(1, 11, 9, 8, "#5c6577", 4); s.line(1, 9, 9, 6, "#c3cad8"); s.box(8, 5, 14, 7, "#8791a5", "#e6ebf5", "#474c5c"); s.box(22, 6, 14, 4, "#6f798d", "#d3d9e6", "#3a3f4e"); s.rect(36, 7, 4, 2, "#474c5c")
    s.box(20, 1, 9, 3, "#474c5c", "#c3cad8"); s.rect(23, 4, 2, 2, "#474c5c"); s.rect(7, 12, 3, 3, "#b9cbe0"); s.rect(26, 11, 11, 1, "#d3d9e6"); s.rect(26, 12, 8, 1, "#8791a5")
    s.grid(9, 3, ["...w.w...", ".wIIIIw..", "wIIiiIIw.", ".Iiwwiiw.", "wIiwwiIIw", ".wIiiIIw.", "..wIIw...", "...w.w..."], {"w": "#ffffff", "I": "#a5ecff", "i": "#2f86b8"})
    s.px(12 + f % 2, 6 + f // 2, "#ffffff"); s.px(12, 12, "#c8f4ff"); s.px(15, 12, "#ffffff")
    return s


def steel(f):  # stubby minigun with a dial on the side
    s = Spr(34, 18)
    s.box(2, 4, 12, 10, "#c0622a", "#f0a052", "#7a3515"); s.oval(8, 9, 3.6, 3.6, INK); s.oval(8, 9, 2.7, 2.7, "#f4ecd6"); s.line(8, 9, 9, 7, "#ff3d55")
    s.box(14, 3, 3, 12, MD, ML)
    for i in range(4):
        y = 4 + (i * 3 + f) % 10
        s.rect(17, y, 13, 2, "#9aa2b3" if (i + f) % 2 else "#6d7486"); s.rect(17, y, 13, 1, "#d5dae6")
    s.box(28, 3, 3, 12, MD, ML); s.rect(5, 1, 6, 2, MD)
    return s


for k, d in (("Fire", fire), ("Storm", storm), ("Frost", frost), ("Steel", steel)):
    add("gun_" + k, *[d(i).outline().thick() for i in range(4 if k != "Steel" else 3)])


# ---------------------------------------------------------------- HUD guns, 98x48
# frames: 0 idle, 1 muzzle flash, 2 fuel/magazine coming out, 3 gone, 4 going in
W, H = 98, 48


def flash(s, x, y, c, r):
    for a in range(8):
        k = r if a % 2 == 0 else r * .55
        s.line(x, y, x + math.cos(a * math.pi / 4) * k, y + math.sin(a * math.pi / 4) * k, c, 3)
    s.oval(x, y, r * .5, r * .5, "#fff6d0")


def hud_fire(f):
    s = Spr(W, H)
    for i in range(13): s.rect(1 + i, 20 - i // 5, 1, 12 - i // 4, "#6b3a20"); s.px(1 + i, 20 - i // 5, "#b0683a")
    s.box(13, 9, 32, 21, "#5a4a50", "#94808a", "#2f2529"); s.box(16, 5, 14, 4, "#3a2f34"); [s.rect(18 + k * 3, 3, 2, 3, "#8a2a18") for k in range(4)]
    # slotted barrel shroud
    s.box(45, 10, 38, 18, MET, ML, MD)
    for x in range(49, 80, 6):
        for y in (13, 19): s.rect(x, y, 4, 4, INK); s.rect(x, y + 1, 4, 3, "#ff6a1c"); s.rect(x, y + 3, 4, 1, "#ffc93c")
        s.rect(x - 1, 25, 1, 2, INK)
    # flared nozzle and pilot light
    s.box(83, 7, 5, 24, MD, ML); s.box(88, 5, 6, 28, "#3a2f34", "#94808a"); s.rect(92, 9, 2, 20, "#ff8a2b")
    s.line(66, 30, 86, 34, MD, 2); s.rect(86, 32, 4, 3, "#4aa8ff"); s.rect(88, 31, 3, 2, "#c8ecff")
    if f in (0, 1, 2, 4):  # fuel canister
        y = 30 + {2: 7, 4: 4}.get(f, 0)
        s.box(47, y, 24, 10, "#d23b2e", "#ff9a8a", "#7a1a18"); s.rect(53, y, 2, 10, "#ffc93c"); s.rect(64, y, 2, 10, "#ffc93c"); s.rect(71, y + 3, 3, 4, MET); s.grid(57, y + 2, ["..Y..", ".YY..", ".YYY.", "YYYYY", ".YYY."], {"Y": "#ffe27a"})
    s.line(24, 31, 20, 43, "#6b3a20", 7); s.line(23, 31, 21, 40, "#a05a30", 3); s.box(18, 31, 9, 8, SKIN, "#ffcf9e", "#b8704f")
    if f == 1: flash(s, 92, 19, "#ffb03b", 9)
    return s.outline()


def core_fire(f):  # furnace window
    s = Spr(W, H); s.box(20, 11, 19, 17, "#2a1d20", "#c0a0a0", "#140c0e"); fire_fill(s, 22, 13, 15, 13, f)
    s.rect(29, 13, 1, 13, "#2a1d20"); s.rect(22, 19, 15, 1, "#2a1d20"); s.line(23, 17, 26, 14, "#fff6d0")
    for x, y in ((20, 11), (38, 11), (20, 27), (38, 27)): s.px(x, y, "#ffe0b0")
    for k, (x, y) in enumerate(((19, 1), (23, 0), (27, 2))): s.rect(x + f % 2, y + (f + k) % 3, 1, 2, "#ff9a2b")
    return s


def hud_storm(f):
    s = Spr(W, H)
    s.box(1, 22, 15, 6, "#1b1930", "#5a5788"); s.box(1, 18, 4, 16, "#2d2b45", "#5a5788")
    s.box(15, 20, 34, 13, "#2d2b45", "#8a86c0", "#14122a"); s.rect(18, 29, 26, 1, "#b06bff"); s.box(17, 5, 32, 16, "#14122a", "#5a5788")  # battery cradle
    s.line(48, 13, 56, 13, "#e0a83a", 2); s.line(56, 13, 56, 18, "#e0a83a", 2)
    for y in (14, 29):  # two long prongs
        s.box(49, y, 44, 5, "#5a5788", "#c4c0f0", "#2d2b45"); [s.rect(x, y, 2, 5, "#e0a83a") for x in (56, 66, 76)]
    s.box(91, 12, 4, 9, "#b06bff", "#f0e0ff"); s.box(91, 27, 4, 9, "#b06bff", "#f0e0ff")
    s.line(22, 33, 18, 44, "#1b1930", 7); s.line(22, 33, 19, 42, "#3c3a56", 3)
    if f != 3:
        y = {2: 40, 4: 36}.get(f, 33)
        s.box(35, y, 9, 12, "#6a35c9", "#f0e0ff"); [s.rect(37, y + 3 + i * 3, 5, 1, "#f0e0ff") for i in range(3)]
    s.box(17, 33, 8, 7, "#1b1930", "#8a86c0")
    if f == 1: flash(s, 92, 24, "#c79bff", 8)
    return s.outline()


def core_storm(f):  # a big battery that won't stop arcing
    s = Spr(W, H)
    s.box(20, 7, 25, 12, "#ffd23c", "#fff3b0", "#b07a10"); s.rect(20, 7, 8, 12, "#1d1a30"); s.rect(20, 7, 8, 1, "#5a5788"); s.rect(45, 10, 3, 6, ML)
    s.rect(22, 12, 4, 1, "#ffffff"); s.rect(39, 12, 4, 1, INK); s.rect(40.5, 10, 1, 5, INK)
    s.grid(31, 8, ["...BB", "..BB.", ".BB..", "BBBBB", "..BB.", ".BB..", ".B..."], {"B": "#ffffff" if f % 2 else "#6a35c9"})
    zaps = (((19, 8), (15, 4), (18, 1), (13, 0)), ((47, 9), (51, 5), (48, 3), (54, 1)), ((30, 6), (33, 2), (37, 4), (40, 0)), ((19, 17), (13, 15), (11, 18), (7, 14)))[f]
    for a, b in zip(zaps, zaps[1:]): s.line(*a, *b, "#c79bff", 2); s.line(*a, *b, "#ffffff")
    # arcs between the prongs
    y = 23
    for x in range(52, 91):
        ny = 24 + ((x * 7 + f * 11) % 9) - 4 if x % 4 == 0 else y
        s.line(x, y, x, ny, "#ffffff"); s.px(x, min(27, ny + 1), "#c79bff"); y = max(20, min(27, ny))
    return s


def hud_frost(f):
    s = Spr(W, H); A, L, K = "#8791a5", "#eef2fa", "#474c5c"
    # skeleton stock
    s.box(1, 18, 4, 17, K, "#c3cad8"); s.line(4, 20, 20, 17, A, 3); s.line(4, 33, 20, 27, A, 3); s.line(4, 19, 20, 16, L)
    # brushed steel receiver with panel lines and bolts
    s.box(18, 11, 34, 21, A, L, K); s.rect(20, 13, 30, 2, "#b4bccb"); s.rect(20, 29, 30, 1, "#5c6577")
    for x, y in ((20, 13), (49, 13), (20, 28), (49, 28)): s.rect(x, y, 2, 2, K); s.px(x, y, L)
    # long barrel, shroud and muzzle brake
    s.box(52, 15, 32, 10, "#6f798d", "#d3d9e6", "#3a3f4e"); s.rect(53, 17, 30, 1, "#a9b2c4")
    for x in range(56, 82, 6): s.rect(x, 20, 4, 2, "#23262f")
    s.box(84, 13, 10, 14, K, "#c3cad8", "#23262f"); s.rect(87, 16, 2, 8, "#23262f"); s.rect(91, 16, 2, 8, "#23262f")
    # scope
    s.box(50, 5, 24, 6, K, "#c3cad8", "#23262f"); s.rect(72, 6, 2, 4, "#8fe6ff"); s.rect(56, 11, 2, 4, "#5c6577"); s.rect(67, 11, 2, 4, "#5c6577")
    # steel bayonet
    for k in range(22): s.rect(62 + k, 27, 1, max(1, 5 - k // 5), "#c3cad8"); s.px(62 + k, 27, "#ffffff")
    s.rect(58, 26, 4, 6, K)
    if f in (2, 3, 4):
        s.rect(22, 8, 11, 4, INK)
        if f != 3: y = 0 if f == 2 else 4; s.box(22, y, 11, 9, "#5b7096", "#c3cad8"); s.rect(26, y + 2, 3, 5, "#8fe6ff")
    s.line(24, 32, 20, 43, "#3a3f4e", 7); s.line(23, 32, 21, 41, "#5c6577", 3); s.box(18, 32, 9, 8, "#b9cbe0", "#ffffff", "#7f94b5")
    if f == 1: flash(s, 92, 20, "#8fe6ff", 9)
    return s.outline()


def core_frost(f):  # glowing core in a steel socket, frost spreading out over the metal around it
    s = Spr(W, H); cx, cy = 36, 21; I, w, d, e = "#a5e6fa", "#ffffff", "#3f93c4", "#d4f6ff"
    # frost patch: feathery, only on the receiver
    for y in range(12, 32):
        for x in range(20, 52):
            r = math.hypot((x - cx) / 1.25, y - cy); a = math.atan2(y - cy, x - cx)
            reach = 9.2 + 2.4 * math.sin(a * 6 + 1) + 1.6 * math.sin(a * 11)
            if r < reach: s.px(x, y, w if r > reach - 1.3 else e if (x * 3 + y * 5) % 7 < 3 else I)
    # a few crystals on the top edge and icicles underneath
    for x, h in ((29, 4), (34, 6), (39, 5), (44, 3)):
        for k in range(h): s.rect(x + k // 3, 11 - k, max(1, 3 - k // 2), 1, w if k == h - 1 else I)
    for x, h in ((30, 5), (35, 8), (40, 6), (45, 3)):
        for k in range(h): s.rect(x + k // 4, 32 + k, max(1, 3 - k // 2), 1, w if k < 2 else I)
    # socket and core
    s.oval(cx, cy, 8, 8, "#23262f"); s.oval(cx, cy, 7.2, 7.2, "#c3cad8"); s.oval(cx, cy, 6, 6, "#17456a")
    r = (3.2, 3.9, 4.5, 3.9)[f]; s.oval(cx, cy, r + 1, r + 1, "#5fd4ff"); s.oval(cx, cy, r, r, e); s.oval(cx - 1, cy - 1, 1.6, 1.6, w)
    for a in range(4): t = a * math.pi / 2 + .78; s.px(cx + math.cos(t) * 7 + .5, cy + math.sin(t) * 7 + .5, "#5c6577")
    # cold mist and a moving glint
    for k in range(4): s.px(26 + k * 6 + f, 3 + (k * 5 + f * 2) % 7, w)
    x, y = ((26, 16), (46, 17), (27, 27), (45, 27))[f]; s.line(x - 2, y, x + 2, y, w); s.line(x, y - 2, x, y + 2, w)
    return s


# frames: 0-2 spin, 3-5 spin + flash, 6 overheated
def hud_steel(f):
    s = Spr(W, H); spin = f % 3; hot = f == 6
    s.box(2, 9, 36, 28, "#c0622a", "#f0a052", "#7a3515"); s.rect(4, 32, 32, 3, "#7a3515")
    for x, y in ((4, 11), (34, 11), (4, 29), (34, 29)): s.rect(x, y, 2, 2, ML)
    for x, y in ((31, 18), (32, 19), (31, 20), (6, 25), (7, 26)): s.px(x, y, "#4d2210")
    s.box(10, 2, 20, 7, MD, ML); s.rect(14, 4, 12, 3, INK)
    s.box(37, 7, 8, 32, MD, ML)
    for i in range(5):
        y = 9 + int((i * 5.6 + spin * 1.9) % 26); c = "#ff6a2b" if hot else "#8a92a5"
        s.rect(45, y, 45, 4, c); s.rect(45, y, 45, 1, "#ffe08a" if hot else "#e6ebf5"); s.rect(45, y + 3, 45, 1, "#a33a10" if hot else MD)
    s.box(62, 7, 4, 32, MD, ML); s.box(85, 7, 6, 32, MD, ML)
    for i in range(7):  # belt
        y = 37 + (i + spin) % 2; s.rect(8 + i * 4, y, 3, 7, "#e8b53a"); s.rect(8 + i * 4, y, 3, 2, "#c56a3a"); s.px(8 + i * 4, y + 3, "#fff1b8")
    if f in (3, 4, 5): flash(s, 91, 13 + spin * 9, "#ffd23c", 7)
    if hot: [s.rect(x, y, 3, 3, "#dfe3ea") for x, y in ((50, 3), (54, 0), (69, 4), (73, 1), (80, 4))]
    return s.outline()


def core_steel(f):  # pressure gauge, needle from cold to redline
    s = Spr(W, H); s.oval(20, 21, 10.5, 10.5, INK); s.oval(20, 21, 9.6, 9.6, ML); s.oval(20, 21, 8.2, 8.2, "#f4ecd6")
    for k in range(9):
        a = math.radians(150 + k * 30); s.rect(20 + math.cos(a) * 6.6 - .5, 21 + math.sin(a) * 6.6 - .5, 2, 2, "#4fb05a" if k < 4 else "#ffb02b" if k < 6 else "#ff3d40")
    a = math.radians(150 + f / 6 * 240); s.line(20, 21, 20 + math.cos(a) * 6.5, 21 + math.sin(a) * 6.5, "#c4122a", 2); s.oval(20, 21, 1.7, 1.7, INK)
    if f == 6: s.rect(15, 26, 11, 2, "#ff3d40")
    s.line(14, 17, 17, 14, "#ffffff")
    return s


def revolver(s, x, y, dark, f):  # long barreled, engraved, grip like a coffin
    A, L, K = ("#4a4458", "#8a84a0", "#262032") if dark else ("#7a7490", "#efeaff", "#363044"); GO, go = ("#8a6420", "#5a3c10") if dark else ("#ffc93c", "#a8700f"); BO, bo = ("#5a3428", "#33180f") if dark else ("#9a4a32", "#5a2418")
    for k in range(17): s.rect(x + 2 - k // 3 + (2 if k > 13 else 0), y + 17 + k, 11 - k // 9, 1, BO); s.px(x + 2 - k // 3 + (2 if k > 13 else 0), y + 17 + k, bo); s.px(x + 4 - k // 3, y + 17 + k, mix(BO, "#ffffff", .25))
    s.oval(x + 5, y + 26, 2, 2, GO); s.line(x + 1, y + 7, x - 3, y + 3, K, 3); s.px(x - 4, y + 2, L)  # hammer
    s.box(x, y + 5, 34, 15, A, L, K); s.rect(x + 2, y + 17, 30, 1, K); s.line(x + 14, y + 21, x + 24, y + 21, K, 2); s.line(x + 14, y + 20, x + 14, y + 24, K, 2); s.line(x + 24, y + 20, x + 22, y + 26, K, 2); s.line(x + 14, y + 25, x + 21, y + 27, K, 2); s.rect(x + 17, y + 20, 2, 4, GO)
    if f in (2, 3, 4) and not dark:  # cylinder swung out
        d = 6 if f == 3 else 3; s.box(x + 9, y + 9 + d, 18, 15, A, L, K); [s.rect(x + 12 + k * 5, y + 11 + d, 3, 11, INK if f != 4 else GO) for k in range(3)]
        if f != 4: [s.rect(x + 6 + k * 7, y + 27 + k * 2 + f, 5, 3, GO) for k in range(2)]
    else: s.box(x + 9, y + 3, 18, 17, A, L, K); [s.rect(x + 11, y + 6 + k * 5, 14, 2, K) for k in range(3)]
    s.box(x + 34, y + 5, 40, 8, A, L, K); s.rect(x + 34, y + 13, 33, 3, K); s.rect(x + 34, y + 13, 33, 1, A); s.rect(x + 36, y + 8, 30, 1, GO); [s.px(x + 39 + k * 5, y + 7 + k % 2 * 2, go) for k in range(6)]; s.rect(x + 70, y + 2, 3, 3, GO); s.box(x + 71, y + 4, 4, 10, K, L)
def hud_blood(f):
    s = Spr(W, H); revolver(s, 18, 0, True, f); revolver(s, 9, 10, False, f)
    s.box(8, 33, 11, 9, "#d9cfe2", "#ffffff", "#9a8cae"); s.rect(6, 40, 11, 6, "#2c2036"); s.rect(6, 40, 11, 1, "#d01c3c")
    if f == 1: flash(s, 87, 18, "#ff3a5a", 9)
    return s.outline()
def core_blood(f):  # a vial of blood set in the cylinder, beating like a heart
    s = Spr(W, H); r = (0, 1, 2, 1)[f]; s.oval(26.5, 21.5, 8, 8, "#1a1018"); s.oval(26.5, 21.5, 7, 7, "#ffd0d8"); s.oval(26.5, 21.5, 6, 6, "#4a0818")
    c = ("#c8142e", "#e02040", "#ff3a5a", "#e02040")[f]; s.oval(24.5, 20.5, 2.6 + r * .3, 2.6 + r * .3, c); s.oval(28.5, 20.5, 2.6 + r * .3, 2.6 + r * .3, c)
    for k in range(6): s.rect(22 - r // 2 + k, 22 + k, max(1, 10 + r // 2 * 2 - k * 2), 1, c)
    s.rect(23, 19, 2, 1, "#ffc0cc"); s.px(23, 20, "#ffffff"); s.line(34, 21, 42, 19, "#c8142e"); s.line(42, 19, 80, 19, "#8a1028"); s.rect(46 + f * 9, 19, 5, 1, "#ff6a80"); y = 32 + f * 3; s.rect(26, y, 2, 3, "#e02040")
    return s


JADE = ("#0f4a34", "#1f8f5c", "#58e08a", "#a8ffc4", "#f2fff4")
def curve(x): return round(-5 * ((x - 30) / 65) ** 2) if x > 30 else 0  # the blade bends up towards the tip
def hud_samurai(f):  # a long sword over its scabbard
    s = Spr(W, H)
    for i in range(70):  # scabbard
        x, y = 16 + i, 34 + curve(16 + i); s.rect(x, y, 1, 8, "#1d2232"); s.px(x, y, "#a9b8d4" if i % 9 else "#eef4ff"); s.px(x, y + 1, "#56627e"); s.rect(x, y + 6, 1, 2, "#10121c")
    s.box(12, 33, 6, 10, "#ffc93c", "#fff3b8", "#a8700f"); y = 34 + curve(84); s.box(83, y - 1, 7, 10, "#ffc93c", "#fff3b8", "#a8700f"); s.line(34, 33, 34, 42, JADE[2], 3); s.line(40, 33, 40, 41, JADE[1], 2)
    s.line(37, 41, 33, 46, "#dc2c40", 2); s.line(38, 41, 40, 47, "#a01a30", 2)  # scarf cloth knotted around it
    for i in range(26):  # grip: dark wrap with diamonds
        s.rect(3 + i, 12, 1, 10, "#30384e"); s.px(3 + i, 12, "#8a96b4"); s.px(3 + i, 21, "#10121c")
        k = i % 8; s.rect(3 + i, 13 + abs(k - 4), 1, 2, "#dc2c40"); s.rect(3 + i, 20 - abs(k - 4), 1, 2, "#a01a30")
    s.box(0, 11, 4, 12, "#ffc93c", "#fff3b8", "#a8700f"); s.box(28, 6, 5, 22, "#ffc93c", "#fff3b8", "#a8700f"); s.rect(30, 9, 1, 16, "#a8700f"); s.box(33, 12, 4, 10, "#c98a3a", "#ffd98a", "#7a4a18")
    for x in range(37, 97):  # blade: dark spine, bright flat, wavy temper line
        y = 13 + curve(x); h = 8 if x < 84 else 8 - round((x - 84) * .6); s.rect(x, y, 1, max(1, h), "#c3cfe4"); s.rect(x, y, 1, 2, "#6b7690"); s.px(x, y + 2, "#eef4ff")
        if h > 5: e = 3 + round(math.sin(x * .7) * .9); s.rect(x, y + h - e, 1, e, "#eef4ff")
        if h > 1: s.px(x, y + h - 1, JADE[2])
    s.line(42, 16, 60, 15, "#ffffff")
    if f == 1: flash(s, 90, 12, JADE[3], 8)
    return s.outline()
def core_samurai(f):  # the edge. 1-4 cold with a gleam running along it, then 5-6, 7-8 and 9-10 as the rage builds
    s = Spr(W, H); hot = 0 if f < 4 else (f - 2) // 2; b = f % 2
    for x in range(37, 96):
        top = 13 + curve(x); y = top + (7 if x < 84 else 7 - round((x - 84) * .6)); s.px(x, y, JADE[3 if hot else 2])
        if hot:
            s.rect(x, y - hot, 1, hot, JADE[3 if hot < 3 else 4]); s.px(x, y + 1, JADE[2])
            k = ((x - 37 + b * 4) % 9) / 9; tall = round((2 + hot * 2.6) * k ** 1.6 * (.7 + .3 * math.sin(x * .8 + b)))  # tongues of fire leaning back from the tip
            if tall > 0: s.rect(x, top - tall, 1, tall, JADE[2]); s.rect(x, top - tall // 2, 1, tall // 2, JADE[3])
    if not hot: x = 44 + f * 13; [s.rect(x + k, 13 + curve(x), 1, 7, "#ffffff") for k in (0, 1, 4)]
    s.oval(30, 17, 3.4, 3.4, "#1d2232"); s.oval(30, 17, 2.2, 2.2, JADE[2 + min(2, hot)] if hot or f % 4 < 3 else JADE[3]); s.px(29, 16, "#ffffff")  # jade set in the guard
    return s


for k, d, n in (("Samurai", hud_samurai, 2), ("Fire", hud_fire, 5), ("Storm", hud_storm, 5), ("Frost", hud_frost, 5), ("Steel", hud_steel, 7), ("Blood", hud_blood, 5)): add("hud_" + k, *[d(i).thick() for i in range(n)])
for k, d, n in (("Samurai", core_samurai, 10), ("Fire", core_fire, 4), ("Storm", core_storm, 4), ("Frost", core_frost, 4), ("Steel", core_steel, 7), ("Blood", core_blood, 4)):
    fr = []
    for i in range(n):
        t = Spr(W + 4, H + 4); t.paste(d(i), 2, 2); fr.append(t)
    add("core_" + k, *fr)

if __name__ == "__main__":
    preview(["gun_Fire", "gun_Storm", "gun_Frost", "gun_Steel"], "/tmp/guns.png", 5, 8)
    for k in ("Fire", "Storm", "Frost", "Steel", "Blood", "Samurai"):
        SHEET["both_" + k] = []
        for i, b in enumerate(SHEET["hud_" + k]):
            c = b.copy(); c.alpha_composite(SHEET["core_" + k][i % len(SHEET["core_" + k])]); SHEET["both_" + k].append(c)
    preview(["both_Fire", "both_Storm", "both_Frost", "both_Steel", "both_Blood", "both_Samurai"], "/tmp/hud.png", 4, 5)
