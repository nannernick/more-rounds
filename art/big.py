"""Large 40x40 item art for cards and pickups. Every item has its own silhouette, material and color."""
from kit import *
from PIL import ImageDraw

M, D, L, W = "#8a92a5", "#4a5064", "#e6ebf5", "#ffffff"
G, g, gl = "#ffc93c", "#a8700f", "#fff3b0"
R, r, rl = "#ff4d5e", "#96203a", "#ffb8c0"
COLORS = dict(Fork="#9fc0ff", Slugs="#ffb02b", Trigger="#ff5a4a", Drill="#58d8e8", Barrel="#c98a5a", Knuckles="#ffe04a", Keg="#ff7a2b", Boots="#b0c46a",
              Energy="#4dff7a", Spinner="#4a9bff", Tags="#c8d0e0", Plate="#5a86e8", Mag="#8f8aa8", Fang="#ff3d6a", Coin="#ffd23c", Drone="#ff9a4a",
              Power="#ffc93c", Vigor="#6fe08a")


def poly(s, c, *pts): ImageDraw.Draw(s.im).polygon(pts, fill=rgb(c)); s.p = s.im.load()
def tube(s, x0, y0, x1, y1, c, w):  # shaded thick line
    s.line(x0, y0, x1, y1, mix(c, INK, .45), w); s.line(x0, y0, x1, y1, c, max(1, w - 2)); s.line(x0 - w // 4, y0 - w // 4, x1 - w // 4, y1 - w // 4, mix(c, "#ffffff", .5), 1)


def fork(s):  # ringing tuning fork
    tube(s, 20, 37, 20, 25, "#9fb0d0", 5); s.box(12, 20, 17, 6, "#9fb0d0", W, D); s.box(12, 5, 5, 17, "#9fb0d0", W, D); s.box(24, 5, 5, 17, "#9fb0d0", W, D)
    for d in (0, 4):
        for sx, x in ((-1, 9 - d), (1, 31 + d)):
            for y in range(6, 19): s.px(x + sx * (2 if 9 < y < 15 else 0), y, "#6ae0ff" if d == 0 else "#3a86c8")
    s.oval(20, 37, 3, 2, G)
def slugs(s):  # three fat shells, one standing proud
    for x, y, h in ((5, 14, 22), (27, 14, 22), (15, 7, 29)):
        s.box(x, y + 7, 9, h - 7, G, gl, g); s.rect(x + 2, y + 8, 2, h - 10, gl); s.oval(x + 4, y + 7, 4.4, 7, "#c8643a", lambda a, b: b <= y + 7); s.oval(x + 3, y + 4, 1.4, 3, "#ffc09a"); s.rect(x, y + h - 4, 9, 2, g); s.rect(x, y + h - 1, 9, 1, "#6b4408")
def trigger(s):  # guard with a glowing hair-thin trigger
    s.box(3, 5, 34, 9, D, M, INK); s.rect(6, 8, 28, 2, M); s.oval(20, 21, 14, 13, M, lambda a, b: b > 13); s.oval(20, 20, 10, 10, "#00000000", lambda a, b: b > 13); s.oval(20, 21, 14, 13, L, lambda a, b: 13 < b and a < 9 and (a - 20) ** 2 / 100 + (b - 20) ** 2 / 100 > 1)
    for k in range(13): s.rect(21 - int(math.sin(k / 12 * 3) * 4), 14 + k, 3, 1, R if k % 4 else rl)
    for x, y in ((12, 30), (30, 26), (9, 24)): s.line(x, y, x + 3, y + 3, "#ff8a5a")
def drill(s):  # spiral bit chewing forward
    s.box(2, 13, 11, 14, "#e8c23a", gl, g); s.rect(4, 16, 7, 2, INK); s.rect(4, 20, 7, 2, INK); s.box(13, 11, 5, 18, D, M, INK)
    for i in range(20):
        h = 14 - int(i * .65); s.rect(18 + i, 20 - h // 2, 1, h, "#58d8e8" if (i // 3) % 2 else "#d8fbff"); s.rect(18 + i, 20 + h // 2 - 1, 1, 1, "#1f7a8a")
    for x, y in ((37, 13), (34, 9), (38, 27), (33, 31)): s.rect(x, y, 2, 2, G)
def barrel(s):  # sawn double barrel, jagged cut
    s.box(1, 22, 13, 9, "#8f4a26", "#d08a55", "#4a2010"); poly(s, "#6b3218", (2, 30), (10, 30), (6, 38), (1, 38)); s.box(11, 18, 8, 13, D, M, INK)
    for y in (13, 21): s.box(19, y, 17, 8, M, L, D); s.oval(36, y + 4, 2.6, 4, INK); [s.px(37, y + k, L if k % 2 else D) for k in range(8)]
    for x, y in ((33, 6), (37, 9), (30, 34), (36, 35)): s.line(x, y, x + 2, y - 3, "#ffb03b", 1)
def knuckles(s):  # chunky knuckles with an impact star
    for k in range(4): s.oval(8 + k * 8, 15, 5, 6, G); s.oval(7 + k * 8, 12, 3, 2, gl); s.oval(8 + k * 8, 16, 2.6, 3, INK)
    s.box(4, 21, 32, 9, G, gl, g); s.box(9, 30, 22, 6, "#d89a1c", gl, g); [s.rect(8 + k * 6, 24, 3, 3, g) for k in range(5)]
    for a in range(5): t = -2.6 + a * .52; s.line(20 + math.cos(t) * 12, 12 + math.sin(t) * 9, 20 + math.cos(t) * 17, 12 + math.sin(t) * 13, W)
def keg(s):  # barrel with a skull and a lit fuse
    s.oval(20, 23, 15, 14, "#8a4a26"); s.rect(8, 11, 24, 24, "#8a4a26"); [s.rect(9 + k * 5, 10, 1, 26, "#5a2c14") for k in range(5)]; s.rect(9, 11, 3, 23, "#c98050")
    for y in (13, 31): s.rect(5, y, 30, 3, D); s.rect(5, y, 30, 1, L)
    s.oval(20, 21, 6, 5, "#f4ecd6"); s.rect(17, 24, 7, 4, "#f4ecd6"); s.rect(16, 20, 3, 3, INK); s.rect(22, 20, 3, 3, INK); [s.px(18 + k * 2, 27, INK) for k in range(3)]
    s.line(22, 9, 27, 4, "#d8c8a0", 2); s.oval(30, 3, 3.4, 3.4, "#ff7a2b"); s.oval(30, 3, 1.8, 1.8, gl)
def boots(s):  # combat boot, long spikes
    s.box(8, 3, 14, 20, "#6a7a3a", "#a8bc6a", "#38421c"); poly(s, "#6a7a3a", (9, 20), (22, 18), (35, 24), (36, 31), (8, 31)); s.line(22, 19, 34, 24, "#a8bc6a"); s.rect(7, 30, 30, 3, "#2a2d1a")
    for y in (7, 11, 15, 19): s.line(17, y, 23, y + 1, "#f4ecd6", 1)
    for x in range(8, 36, 5): poly(s, L, (x, 33), (x + 4, 33), (x + 2, 39)); s.line(x + 1, 33, x + 2, 38, W)
    for y in (22, 26): poly(s, L, (36, y), (36, y + 3), (39, y + 1))
def energy(s):  # glowing can bubbling over
    s.box(10, 7, 20, 30, "#1fa84e", "#9affb8", "#0c5a28"); s.rect(10, 5, 20, 3, L); s.rect(10, 36, 20, 2, M); s.rect(13, 9, 3, 26, "#6aff98"); s.oval(20, 5, 5, 1.6, D)
    poly(s, G, (22, 12), (14, 23), (19, 23), (16, 33), (27, 20), (21, 20), (25, 12)); poly(s, gl, (22, 13), (17, 21), (20, 21))
    for x, y, q in ((8, 3, 2), (15, 1, 1.5), (26, 2, 2.2), (33, 6, 1.4), (5, 9, 1.3)): s.oval(x, y, q, q, "#9affb8")
def spinner(s):  # blurred blue spinner
    s.oval(20, 20, 18, 18, "#1c3a6b"); s.oval(20, 20, 16.4, 16.4, "#00000000")
    for a in (-90, 30, 150): t = math.radians(a); tube(s, 20, 20, 20 + math.cos(t) * 10, 20 + math.sin(t) * 10, "#4a9bff", 7); s.ball(20 + math.cos(t) * 11, 20 + math.sin(t) * 11, 6.4, 6.4, "#4a9bff"); s.oval(20 + math.cos(t) * 11, 20 + math.sin(t) * 11, 2.6, 2.6, L)
    s.ball(20, 20, 5, 5, L); s.oval(20, 20, 2, 2, D); s.line(6, 8, 11, 4, W); s.line(29, 36, 34, 32, W)
def tags(s):  # engraved tags on a bead chain
    for k in range(9): s.oval(6 + k * 1.7, 2 + k * 1.3, 1, 1, L); s.oval(34 - k * 1.7, 2 + k * 1.3, 1, 1, L)
    for x, y, c in ((18, 16, "#9aa4b8"), (7, 12, "#c8d0e0")): s.oval(x + 7, y + 4, 7, 4, c); s.rect(x, y + 4, 15, 16, c); s.oval(x + 7, y + 20, 7, 4, c); s.line(x, y + 4, x, y + 20, W); s.line(x + 14, y + 4, x + 14, y + 20, D); s.oval(x + 7, y + 3, 1.6, 1.6, INK); [s.rect(x + 3, y + 8 + k * 4, 9 - k % 2 * 3, 1, D) for k in range(4)]
    s.rect(9, 30, 3, 2, r)
def plate(s):  # riot shield, dented, with a window
    s.box(6, 2, 28, 30, "#3a5fb8", "#9cc0ff", "#1c3068"); poly(s, "#3a5fb8", (6, 31), (33, 31), (28, 38), (11, 38)); s.box(10, 6, 20, 8, "#bfe6ff", W, "#5a90c0"); s.line(12, 12, 17, 7, W, 2)
    s.box(8, 17, 24, 7, "#1c3068"); [s.line(10 + k * 5, 22, 13 + k * 5, 18, G, 2) for k in range(5)]
    for x, y in ((14, 28), (24, 30), (28, 26)): s.oval(x, y, 2, 2, INK); s.px(x - 1, y - 2, L)
    for x in (8, 31): s.rect(x, 4, 1, 1, L); s.rect(x, 28, 1, 1, L)
def mag(s):  # big drum full of rounds
    s.box(14, 1, 12, 8, D, M, INK); s.rect(17, 0, 6, 3, G); s.ball(20, 23, 16, 15, "#6a6684"); s.oval(20, 23, 12, 11.4, "#2b2740")
    for a in range(10): t = a * math.pi / 5; s.oval(20 + math.cos(t) * 8.6, 23 + math.sin(t) * 8.2, 2.6, 2.6, g); s.oval(20 + math.cos(t) * 8.6, 23 + math.sin(t) * 8.2, 1.8, 1.8, G); s.px(20 + math.cos(t) * 8.6 - 1, 23 + math.sin(t) * 8.2 - 1, W)
    s.ball(20, 23, 3.6, 3.6, M)
def fang(s):  # open mouth dripping
    poly(s, R, (2, 9), (12, 3), (20, 7), (28, 3), (38, 9), (33, 13), (7, 13)); s.line(6, 8, 13, 4, rl); s.line(27, 4, 33, 7, rl); s.rect(7, 12, 26, 14, "#3a0818")
    for x, w, h in ((8, 6, 18), (26, 6, 18)): poly(s, W, (x, 12), (x + w, 12), (x + w // 2, 12 + h)); s.line(x + w - 1, 13, x + w // 2, 12 + h - 2, "#b8c4d8")
    for x in (15, 19, 23): poly(s, "#e6ebf5", (x - 1, 12), (x + 3, 12), (x + 1, 17))
    poly(s, R, (5, 26), (35, 26), (28, 34), (12, 34)); s.line(9, 27, 31, 27, rl); s.oval(11, 33, 2, 3, r); s.oval(11, 37, 1.6, 2, R); s.oval(29, 35, 1.6, 2.6, R)
def coin(s):  # four-leaf coin, sparkling
    s.ball(20, 21, 17, 17, G); s.oval(20, 21, 14, 14, g); s.oval(20, 21, 13, 13, "#ffb81c")
    for a in range(4): t = a * math.pi / 2 + .78; s.oval(20 + math.cos(t) * 5.4, 20 + math.sin(t) * 5.4, 4.6, 4.6, "#1f9b4a"); s.oval(19 + math.cos(t) * 5.4, 19 + math.sin(t) * 5.4, 2, 2, "#8affa8")
    s.line(20, 21, 23, 32, "#157a36", 2)
    for x, y, q in ((34, 5, 4), (5, 8, 3), (36, 32, 2)): s.line(x - q, y, x + q, y, W); s.line(x, y - q, x, y + q, W)
def drone(s):  # quadcopter with a gun and a happy light
    for x in (8, 32): s.rect(x - 7, 6, 15, 2, L); s.rect(x - 5, 5, 11, 1, "#aab2c4"); s.rect(x - 1, 8, 3, 5, D)
    s.line(8, 13, 14, 17, M, 3); s.line(32, 13, 26, 17, M, 3); s.box(11, 13, 18, 14, "#e8822e", "#ffd08a", "#7a3510"); s.box(14, 16, 12, 7, INK); s.rect(16, 18, 3, 3, "#4dffb0"); s.rect(22, 18, 3, 3, "#4dffb0"); s.box(18, 27, 4, 8, D, M, INK); s.rect(17, 35, 6, 2, G); s.line(13, 27, 9, 32, M, 2); s.line(27, 27, 31, 32, M, 2)


def dragon(s):
    poly(s, "#c43324", (4, 20), (12, 8), (28, 9), (38, 17), (36, 21), (22, 21)); poly(s, "#c43324", (8, 20), (20, 26), (33, 30), (30, 35), (12, 34), (3, 27)); poly(s, "#ff7a4a", (12, 10), (26, 11), (35, 17), (22, 15)); poly(s, "#5a0f14", (20, 21), (36, 21), (32, 30), (20, 26))
    for x in (24, 29, 34): poly(s, W, (x, 20), (x + 3, 20), (x + 1, 25)); poly(s, W, (x - 2, 29), (x + 1, 30), (x, 26))
    s.oval(19, 14, 3, 2.4, gl); s.rect(19, 12, 1, 5, INK); tube(s, 13, 9, 4, 1, "#e8c8a0", 4); tube(s, 18, 8, 13, 1, "#e8c8a0", 3); s.oval(35, 16, 1, 1, INK)
    for x, y in ((38, 26), (36, 30), (39, 31)): s.oval(x, y, 1.6, 1.6, "#ffb03b")
    for k in range(4): poly(s, "#8a1c1c", (3 + k, 20 + k * 3), (7 + k, 19 + k * 3), (1, 17 + k * 4))
def phoenix(s):
    for i, c in enumerate(("#c42a10", "#ff5a1c", "#ffa52b", "#ffe27a")):
        k = i * 3
        for sx in (-1, 1): poly(s, c, (20, 30 - k // 2), (20 + sx * (19 - k), 6 + k), (20 + sx * (15 - k), 20), (20 + sx * (18 - k), 25), (20 + sx * 6, 31 - k // 2))
    s.oval(20, 19, 6, 10, "#ffa52b"); s.oval(20, 18, 4, 8, "#ffe27a"); s.oval(20, 10, 4, 4, "#ffe27a"); s.rect(21, 9, 2, 2, INK); poly(s, "#ff7a1c", (23, 10), (28, 12), (23, 13)); [s.line(20, 28, x, 38, c, 2) for x, c in ((14, "#ff5a1c"), (20, "#ffe27a"), (26, "#ff5a1c"))]; [s.line(18, 6, x, 1, "#ff5a1c") for x in (14, 17, 20)]
def meteor(s):
    for w, c in ((15, "#c42a10"), (10, "#ff7a1c"), (5, "#ffe27a")): poly(s, c, (38, 0), (40, 6), (14 + w // 2, 26 + w // 2), (14 - w // 2, 26 - w // 2))
    s.ball(13, 27, 12, 12, "#6b4038"); [s.line(*a, *b, "#ffb03b", 2) for a, b in (((6, 24), (12, 28)), ((12, 28), (10, 35)), ((12, 28), (20, 25)))]; [s.oval(x, y, 2, 2, "#3a1f1c") for x, y in ((9, 19), (19, 32), (5, 31))]
def railgun(s):
    for i in range(6): s.box(4 + i * 6, 8 + (i % 2) * 2, 4, 24 - (i % 2) * 4, "#a86bff", "#f0e0ff", "#4a2299")
    s.rect(0, 18, 40, 5, "#e2c8ff"); s.rect(0, 19, 40, 3, W)
    for x, y in ((34, 12), (37, 27), (3, 13)): s.line(x, y, x + 3, y - 3, W)
def tesla(s):
    poly(s, "#5a2ab0", (20, 36), (3, 17), (5, 7), (13, 5), (20, 11), (27, 5), (35, 7), (37, 17)); poly(s, "#a86bff", (20, 32), (6, 16), (8, 9), (13, 8), (20, 15), (27, 8), (32, 9), (34, 16)); s.line(8, 12, 12, 9, W, 2)
    poly(s, W, (23, 9), (13, 22), (19, 22), (16, 33), (28, 18), (22, 18), (26, 9)); [s.line(a, b, c, d, "#e2c8ff") for a, b, c, d in ((2, 4, 6, 1), (34, 1, 39, 5), (1, 26, 6, 30), (38, 24, 33, 30))]
def blink(s):
    for i, c in enumerate(("#3b1a80", "#7a45d0", "#5ff0ff")): x = i * 9; s.oval(8 + x, 9, 5, 5, c); poly(s, c, (3 + x, 15), (13 + x, 15), (15 + x, 26), (11 + x, 37), (7 + x, 28), (2 + x, 37)); 
    s.rect(24, 8, 6, 2, W); [s.line(1, y, 1 + w, y, "#ff5ad0") for y, w in ((6, 8), (20, 6), (33, 10))]; [s.line(33, y, 39, y, W) for y in (12, 24)]
def avalanche(s):
    poly(s, "#3f93c4", (1, 37), (12, 14), (20, 26), (28, 4), (39, 37)); poly(s, "#8fe0fa", (12, 14), (20, 26), (16, 37), (1, 37)); poly(s, "#c8f4ff", (28, 4), (34, 20), (27, 37), (20, 26)); poly(s, W, (28, 4), (32, 15), (28, 13), (25, 17), (24, 14)); poly(s, W, (12, 14), (15, 20), (11, 19), (8, 23))
    for x, y, q in ((6, 34, 4), (14, 36, 5), (24, 35, 5), (34, 35, 4)): s.ball(x, y, q, q, "#dff4ff")
    for x, y in ((5, 6), (17, 7), (36, 9), (9, 11)): s.rect(x, y, 2, 2, W)
def casket(s):
    poly(s, "#3a2a34", (12, 2), (28, 2), (35, 13), (28, 38), (12, 38), (5, 13)); poly(s, "#8a6f78", (13, 4), (27, 4), (33, 13), (27, 36), (13, 36), (7, 13)); poly(s, "#0f2a3c", (15, 7), (25, 7), (29, 13), (25, 33), (15, 33), (11, 13))
    s.oval(20, 16, 7, 7, "#c8f4ff"); s.rect(13, 16, 15, 12, "#c8f4ff"); [s.rect(13 + k * 5, 28, 3, 3, "#8fd8f0") for k in range(3)]; s.rect(16, 14, 3, 5, INK); s.rect(22, 14, 3, 5, INK); s.oval(20, 23, 2, 2.6, INK); s.line(15, 12, 17, 10, W)
def winter(s):
    s.oval(20, 16, 15, 14, "#dff4ff"); s.rect(10, 26, 21, 9, "#dff4ff"); s.oval(14, 12, 6, 5, W)
    for x in (13, 27): s.oval(x, 18, 4.4, 5, "#17456a"); s.oval(x, 18, 2.2, 2.6, "#5fe6ff"); s.px(x, 17, W)
    poly(s, "#17456a", (20, 22), (17, 27), (23, 27)); [s.rect(11 + k * 4, 30, 2, 8 - abs(2 - k), "#8fd0ec") for k in range(5)]
    for x, h in ((6, 7), (12, 10), (19, 13), (26, 10), (32, 7)): poly(s, "#8fe0fa", (x - 2, 8), (x + 4, 8), (x + 1, 9 - h)); s.line(x + 1, 9 - h, x, 7, W)
def twin(s):
    for y in (2, 21):
        s.box(1, y, 13, 16, "#c0622a", "#f0a052", "#7a3515"); s.oval(7, y + 8, 4, 4, INK); s.oval(7, y + 8, 3, 3, "#f4ecd6"); s.line(7, y + 8, 9, y + 6, R); s.box(14, y + 1, 4, 14, D, M, INK)
        for k in range(4): s.rect(18, y + 2 + k * 3, 17, 2, "#b4bccb" if k % 2 else M); s.rect(18, y + 2 + k * 3, 17, 1, L)
        s.box(34, y + 1, 4, 14, D, M, INK); s.oval(39, y + 8, 2, 4, G)
def meltdown(s):
    s.oval(20, 20, 18, 18, "#1c3a10"); s.oval(20, 20, 16, 16, "#8aff3c"); [poly(s, INK, (20 + math.cos(a) * 5, 20 + math.sin(a) * 5), (20 + math.cos(a - .5) * 15, 20 + math.sin(a - .5) * 15), (20 + math.cos(a + .5) * 15, 20 + math.sin(a + .5) * 15)) for a in (-1.57, .52, 2.62)]; s.oval(20, 20, 4, 4, INK); s.oval(20, 20, 2.4, 2.4, "#eaffd0")
    s.line(8, 11, 12, 7, W, 2); [s.oval(x, y, q, q, "#8aff3c") for x, y, q in ((4, 4, 2), (36, 6, 1.6), (35, 35, 2.2), (10, 37, 1.5))]
def redhot(s):
    for x, y, h in ((5, 14, 24), (16, 8, 30), (27, 14, 24)):
        for k in range(h): c = ("#fff6d0", "#ffd23c", "#ff8a1c", "#ff4a1c", "#b02010")[min(4, k * 5 // h)]; w = min(9, 3 + k * 2); s.rect(x + 4 - w // 2, y + k, w, 1, c)
        s.rect(x + 1, y + h - 4, 8, 1, INK)
    for x, y in ((9, 8), (20, 1), (31, 7), (36, 12), (2, 11)): s.line(x, y, x + 1, y - 3, "#ff9a2b", 2)


def vein(s):  # an open hand, veins lit up
    P, p = "#d9cfe2", "#9a8cae"; s.rect(9, 17, 21, 14, P); [s.rect(x, y, 4, 34 - y - 14, P) for x, y in ((9, 7), (14, 3), (19, 2), (24, 5))]; poly(s, P, (28, 18), (36, 11), (38, 15), (30, 28)); s.rect(12, 30, 15, 8, P); s.rect(12, 34, 15, 4, "#2c2036"); s.rect(12, 34, 15, 1, R)
    for pts in (((19, 34), (19, 24), (14, 16), (11, 9)), ((19, 24), (20, 5)), ((19, 26), (26, 16), (26, 8)), ((18, 28), (30, 22), (35, 14)), ((16, 5), (15, 18))): [s.line(*pts[i], *pts[i + 1], "#d8183c", 2) for i in range(len(pts) - 1)]
    s.oval(19, 24, 3.4, 3.4, "#ff3a5a"); s.px(18, 23, W); [s.oval(x, y, 1.4, 2, "#ff3a5a") for x, y in ((6, 30), (33, 32), (36, 25))]
def colony(s):  # one big bat and its small friends
    c, d = "#5a3470", "#2f1a40"
    for m in (-1, 1): poly(s, d, (20, 14), (20 + m * 8, 6), (20 + m * 19, 5), (20 + m * 17, 20), (20 + m * 13, 17), (20 + m * 10, 24), (20 + m * 6, 20), (20 + m * 2, 27)); poly(s, c, (20, 15), (20 + m * 8, 8), (20 + m * 17, 7), (20 + m * 15, 16), (20 + m * 9, 16), (20 + m * 4, 22)); s.line(20 + m * 3, 14, 20 + m * 16, 7, "#d8183c")
    s.ball(20, 19, 7, 8, c); poly(s, c, (14, 14), (14, 5), (19, 12)); poly(s, c, (26, 14), (26, 5), (21, 12)); s.rect(15, 16, 4, 3, "#ff3a5a"); s.rect(22, 16, 4, 3, "#ff3a5a"); s.px(16, 16, W); s.px(23, 16, W); s.rect(17, 23, 2, 4, W); s.rect(22, 23, 2, 4, W)
    for x, y in ((7, 31), (32, 32), (20, 36)): s.oval(x, y, 2, 2, c); s.line(x - 5, y - 2, x, y, c, 2); s.line(x + 5, y - 2, x, y, c, 2); s.px(x, y, "#ff3a5a")
def noon(s):  # black sun over a sheriff's star
    s.oval(20, 18, 17, 17, "#ff8a2b"); s.oval(20, 18, 15, 15, "#ffc93c"); s.oval(20, 18, 12, 12, "#2a0a18"); [s.line(20 + math.cos(a * .785) * 13, 18 + math.sin(a * .785) * 13, 20 + math.cos(a * .785) * 19, 18 + math.sin(a * .785) * 19, gl, 2) for a in range(8)]
    pts = [(20 + math.cos(-1.57 + k * math.pi / 5) * (11 if k % 2 == 0 else 5), 19 + math.sin(-1.57 + k * math.pi / 5) * (11 if k % 2 == 0 else 5)) for k in range(10)]; poly(s, G, *pts); [s.oval(*pts[k], 1.6, 1.6, gl) for k in range(0, 10, 2)]; s.oval(20, 19, 3, 3, "#d8183c"); s.px(19, 18, W); poly(s, "#3a1c28", (0, 39), (6, 33), (34, 33), (39, 39))


def moon(s):  # a crescent, cut clean off
    s.oval(19, 20, 17, 17, "#1f8f5c"); s.oval(19, 20, 15.6, 15.6, "#e9fff2"); s.oval(26, 16, 14, 14, "#16203a"); [s.oval(x, y, r, r, "#a8dcc0") for x, y, r in ((8, 22, 2.4), (13, 30, 1.8), (6, 15, 1.4))]
    for x, y in ((27, 9), (33, 16), (24, 17)): s.rect(x, y, 2, 2, W)
    poly(s, "#58e08a", (2, 36), (36, 2), (39, 1), (5, 38)); s.line(4, 36, 37, 3, W)
def oni(s):  # the mask, still smiling
    for m in (-1, 1): poly(s, "#e8d8b0", (20 + m * 7, 10), (20 + m * 17, 0), (20 + m * 14, 13)); s.line(20 + m * 15, 3, 20 + m * 12, 10, "#fff8e0")
    poly(s, "#8a1420", (4, 13), (12, 7), (28, 7), (36, 13), (34, 28), (26, 38), (14, 38), (6, 28)); poly(s, "#d8283a", (6, 13), (13, 8), (27, 8), (34, 13), (32, 26), (25, 35), (15, 35), (8, 26)); s.rect(14, 9, 12, 2, "#ff7a80")
    for m in (-1, 1): poly(s, INK, (20 + m * 3, 19), (20 + m * 13, 13), (20 + m * 12, 20), (20 + m * 5, 22)); s.rect(20 + m * 8 - 2, 17, 4, 3, "#58e08a"); s.rect(20 + m * 8 - 1, 17, 2, 2, W); poly(s, "#8a1420", (20 + m * 2, 16), (20 + m * 14, 9), (20 + m * 14, 12), (20 + m * 3, 19))
    poly(s, "#ff6a74", (20, 18), (24, 25), (16, 25)); s.rect(11, 27, 18, 6, INK); [s.rect(12 + k * 3, 27, 2, 3, W) for k in range(6)]; [s.rect(13 + k * 3, 31, 2, 2, W) for k in range(5)]
    for m in (-1, 1): poly(s, G, (20 + m * 7, 33), (20 + m * 11, 33), (20 + m * 10, 23))
def mirror(s):  # polished steel, and a bullet that has changed its mind
    poly(s, "#56627e", (4, 32), (26, 2), (38, 10), (16, 39)); poly(s, "#a9c4e4", (6, 31), (26, 5), (35, 11), (16, 36)); poly(s, "#eef6ff", (8, 30), (22, 11), (26, 14), (11, 33)); poly(s, W, (24, 9), (27, 6), (31, 9), (28, 12)); s.line(17, 35, 36, 11, "#58e08a", 2)
    s.line(20, 16, 25, 22, "#56627e"); s.line(25, 22, 22, 27, "#56627e")
    s.oval(9, 9, 5, 5, "#7a1a30"); s.oval(9, 9, 4, 4, "#ff3d55"); s.oval(8, 8, 2, 2, W); s.line(17, 17, 13, 13, "#ff8aa0", 2); [s.line(x, y, x - 3, y - 2, gl) for x, y in ((20, 8), (10, 20))]


def power(s):  # a cog running far too hot
    s.oval(20, 20, 15, 15, "#ff7a2b"); [s.box(20 + math.cos(a * .785) * 15 - 3, 20 + math.sin(a * .785) * 15 - 3, 7, 7, "#ff9a3d") for a in range(8)]; s.oval(20, 20, 12, 12, "#ffc93c"); s.oval(20, 20, 9, 9, "#2a1420"); poly(s, W, (23, 9), (13, 22), (19, 22), (16, 32), (28, 17), (21, 17))
def vigor(s):  # a bolted plate with a plus
    poly(s, "#4a5568", (20, 2), (36, 8), (34, 26), (20, 38), (6, 26), (4, 8)); poly(s, "#8c9ab4", (20, 5), (33, 10), (31, 25), (20, 35), (9, 25), (7, 10)); s.rect(17, 11, 7, 18, "#6fe08a"); s.rect(12, 16, 17, 7, "#6fe08a"); s.rect(17, 11, 7, 2, "#c8ffd4"); [s.oval(x, y, 1.6, 1.6, W) for x, y in ((11, 12), (30, 12), (12, 25), (29, 25))]


F = globals()
import icons
for name in list(COLORS) + ["Dragon", "Phoenix", "Meteor", "Railgun", "Tesla", "Blink", "Avalanche", "Casket", "Winter", "Twin", "Meltdown", "RedHot", "Vein", "Colony", "Noon", "Moon", "Oni", "Mirror"]:
    s = Spr(40); F[name.lower()](s); add("big_" + name, s.outline().thick())
    if name in ("Vein", "Colony", "Noon", "Moon", "Oni", "Mirror", "Power", "Vigor"): t = Spr(20); t.im = s.im.resize((20, 20), 0); t.p = t.im.load(); add("icon_" + name, t.outline())

# ---------------------------------------------------------------- gun parts: card icon and attachment on the big gun in one
def p_heavy(s):  # fat muzzle brake
    s.box(1, 9, 6, 7, D, M, INK); s.box(6, 5, 16, 14, M, L, D); [s.rect(9 + k * 5, 7, 2, 10, INK) for k in range(3)]; s.rect(6, 5, 2, 14, G); s.rect(21, 8, 1, 8, INK)
def p_vented(s):  # slim pipe with glowing vents
    s.box(1, 8, 21, 8, "#6f7f9f", L, D); [(s.oval(5 + k * 5, 12, 1.6, 2.4, "#ff7a2b"), s.px(5 + k * 5, 12, gl)) for k in range(4)]; s.box(19, 6, 3, 12, D, M, INK)
    for x in (6, 12, 17): s.px(x, 5, "#ffb03b"); s.px(x + 1, 3, "#ff7a2b")
def p_needle(s):  # long tapered spike
    s.box(0, 8, 6, 8, D, M, INK); [s.rect(6 + k, 12 - max(1, 6 - k // 3) // 2, 1, max(1, 6 - k // 3), "#bdf4ff" if k % 5 else "#58d8e8") for k in range(17)]; s.rect(7, 10, 8, 1, W); s.rect(2, 11, 2, 2, "#58d8e8")
def p_bayonet(s):  # blade under the muzzle
    s.box(0, 5, 14, 6, M, L, D); s.rect(12, 6, 2, 4, INK); s.box(2, 11, 5, 5, "#7a4a2a", "#b07a4a", "#4a2810"); poly(s, L, (7, 12), (19, 12), (23, 15), (7, 17)); s.line(8, 12, 19, 12, W); s.line(8, 17, 20, 15, D); s.rect(15, 14, 4, 1, R)
def p_extended(s):  # long curved magazine
    for k in range(20): x = 7 + int((k / 19) ** 2 * 6); s.rect(x, 2 + k, 9, 1, "#5a6480"); s.rect(x, 2 + k, 2, 1, "#94a2c4"); s.rect(x + 8, 2 + k, 1, 1, "#343c54"); (s.rect(x + 4, 2 + k, 3, 1, G) if k % 4 in (1, 2) else None)
    s.rect(6, 1, 11, 2, L); s.rect(12, 21, 11, 2, D)
def p_quick(s):  # short magazine with a pull loop
    s.box(7, 2, 10, 14, "#3a4258", "#7f8cac", INK); s.rect(9, 5, 6, 2, "#4dff7a"); s.rect(9, 9, 6, 2, "#4dff7a"); s.oval(12, 18, 6, 5, G); s.oval(12, 18, 3.4, 2.6, "#00000000"); s.rect(8, 14, 8, 2, g)
def p_hollow(s):  # clip of red tipped rounds
    for k in range(3): x = 4 + k * 6; s.box(x, 7, 5, 10, G, gl, g); s.oval(x + 2, 6, 2.2, 4, R); s.rect(x + 1, 3, 2, 2, INK)
    s.box(2, 14, 20, 7, D, M, INK); s.rect(5, 17, 14, 1, R)
def p_leech(s):  # glass vial with a mouth
    s.box(6, 1, 12, 4, M, L, D); s.oval(12, 13, 7.4, 9, "#ffc0cc"); s.oval(12, 14, 6, 7.4, "#c81e46"); s.oval(12, 9.5, 5, 1.8, "#ff6a86"); s.rect(8, 9, 2, 7, "#ffe4ea"); [poly(s, W, (8 + k * 3, 16), (10 + k * 3, 16), (9 + k * 3, 19)) for k in range(3)]; s.px(14, 12, "#ff9ab0")
def p_stock(s):  # stitched cushion
    s.box(4, 3, 15, 18, "#8a5a34", "#c08a58", "#55331a"); s.rect(15, 3, 5, 18, "#3a3240"); s.rect(16, 4, 1, 16, "#6a5f78")
    for y in range(5, 20, 4): s.rect(6, y, 2, 1, "#f0d8a8"); s.rect(12, y, 2, 1, "#f0d8a8")
    s.oval(10, 12, 1.6, 1.6, "#55331a")
def p_tape(s):  # pistol grip wrapped in bright tape
    poly(s, "#2f3448", (7, 2), (17, 2), (15, 21), (4, 21))
    for k in range(5): y = 4 + k * 4; s.line(6 - k * .4, y + 2, 16 - k * .4, y, "#35d6c0" if k % 2 == 0 else "#1c9c90", 2)
    s.line(16, 7, 21, 5, "#35d6c0", 2); s.rect(6, 1, 12, 2, M)
def p_coil(s):  # copper coil around a charged rod
    s.rect(10, 1, 4, 21, "#e8d8ff"); s.rect(11, 1, 1, 21, W)
    for k in range(5): s.oval(12, 4 + k * 4, 7, 2.2, "#d8813a"); s.rect(6, 3 + k * 4, 6, 1, "#ffc48a"); s.rect(10, 5 + k * 4, 4, 1, "#b06bff")
    for x, y in ((2, 6), (21, 10), (3, 17), (20, 19)): s.line(x, y, x + 2, y - 2, "#c79bff")
def p_holster(s):  # leather holster with a small pistol
    s.box(5, 1, 12, 5, M, L, D); s.rect(4, 3, 5, 6, "#2f3448"); poly(s, "#7a4524", (6, 7), (19, 7), (16, 22), (8, 22)); s.line(6, 8, 18, 8, "#c07a44"); [s.px(8 + k // 3, 10 + k * 2, "#f0d8a8") for k in range(6)]; s.oval(13, 11, 1.6, 1.6, G); s.rect(17, 9, 2, 4, "#55301a")
for name in ("Heavy", "Vented", "Needle", "Bayonet", "Extended", "Quick", "Hollow", "Leech", "Stock", "Tape", "Coil", "Holster"):
    s = Spr(26); o = Spr(24); F["p_" + name.lower()](o); s.paste(o, 1, 1); add("part_" + name, s.outline().thick())

# ---------------------------------------------------------------- shop goods, same size as the item art
def sh_item(s):  # taped-up box with a question mark
    s.box(4, 13, 32, 24, "#a8653a", "#d99a66", "#6b3a20"); poly(s, "#8a4f2a", (4, 13), (9, 5), (31, 5), (36, 13)); poly(s, "#c98a5a", (5, 12), (9, 6), (18, 6), (17, 12)); s.rect(17, 5, 6, 32, "#e8d8a0"); s.rect(17, 5, 1, 32, W); s.rect(4, 13, 32, 1, "#5a2c14")
    s.box(9, 17, 22, 17, "#5a2c14", "#3a1a0a", "#8a4f2a"); s.grid(13, 18, ["..GGGGGG..", ".GGllllGG.", ".GG....GG.", ".......GG.", ".....GGG..", "....GGG...", "....GG....", "..........", "....GG....", "....GG...."], {"G": G, "l": gl})
    for x, y in ((3, 6), (35, 4), (38, 18)): s.line(x - 1, y, x + 1, y, gl); s.line(x, y - 1, x, y + 1, gl)
def sh_upgrade(s):  # wrench over a bolt, with an arrow up
    s.oval(28, 11, 10, 10, M); s.oval(27, 10, 8, 8, "#b4bccb"); poly(s, "#00000000", (29, 11), (24, 0), (40, 0), (40, 8)); s.oval(28, 11, 4, 4, "#00000000")
    for i in range(20): s.rect(21 - i, 16 + i, 7, 2, "#b4bccb"); s.rect(21 - i, 16 + i, 2, 1, W); s.rect(26 - i, 16 + i, 2, 2, D)
    s.oval(6, 34, 5, 5, M); s.oval(6, 34, 2, 2, INK); poly(s, "#4dff7a", (30, 22), (39, 31), (34, 31), (34, 38), (26, 38), (26, 31), (21, 31)); poly(s, "#c8ffd8", (30, 22), (34, 26), (26, 31), (22, 31)); s.rect(26, 36, 9, 2, "#1fa84e")
def sh_repair(s):  # meat can, lid peeled open
    s.box(6, 14, 28, 23, "#d8dee8", W, M); s.oval(20, 14, 14, 5, M); s.oval(20, 14, 12, 3.6, "#c8485a"); s.oval(17, 13, 6, 1.6, rl); s.oval(20, 37, 14, 2, M); s.rect(6, 18, 28, 15, R); s.rect(6, 18, 3, 15, rl); s.rect(31, 18, 3, 15, r)
    s.rect(18, 20, 5, 11, W); s.rect(15, 23, 11, 5, W); poly(s, "#b4bccb", (30, 12), (33, 1), (39, 3), (36, 14)); s.line(33, 2, 31, 11, W); s.oval(36, 3, 2.4, 2.4, G); s.oval(36, 3, 1, 1, INK)
def sh_secondary(s):  # green army crate with a gun sticking out
    s.box(8, 6, 20, 6, M, L, D); s.box(26, 4, 5, 9, D, M, INK); s.rect(12, 3, 7, 3, D); s.oval(31, 8, 1.4, 2.6, INK); poly(s, "#7a4a2a", (9, 11), (15, 11), (13, 17), (7, 17))
    s.box(3, 14, 34, 23, "#4f6b3a", "#8fb06a", "#28381c"); s.rect(3, 20, 34, 2, "#28381c"); s.rect(4, 22, 32, 1, "#6f8f4c"); s.box(15, 17, 10, 9, G, gl, g); s.rect(19, 20, 2, 4, INK)
    for x in (5, 31): s.rect(x, 14, 3, 23, "#3a5228"); s.rect(x, 14, 1, 23, "#7a9a55")
    [poly(s, G if k % 2 else INK, (9 + k * 4, 34), (13 + k * 4, 34), (15 + k * 4, 30), (11 + k * 4, 30)) for k in range(4)]
for name in ("Item", "Upgrade", "Repair", "Secondary"): s = Spr(40); F["sh_" + name.lower()](s); add("big_" + name, s.outline().thick())

# ---------------------------------------------------------------- lighting and new effects
import random
s = Spr(64)
for y in range(64):
    for x in range(64):
        d = math.hypot(x - 31.5, y - 31.5) / 32
        if d < 1: s.p[x, y] = (255, 255, 255, int((1 - d) ** 1.6 * 8 + ((x + y) % 2) * .5) * 30)
add("glow", s)
s = Spr(96, 54)  # darkness around the edge of the screen, stretched to fit
for y in range(54):
    for x in range(96):
        d = max(0, math.hypot((x - 47.5) / 60, (y - 26.5) / 36) - .52); s.p[x, y] = (0, 0, 0, min(210, int(d * 14 + ((x + y) % 2) * .5) * 34))
add("vignette", s)
def spike(f):
    s = Spr(18, 34); h = (10, 24, 32, 30)[f]; poly(s, "#8fe0fa", (3, 33), (14, 33), (9, 33 - h)); poly(s, "#e9fbff", (5, 33), (9, 33), (9, 33 - h)); s.line(12, 32, 9, 34 - h, "#3f93c4"); return s.outline("#17456a")
add("spike", *[spike(f) for f in range(4)])
def pillar(f):
    rng = random.Random(f); s = Spr(20, 40)
    for y in range(40):
        k = y / 39; w = int((3 + 7 * k ** .6) * (.8 + .3 * math.sin(y * .7 + f * 1.6))); x = 10 + int(math.sin(y * .35 + f * 1.6) * 2 * (1 - k))
        s.rect(x - w, y, w * 2, 1, "#ff4a1c") if k > .1 else None; w2 = int(w * .62); s.rect(x - w2, y, w2 * 2, 1, "#ffa52b") if k > .3 else None; w3 = int(w * .3); s.rect(x - w3, y, w3 * 2, 1, "#fff0a0") if k > .55 else None
    return s
add("pillar", *[pillar(f) for f in range(4)])
def blob(seed, w, h, c):
    rng = random.Random(seed); s = Spr(w, h)
    for _ in range(9): q = rng.uniform(2, h * .32); s.oval(rng.uniform(q * 1.6, w - q * 1.6), rng.uniform(q, h - q), q * 1.5, q, c)
    return s
add("splat", *[blob(k, 26, 16, "#ffffff") for k in range(4)])
s = Spr(12); s.grid(0, 0, [".....R......", "....RR..R...", "...ROR.RR...", "..ROOR.ROR..", ".ROOOORROR..", ".ROYYOOOOR..", "ROYYYYOYOOR.", "ROYWWYYYYOR.", "ROYWWWWYYOR.", ".ROYWWWYOR..", "..RROOORR..."], {"R": "#ff4a1c", "O": "#ff9a2b", "Y": "#ffe27a", "W": "#ffffff"}); add("st_burn", s.outline("#000000"))
s = Spr(13); [s.line(6, 6, 6 + math.cos(a * math.pi / 3) * 5, 6 + math.sin(a * math.pi / 3) * 5, "#c8f4ff") for a in range(6)]; [s.px(6 + math.cos(a * math.pi / 3 + .4) * 4, 6 + math.sin(a * math.pi / 3 + .4) * 4, "#6fd8ff") for a in range(6)]; s.rect(5, 5, 3, 3, W); add("st_ice", s.outline("#000000"))
s = Spr(14, 9); s.rect(0, 4, 14, 1, W); s.rect(3, 3, 8, 3, W); s.rect(5, 2, 4, 5, W); add("spark", s)
s = Spr(18, 12); s.rect(0, 1, 18, 10, "#ff8ad0"); s.rect(0, 1, 18, 1, "#ffd0ec"); s.rect(0, 10, 18, 1, "#b8408a"); [s.px(x, y, None) for x in (0, 17) for y in (5, 6)]; [s.px(12, 2 + k * 2, "#b8408a") for k in range(4)]; s.grid(4, 3, ["..X..", "XXXXX", ".XXX.", ".X.X."], {"X": W}); add("ticket", s.outline().thick())
SECOND = [n for n in SHEET if n.startswith(("big_", "part_"))] + ["glow", "vignette", "spike", "pillar", "splat", "st_burn", "st_ice", "spark", "ticket"]

if __name__ == "__main__":
    preview([n for n in SHEET if n.startswith("big_")], "/tmp/big.png", 4, 8)
    preview([n for n in SHEET if n.startswith("part_")], "/tmp/parts.png", 8, 6)
    preview(["spike", "pillar", "st_burn", "st_ice", "spark", "glow", "splat"], "/tmp/fx2.png", 3, 10)
