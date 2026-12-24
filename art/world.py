"""Floors, walls, doors, cover and room objects. One tile is 16x16. One look per zone, see THEMES."""
import random
from kit import *

THEMES = {
    1: dict(floor="#4a3f3a", alt="#544740", line="#372e2c", wall="#7a5238", top="#a0724c", dark="#2a1f1f", glow="#ff9a3d", crate="#8f5f38"),
    2: dict(floor="#2f4650", alt="#36505b", line="#233640", wall="#4f7f8a", top="#86bcc4", dark="#152228", glow="#5fe6ff", crate="#4a7a88"),
    3: dict(floor="#3a2d4a", alt="#433555", line="#2a2038", wall="#6b3f78", top="#a065a8", dark="#1a1224", glow="#ff4d8a", crate="#6a4a8a"),
    4: dict(floor="#38432f", alt="#404c35", line="#262f21", wall="#5b6b4a", top="#8a9e6a", dark="#171d14", glow="#a6ff3d", crate="#5a6a4a"),  # sewer
    5: dict(floor="#37192a", alt="#3f2031", line="#241019", wall="#8a2440", top="#e0a83a", dark="#240a14", glow="#ffd23c", crate="#1f7a4a"),  # casino
    6: dict(floor="#4a3a2a", alt="#3f5230", line="#2c2419", wall="#5f8f7a", top="#dfe8d8", dark="#16241a", glow="#ffd0f0", crate="#a85a34"),  # greenhouse
    7: dict(floor="#3a4156", alt="#424a62", line="#272c3e", wall="#c0c8dc", top="#f0f4ff", dark="#0a0c18", glow="#7a8cff", crate="#8a94b4"),  # station
    8: dict(floor="#7d5c3a", alt="#876542", line="#664a30", wall="#a5703f", top="#dca862", dark="#2a1912", glow="#ffb84a", crate="#b07a48"),  # desert
}


def floor(t, seed):
    c, rng = THEMES[t], random.Random(seed * 77 + t)
    s = Spr(64)
    for ty in range(4):
        for tx in range(4):
            x, y = tx * 16, ty * 16
            base = c["alt"] if rng.random() < .3 else c["floor"]
            s.rect(x, y, 16, 16, base)
            s.rect(x, y + 15, 16, 1, c["line"]); s.rect(x + 15, y, 1, 16, c["line"])
            s.rect(x, y, 15, 1, mix(base, "#ffffff", .07)); s.rect(x, y, 1, 15, mix(base, "#ffffff", .05))
            k = rng.random()
            if t == 1 and k < .3:
                for a, b in ((2, 2), (12, 2), (2, 12), (12, 12)):
                    s.px(x + a, y + b, mix(base, "#ffffff", .25)); s.px(x + a, y + b + 1, c["line"])
            elif t == 2 and k < .22:
                s.rect(x + 3, y + 3, 9, 9, c["line"]); [s.rect(x + 4, y + 4 + i * 2, 7, 1, mix(base, "#ffffff", .15)) for i in range(4)]
            elif t == 3 and k < .22:
                px, py = x + rng.randint(3, 7), y + 2
                for _ in range(9):
                    s.px(px, py, mix(c["glow"], base, .35)); s.px(px + 1, py, c["line"]); px += rng.choice((-1, 0, 1)); py += 1
            elif t == 4 and k < .16:  # grate over glowing water
                s.rect(x + 2, y + 2, 11, 11, "#141a10"); [s.rect(x + 3 + i * 3, y + 3, 1, 9, "#6f8456") for i in range(4)]; s.rect(x + 2, y + 9, 11, 2, "#5a8a22"); [s.rect(x + 3 + i * 3, y + 9, 1, 2, "#6f8456") for i in range(4)]
            elif t == 4 and k < .4:  # slime between the bricks
                s.rect(x, y + 7, 15, 1, c["line"]); s.rect(x + 7, y, 1, 7, c["line"]); s.rect(x + rng.randint(1, 8), y + 7, 4, 2, "#6a9a2c")
            elif t == 5:  # carpet: a diamond in every tile
                q = (tx + ty) % 2; s.rect(x, y, 16, 16, c["alt"] if q else c["floor"]); d = "#6a4a2e" if q else "#542239"
                for i in range(5): s.px(x + 7 - i, y + 3 + i, d); s.px(x + 7 + i, y + 3 + i, d); s.px(x + 7 - i, y + 11 - i, d); s.px(x + 7 + i, y + 11 - i, d)
                s.rect(x + 6, y + 6, 3, 3, "#8a6636" if q else "#6a2c46"); s.px(x + 15, y + 15, "#6a4a2e")
            elif t == 6 and k < .45:  # grass pushing through
                for _ in range(7): gx, gy, h = x + rng.randint(1, 13), y + rng.randint(4, 14), rng.randint(2, 4); s.rect(gx, gy - h, 1, h, rng.choice(("#5a8a3a", "#76a848", "#48702f"))); s.px(gx + 1, gy - h, "#8cc05a")
                if k < .1: fx, fy = x + 7, y + 7; [s.px(fx + a, fy + b, "#ff9ad0") for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]; s.px(fx, fy, "#ffe27a")
            elif t == 7 and k < .2:  # light strips and hatches
                s.rect(x + 2, y + 7, 12, 2, "#5a68c8"); s.rect(x + 2, y + 7, 12, 1, "#a8b4ff")
            elif t == 7 and k < .4:
                s.box(x + 3, y + 3, 9, 9, base); s.px(x + 5, y + 5, "#8a94b4"); s.px(x + 9, y + 9, "#8a94b4")
            elif t == 8:  # sand blown over sandstone slabs
                if k < .62:
                    s.rect(x, y, 16, 16, base)
                    for r in range(3): yy = y + 3 + r * 5 + rng.randint(-1, 1); [s.px(x + i, yy + round(math.sin((x + i) * .35 + r + ty) * 1.2), mix(base, "#ffe0a0" if r % 2 else INK, .16)) for i in range(16)]
                elif k < .7: s.line(x + 3, y + 5, x + 8, y + 9, c["line"]); s.line(x + 8, y + 9, x + 12, y + 8, c["line"]); s.line(x + 8, y + 9, x + 7, y + 13, c["line"])
                elif k < .74: s.line(x + 4, y + 9, x + 10, y + 6, "#e8dcc0", 2); [s.rect(x + a, y + b, 2, 2, "#e8dcc0") for a, b in ((3, 8), (3, 10), (10, 5), (11, 7))]  # a bone
                elif k < .8: s.box(x + 4, y + 4, 7, 7, base); s.rect(x + 6, y + 6, 3, 1, c["line"]); s.rect(x + 7, y + 5, 1, 5, c["line"])  # carved slab
            for _ in range(4 if t != 5 else 0):
                s.px(x + rng.randint(1, 14), y + rng.randint(1, 14), mix(base, rng.choice((INK, "#ffffff")), .12))
    if seed == 3 and t == 4:
        s.oval(30, 34, 15, 8, "#2a3c1c"); s.oval(30, 34, 13, 6.6, "#47691f"); s.oval(27, 32, 8, 3, "#5f8a2a"); [s.oval(a, b, 1.6, 1.4, "#8fb84a") for a, b in ((22, 34), (35, 36), (31, 31))]
    elif seed == 3 and t != 5:
        s.oval(30, 34, 11, 6, mix(c["floor"], INK, .28)); s.oval(27, 32, 4, 2, mix(c["floor"], "#ffffff", .1))
    return s


def wall_n(t, seed):
    """Back wall, 32 wide x 40 tall, with its lit top edge."""
    c, s = THEMES[t], Spr(32, 40)
    s.rect(0, 0, 32, 12, c["dark"]); s.rect(0, 9, 32, 5, c["top"]); s.rect(0, 9, 32, 1, mix(c["top"], "#ffffff", .4)); s.rect(0, 14, 32, 26, c["wall"])
    s.rect(0, 14, 32, 2, mix(c["wall"], INK, .45)); s.rect(0, 36, 32, 4, mix(c["wall"], INK, .55))
    if t == 1:
        for x in range(0, 32, 8):
            s.rect(x, 16, 1, 20, mix(c["wall"], INK, .35)); s.rect(x + 1, 16, 1, 20, mix(c["wall"], "#ffffff", .15))
        if seed == 1: s.box(8, 20, 14, 10, "#5d6272"); [s.rect(10, 22 + i * 2, 10, 1, INK) for i in range(4)]
        if seed == 2: s.rect(0, 22, 32, 4, "#8a4a2a"); s.rect(0, 22, 32, 1, "#d08a55"); s.box(12, 20, 5, 8, "#a0623a"); s.rect(22, 26, 2, 5, "#6fcf5a")
    elif t == 2:
        s.rect(15, 16, 1, 20, mix(c["wall"], INK, .3)); s.rect(0, 25, 32, 1, mix(c["wall"], INK, .3)); s.rect(0, 17, 32, 1, mix(c["wall"], "#ffffff", .2))
        if seed == 1: s.box(6, 18, 20, 13, "#16262e", "#86bcc4"); s.line(8, 27, 13, 22, c["glow"]); s.line(13, 22, 17, 26, c["glow"]); s.line(17, 26, 23, 20, c["glow"])
        if seed == 2: s.box(9, 17, 13, 17, "#2f6fa8", "#c8f4ff"); s.oval(15, 24, 3, 4, "#8fe6ff"); s.rect(9, 33, 13, 2, "#dfe5f0")
    elif t == 4:  # wet brick, pipes, an outflow
        for j in range(5): y = 16 + j * 4; s.rect(0, y + 3, 32, 1, mix(c["wall"], INK, .35)); [s.rect((x + j % 2 * 4) % 32, y, 1, 3, mix(c["wall"], INK, .35)) for x in range(0, 32, 8)]
        if seed == 1: s.oval(15.5, 25, 9, 9, "#7a8a92"); s.oval(15.5, 25, 7, 7, "#0f140c"); s.rect(11, 27, 9, 12, "#7fc93a"); s.rect(12, 27, 2, 12, "#c8f58a"); s.oval(15.5, 38, 8, 2, "#7fc93a")
        if seed == 2: s.box(0, 19, 32, 5, "#7a8a6a", "#b8cc98"); s.box(7, 17, 5, 9, "#8a9a78"); s.box(22, 17, 5, 9, "#8a9a78"); s.rect(16, 24, 2, 7, "#8fd03a"); s.px(16, 33, "#8fd03a")
    elif t == 5:  # padded red velvet and gold
        for j in range(5):
            for x in range(-4, 36, 8): X, y = x + j % 2 * 4, 18 + j * 4; s.px(X, y, "#ffd23c"); s.px(X + 1, y - 1, mix(c["wall"], "#ffffff", .25)); s.px(X + 2, y + 2, mix(c["wall"], INK, .35)); s.px(X - 2, y + 2, mix(c["wall"], INK, .35))
        s.rect(0, 34, 32, 2, "#e0a83a"); s.rect(0, 34, 32, 1, "#ffe9a0")
        if seed == 1: s.box(5, 17, 22, 15, "#1a0f24", "#ffd23c", "#a8700f"); [s.rect(7 + k * 6, 20, 5, 9, "#fffaf0") for k in range(3)]; [s.rect(8 + k * 6, 22, 3, 4, q) for k, q in enumerate(("#e0244a", "#1f9b4a", "#e0244a"))]
        if seed == 2: s.grid(12, 19, ["...XX...", "..XXXX..", ".XXXXXX.", "XXXXXXXX", "XXXXXXXX", "XX.XX.XX", "...XX...", "..XXXX.."], {"X": "#ffd23c"})
    elif t == 6:  # glass panes and vines
        for x in range(0, 32, 11): s.rect(x, 14, 2, 24, c["top"])
        s.rect(0, 25, 32, 2, c["top"]); [s.line(x + 3, 23, x + 7, 17, "#a8d8c8") for x in (0, 11, 22)]; s.rect(0, 34, 32, 4, "#8a5a3a")
        if seed: 
            for i in range(20): x = (8 if seed == 1 else 23) + round(math.sin(i * .6 + seed) * 3); s.rect(x, 12 + i, 2, 1, "#2f7a3a"); (s.oval(x + (3 if i % 4 else -3), 12 + i, 2.4, 1.6, "#4fb050") if i % 2 == 0 else None)
            s.oval(9 if seed == 1 else 24, 22, 2.4, 2.4, "#ff7ac0"); s.px(9 if seed == 1 else 24, 22, "#ffe27a")
    elif t == 7:  # white hull, windows on the stars
        for x in (0, 16): s.rect(x, 16, 1, 20, mix(c["wall"], INK, .3))
        s.rect(0, 31, 32, 2, "#5a68c8"); s.rect(0, 31, 32, 1, "#a8b4ff")
        if seed == 1: s.box(3, 17, 26, 12, "#0a0c1c", "#8a94b4", "#ffffff"); [s.px(x, y, q) for x, y, q in ((6, 20, "#ffffff"), (11, 25, "#a8b4ff"), (15, 19, "#ffffff"), (9, 22, "#ffd0f0"), (25, 26, "#ffffff"))]; s.oval(21, 23, 4, 4, "#d8708a"); s.oval(20, 22, 2, 2, "#ffa8b8"); s.line(15, 25, 27, 21, "#ffe0c0")
        if seed == 2: s.box(8, 18, 16, 11, "#2a3048", "#ffffff"); [s.rect(10 + k * 3, 20 + (k * 5) % 4, 2, 2, ("#5affc8", "#ff5a6e", "#ffd23c")[k % 3]) for k in range(4)]; s.rect(10, 26, 11, 1, "#7a8cff")
    elif t == 8:  # sandstone blocks: carvings, a torch bowl
        for j in range(4): y = 16 + j * 5; s.rect(0, y + 4, 32, 1, mix(c["wall"], INK, .35)); s.rect(0, y, 32, 1, mix(c["wall"], "#ffffff", .14)); [s.rect((x + j % 2 * 8) % 32, y, 1, 4, mix(c["wall"], INK, .35)) for x in (3, 19)]
        s.rect(0, 34, 32, 2, "#1f8a8a"); [s.rect(k * 4, 34, 2, 2, "#ffc93c") for k in range(8)]
        if seed == 1:  # a worm swallowing the sun
            s.box(5, 16, 22, 16, "#c08a50", "#e8b878", "#6a4424"); s.oval(21, 22, 3.4, 3.4, "#ffc93c"); [s.px(21 + round(math.cos(a) * 5), 22 + round(math.sin(a) * 5), "#ffe9a0") for a in [k * .785 for k in range(8)]]
            for i in range(12): s.rect(7 + i, 27 - round(math.sin(i * .5) * 3 + i * .25), 2, 3, "#5a2f1a")
            s.rect(17, 21, 2, 1, "#5a2f1a"); s.rect(17, 25, 2, 1, "#5a2f1a")
        if seed == 2: s.rect(14, 25, 4, 7, "#6a4424"); s.box(10, 22, 12, 4, "#c98a2a", "#ffd97a", "#7a4a12"); s.oval(15.5, 18.5, 4, 4, "#ff7a2b"); s.oval(15.5, 19.5, 2.6, 2.6, "#ffd24a"); s.rect(15, 13, 2, 3, "#ff9a3d")
    else:
        for x in range(3, 32, 10): s.rect(x, 16, 4, 20, mix(c["wall"], INK, .3)); s.rect(x, 16, 1, 20, mix(c["wall"], "#ffffff", .2))
        if seed == 1: s.rect(0, 23, 32, 3, c["glow"]); s.rect(0, 24, 32, 1, "#ffd0e0")
        if seed == 2: s.ball(16, 25, 7, 7, c["glow"]); s.rect(8, 24, 16, 2, INK)
    return s


def edge(t):
    """16x16 block for the side and front walls."""
    c, s = THEMES[t], Spr(16)
    s.rect(0, 0, 16, 16, c["dark"]); s.box(1, 1, 14, 14, mix(c["top"], INK, .35), mix(c["top"], INK, .1), mix(c["top"], INK, .6)); s.rect(5, 5, 6, 6, mix(c["top"], INK, .48)); s.px(3, 3, c["top"]); s.px(12, 12, c["top"])
    return s


def cover(t, seed):
    """A 16x16 block of cover, 24 tall so the front face shows."""
    c, s = THEMES[t], Spr(16, 24); k = c["crate"]
    s.box(0, 0, 16, 16, mix(k, "#ffffff", .16), mix(k, "#ffffff", .5), mix(k, INK, .2)); s.rect(0, 16, 16, 8, mix(k, INK, .4)); s.rect(0, 16, 16, 1, mix(k, INK, .65)); s.rect(0, 23, 16, 1, INK)
    if t == 1:
        s.line(2, 2, 13, 13, mix(k, INK, .3), 2) if seed == 0 else s.box(3, 3, 10, 10, k); s.rect(3, 18, 2, 4, k); s.rect(11, 18, 2, 4, k)
    elif t == 2:
        s.box(3, 3, 10, 10, "#16262e"); s.rect(5, 5, 6, 2 + seed * 3, c["glow"]); s.rect(3, 19, 4, 1, c["glow"]); s.rect(9, 19, 2, 1, "#ff5a6e")
    elif t == 4:  # barrel of something
        s.oval(7.5, 7.5, 7, 6.6, "#4a5a3a"); s.oval(7.5, 7.5, 5.6, 5.2, "#8fd03a" if seed else "#7a8a62"); s.oval(6, 6, 2.4, 1.6, "#d0ff8a" if seed else "#a8bc88"); s.rect(1, 18, 14, 1, "#a6ff3d" if seed else "#8a9e6a"); s.rect(6, 19, 3, 3, "#ffc93c")
    elif t == 5:  # card table felt or a stack of chips
        s.box(0, 0, 16, 16, "#1f7a4a", "#e0a83a", "#a8700f"); s.rect(0, 16, 16, 7, "#5a2a18")
        if seed: [(s.oval(x, y, 3, 2.6, q), s.oval(x, y, 1.4, 1.2, "#fffaf0")) for x, y, q in ((5, 5, "#e0244a"), (11, 7, "#3a5ad0"), (6, 11, "#2a2030"))]
        else: s.rect(3, 4, 5, 7, "#fffaf0"); s.px(5, 7, "#e0244a"); s.rect(9, 5, 5, 7, "#fffaf0"); s.px(11, 8, INK)
    elif t == 6:  # planter box
        s.rect(2, 2, 12, 12, "#4a3020")
        for x, y in ((4, 5), (9, 4), (12, 9), (5, 11), (9, 10)): s.oval(x, y, 2.6, 2.2, "#4fb050"); s.px(x - 1, y - 1, "#a8e87a"); 
        if seed: [(s.oval(x, y, 1.6, 1.6, "#ff7ac0"), s.px(x, y, "#ffe27a")) for x, y in ((5, 6), (11, 7), (7, 11))]
    elif t == 7:  # cargo crate or console
        s.box(2, 2, 12, 12, "#e8ecf6"); s.rect(4, 7, 8, 2, "#7a8cff"); s.rect(3, 19, 10, 2, "#7a8cff")
        if seed: s.box(3, 3, 10, 9, "#1a2038", "#ffffff"); s.rect(5, 5, 4, 1, "#5affc8"); s.rect(5, 7, 6, 1, "#ff5a6e"); s.rect(5, 9, 3, 1, "#ffd23c")
    elif t == 8:  # sandstone block with an eye, or a clay jar
        if seed: s.rect(0, 0, 16, 16, "#7a5232"); s.oval(7.5, 7, 7, 6.6, "#c8784a"); s.oval(7.5, 7, 5.4, 5, "#3a1f16"); s.oval(6, 5, 5.4, 4, "#e09a68", lambda x, y: (x - 7.5) ** 2 + (y - 7) ** 2 > 28); s.rect(1, 16, 14, 7, "#b0623a"); s.rect(2, 18, 12, 1, "#1f8a8a"); s.rect(2, 20, 12, 1, "#ffc93c"); s.rect(3, 16, 2, 6, "#d8885a")
        else: s.box(2, 2, 12, 12, k); s.oval(7.5, 7.5, 5, 2.8, "#5a3a20"); s.oval(7.5, 7.5, 2, 2.4, "#1fa0a0"); s.px(7, 7, "#ffffff"); s.rect(3, 19, 10, 1, mix(k, INK, .55)); s.rect(5, 21, 4, 1, mix(k, INK, .55))
    else:
        s.box(2, 2, 12, 12, k); s.oval(7.5, 7.5, 3 + seed, 3 + seed, c["glow"]); s.oval(7.5, 7.5, 1.5, 1.5, "#ffffff"); s.rect(2, 19, 12, 2, mix(c["glow"], INK, .3))
    return s


def door(kind, is_open):
    """48x40 doorway for the back wall. Side and front doors reuse `gate`."""
    col = {"combat": "#8a92a5", "boss": "#ff3d55", "item": "#ffc93c", "shop": "#4fd06b", "start": "#8a92a5"}[kind]
    s = Spr(48, 40)
    s.box(2, 6, 44, 34, "#3a3448", "#6d6486"); s.rect(4, 8, 40, 3, col); s.rect(8, 14, 32, 26, "#0d0a12")
    if is_open:
        for i in range(5): s.rect(8 + i * 2, 40 - (i + 1) * 3, 32 - i * 4, 3, mix("#0d0a12", col, .32 - i * .06))
    else:
        s.box(8, 14, 16, 26, "#6d7280"); s.box(24, 14, 16, 26, "#6d7280"); s.rect(22, 14, 4, 26, "#2b2836"); s.rect(10, 26, 28, 3, col)
    if kind == "boss": s.grid(19, 1, ["..WWWWWW..", ".WWWWWWWW.", ".WIIWWIIW.", ".WIIWWIIW.", ".WWWIIWWW.", "..WWWWWW..", "..WIWIWI.."], {"W": "#ffd0d6", "I": "#5a1420"})
    if kind == "item": s.grid(20, 1, ["...YY...", "..YYYY..", "YYYYYYYY", ".YYYYYY.", "..YYYY..", ".YY..YY."], {"Y": "#fff0b0"})
    if kind == "shop": s.oval(23.5, 4, 4, 3.5, "#ffc93c"); s.rect(23, 2, 1, 5, "#7a5210")
    return s


def gate(kind, is_open):
    """48x16, drawn as-is on the front wall and rotated for the sides."""
    col = {"combat": "#8a92a5", "boss": "#ff3d55", "item": "#ffc93c", "shop": "#4fd06b", "start": "#8a92a5"}[kind]
    s = Spr(48, 16)
    s.box(0, 0, 8, 16, "#3a3448", "#6d6486"); s.box(40, 0, 8, 16, "#3a3448", "#6d6486"); s.rect(2, 2, 4, 4, col); s.rect(42, 2, 4, 4, col); s.rect(8, 0, 32, 16, "#0d0a12")
    if is_open:
        for i in range(4): s.rect(8, i * 3, 32, 3, mix("#0d0a12", col, .32 - i * .08))
    else:
        s.box(8, 2, 32, 11, "#6d7280"); s.rect(8, 6, 32, 3, col); s.rect(23, 2, 2, 11, "#2b2836")
    return s


for t in THEMES:
    add(f"floor{t}", *[floor(t, i) for i in range(4)])
    add(f"wall{t}", *[wall_n(t, i) for i in range(3)])
    add(f"edge{t}", edge(t))
    add(f"cover{t}", cover(t, 0), cover(t, 1))
for k in ("combat", "boss", "item", "shop"):
    add("door_" + k, door(k, False), door(k, True))
    add("gate_" + k, gate(k, False), gate(k, True))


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


if __name__ == "__main__":
    room = Image.new("RGBA", (448, 160 * len(THEMES)))
    for t in THEMES:
        y0 = (t - 1) * 160
        for i in range(7):
            for j in range(2): room.paste(SHEET[f"floor{t}"][(i * 3 + j * 5) % 4], (i * 64, y0 + 40 + j * 64))
        for i in range(14): room.alpha_composite(SHEET[f"wall{t}"][(i * 5 // 3) % 3], (i * 32, y0))
        for i in range(28): room.alpha_composite(SHEET[f"edge{t}"][0], (i * 16, y0 + 144))
        for i in range(4): room.alpha_composite(SHEET[f"cover{t}"][i % 2], (96 + i * 16, y0 + 84))
        k = ("combat", "boss", "item")[(t - 1) % 3]
        room.alpha_composite(SHEET["door_" + k][0], (200, y0)); room.alpha_composite(SHEET["door_shop"][1], (300, y0)); room.alpha_composite(SHEET["gate_" + k][t % 2], (200, y0 + 144))
        room.alpha_composite(SHEET[("chest", "keeper", "hatch")[(t - 1) % 3]][0], (260, y0 + 80)); room.alpha_composite(SHEET[("chest", "keeper", "hatch")[(t - 1) % 3]][1], (340, y0 + 80))
    room.resize((448 * 2, 160 * 2 * len(THEMES)), 0).convert("RGB").save("/tmp/world.png")
