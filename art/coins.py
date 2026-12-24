"""HUD portraits (30x30) and the menu coins (74x74). Coins are struck like real quarters: one metal color,
a raised profile, lettering around the rim. The relief comes from a height map lit from the top left."""
from PIL import ImageDraw
from kit import *

N, C = 74, 36.5
FONT = {k: v.split() for k, v in dict(
    A="010 101 111 101 101", C="111 100 100 100 111", D="110 101 101 101 110", E="111 100 110 100 111", I="111 010 010 010 111", L="100 100 100 100 111",
    M="101 111 111 101 101", N="110 101 101 101 101", O="111 101 101 101 111", R="110 101 110 101 101", S="111 100 111 001 111", T="111 010 010 010 010",
    U="101 101 101 101 111", V="101 101 101 101 010").items()}
FONT["1"] = "010 110 010 010 111".split(); FONT["2"] = "111 001 111 100 111".split(); FONT["0"] = FONT["O"]; FONT["6"] = "111 100 111 101 111".split()


class Relief:
    """Heights 0-255 on a coin blank."""
    def __init__(self):
        self.im = Image.new("L", (N, N), 0); self.d = ImageDraw.Draw(self.im)

    def disc(self, r, h): self.d.ellipse((C - r, C - r, C + r, C + r), fill=h); return self
    def poly(self, h, *pts): self.d.polygon(pts, fill=h); return self
    def oval(self, h, x, y, rx, ry): self.d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=h); return self
    def rect(self, h, x, y, w, k): self.d.rectangle((x, y, x + w - 1, y + k - 1), fill=h); return self
    def line(self, h, *pts, w=1): self.d.line(pts, fill=h, width=w); return self

    def text(self, word, h, bottom=False):
        for i, ch in enumerate(word):
            if ch == " ": continue
            t = (i - (len(word) - 1) / 2) * (.185 if not bottom else -.2)
            a = -math.pi / 2 + t if not bottom else math.pi / 2 + t
            x, y = round(C + math.cos(a) * 27.3 - 1), round(C + math.sin(a) * 27.3 - 2)
            for j, row in enumerate(FONT[ch]):
                for k, bit in enumerate(row):
                    if bit == "1": self.im.putpixel((x + k, y + j), h)
        return self

    def strike(self, tint):
        """Light the height map and color it with one metal ramp."""
        ramp = [mix(tint, "#0a0810", t) for t in (.78, .58, .38, .18)] + [tint] + [mix(tint, "#fffdf0", t) for t in (.25, .5, .78)]
        s = Spr(N); p = self.im.load()
        g = lambda x, y: p[x, y] if 0 <= x < N and 0 <= y < N else 0
        for y in range(N):
            for x in range(N):
                r = math.hypot(x - C, y - C)
                if r > 35: continue
                slope = (g(x, y) - g(x - 1, y - 1)) * .5 + (g(x + 1, y + 1) - g(x, y)) * .25 + (g(x, y) - g(x - 1, y)) * .2 + (g(x, y) - g(x, y - 1)) * .2
                v = 3.1 + slope / 26 + (g(x, y) - 90) / 110
                # soft sheen across the field, like brushed metal
                v += .55 * math.cos((x + y - 46) / 9) * (1 if g(x, y) < 60 else .5)
                if r > 33.4: v = 1.2 if int(math.degrees(math.atan2(y - C, x - C)) + 360) // 5 % 2 else 4.6  # reeded edge
                s.px(x, y, ramp[max(0, min(7, int(round(v))))])
        return s


def blank():
    return Relief().disc(34, 200).disc(31.5, 40)


def cinder(r):  # profile facing left, mane blown back, fuse lit
    for k, (y, x) in enumerate(((17, 60), (24, 65), (31, 66), (38, 64), (45, 61), (51, 56))): r.poly(150 - k % 2 * 35, (34, 14 + k * 4), (x, y), (x - 6, y + 6), (38, 34 + k * 4))
    r.oval(165, 38, 24, 13, 11)
    r.poly(120, (27, 24), (25, 32), (20, 37), (24, 39), (23, 42), (25, 43), (24, 46), (28, 51), (36, 50), (37, 58), (48, 58), (47, 26))
    r.poly(170, (24, 27), (27, 16), (40, 14), (50, 24), (48, 42), (42, 36), (41, 28), (33, 25)); [r.line(110, 30 + k * 5, 17, 40 + k * 5, 33 + k * 3) for k in range(4)]
    r.line(70, 27, 32, 32, 31, w=2); r.oval(60, 29, 35, 2, 1); r.line(70, 24, 44, 30, 44); r.oval(150, 44, 41, 2, 3)
    r.line(170, 24, 44, 16, 41, w=1); r.oval(230, 15, 38, 2, 3)


def volt(r):  # hood, visor, breather
    r.poly(150, (30, 13), (44, 11), (57, 22), (60, 40), (54, 58), (30, 58), (24, 50), (20, 34), (22, 22)); r.poly(190, (30, 13), (44, 11), (55, 20), (40, 17), (27, 23))
    r.poly(85, (20, 28), (46, 26), (48, 42), (40, 54), (25, 52), (19, 40)); r.poly(225, (17, 30), (46, 28), (46, 37), (18, 38)); r.line(130, 19, 34, 45, 33)
    for k in range(5): r.rect(190, 24 + k * 4, 43, 2, 8)
    r.poly(235, (56, 14), (51, 24), (55, 24), (51, 33), (62, 21), (57, 21), (61, 14)); r.line(100, 48, 24, 53, 54)


def mortician(r):  # stovepipe hat, long straight hair, blank eye
    r.poly(135, (38, 30), (54, 30), (59, 58), (38, 58)); [r.line(190 if k % 2 else 95, 41 + k * 3, 32, 43 + k * 3, 58) for k in range(6)]
    r.poly(120, (26, 29), (24, 35), (19, 40), (23, 42), (22, 45), (24, 46), (24, 50), (30, 53), (38, 50), (38, 58), (44, 58), (44, 29))
    r.rect(185, 27, 10, 24, 17); r.rect(225, 27, 10, 24, 2); r.rect(90, 27, 22, 24, 3); r.poly(210, (17, 28), (61, 27), (60, 31), (18, 32))
    r.oval(245, 28, 37, 3, 2); r.line(60, 24, 34, 32, 33); r.line(70, 23, 47, 29, 47); r.poly(180, (30, 54), (46, 54), (50, 60), (26, 60))


def tetanus(r):  # dome, one eye, rivets, stack
    r.rect(150, 47, 11, 7, 16); r.rect(190, 45, 10, 11, 3); r.oval(155, 36, 33, 19, 19); r.rect(155, 17, 33, 39, 18); r.oval(190, 30, 21, 9, 4)
    r.rect(60, 15, 27, 26, 12); r.oval(240, 25, 33, 6, 5); r.oval(120, 25, 33, 2, 2); r.rect(200, 15, 43, 43, 3); r.rect(80, 15, 46, 43, 1)
    for x in (20, 28, 36, 44, 52): r.oval(230, x, 50, 1.5, 1.5)
    r.poly(100, (46, 28), (52, 30), (50, 36), (45, 34)); r.line(190, 27, 15, 22, 9); r.oval(230, 22, 9, 1.5, 1.5); r.rect(130, 20, 54, 33, 5)


def back(r):  # a round in a wreath
    r.rect(180, 32, 26, 10, 22); r.poly(210, (32, 26), (33, 19), (36, 15), (38, 15), (40, 19), (41, 26)); r.rect(110, 32, 26, 10, 1); r.rect(215, 31, 46, 12, 3); r.rect(80, 32, 44, 10, 1)
    for side in (-1, 1):
        for k in range(6):
            a = math.pi / 2 + side * (.45 + k * .36); x, y = C + math.cos(a) * 18, C + math.sin(a) * 18; r.oval(170 if k % 2 else 140, x, y, 3, 2.2)


TINT = {"Fire": "#f0803a", "Storm": "#a987ee", "Frost": "#9cc8e6", "Steel": "#b98a58"}
NAMES = {"Fire": ("CINDER", cinder), "Storm": ("VOLT", volt), "Frost": ("MORTICIAN", mortician), "Steel": ("TETANUS", tetanus)}
for k, (name, draw) in NAMES.items():
    # Draw the portrait full size, then shrink it so the lettering around the rim stays clear.
    art = Relief(); draw(art); k2 = round(N * .84)
    small = art.im.resize((k2, k2), Image.BILINEAR); f = blank()
    f.im.paste(small, ((N - k2) // 2, (N - k2) // 2 + 3), small.point(lambda v: 255 if v > 55 else 0)); f.d = ImageDraw.Draw(f.im)
    f.d.ellipse((C - 34, C - 34, C + 34, C + 34), outline=200, width=3); f.text(name, 190); f.text("2026", 170, True)
    b = blank(); back(b); b.text("MORE ROUNDS", 190); b.text("1 COIN", 170, True)
    add("coin_" + k, f.strike(TINT[k]).outline("#000000"), b.strike(TINT[k]).outline("#000000"))


# ---------------------------------------------------------------- HUD portraits
def face_cinder():
    s = Spr(28); H, h, hl, S, sh = "#ff8a1f", "#c94f0e", "#ffc14d", "#e8a878", "#b8704f"
    s.oval(13, 13, 13, 13, h); s.oval(14, 11, 12, 10, H); s.rect(1, 14, 6, 13, h); s.rect(2, 14, 3, 12, H); s.rect(3, 16, 1, 9, hl)
    s.rect(8, 9, 16, 14, S); s.rect(8, 9, 2, 13, sh); s.rect(10, 23, 12, 2, S); s.rect(12, 25, 9, 3, sh)
    for x, d in ((7, 4), (11, 2), (15, 3), (19, 2), (22, 5)): s.rect(x, 5, 4, 4 + d, H)
    s.line(9, 4, 19, 3, hl, 2); s.rect(11, 13, 4, 1, h); s.rect(18, 13, 5, 1, h)
    s.rect(11, 14, 4, 3, "#ffffff"); s.rect(18, 14, 4, 3, "#ffffff"); s.rect(13, 14, 2, 3, INK); s.rect(20, 14, 2, 3, INK)
    s.rect(16, 17, 2, 2, sh); s.rect(13, 20, 9, 2, "#7a2f2a"); s.rect(14, 20, 7, 1, "#ffffff")
    s.line(20, 20, 25, 17, "#d8d0c0", 1); s.rect(25, 14, 2, 3, "#ffef9e"); s.px(26, 13, "#ff4a1c"); s.line(10, 18, 12, 21, "#c23b2e")
    return s


def face_volt():
    s = Spr(28); D, d, l, P = "#2d2b45", "#1b1930", "#5a5788", "#b06bff"
    s.oval(13, 14, 12, 13, D); s.grid(3, 0, ["..ddd", ".dlDDDD", "ddlDDDDDDD"], {"d": d, "l": l, "D": D}); s.oval(10, 7, 6, 4, l); s.oval(12, 9, 7, 4, D); s.rect(3, 13, 21, 10, D); s.rect(3, 13, 3, 12, d)
    s.box(5, 11, 22, 8, "#6a35c9", P, "#3b1a80"); s.rect(7, 13, 19, 4, "#f0e0ff"); s.rect(17, 13, 7, 2, "#ffffff"); s.rect(8, 20, 16, 6, d); [s.rect(x, 21, 1, 5, l) for x in range(10, 24, 3)]
    s.rect(3, 26, 23, 2, P); s.line(3, 7, 1, 2, "#ffffff"); s.line(1, 2, 4, 0, "#ffffff")
    return s


def face_mortician():
    s = Spr(28); c, C2, K, k, H, h = "#161d33", "#26314d", "#b9cbe0", "#7f94b5", "#efe5bf", "#cdbd8c"
    s.rect(2, 11, 7, 17, H); [s.rect(x, 12, 1, 16, h) for x in (2, 5, 8)]; s.rect(21, 11, 3, 13, H); s.rect(23, 11, 1, 13, h)
    s.rect(8, 11, 13, 11, K); s.rect(10, 22, 9, 2, K); s.rect(12, 24, 6, 2, k); s.rect(9, 26, 13, 2, C2); s.rect(8, 11, 13, 2, H); s.rect(8, 13, 3, 1, H)
    s.rect(9, 14, 5, 4, k); s.rect(16, 14, 5, 4, k); s.rect(10, 15, 4, 2, "#ffffff"); s.rect(17, 15, 4, 2, "#ffffff"); s.px(9, 15, "#8fe6ff"); s.px(21, 15, "#8fe6ff"); s.px(12, 18, "#8fe6ff"); s.px(19, 18, "#8fe6ff")
    s.rect(13, 21, 6, 1, "#4f5f80")
    s.rect(6, 0, 17, 9, c); s.rect(6, 0, 17, 1, "#4d6288"); s.rect(20, 1, 2, 7, "#4d6288"); s.rect(6, 6, 17, 2, "#8fe6ff"); s.rect(1, 9, 26, 2, c); s.rect(1, 9, 26, 1, C2)
    return s


def face_tetanus():
    s = Spr(28); R, r, rl = "#c0622a", "#7a3515", "#f0a052"
    s.oval(14, 14, 13, 13, R, lambda x, y: y < 16); s.oval(10, 7, 6, 4, rl); s.rect(1, 15, 26, 9, R); s.rect(1, 15, 3, 9, r)
    s.rect(1, 22, 26, 3, "#474c5c"); s.rect(1, 22, 26, 1, "#c3cad8"); s.rect(4, 25, 20, 3, r)
    s.box(6, 9, 18, 9, "#1c141a", "#474c5c", "#0d0a10"); s.oval(17, 13, 4, 3.5, "#ffb03b"); s.oval(17, 13, 2, 2, "#fff6c8")
    for x, y in ((3, 19), (24, 19), (13, 3), (8, 20)): s.rect(x, y, 2, 2, "#c3cad8"); s.px(x + 1, y + 1, "#474c5c")
    for x, y in ((4, 11), (5, 12), (4, 13), (19, 20), (20, 20), (20, 5), (21, 6)): s.px(x, y, "#4d2210")
    s.line(5, 5, 2, 0, "#c3cad8"); s.rect(1, 0, 2, 2, "#ff3d55")
    return s


for k, f in (("Fire", face_cinder), ("Storm", face_volt), ("Frost", face_mortician), ("Steel", face_tetanus)):
    t = Spr(30); t.paste(f(), 1, 1); add("face_" + k, t.outline("#000000"))

if __name__ == "__main__":
    preview(["coin_" + k for k in NAMES], "/tmp/coins.png", 5, 4)
    preview(["face_" + k for k in NAMES], "/tmp/faces.png", 6, 4)
