"""Portraits (28x28) and the character coins (56x56) for the arcade menu."""
from kit import *


def cinder():
    s = Spr(28); H, h, hl, S, sh = "#ff8a1f", "#c94f0e", "#ffc14d", "#e8a878", "#b8704f"
    s.oval(13, 13, 13, 13, h); s.oval(14, 11, 12, 10, H); s.rect(1, 14, 6, 13, h); s.rect(2, 14, 3, 12, H); s.rect(3, 16, 1, 9, hl)
    s.rect(8, 9, 16, 14, S); s.rect(8, 9, 2, 13, sh); s.rect(10, 23, 12, 2, S); s.rect(12, 25, 9, 3, sh)
    for x, d in ((7, 4), (11, 2), (15, 3), (19, 2), (22, 5)):
        s.rect(x, 5, 4, 4 + d, H)
    s.line(9, 4, 19, 3, hl, 2)
    s.rect(11, 13, 4, 1, h); s.rect(18, 13, 5, 1, h)
    s.rect(11, 14, 4, 3, "#ffffff"); s.rect(18, 14, 4, 3, "#ffffff"); s.rect(13, 14, 2, 3, INK); s.rect(20, 14, 2, 3, INK)
    s.rect(16, 17, 2, 2, sh); s.rect(13, 20, 9, 2, "#7a2f2a"); s.rect(14, 20, 7, 1, "#ffffff")
    s.line(20, 20, 25, 17, "#d8d0c0", 1); s.rect(25, 14, 2, 3, "#ffef9e"); s.px(26, 13, "#ff4a1c")
    s.line(10, 18, 12, 21, "#c23b2e")
    return s


def volt():
    s = Spr(28); D, d, l = "#3c3a56", "#262438", "#6d6a98"
    s.oval(14, 13, 12, 12, D); s.oval(12, 7, 7, 4, l); s.rect(3, 12, 22, 10, D); s.rect(3, 13, 3, 9, d); s.rect(8, 22, 14, 4, d)
    s.box(5, 11, 21, 7, "#6a35c9", "#a86bff", "#3b1a80"); s.rect(7, 13, 17, 3, "#e2c8ff"); s.rect(17, 13, 5, 2, "#ffffff")
    for x in range(9, 23, 3):
        s.rect(x, 20, 1, 5, l)
    s.rect(1, 12, 3, 7, l); s.rect(4, 26, 21, 2, "#a86bff"); s.line(5, 6, 2, 1, l); s.rect(1, 0, 2, 2, "#e2c8ff")
    return s


def mortician():
    s = Spr(28); C, c, K, k = "#33405e", "#212a42", "#cfdcec", "#93a7c4"
    s.rect(4, 11, 5, 16, "#f4f8ff"); s.rect(4, 11, 2, 16, "#a9bbd6"); s.rect(21, 11, 2, 12, "#a9bbd6")
    s.rect(8, 11, 14, 11, K); s.rect(10, 22, 10, 2, K); s.rect(20, 12, 2, 10, k); s.rect(12, 24, 6, 2, k); s.rect(8, 26, 14, 2, c)
    s.rect(8, 11, 14, 2, "#f4f8ff"); s.rect(8, 13, 3, 1, "#f4f8ff")
    s.rect(10, 15, 4, 3, "#ffffff"); s.rect(17, 15, 4, 3, "#ffffff"); s.rect(12, 15, 2, 3, "#2f6fa8"); s.rect(19, 15, 2, 3, "#2f6fa8")
    s.rect(10, 14, 4, 1, INK); s.rect(17, 14, 4, 1, INK); s.rect(10, 18, 3, 1, k); s.rect(18, 18, 3, 1, k)
    s.rect(13, 21, 6, 1, "#6c4a66"); s.px(19, 20, "#6c4a66")
    s.rect(6, 0, 17, 9, c); s.rect(7, 0, 14, 1, C); s.rect(20, 1, 2, 7, "#5b7096"); s.rect(6, 6, 17, 2, "#8fe6ff"); s.rect(1, 9, 26, 2, c); s.rect(1, 9, 26, 1, C)
    return s


def tetanus():
    s = Spr(28); R, r, rl = "#b5622d", "#7a3b1f", "#e09a52"
    s.oval(14, 14, 13, 13, R, lambda x, y: y < 16); s.oval(10, 7, 6, 4, rl); s.rect(1, 15, 26, 9, R); s.rect(1, 15, 3, 9, r)
    s.rect(1, 22, 26, 3, "#4d5263"); s.rect(1, 22, 26, 1, "#b4bccb"); s.rect(4, 25, 20, 3, r)
    s.box(6, 9, 18, 9, "#231a22", "#4d5263", "#120e16"); s.oval(17, 13, 4, 3.5, "#ffb03b"); s.oval(17, 13, 2, 2, "#fff1b8")
    for x, y in ((3, 19), (24, 19), (13, 3), (8, 20)):
        s.rect(x, y, 2, 2, "#b4bccb"); s.px(x + 1, y + 1, "#4d5263")
    for x, y in ((4, 11), (5, 12), (4, 13), (19, 20), (20, 20), (20, 5), (21, 6)):
        s.px(x, y, "#4d2615")
    s.line(5, 5, 2, 0, "#b4bccb"); s.rect(1, 0, 2, 2, "#ff3d55")
    return s


def coin(key, face):
    s = Spr(60); c = 29.5
    if key == "Fire":  # copper with a rim of flames
        for a in range(16):
            t = a * math.pi / 8
            s.line(c + math.cos(t) * 22, c + math.sin(t) * 22, c + math.cos(t + .14) * 28, c + math.sin(t + .14) * 28, "#ffc14d" if a % 2 else "#ff6a2b", 4)
        a, b, d, inner = "#e8702a", "#ffc88a", "#8a3410", "#5a1c12"
    elif key == "Storm":  # violet, ringed with lightning studs
        for a in range(8):
            t = a * math.pi / 4 + .39
            s.rect(c + math.cos(t) * 25 - 2, c + math.sin(t) * 25 - 2, 5, 5, "#e2c8ff")
        a, b, d, inner = "#8a55e0", "#e2c8ff", "#43208f", "#1d1238"
    elif key == "Frost":  # silver octagon of ice
        for a in range(8):
            t = a * math.pi / 4
            s.line(c + math.cos(t) * 22, c + math.sin(t) * 22, c + math.cos(t) * 27, c + math.sin(t) * 27, "#e9fbff", 5)
        a, b, d, inner = "#8fb8d8", "#f4fcff", "#3f6d94", "#16263f"
    else:  # rusty gear
        for a in range(10):
            t = a * math.pi / 5
            s.line(c + math.cos(t) * 20, c + math.sin(t) * 20, c + math.cos(t) * 26, c + math.sin(t) * 26, "#8a8f9e" if a % 3 else "#b5622d", 7)
        a, b, d, inner = "#a5673a", "#f0b478", "#5d3018", "#2e1a14"
    s.oval(c, c, 25, 25, d); s.oval(c - .5, c - .5, 24, 24, a)
    s.oval(c, c, 24, 24, b, lambda x, y: x + y < 42 and math.hypot(x - c, y - c) > 21.5)
    s.oval(c, c, 20, 20, d); s.oval(c, c, 19, 19, inner)
    # stamped dots on the rim
    for i in range(24):
        t = i * math.pi / 12
        s.px(c + math.cos(t) * 22 + .5, c + math.sin(t) * 22 + .5, d if i % 2 else b)
    f = face()
    t = Spr(60); t.paste(f.outline(), 16, 18)
    for y in range(60):
        for x in range(60):
            if t.p[x, y][3] and (math.hypot(x - c, y - c) < 18.5 or y < 24):
                s.px(x, y, "#%02x%02x%02x" % t.p[x, y][:3])
    s.line(15, 24, 24, 15, mix(b, "#ffffff", .5), 1)
    return s.outline()


def back(key):
    col = {"Fire": "#e8702a", "Storm": "#8a55e0", "Frost": "#8fb8d8", "Steel": "#a5673a"}[key]
    s = Spr(60); s.oval(29.5, 29.5, 25, 25, mix(col, INK, .5)); s.oval(29, 29, 24, 24, col); s.oval(29.5, 29.5, 19, 19, mix(col, INK, .35))
    s.box(24, 16, 12, 22, "#ffc93c", "#fff0b0", "#b8801a"); s.oval(29.5, 16, 5.5, 7, "#c56a3a", lambda x, y: y < 17); s.rect(24, 36, 12, 3, "#b8801a")
    return s.outline()


for k, f in (("Fire", cinder), ("Storm", volt), ("Frost", mortician), ("Steel", tetanus)):
    add("face_" + k, f().outline())
    add("coin_" + k, coin(k, f), back(k))

if __name__ == "__main__":
    preview([a + k for a in ("coin_", "face_") for k in ("Fire", "Storm", "Frost", "Steel")], "/tmp/coins.png", 4, 4)
