"""Enemies: <Kind>_move x4, <Kind>_wind x2. Bosses are 80x80 with _move x4 and _wind x2."""
from kit import *


def chaser(i, wind=False):
    s = Spr(28); b = [0, 1, 0, 1][i % 4]
    R, D = "#d8455f", "#3b2f42"
    for k, x in enumerate((5, 10, 16, 21)):  # scuttling legs
        up = (i + k) % 2 * 2
        s.line(x, 17 + b, x + (-3 if k < 2 else 3), 21 - up, "#8a8f9e", 2); s.line(x + (-3 if k < 2 else 3), 21 - up, x + (-4 if k < 2 else 4), 25 - up, "#5d6272", 2)
    s.oval(14, 15 + b, 9, 6, D); s.oval(14, 13 + b, 8, 5, R); s.oval(12, 11 + b, 5, 2, "#ff8a96")
    s.rect(14, 14 + b, 9, 3, INK); s.rect(16, 14 + b, 2, 2, "#ffe27a"); s.rect(20, 14 + b, 2, 2, "#ffe27a")
    # mandibles, wide open when biting
    o = 3 if wind else b
    s.line(20, 18 + b, 25, 18 + b - o + 1, "#d5dae6", 2); s.line(20, 20 + b, 25, 21 + b + (o if wind else 0), "#8a8f9e", 2)
    s.line(9, 9 + b, 7, 5 + b, "#8a8f9e"); s.px(7, 4 + b, "#ffe27a")
    return s.outline()


def shooter(i, wind=False):
    s = Spr(30); b = [0, 1, 0, 1][i % 4]
    Y, D = "#e0a83a", "#454055"
    f = [2, 0, -2, 0][i % 4]
    s.rect(11 - f, 21, 3, 6, "#5d6272"); s.rect(16 + f, 21, 3, 6, "#8a8f9e"); s.rect(10 - f, 26, 5, 2, D); s.rect(15 + f, 26, 5, 2, "#6d6890")
    s.box(9, 13 + b, 12, 9, D, "#6d6890"); s.box(8, 12 + b, 14, 3, Y); s.rect(12, 17 + b, 4, 3, "#ff5a6e" if wind else "#7a3b4a")
    s.box(10, 4 + b, 11, 8, Y, "#ffd98a", "#a87420"); s.rect(14, 7 + b, 8, 3, INK); s.rect(17, 7 + b, 3, 2, "#ff5a6e")
    s.line(12, 4 + b, 11, 1 + b, "#8a8f9e")
    s.box(16, 16 + b, 11 if not wind else 9, 4, "#8a8f9e"); s.rect(26 if not wind else 24, 15 + b, 2, 6, "#5d6272")
    if wind:
        s.oval(27, 18 + b, 2, 2, "#ffb0b8"); s.px(27, 18 + b, "#ffffff")
    return s.outline()


def charger(i, wind=False):
    s = Spr(38, 34); b = [0, 1, 0, 1][i % 4]
    P, D = "#8f5be0", "#33293f"
    for x in (11, 24):
        s.ball(x, 27, 5, 5, "#5d6272"); a = i * .8 + x
        s.line(x, 27, x + math.cos(a) * 3, 27 + math.sin(a) * 3, "#d5dae6")
    s.box(5, 9 + b, 24, 16, D, "#5a4a70"); s.box(7, 6 + b, 18, 8, P, "#c9a8ff"); s.rect(9, 8 + b, 8, 1, "#e9dcff")
    s.rect(20, 14 + b, 8, 4, INK); s.rect(23, 15 + b, 4, 2, "#ff5a6e" if wind else "#ffe27a")
    for j in range(3):
        s.box(3 - j % 2, 11 + b + j * 4, 4, 3, "#8a8f9e")
        if wind:
            s.rect(0, 11 + b + j * 4, 2, 2, "#ffb03b")
    s.grid(28, 8 + b, ["ll....", "lMM...", "lMMM..", "lMMMM.", "lMMMMM", "lMMMMM", "lMMMMd", "lMMMd.", "lMMd..", "lMd...", "dd....", ], {"l": "#e6ebf5", "M": "#9aa2b3", "d": "#5d6272"})
    s.rect(28, 19 + b, 4, 5, "#ffc93c"); s.line(28, 19 + b, 31, 23 + b, INK)
    return s.outline()


def exploder(i, wind=False):
    s = Spr(26, 30); b = [0, 1, 2, 1][i % 4]; f = [2, 0, -2, 0][i % 4]
    G = "#ff5a4a" if wind and i % 2 else "#4fd06b"
    s.rect(9 - f, 23, 3, 5, "#454055"); s.rect(14 + f, 23, 3, 5, "#6d6890")
    s.ball(13, 16 + b, 9, 9, G)
    s.rect(4, 15 + b, 18, 3, "#33293f"); s.rect(4, 15 + b, 18, 1, "#5a4a70")
    s.rect(12, 11 + b, 3, 5, "#fff6d0"); s.rect(17, 11 + b, 3, 5, "#fff6d0"); s.rect(13, 13 + b, 2, 3, INK); s.rect(18, 13 + b, 2, 3, INK)
    s.rect(12, 20 + b, 8, 2, INK); [s.px(12 + k * 2, 20 + b, "#fff6d0") for k in range(4)]
    s.rect(11, 5 + b, 4, 3, "#8a8f9e"); s.line(13, 4 + b, 16, 2 + b, "#d8d0c0")
    s.rect(16, 0 + b, 2, 2, "#ffffff" if i % 2 else "#ffb03b")
    return s.outline()


def warden(i, wind=False):
    s = Spr(80); b = [0, 1, 2, 1][i % 4]; f = [3, 0, -3, 0][i % 4]
    D, M, R = "#3a3448", "#7d8494", "#ff3d55"
    s.box(24 - f, 58, 12, 17, "#4d5263"); s.box(44 + f, 58, 12, 17, M); s.box(21 - f, 71, 18, 6, D); s.box(42 + f, 71, 18, 6, "#56506a")
    s.box(17, 26 + b, 46, 36, D, "#6d6486"); s.box(21, 30 + b, 38, 28, "#4d4760", "#6d6486")
    # jail-cell chest with the core behind bars
    s.rect(29, 34 + b, 24, 19, INK); s.ball(41, 43 + b, 8, 8, "#ffd0d8" if wind else R)
    for x in range(30, 53, 5):
        s.rect(x, 33 + b, 2, 21, "#b4bccb"); s.rect(x + 1, 33 + b, 1, 21, "#5d6272")
    for x, y in ((20, 29), (58, 29), (20, 57), (58, 57)):
        s.rect(x, y + b, 2, 2, "#b4bccb")
    # shoulders with spikes, arms with ball cannons
    for x, d in ((12, -1), (66, 1)):
        s.ball(x, 31 + b, 9, 8, M)
        for k in range(3):
            s.line(x + (k - 1) * 5, 24 + b, x + (k - 1) * 5 + d, 18 + b, "#e6ebf5", 2)
        s.box(x - 5, 38 + b, 10, 14, "#4d5263"); s.ball(x, 56 + b, 7, 7, R if wind else "#5d6272"); s.oval(x + 2, 57 + b, 3, 3, INK)
    # head: riot helmet and a single red visor
    s.box(28, 9 + b, 26, 18, M, "#d5dae6"); s.rect(28, 7 + b, 22, 3, "#5d6272"); s.box(34, 15 + b, 21, 6, INK)
    s.rect(38, 16 + b, 14, 4, R); s.rect(46, 16 + b, 4, 2, "#ffffff"); s.rect(32, 23 + b, 20, 2, "#4d5263")
    s.box(37, 2 + b, 8, 6, "#3d7dff" if i % 2 else R, "#ffffff")
    return s.outline()


def grinder(i, wind=False):
    s = Spr(80); b = i % 2; a0 = i * .4
    O, D, M = "#e8821e", "#3a3040", "#8a8f9e"
    # treads
    s.box(6, 56, 58, 18, D, "#6d6486")
    for k in range(7):
        s.box(8 + (k * 9 + i * 2) % 56, 57, 5, 3, "#6d7280"); s.box(8 + (k * 9 - i * 2) % 56, 70, 5, 3, "#5d6272")
    for x in (15, 35, 55):
        s.ball(x, 65, 5, 5, "#5d6272"); s.px(x, 65, "#ffffff")
    s.box(8, 24 + b, 46, 34, O, "#ffc27a", "#9c4f0e")
    for k in range(6):  # hazard stripes
        s.line(10 + k * 8, 56 + b, 14 + k * 8, 51 + b, INK, 3)
    s.box(12, 11 + b, 26, 16, O, "#ffc27a", "#9c4f0e"); s.box(17, 15 + b, 20, 8, INK)
    s.rect(21, 17 + b, 5, 4, "#ffffff" if wind else "#ffe27a"); s.rect(30, 17 + b, 5, 4, "#ffffff" if wind else "#ffe27a")
    s.line(20, 14 + b, 27, 17 + b, "#9c4f0e", 2); s.line(36, 14 + b, 30, 17 + b, "#9c4f0e", 2)
    for x in (12, 18):
        s.box(x, 2 + b, 4, 11, "#5d6272"); s.rect(x, 0, 4, 2, "#a9a6b3" if i % 2 else "#ffb03b")
    # tooth grille
    s.rect(16, 34 + b, 28, 13, INK)
    for k in range(5):
        o = 2 if wind else 0
        for j in range(5 - o):
            s.rect(17 + k * 5 + j // 2 + 1, 34 + b + j, max(1, 4 - j), 1, "#e6ebf5"); s.rect(17 + k * 5 + j // 2 + 1, 46 + b - j, max(1, 4 - j), 1, "#b4bccb")
    # giant sawblade
    cx, cy = 60, 40 + b
    for t in range(12):
        a = a0 + t * math.pi / 6
        s.line(cx + math.cos(a) * 13, cy + math.sin(a) * 13, cx + math.cos(a + .18) * 18, cy + math.sin(a + .18) * 18, "#e6ebf5", 3)
    s.ball(cx, cy, 14, 14, "#ffb0a0" if wind else "#aab2c2"); s.oval(cx, cy, 9, 9, M); s.ball(cx, cy, 5, 5, "#ff3d55")
    for t in range(4):
        a = a0 + t * math.pi / 2
        s.rect(cx + math.cos(a) * 9 - 1, cy + math.sin(a) * 9 - 1, 3, 3, "#4d5263")
    return s.outline()


def motherboard(i, wind=False):
    s = Spr(80); b = [0, 1, 2, 1][i % 4]
    G, D, T = "#1f7a55", "#123f33", "#4dffb0"
    # dangling cables
    for k, x in enumerate((20, 29, 38, 47, 56)):
        w = math.sin(i * 1.57 + k) * 3
        c = ["#ff5a6e", "#ffc93c", "#5fa8ff", "#b78bff", "#ff8a1f"][k]
        s.line(x, 56 + b, x + w, 66, c, 2); s.line(x + w, 66, x - w, 74, mix(c, INK, .3), 2); s.rect(x - w - 1, 74, 4, 3, "#d5dae6")
    # circuit board wings
    for m in (0, 1):
        t = Spr(80)
        t.box(2, 22 + b, 20, 30, G, "#4fc48f", D)
        for k in range(4):
            t.line(4, 26 + b + k * 6, 12 + k, 26 + b + k * 6, T if (k + i) % 4 else "#ffffff"); t.box(13, 24 + b + k * 7, 5, 4, "#262438")
        t.rect(0, 28 + b, 3, 3, "#ffc93c"); t.rect(0, 40 + b, 3, 3, "#ffc93c")
        s.paste(t.flip() if m else t, 0, 0)
    # CRT head
    s.box(17, 8 + b, 46, 40, "#c9c0a8", "#f4ecd6", "#8a8270"); s.box(21, 12 + b, 38, 30, INK)
    s.rect(23, 14 + b, 34, 26, "#0d3b2c" if not wind else "#5a1420")
    e = "#ff5a6e" if wind else T
    for y in range(14, 40, 3):
        s.rect(23, y + b, 34, 1, mix("#0d3b2c" if not wind else "#5a1420", INK, .35))
    # one big angry eye
    s.oval(40, 27 + b, 13, 8, e); s.oval(40, 27 + b, 11, 6, "#eafff5"); s.oval(41 + (i % 4 - 1), 27 + b, 5, 5, e); s.oval(41 + (i % 4 - 1), 27 + b, 2, 3, INK)
    s.line(26, 16 + b, 38, 20 + b, e, 2); s.line(55, 16 + b, 43, 20 + b, e, 2)
    s.rect(25, 44 + b, 14, 2, "#5a5446"); s.rect(52, 44 + b, 3, 2, "#ff3d55"); s.rect(57, 44 + b, 2, 2, T)
    s.box(26, 48 + b, 28, 9, "#8a8270", "#c9c0a8"); [s.rect(29 + k * 4, 50 + b, 2, 5, "#4d483c") for k in range(6)]
    s.line(30, 8 + b, 24, 1, "#8a8f9e", 2); s.line(50, 8 + b, 56, 1, "#8a8f9e", 2)
    s.rect(22, 0, 4, 3, e); s.rect(55, 0, 4, 3, e)
    return s.outline()


for k, d in (("Chaser", chaser), ("Shooter", shooter), ("Charger", charger), ("Exploder", exploder), ("Warden", warden), ("Grinder", grinder), ("Motherboard", motherboard)):
    add(k + "_move", *[d(i).thick() for i in range(4)])
    add(k + "_wind", d(0, True).thick(), d(1, True).thick())

if __name__ == "__main__":
    preview([k + "_" + a for k in ("Chaser", "Shooter", "Charger", "Exploder") for a in ("move", "wind")], "/tmp/en.png", 5, 6)
    preview([k + "_" + a for k in ("Warden", "Grinder", "Motherboard") for a in ("move", "wind")], "/tmp/boss.png", 3, 6)
