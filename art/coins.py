"""The menu coins (74x74). They are struck like real quarters: one metal color,
a raised profile, lettering around the rim. The relief comes from a height map lit from the top left."""
from PIL import ImageDraw
from kit import *

N, C = 74, 36.5
FONT = {k: v.split() for k, v in dict(
    A="010 101 111 101 101", B="110 101 110 101 110", C="111 100 100 100 111", D="110 101 101 101 110", E="111 100 110 100 111", I="111 010 010 010 111", L="100 100 100 100 111",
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


def nocturne(r):  # wide hat, collar, one fang
    r.poly(90, (20, 60), (24, 46), (33, 44), (46, 46), (54, 60)); r.poly(150, (24, 50), (18, 34), (32, 46)); r.poly(130, (46, 48), (55, 38), (44, 47))
    r.oval(130, 37, 37, 11, 13); r.poly(150, (27, 34), (19, 29), (28, 41)); r.poly(170, (45, 34), (51, 39), (45, 41)); r.oval(70, 41, 35, 3, 2); r.line(200, 36, 32, 45, 31, w=2); r.line(60, 38, 45, 46, 44); r.rect(235, 41, 45, 2, 4)
    r.poly(60, (27, 30), (23, 52), (28, 54), (31, 34)); r.oval(190, 37, 27, 24, 4); r.oval(110, 37, 25, 21, 2); r.poly(180, (24, 26), (26, 12), (36, 15), (46, 11), (49, 26)); r.rect(90, 25, 22, 24, 4); r.poly(230, (32, 20), (37, 23), (42, 20), (40, 27), (37, 25), (34, 27))


def ronin(r):  # wide straw hat, scarf, a sword over the shoulder
    r.line(170, 60, 12, 46, 40, w=3); r.line(230, 60, 12, 50, 32); r.poly(120, (24, 34), (24, 44), (30, 50), (48, 50), (50, 34)); r.poly(60, (22, 33), (22, 40), (46, 40), (48, 33)); r.poly(235, (24, 34), (31, 37), (31, 39), (25, 38))
    r.poly(170, (20, 41), (50, 39), (54, 50), (48, 56), (24, 55)); r.poly(145, (48, 42), (66, 46), (60, 50), (68, 56), (50, 52)); [r.line(100, 22, 45 + k * 4, 50, 43 + k * 4) for k in range(3)]; r.poly(110, (28, 55), (50, 55), (54, 62), (24, 62))
    r.poly(185, (10, 35), (34, 13), (39, 13), (62, 33), (58, 37), (14, 38)); [r.line(130, 35 - k * 6, 14 + k * 5, 38 + k * 6, 14 + k * 5) for k in range(1, 5)]; r.poly(235, (14, 34), (34, 15), (30, 24)); r.poly(60, (18, 38), (20, 33), (22, 38)); r.poly(60, (50, 37), (53, 31), (54, 36))


def back(r):  # a round in a wreath
    r.rect(180, 32, 26, 10, 22); r.poly(210, (32, 26), (33, 19), (36, 15), (38, 15), (40, 19), (41, 26)); r.rect(110, 32, 26, 10, 1); r.rect(215, 31, 46, 12, 3); r.rect(80, 32, 44, 10, 1)
    for side in (-1, 1):
        for k in range(6):
            a = math.pi / 2 + side * (.45 + k * .36); x, y = C + math.cos(a) * 18, C + math.sin(a) * 18; r.oval(170 if k % 2 else 140, x, y, 3, 2.2)


TINT = {"Fire": "#f0803a", "Storm": "#a987ee", "Frost": "#9cc8e6", "Steel": "#b98a58", "Blood": "#d8405a", "Samurai": "#5fbf8c"}
NAMES = {"Fire": ("CINDER", cinder), "Storm": ("VOLT", volt), "Frost": ("MORTICIAN", mortician), "Steel": ("TETANUS", tetanus), "Blood": ("NOCTURNE", nocturne), "Samurai": ("RONIN", ronin)}
for k, (name, draw) in NAMES.items():
    # Draw the portrait full size, then shrink it so the lettering around the rim stays clear.
    art = Relief(); draw(art); k2 = round(N * .84)
    small = art.im.resize((k2, k2), Image.BILINEAR); f = blank()
    f.im.paste(small, ((N - k2) // 2, (N - k2) // 2 + 3), small.point(lambda v: 255 if v > 55 else 0)); f.d = ImageDraw.Draw(f.im)
    f.d.ellipse((C - 34, C - 34, C + 34, C + 34), outline=200, width=3); f.text(name, 190); f.text("2026", 170, True)
    b = blank(); back(b); b.text("MORE ROUNDS", 190); b.text("1 COIN", 170, True)
    add("coin_" + k, f.strike(TINT[k]).outline("#000000"), b.strike(TINT[k]).outline("#000000"))


if __name__ == "__main__":
    preview(["coin_" + k for k in NAMES], "/tmp/coins.png", 5, 4)
