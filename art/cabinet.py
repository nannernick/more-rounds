"""Pixel font, MORE ROUNDS! logo and the arcade cabinet."""
from kit import *

COLS = """
0000000000 00005F0000 0007000700 147F147F14 242A7F2A12 2313086462 3649562050 0008070300 001C224100 0041221C00 2A1C7F1C2A 08083E0808
0080703000 0808080808 0000606000 2010080402 3E5149453E 00427F4000 7249494946 2141494D33 1814127F10 2745454539 3C4A494931 4121110907
3649494936 464949291E 0000140000 0040340000 0008142241 1414141414 0041221408 0201590906 3E415D594E 7C1211127C 7F49494936 3E41414122
7F4141413E 7F49494941 7F09090901 3E41415173 7F0808087F 00417F4100 2040413F01 7F08142241 7F40404040 7F021C027F 7F0408107F 3E4141413E
7F09090906 3E4151215E 7F09192946 2649494932 03017F0103 3F4040403F 1F2040201F 3F4038403F 6314081463 0304780403 6159494D43 007F414100 0204081020 0041417F00
""".split()
WIDTHS = []


def bits(i):
    h = COLS[i]
    return [[int(h[x * 2:x * 2 + 2], 16) >> y & 1 for x in range(5)] for y in range(7 + 1)]


def glyph(i):
    g = bits(i); used = [x for x in range(5) if any(r[x] for r in g)]
    a, b = (used[0], used[-1]) if used else (0, 1)
    s = Spr(7, 10)
    for y, r in enumerate(g):
        for x in range(a, b + 1):
            if r[x]: s.px(x - a + 1, y + 1, "#ffffff")
    WIDTHS.append(b - a + 1 if used else 2)
    return s.outline(INK, True)


add("font", *[glyph(i) for i in range(len(COLS))])


def logo():
    """Chunky extruded letters. The Os are revolver cylinders."""
    s = Spr(214, 76)
    def word(text, y, top, mid, low, z=4):
        x = (214 - sum(5 * z + z - 1 + (6 if c == "O" else 0) for c in text)) // 2 + 1
        cells = []
        for ch in text:
            if ch == "O": cells.append((x, None))
            else: cells.append((x, bits(ord(ch) - 32)))
            x += 5 * z + z - 1 + (6 if ch == "O" else 0)
        for depth in range(4, -1, -1):
            for x, g in cells:
                if g is None:
                    cx, cy = x + 12 + depth, y + 14 + depth
                    s.oval(cx, cy, 13, 13, "#5a1420" if depth else "#5d6272")
                    if not depth:
                        s.ball(cx, cy, 12, 12, "#aab2c2")
                        for a in range(6):
                            t = a * math.pi / 3; s.oval(cx + math.cos(t) * 7.5, cy + math.sin(t) * 7.5, 3, 3, INK); s.oval(cx + math.cos(t) * 7.5, cy + math.sin(t) * 7.5, 2, 2, "#ffc93c")
                        s.oval(cx, cy, 2, 2, INK)
                    continue
                for j in range(7):
                    for i in range(5):
                        if g[j][i]:
                            X, Y = x + i * z + depth, y + j * z + depth
                            s.rect(X, Y, z, z, "#5a1420" if depth else (top if j < 2 else mid if j < 5 else low))
                            if not depth and (j == 0 or not g[j - 1][i]): s.rect(X, Y, z, 1, "#ffffff")
    word("MORE", 4, "#fff0b0", "#ffc93c", "#ff9a2b")
    word("ROUNDS!", 40, "#ffb0b8", "#ff4d5e", "#c42a48")
    # bullet holes
    for x, y in ((66, 22), (150, 55), (31, 60)):
        s.oval(x, y, 2, 2, INK); s.px(x - 2, y - 2, "#ffffff"); s.px(x + 3, y + 1, "#ffffff")
    return s.outline(INK, True)


add("logo", logo())


def cabinet():
    """212x270, front view. Screen hole 156x62 at (28,86). Coin slot centered at (106,222)."""
    s = Spr(212, 270); B, b, l = "#2b2440", "#1c172c", "#4a3f6b"
    s.box(8, 2, 196, 268, B, l, b)
    s.box(0, 8, 14, 170, "#ff4d5e", "#ffb0b8", "#a3243a"); s.box(198, 8, 14, 170, "#ff4d5e", "#ffb0b8", "#a3243a")
    for y in range(14, 176, 20):  # side lightning stripes
        for x in (3, 201): s.rect(x, y, 8, 8, "#ffc93c"); s.rect(x + 2, y + 2, 4, 4, "#fff0b0")
    # marquee
    s.box(16, 4, 180, 74, "#141022", "#ffc93c", "#b8801a"); s.box(18, 6, 176, 70, "#3a1230", "#7a2a55", "#1c0a1a")
    for i in range(60, 0, -12): s.oval(106, 41, i * 1.4, i * .55, mix("#3a1230", "#8a2a5a", (72 - i) / 90))
    for i in range(22): s.rect(20 + i * 8, 7, 3, 2, "#fff0b0" if i % 2 else "#ff9a2b"); s.rect(20 + i * 8, 73, 3, 2, "#ff9a2b" if i % 2 else "#fff0b0")
    # screen bezel
    s.box(18, 79, 176, 76, "#15121f", "#4a3f6b", "#0b0912"); s.box(24, 82, 164, 70, "#2f2a40", "#0b0912", "#6d6486"); s.rect(28, 86, 156, 62, "#0a1f18")
    # control deck, tilted toward you
    for i in range(30):
        w = 184 + i // 2 * 2; s.rect(106 - w // 2, 156 + i, w, 1, mix("#5a4c85", "#33294f", i / 30))
    s.rect(14, 156, 184, 1, "#a99ad8"); s.rect(0, 185, 212, 4, b)
    s.oval(52, 175, 13, 6, INK); s.rect(50, 158, 5, 16, "#8a92a5"); s.rect(50, 158, 2, 16, "#dfe5f0"); s.ball(52, 156, 7, 7, "#ff4d5e")
    for x, y, c in ((110, 168, "#ffc93c"), (128, 164, "#4a9bff"), (146, 168, "#4fd06b"), (116, 179, "#ff7a2b"), (134, 176, "#b78bff"), (152, 180, "#ff4d5e")):
        s.oval(x, y + 2, 7, 4, INK); s.oval(x, y, 6, 3.5, mix(c, INK, .3)); s.oval(x, y - 1, 6, 3, c); s.oval(x - 2, y - 2, 2, 1, "#ffffff")
    # coin door
    s.box(56, 193, 100, 72, "#4d5263", "#9aa2b3", "#2b2f3c"); s.box(60, 197, 92, 64, "#3a3f4e", "#2b2f3c", "#6d7486")
    s.box(84, 202, 44, 38, "#6d7486", "#c8cfdd", "#33384a"); s.box(90, 207, 32, 28, "#c42a48", "#ff8a96", "#6b1428")
    s.rect(103, 210, 6, 22, INK); s.rect(105, 212, 2, 18, "#000000"); s.rect(102, 209, 8, 1, "#ffd0d6")
    s.box(86, 245, 40, 13, INK, "#6d7486"); s.rect(88, 247, 36, 4, "#1c1a26")
    for x, y in ((63, 200), (146, 200), (63, 255), (146, 255)): s.ball(x, y, 2, 2, "#9aa2b3")
    s.rect(8, 266, 196, 4, b)
    return s


add("cabinet", cabinet())
s = Spr(32); s.rect(0, 0, 32, 32, "#1d1430")
for x, y, c in ((4, 5, "#ff4d5e"), (20, 3, "#4a9bff"), (12, 16, "#ffc93c"), (26, 20, "#b78bff"), (3, 25, "#4fd06b")): s.rect(x, y, 4, 2, c); s.rect(x + 1, y - 1, 2, 4, c)
s.line(16, 26, 21, 30, "#ff7a2b"); s.line(8, 10, 12, 8, "#67d8ff"); add("carpet", s)
s = Spr(32, 48); s.rect(0, 0, 32, 48, "#120d20"); s.rect(0, 47, 32, 1, "#ff4d8a"); s.rect(0, 45, 32, 1, "#4a1a3a"); [s.rect(x, 0, 1, 45, "#181229") for x in (0, 16)]; add("arcwall", s)

s = Spr(11, 12); s.rect(3, 1, 5, 1, "#c8cfdd"); s.rect(2, 2, 2, 4, "#c8cfdd"); s.rect(7, 2, 2, 4, "#8a92a5"); s.box(1, 5, 9, 6, "#ffc93c", "#fff0b0", "#a8700f"); s.rect(5, 7, 1, 3, INK); add("lock", s.outline())

if __name__ == "__main__":
    im = Image.new("RGBA", (230, 380), rgb("#3a3f55")); im.alpha_composite(SHEET["cabinet"][0], (9, 0)); im.alpha_composite(SHEET["logo"][0], (8, 280)); im.resize((690, 1140), 0).convert("RGB").save("/tmp/cab.png")
    preview(["font"], "/tmp/font.png", 5, 20)
