"""The playable characters, drawn at twice the resolution of everything else and shown at half size.
Each has its own body, run, dash, idle quirk and taunt. Frames: _idle x6, _run x8, _back x6 (running away from where they aim), _dash x2, _quirk x8, _taunt x8, _cast x4, _throw x2, _hurt x1,
_tired x2 (almost dead), _up x1 (on one knee), _down x2, and _hand and _arm for the hand on the gun barrel.
Everything faces right. Canvas 88 wide, 72 tall (96 x 80 for Tetanus); the feet stand at FEET."""
import random
from kit import *
from PIL import ImageDraw

TAU = math.tau
LIGHT = (-.48, -.68, .55)


def tones(c, warm="#fff0c4", cool="#1c1038"):  # dark to light, shadows lean purple and highlights lean warm
    return [mix(c, cool, .62), mix(c, cool, .36), c, mix(c, warm, .3), mix(c, warm, .62)]


PAD = 16  # room around the canvas for hair, hats and scarves


class Fine(Spr):
    def __init__(self, w, h=None, pad=PAD): super().__init__(w + pad * 2, (h or w) + pad * 2); self.pad = pad
    def px(self, x, y, c): super().px(math.floor(x) + self.pad, math.floor(y) + self.pad, c)
    def dot(self, x, y, n, t, bias=0.):
        d = n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2] + bias; self.px(x, y, t[0 if d < -.12 else 1 if d < .28 else 2 if d < .7 else 3 if d < .93 else 4])
    def limb(self, x0, y0, x1, y1, r0, r1, c, bias=0.):  # shaded capsule
        t = tones(c) if isinstance(c, str) else c; r = max(r0, r1) + 1; dx, dy = x1 - x0, y1 - y0; q = dx * dx + dy * dy or 1
        for y in range(int(min(y0, y1) - r), int(max(y0, y1) + r) + 1):
            for x in range(int(min(x0, x1) - r), int(max(x0, x1) + r) + 1):
                k = max(0, min(1, ((x - x0) * dx + (y - y0) * dy) / q)); rr = r0 + (r1 - r0) * k; ox, oy = x - x0 - dx * k, y - y0 - dy * k; d = math.hypot(ox, oy)
                if d <= rr: self.dot(x, y, (ox / rr, oy / rr, math.sqrt(max(0, 1 - (d / rr) ** 2))), t, bias)
        return self
    def blob(self, cx, cy, rx, ry, c, bias=0., where=None):
        t = tones(c) if isinstance(c, str) else c
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                nx, ny = (x - cx) / rx, (y - cy) / ry; d = nx * nx + ny * ny
                if d <= 1 and (not where or where(x, y)): self.dot(x, y, (nx, ny, math.sqrt(1 - d)), t, bias)
        return self
    def poly(self, c, *pts): ImageDraw.Draw(self.im).polygon([(round(x) + self.pad, round(y) + self.pad) for x, y in pts], fill=rgb(c)); self.p = self.im.load(); return self
    def plate(self, x, y, w, h, c):  # metal panel with a bevel
        t = tones(c); x, y = round(x), round(y); self.rect(x, y, w, h, t[2]); self.rect(x, y, w, 1, t[4]); self.rect(x, y + 1, 1, h - 1, t[3]); self.rect(x + w - 1, y + 1, 1, h - 1, t[1]); self.rect(x + 1, y + h - 1, w - 1, 1, t[0]); return self
    def edge(self):
        self.pad = 0; return self.outline(INK).outline("#000000").outline("#000000")


# pose: x/y body offset, lean (head ahead of hips), legs (front, back) as (dx, lift), t = animation phase 0-1, and flags
def pose(**k): return dict(dict(x=0, y=0, lean=0, legs=((3, 0), (-4, 0)), t=0., blink=False, arm=None, look=0, fx=0), **k)
def stride(t, reach, lift):  # foot path for one leg: sweeps back on the ground, lifts coming forward
    a = t * TAU; return (math.cos(a) * reach, max(0, -math.sin(a)) * lift)


def leg(s, hip, foot, r, cloth, boot, bw=9, dark=False, knee=1.5):
    c, b = (mix(cloth, "#1c1038", .35), mix(boot, "#1c1038", .35)) if dark else (cloth, boot)
    mx, my = (hip[0] + foot[0]) / 2 + knee + (foot[0] - hip[0]) * .1, (hip[1] + foot[1]) / 2 - 1
    s.limb(*hip, mx, my, r, r * .9, c); s.limb(mx, my, foot[0], foot[1] - 4, r * .9, r * .72, c)
    t = tones(b); x, y = round(foot[0]), round(foot[1]); s.rect(x - 3, y - 6, bw - 2, 5, t[2]); s.rect(x - 3, y - 6, bw - 2, 1, t[4]); s.rect(x - 3, y - 2, bw, 3, t[1]); s.rect(x - 3, y - 3, bw, 1, t[3]); s.rect(x - 3, y + 1, bw, 1, t[0])


def arm(s, a, b, c, r, col, hand, hr=3):  # shoulder, elbow, hand
    s.limb(*a, *b, r, r * .85, col); s.limb(*b, *c, r * .85, r * .7, col); s.blob(*c, hr, hr, hand)


FEET = 62


# ------------------------------------------------ CINDER: broad, bare chested, a bonfire for hair
def cinder(p):
    s = Fine(88, 72); t = p["t"]; bx, by = 42 + p["x"], p["y"]; hx, hy = bx - 1 + p["lean"], 21 + by
    SK, PANT, BOOT = "#dd9166", "#4c3a58", "#33262c"; w = lambda k, a=1.: math.sin(t * TAU + k) * a
    # mane: overlapping tongues of flame streaming behind, hot at the root and dark at the tips
    drag = p["fx"]  # how hard the wind pulls
    for i in range(9):
        k = i / 8; ang = 2.35 + k * 1.5; ln = 17 + 8 * math.sin(k * math.pi) + drag * (1.5 - k * .5); sway = w(i * .9, 2.2 + drag * .15)
        x0, y0 = hx - 3 - k * 3, hy - 9 + k * 12; x1, y1 = x0 - ln * math.sin(ang * .8) - drag, y0 - 7 * math.cos(ang) + sway - drag * .3 + k * 5
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2 - 2 + sway * .5
        c = ("#ff9426", "#f0681a", "#ff8420")[i % 3]; s.limb(x0, y0, mx, my, 6.4, 4.8, c, .05); s.limb(mx, my, x1, y1, 4.8, .8, mix(c, "#b3241a", .5), 0)
        s.line(x0 - 2, y0 - 1, mx, my - 1, "#ffc95a")
    for i in range(5):  # loose embers
        a = (t + i * .37) % 1; s.rect(hx - 17 - a * 16 - drag, hy - 6 + i * 5 - a * 9, 2 if a < .5 else 1, 2 if a < .5 else 1, "#ffd76a" if a < .5 else "#ff6a2b")
    (f, fl), (b, bl) = p["legs"]
    leg(s, (bx - 4, 45 + by), (bx - 4 + b, FEET - bl), 5, PANT, BOOT, 10, True); leg(s, (bx + 4, 45 + by), (bx + 3 + f, FEET - fl), 5.4, PANT, BOOT, 11)
    s.plate(bx + 5 + f * .4, 50 + by * .5 - fl * .4, 5, 5, "#6b5478")  # cargo pocket
    # v-shaped torso
    if p["arm"]: arm(s, (bx - 9, 33 + by), *p["arm"][1], 3.8, mix(SK, "#1c1038", .22), SK)
    else: s.limb(bx - 9, 34 + by, bx - 6, 42 + by, 4, 3.2, mix(SK, "#1c1038", .25))
    for y in range(29, 46): k = (y - 29) / 16; half = 11.5 - 4.2 * k; [s.dot(x, y + by, ((x - bx) / (half + .5), -.25 + k * .5, .75), tones(SK)) for x in range(round(bx - half), round(bx + half) + 1)]
    sh = tones(SK)
    s.line(bx - 7, 37 + by, bx, 38 + by, sh[1]); s.line(bx + 1, 38 + by, bx + 8, 36 + by, sh[1]); s.line(bx + 1, 32 + by, bx + 1, 44 + by, sh[1])
    for y in (40, 43): s.line(bx - 4, y + by, bx + 6, y + by, sh[1])
    s.rect(bx - 6, 32 + by, 5, 2, sh[4]); s.rect(bx + 3, 32 + by, 4, 2, sh[4])
    for x, y in ((-8, 40), (-7, 41), (-8, 42), (-6, 43), (-7, 44), (-6, 41)): s.px(bx + x, y + by, "#b03428")  # burn scar
    s.line(bx - 9, 30 + by, bx + 6, 45 + by, "#3a2a34", 3); [s.rect(bx - 8 + k * 4, 31 + k * 4 + by, 2, 3, "#ff4a3c" if k % 2 else "#d8d0c0") for k in range(4)]  # flare bandolier
    s.rect(bx - 8, 45 + by, 17, 3, "#2a1d26"); s.rect(bx + 2, 45 + by, 4, 3, "#ffc14d"); s.px(bx + 3, 46 + by, "#6b4408")
    s.blob(bx + 9, 33 + by, 4.6, 4.4, SK, .06)
    # head
    s.blob(hx + 1, hy + 1, 10.5, 10.5, SK, .05); s.rect(hx + 1, hy + 8, 9, 3, sh[2]); s.rect(hx + 2, hy + 11, 7, 1, sh[1])
    for i in range(8):  # spiky fringe
        x = hx - 9 + i * 2.6; s.limb(x, hy - 7, x + 2 + w(i, .8), hy - 14 - (i % 3) * 3 + abs(i - 3), 4, .7, ("#ff9426", "#ffb03c", "#f0681a")[i % 3], .1)
    s.limb(hx - 9, hy - 5, hx - 10, hy + 5, 3.6, 2, "#e85f16"); s.limb(hx - 6, hy - 7, hx + 9, hy - 7, 3.2, 2.4, "#ff9426", .12); s.poly("#ff8420", (hx - 5, hy - 6), (hx + 1, hy - 6), (hx - 2, hy - 1))
    ex = p["look"]
    if p["blink"]: s.line(hx + 1, hy + 2, hx + 4, hy + 2, INK); s.line(hx + 8, hy + 2, hx + 10, hy + 2, INK)
    else:
        for x, ww in ((1, 4), (8, 3)): s.rect(hx + x, hy, ww, 4, "#ffffff"); s.rect(hx + x + ww - 2 + min(0, ex), hy, 2, 4, "#7a1f10"); s.px(hx + x + ww - 2, hy, "#ffb03b"); s.line(hx + x, hy + 4, hx + x + ww - 1, hy + 4, sh[1])
        s.line(hx, hy - 3, hx + 5, hy - 1, "#6b2a14", 2); s.line(hx + 7, hy - 1, hx + 11, hy - 3, "#6b2a14", 2)
    s.rect(hx + 4, hy + 7, 6, 2, "#6b1f1c"); s.rect(hx + 5, hy + 7, 4, 1, "#ffffff"); s.px(hx - 1, hy + 5, "#c25a40"); s.px(hx, hy + 6, "#c25a40"); s.rect(hx - 3, hy + 1, 2, 4, sh[1])
    if p["blink"] != "blow":  # match between his teeth
        s.line(hx + 10, hy + 7, hx + 15, hy + 5, "#e8dcc0"); s.rect(hx + 15, hy + 3, 3, 3, "#ff6a2b"); s.rect(hx + 16, hy + 1 + (int(t * 12) % 2), 2, 3, "#ffd76a"); s.px(hx + 16, hy + 3, "#ffffff")
    if p["arm"]: arm(s, (bx + 9, 34 + by), *p["arm"][0], 4.2, SK, SK, 3.6)
    if p["arm"] and "ball" in p: x, y, r = p["ball"]; s.blob(x, y, r, r, "#ff6a1c", .3); s.blob(x, y - r * .2, r * .62, r * .7, "#ffc63c", .4); s.blob(x, y, r * .3, r * .35, "#fff6d0", .5); [s.rect(x + math.cos(a + t * 9) * r * 1.2, y + math.sin(a + t * 9) * r * 1.2 - 2, 2, 2, "#ffb03b") for a in (0, 2, 4)]
    return s


# ------------------------------------------------ VOLT: wiry, hunched, all blade legs and torn scarf
def volt(p):
    s = Fine(88, 72); t = p["t"]; bx, by = 41 + p["x"], p["y"]; hx, hy = bx + 3 + p["lean"], 22 + by; w = lambda k, a=1.: math.sin(t * TAU + k) * a
    SUIT, HOOD, P = "#38355c", "#443f70", "#b06bff"; d = p["fx"]
    for j, (oy, ln) in enumerate(((0, 26), (4, 20))):  # two long scarf tails
        prev = (bx - 3, 33 + by + oy)
        for i in range(1, 9): k = i / 8; q = (bx - 3 - ln * k - d * k, 33 + by + oy + math.sin(t * TAU * 1 + k * 5 + j) * (1 + 4 * k) + k * 6 * (1 - d / 14)); s.limb(*prev, *q, 3.4 - k * 1.5, 3.2 - k * 1.7, (P, "#8a48dc")[j], .08); prev = q
        s.poly("#6a35c9", (prev[0] + 1, prev[1] - 2), (prev[0] - 5, prev[1] - 2), (prev[0] - 1, prev[1]), (prev[0] - 5, prev[1] + 3), (prev[0] + 1, prev[1] + 2))
    # tesla coil on the back
    cx, cy = bx - 11 + p["lean"] * .4, 15 + by; s.limb(cx + 2, cy + 20, cx, cy + 2, 2.4, 1.8, "#9aa2b8"); [s.rect(cx - 3 + k * .3, cy + 4 + k * 4, 8, 2, "#e8b04a" if k % 2 else "#b8781f") for k in range(4)]; s.blob(cx, cy - 1, 4.4, 4.4, "#d9c2ff", .25)
    rng = random.Random(int(t * 8) + 5)
    for _ in range(3):  # arcs off the coil
        x, y = cx, cy - 1
        for _ in range(4): nx, ny = x + rng.randint(-5, 4), y - rng.randint(0, 4); s.line(x, y, nx, ny, "#ffffff" if rng.random() < .5 else "#d0a8ff"); x, y = nx, ny
    # digitigrade blade legs
    for (dx, lift), dark, hipx in ((p["legs"][1], True, -3), (p["legs"][0], False, 3)):
        c = "#262444" if dark else SUIT; h = (bx + hipx, 45 + by); f = (bx + hipx + dx, FEET - lift); k = (h[0] + 5 + dx * .35, 51 + by * .5 - lift * .4); a = (f[0] - 5, f[1] - 8)
        s.limb(*h, *k, 4, 3, c); s.limb(*k, *a, 2.8, 2, c); s.limb(*a, f[0] + 1, f[1], 1.8, 1.4, "#8a8fb0" if not dark else "#5a5d80"); s.line(f[0] - 1, f[1] + 1, f[0] + 7, f[1] + 1, "#d8dcf0" if not dark else "#8a8fb0", 2); s.rect(k[0] - 1, k[1] - 1, 3, 3, P if not dark else "#6a35c9")
    # narrow armored torso, bent forward
    if p["arm"]: arm(s, (bx - 5, 34 + by), *p["arm"][1], 2.6, "#262444", "#5a5788", 2.4)
    s.limb(bx, 44 + by, bx + 1 + p["lean"] * .5, 33 + by, 6, 7.6, SUIT); s.limb(bx + 2, 44 + by, bx + 3 + p["lean"] * .5, 35 + by, 3, 4.4, "#4d497d", .1)
    s.grid(round(bx + p["lean"] * .4), 34 + by, ["....XX", "...XX.", "..XX..", ".XXXXX", "...XX.", "..XX..", ".XX...", ".X...."], {"X": "#f4e8ff" if int(t * 8) % 3 else P}); s.rect(bx - 6, 45 + by, 12, 2, "#8a8fb0"); s.rect(bx - 6, 46 + by, 12, 1, "#4a4d70")
    s.limb(bx - 6, 31 + by, bx + 9 + p["lean"] * .4, 32 + by, 4, 4, P, .05); s.line(bx - 7, 34 + by, bx + 9, 35 + by, "#6a35c9")  # scarf at the neck
    # long hood with a hooked tip, visor from edge to edge
    s.poly(tones(HOOD)[1], (hx - 9, hy + 9), (hx - 11, hy - 6), (hx - 16 - d * .4, hy - 15 + w(0, 1.2)), (hx - 4, hy - 13), (hx + 9, hy - 6), (hx + 12, hy + 6), (hx + 4, hy + 11)); s.blob(hx, hy, 11, 11, HOOD, .02); s.limb(hx - 5, hy - 8, hx - 16 - d * .4, hy - 14 + w(0, 1.2), 5, .8, HOOD, .06); s.limb(hx - 2, hy - 9, hx + 8, hy - 6, 2.4, 1.6, "#6a64a4", .15)
    s.poly("#120f22", (hx - 4, hy - 4), (hx + 11, hy - 4), (hx + 13, hy + 2), (hx + 10, hy + 9), (hx - 1, hy + 9)); ey = hy + 1
    if p["blink"] == "x": [s.line(hx + a, ey - 2, hx + a + 4, ey + 2, "#ffffff") or s.line(hx + a + 4, ey - 2, hx + a, ey + 2, "#ffffff") for a in (-1, 6)]
    elif p["blink"] == "happy": [s.line(hx + a, ey + 1, hx + a + 2, ey - 2, "#f4e8ff", 2) or s.line(hx + a + 2, ey - 2, hx + a + 5, ey + 1, "#f4e8ff", 2) for a in (-2, 6)]
    elif p["blink"]: s.rect(hx - 3, ey, 15, 1, P)
    else: s.rect(hx - 3, ey - 2, 15, 5, "#8a48dc"); s.rect(hx - 3, ey - 1, 15, 3, "#e2c4ff"); g = round(((t * 2) % 1) * 11); s.rect(hx - 3 + g, ey - 1, 4, 3, "#ffffff"); s.line(hx + 12, ey - 2, hx + 14, ey - 3, P)
    for k in range(3): s.rect(hx + 1 + k * 3, hy + 6, 2, 1, "#5a5788")  # breather
    if p["arm"]: arm(s, (bx + 6, 35 + by), *p["arm"][0], 2.8, SUIT, "#8a8fb0", 2.6)
    if "spark" in p: x, y = p["spark"]; s.blob(x, y, 3.5, 3.5, "#d9c2ff", .4); [s.line(x, y, x + rng.randint(-9, 9), y + rng.randint(-9, 9), "#ffffff") for _ in range(4)]
    return s


# ------------------------------------------------ MORTICIAN: a tall narrow bell that glides
def mortician(p):
    s = Fine(88, 80); t = p["t"]; o = 8; bx, by = 43 + p["x"], p["y"] + o; hx, hy = bx + p["lean"], 21 + by; w = lambda k, a=1.: math.sin(t * TAU + k) * a
    COAT, TRIM, ICE, HAIR, FACE = "#2b3a60", "#8a9cc4", "#8fe6ff", "#ece2bd", "#c3d3e8"; d = p["fx"]
    # coffin strapped to the back
    c = [(-16, 2), (-21, 10), (-18, 32), (-9, 32), (-7, 10), (-10, 2)]; k = [(bx + x - d * .2, y + 15 + by) for x, y in c]; s.poly("#5b4450", *k); s.poly("#8a6c78", *[(x * .84 + (bx - 14 - d * .2) * .16, y * .88 + (32 + by) * .12) for x, y in k]); s.line(bx - 14 - d * .2, 22 + by, bx - 14 - d * .2, 40 + by, ICE, 2); s.line(bx - 17 - d * .2, 28 + by, bx - 10 - d * .2, 28 + by, ICE, 2)
    for i in range(3): a = (t + i * .33) % 1; s.blob(bx - 15 - a * 6 - d * .4, 16 + by - a * 9, 2.6 - a * 1.6, 2 - a, "#d8f6ff", .3)
    # flared coat, hem trailing behind the movement
    top, hem = 31 + by, FEET + o - 1 - p["legs"][0][1] * .2
    for y in range(int(top), int(hem) + 1):
        q = (y - top) / (hem - top); half = 7 + 9.5 * q ** 1.6; cx = bx + p["lean"] * .6 * (1 - q) - d * q ** 2 * .9 + w(q * 3, 1.6 * q)
        for x in range(round(cx - half), round(cx + half) + 1): u = (x - cx) / half; fold = math.sin(u * 7 + q * 2 + t * TAU) * .28 * q; s.dot(x, y, (u, -.1, .7 + fold), tones(COAT))
        s.px(round(cx + half * .18), y, "#141d38"); s.px(round(cx + half * .18) + 1, y, tones(COAT)[3])
        if y >= hem - 2: s.rect(cx - half, y, half * 2 + 1, 1, TRIM if y < hem - 1 else ICE)
    for i in range(4): a = (t * 1 + i * .25) % 1; s.blob(bx - 14 + i * 9 - d * a, hem + 2 - a * 2, 4 * (1 - a) + 1, 1.8 * (1 - a) + .6, "#cdeefc", .3)  # frost under the hem
    for y in (38, 44, 50): s.rect(bx + 4, y + by, 2, 2, "#f2fdff")
    if p["arm"]: arm(s, (bx - 6, 35 + by), *p["arm"][1], 3, "#1d294a", FACE, 2.4)
    s.poly("#f0f4fb", (bx - 2, 30 + by), (bx + 7, 30 + by), (bx + 3, 39 + by)); s.limb(bx + 3, 33 + by, bx + 3, 38 + by, 1.6, 1, "#4aa8d8"); s.poly(tones(COAT)[3], (bx - 8, 30 + by), (bx - 1, 30 + by), (bx + 1, 38 + by)); s.poly(tones(COAT)[2], (bx + 6, 30 + by), (bx + 10, 31 + by), (bx + 4, 39 + by))
    s.blob(bx - 8, 34 + by, 3.6, 4, COAT); s.blob(bx + 9, 34 + by, 3.4, 4, COAT, .06)
    # long hair, combed behind the shoulder
    for i in range(6): x0 = hx - 9 + i * .9; s.limb(x0, hy - 2, x0 - 3 - i * .3 - d * .5 + w(i * .6, 1.4), hy + 22 - i * 2, 3.2, 1.2, ("#cfc08f", HAIR, "#fff6d8")[i % 3], .06)
    s.blob(hx + 1, hy + 1, 9, 10, FACE, .05); s.poly(tones(FACE)[2], (hx - 2, hy + 7), (hx + 9, hy + 6), (hx + 4, hy + 13)); s.limb(hx - 8, hy - 4, hx - 7, hy + 9, 3.4, 2, HAIR, .08); s.limb(hx - 5, hy - 5, hx + 3, hy - 3, 3, 1.4, "#fff6d8", .05); s.limb(hx + 9, hy - 4, hx + 9, hy + 4, 1.8, .8, HAIR)
    for x, ww in ((0, 4), (7, 3)):
        if p["blink"]: s.line(hx + x, hy + 3, hx + x + ww, hy + 3, "#5a6c94")
        else: s.rect(hx + x, hy + 1, ww, 4, "#ffffff"); s.rect(hx + x, hy + 5, ww, 1, ICE); s.line(hx + x - 1, hy, hx + x + ww, hy, "#3c4a70")
    s.line(hx + 4, hy + 9, hx + 7, hy + 9, "#5a6c94"); s.px(hx + 6, hy + 6, tones(FACE)[1]); s.px(hx + 1, hy + 7, ICE); s.px(hx + 1, hy + 9, ICE)
    # stovepipe hat, slightly crooked
    H = "#1c2644"; lift = p.get("hat", 0); q = hy - 8 - lift; sk = p["lean"] * .2
    s.poly(tones(H)[2], (hx - 9 + sk, q), (hx - 11 + sk, q - 20), (hx + 9 + sk, q - 21), (hx + 9 + sk, q)); s.poly(tones(H)[1], (hx - 9 + sk, q), (hx - 11 + sk, q - 20), (hx - 6 + sk, q - 20), (hx - 5 + sk, q)); s.rect(hx + 4 + sk, q - 19, 2, 18, tones(H)[4]); s.limb(hx - 10 + sk, q - 20, hx + 8 + sk, q - 21, 1.6, 1.6, "#33416c"); s.rect(hx - 10 + sk, q - 6, 20, 5, "#4aa8d8"); s.rect(hx - 10 + sk, q - 6, 20, 2, ICE); s.rect(hx + 2 + sk, q - 7, 5, 7, "#f2fdff"); s.rect(hx + 3 + sk, q - 5, 3, 3, "#4aa8d8")
    s.limb(hx - 14 + sk, q + 1, hx + 14 + sk, q, 1.9, 1.9, "#24305a", .1)
    if p["arm"]: arm(s, (bx + 8, 35 + by), *p["arm"][0], 3.2, COAT, FACE, 2.6)
    if "tape" in p: x0, y0, x1, y1 = p["tape"]; s.line(x0, y0, x1, y1, "#ffd75a", 2); n = int(max(abs(x1 - x0), abs(y1 - y0)) // 4); [s.px(x0 + (x1 - x0) * i / max(1, n), y0 + (y1 - y0) * i / max(1, n), "#8a5a10") for i in range(n)]
    return s


# ------------------------------------------------ TETANUS: a boiler on stumpy legs with one enormous claw
def tetanus(p):
    s = Fine(104, 80); t = p["t"]; bx, by = 50 + p["x"], p["y"] + 4; w = lambda k, a=1.: math.sin(t * TAU + k) * a; tilt = p["lean"]
    RUST, MET, DARK = "#c4642c", "#8c94a8", "#4a4f62"; rt = tones(RUST); d = p["fx"]; base = FEET + 8
    for i in range(5):  # smoke
        a = (t + i * .2) % 1; s.blob(bx - 20 - a * (4 + d) + w(i, 1), 9 + by - a * 11, 2 + a * 4, 1.8 + a * 3, mix("#6a6578", "#c9c5d4", a), .1)
    s.plate(bx - 23 + tilt * .5, 9 + by, 9, 18, DARK); s.plate(bx - 25 + tilt * .5, 7 + by, 13, 4, MET); s.rect(bx - 22 + tilt * .5, 14 + by, 7, 2, "#ff9b3d")
    for (dx, lift), dark, hip in ((p["legs"][1], True, -9), (p["legs"][0], False, 9)):  # piston legs, big feet
        c = "#5d6377" if dark else MET; fx, fy = bx + hip + dx, base - lift
        s.limb(bx + hip, 54 + by, fx, fy - 6, 3.6, 3.6, c); s.limb(bx + hip, 54 + by, (bx + hip + fx) / 2, (54 + by + fy) / 2 - 3, 5, 5, DARK); s.plate(fx - 8, fy - 6, 17, 7, mix(RUST, "#1c1038", .35) if dark else RUST); s.rect(fx - 8, fy + 1, 17, 2, "#2b2e3b"); s.px(fx - 5, fy - 4, "#fff0c4"); s.px(fx + 5, fy - 4, "#fff0c4")
    if p["arm"]: arm(s, (bx - 16, 34 + by), *p["arm"][1], 4.4, "#5d6377", DARK, 5)
    # boiler body
    for y in range(26, 58):
        k = (y - 42) / 17; half = 21 * math.sqrt(max(.2, 1 - k * k * .72)); off = tilt * (57 - y) / 40
        for x in range(round(bx - half + off), round(bx + half + off) + 1): s.dot(x, y + by, ((x - bx - off) / half, k * .55, .62), rt)
    for y, c in ((29, DARK), (53, DARK)): s.rect(bx - 18 + tilt * (57 - y) / 40, y + by, 37, 3, c); s.rect(bx - 18 + tilt * (57 - y) / 40, y + by, 37, 1, "#c3cad8"); [s.px(bx - 16 + k * 5 + tilt * (57 - y) / 40, y + 1 + by, "#fff0c4") for k in range(8)]
    rng = random.Random(4)
    for _ in range(26): x, y = bx - 17 + rng.random() * 32, 33 + rng.random() * 19; s.rect(x, y + by, rng.choice((1, 2, 2)), 1, rng.choice(("#6b3014", "#8c441c", "#e89a58")))
    s.line(bx + 11, 34 + by, bx + 14, 40 + by, rt[0]); s.line(bx + 14, 40 + by, bx + 11, 44 + by, rt[0])  # cracked weld
    s.plate(bx - 9, 35 + by, 18, 15, DARK); s.rect(bx - 7, 37 + by, 14, 11, "#2a1418"); g = p.get("glow", .5 + .5 * math.sin(t * TAU))  # furnace door
    for k in range(3): s.rect(bx - 6, 39 + k * 3 + by, 12, 2, mix("#ff5a1c", "#ffe08a", max(0, min(1, g + .2 - k * .15)))); s.rect(bx - 6 + int((t * 11 + k * 4) % 10), 39 + k * 3 + by, 2, 1, "#ffffff")
    s.blob(bx - 14, 46 + by, 3.4, 3.4, "#f4ecd6"); s.line(bx - 14, 46 + by, bx - 14 + math.cos(t * TAU) * 2, 44 + by, R := "#d8232f")  # gauge
    # riveted dome head, heavy brow, one hot eye
    hx, hy = bx + 4 + tilt, 21 + by; s.blob(hx, hy, 15, 14, RUST, .04, lambda x, y: y <= hy + 5); s.rect(hx - 15, hy + 4, 30, 4, DARK); s.rect(hx - 15, hy + 4, 30, 1, "#c3cad8"); s.limb(hx - 8, hy - 9, hx + 1, hy - 11, 2.4, 1.6, "#ffc07a", .2); [s.px(hx - 12 + k * 4, hy + 2, "#fff0c4") for k in range(3)]
    s.poly("#1a1218", (hx - 2, hy - 7), (hx + 15, hy - 6), (hx + 16, hy + 3), (hx - 1, hy + 3)); ex = p["look"]
    if p["blink"]: s.rect(hx + 1, hy - 1, 12, 2, "#8a4a1c")
    else: s.blob(hx + 7 + ex, hy - 1.5, 4.4, 4, "#ff9a2b", .3); s.rect(hx + 6 + ex, hy - 3, 3, 3, "#fff6c8")
    s.limb(hx - 3, hy - 8, hx + 14, hy - 7, 1.6, 1.4, DARK)  # brow plate
    s.line(hx - 6, hy - 12, hx - 9 + w(0, 1.2), hy - 19, "#c3cad8", 2); s.blob(hx - 9 + w(0, 1.2), hy - 20, 2.4, 2.4, "#ff3d55", .3 if int(t * 8) % 4 == 0 else 0)
    # the claw arm
    if p["arm"]: a, (b, c) = (bx + 17, 36 + by), p["arm"][0]
    else: a, b, c = (bx - 17, 36 + by), (bx - 23, 45 + by + w(1, .8)), (bx - 21, 52 + by + w(1, 1.2))
    s.blob(*a, 6.4, 6.4, MET); s.limb(*a, *b, 4, 3.6, "#5d6377"); s.limb(*b, *c, 5.4, 6, RUST); n = p.get("grip", 0)
    vx, vy = c[0] - b[0], c[1] - b[1]; q = math.hypot(vx, vy) or 1; vx, vy = vx / q, vy / q
    for sd in (-1, 1): m = (c[0] + vx * 5 - vy * sd * (5 - n), c[1] + vy * 5 + vx * sd * (5 - n)); s.limb(c[0], c[1], *m, 3, 2.6, "#c3cad8"); s.limb(*m, m[0] + vx * 6 + vy * sd * 2, m[1] + vy * 6 - vx * sd * 2, 2.6, 1, "#c3cad8")
    return s


# ------------------------------------------------ NOCTURNE: gunslinger silhouette, coat like bat wings, wide hat
def nocturne(p):
    s = Fine(88, 72); t = p["t"]; bx, by = 42 + p["x"], p["y"]; hx, hy = bx + 1 + p["lean"], 24 + by; w = lambda k, a=1.: math.sin(t * TAU + k) * a; d = p["fx"]
    COAT, RED, SKIN, HAT, BOOT = "#2c2036", "#d01c3c", "#d9cfe2", "#241a30", "#1a1222"
    # ragged coat tails, scalloped like wings; they open up in the dash
    for j, (o, c) in enumerate(((0, "#7a0f26"), (3, COAT))):
        pts = [(bx - 6, 31 + by), (bx + 4, 34 + by)]; n = 4
        for i in range(n + 1): k = i / n; r = 30 - o + d * .5; a = 1.45 + k * (1.05 + d * .035); x, y = bx + math.cos(a) * r * (1 + .25 * (d / 20)), 33 + by + math.sin(a) * (r - d * .55) + w(i * 1.1, 1.3); pts.append((x, y)); pts += [(bx + math.cos(a + .14) * r * .82, 33 + by + math.sin(a + .14) * (r - d * .55) * .82)] if i < n else []
        s.poly(c, *pts)
    s.line(bx - 5, 36 + by, bx - 20 - d * .4, 54 + by - d * .5 + w(1), "#4a3a5c"); s.line(bx - 6, 35 + by, bx - 26 - d * .5, 46 + by - d * .4 + w(2), "#4a3a5c")
    (f, fl), (b, bl) = p["legs"]
    leg(s, (bx - 2, 45 + by), (bx - 3 + b, FEET - bl), 3.4, "#3a2c48", BOOT, 9, True); leg(s, (bx + 4, 45 + by), (bx + 3 + f, FEET - fl), 3.6, "#3a2c48", BOOT, 9); s.rect(bx - 1 + f, FEET - fl - 2, 2, 2, "#ffd75a"); s.rect(bx - 2 + f, FEET - 10 - fl, 8, 2, RED)
    # slim corseted body, crossed gun belts
    if p["arm"]: arm(s, (bx - 5, 34 + by), *p["arm"][1], 2.8, "#1e1528", SKIN, 2.4)
    s.limb(bx, 34 + by, bx + 1, 45 + by, 7.4, 5.2, COAT); s.poly("#5a4a6e", (bx - 1, 31 + by), (bx + 8, 31 + by), (bx + 3, 38 + by)); s.limb(bx + 3, 33 + by, bx + 4, 38 + by, 2.8, 1.4, RED, .1); s.blob(bx + 3, 32 + by, 2, 2, "#ff5a78", .4); s.rect(bx - 3, 38 + by, 9, 6, "#8a1630"); [s.rect(bx - 2 + k * 3, 39 + by, 1, 4, "#ffd75a") for k in range(3)]
    s.line(bx - 6, 44 + by, bx + 7, 48 + by, "#6b4028", 3); s.line(bx + 7, 44 + by, bx - 6, 48 + by, "#8a5534", 3); [s.rect(bx - 5 + k * 4, 45 + by + k * .8, 1, 2, "#ffd75a") for k in range(3)]; s.rect(bx, 45 + by, 3, 3, "#ffd75a")
    s.blob(bx - 6, 33 + by, 4, 4, COAT); s.poly(tones(COAT)[3], (bx - 10, 27 + by), (bx - 4, 33 + by), (bx - 8, 36 + by)); s.poly("#7a0f26", (bx - 12, 25 + by), (bx - 2, 32 + by), (bx - 7, 33 + by)); s.blob(bx + 8, 34 + by, 3.8, 4, COAT, .08)  # tall collar
    # hair: a long black braid tied in red
    q = (hx - 7, hy + 3)
    for i in range(1, 9): r = (hx - 7 - i * (1.4 + d * .13), hy + 3 + i * (2.9 - d * .13) + w(i * .5, 1.2)); s.limb(*q, *r, 3.6 - i * .26, 3.4 - i * .26, "#3a2a5a" if i % 2 else "#231638", .1); q = r
    s.blob(*q, 2, 2, RED)
    s.blob(hx + 1, hy + 1, 9.4, 9.6, SKIN, .06); s.poly(tones(SKIN)[2], (hx, hy + 7), (hx + 10, hy + 5), (hx + 6, hy + 10)); s.limb(hx - 7, hy - 4, hx - 6, hy + 8, 3.6, 1.8, "#2c1c48", .1); s.limb(hx - 5, hy - 5, hx + 4, hy - 1, 2.8, .8, "#3a2a5a", .1); s.poly(tones(SKIN)[2], (hx - 5, hy + 1), (hx - 10, hy - 2), (hx - 5, hy + 5))
    for x, ww in ((1, 4), (7, 3)):
        if p["blink"] is True: s.line(hx + x, hy + 2, hx + x + ww, hy + 2, "#5a2a48")
        else: s.rect(hx + x, hy, ww, 4, "#ffe0e4"); s.rect(hx + x + ww - 2, hy, 2, 4, "#ff1c3c"); s.px(hx + x + ww - 2, hy, W0); s.line(hx + x - 1, hy - 1, hx + x + ww, hy - (0 if x == 1 else 2), "#2a1230", 2)
    s.line(hx + 4, hy + 7, hx + 9, hy + 6, "#a01030"); s.rect(hx + 5, hy + 8, 1, 3, W0); s.rect(hx + 8, hy + 7, 1, 3, W0); s.px(hx + 5, hy + 10, RED)
    # wide hat, one side pinned up with a bat
    up = p.get("hat", 0); y = hy - 7 - up; s.limb(hx - 15, y + 3, hx + 3, y, 2.4, 3, HAT); s.limb(hx + 3, y, hx + 18, y + 2, 3, 1.6, HAT, .08); s.limb(hx - 4, y - 5, hx + 5, y - 5, 6.4, 5.8, HAT, .05); s.blob(hx + 1, y - 10, 4, 2, "#120c1a", -.5); s.rect(hx - 10, y - 4, 20, 4, RED); s.rect(hx - 10, y - 4, 20, 1, "#ff5a78"); s.grid(hx + 3, y - 6, ["X.....X", "XX.X.XX", "XXXXXXX", ".XXXXX.", "..X.X.."], {"X": "#ffd75a"})
    if p["arm"]: arm(s, (bx + 8, 35 + by), *p["arm"][0], 3, COAT, SKIN, 2.6)
    if "gun" in p:  # twirling a revolver on one finger
        x, y, a = p["gun"]; c, n = math.cos(a), math.sin(a); s.limb(x, y, x + c * 11, y + n * 11, 1.8, 1.6, "#c3cad8"); s.limb(x, y, x - n * 6 - c * 2, y + c * 6 - n * 2, 2, 2.4, "#7a4a2a"); s.blob(x + c * 3, y + n * 3, 3, 3, "#8c94a8")
    if "glass" in p: x, y = p["glass"]; s.poly("#ffd8e0", (x - 4, y - 7), (x + 5, y - 7), (x + 3, y), (x - 2, y)); s.poly("#c0102e", (x - 3, y - 5), (x + 4, y - 5), (x + 3, y), (x - 2, y)); s.rect(x, y, 1, 6, "#ffd8e0"); s.rect(x - 2, y + 6, 6, 1, "#ffd8e0")
    return s
W0 = "#ffffff"


# ------------------------------------------------ animation tables
def frames(n, f): return [f(i / n) for i in range(n)]
S = math.sin


def anims(key):
    if key == "Fire":
        idle = frames(6, lambda t: pose(t=t, y=round(S(t * TAU) * .8 + .8), legs=((5, 0), (-6, 0)), blink=t > .8))
        run = frames(8, lambda t: pose(t=t, y=round(-abs(S(t * TAU)) * 3 + 2), lean=4, x=1, fx=8, legs=(stride(t, 11, 9), stride(t + .5, 11, 9))))  # heavy sprint
        dash = [pose(t=k * .4, y=5, lean=10, x=3, fx=18, legs=((15, 7), (-13, 5))) for k in range(2)]
        # quirk: lights a flame on his palm and watches it dance
        quirk = frames(8, lambda t: pose(t=t, y=1, legs=((5, 0), (-6, 0)), look=1, arm=(((55, 42), (62, 33 + S(t * TAU) * 1)), ((30, 42), (33, 47))), ball=(62, 26 + S(t * TAU) * 1.5, 1 + 5.5 * S(min(1, t * 1.3) * math.pi)), blink=t > .85))
        # taunt: throws both arms up in a shower of fire
        taunt = frames(8, lambda t: pose(t=t, y=round(-5 * S(t * math.pi)), fx=4, legs=((8, 0), (-9, 0)), look=0, arm=(((56, 26), (60, 12 - 3 * S(t * TAU * 2))), ((26, 26), (22, 12 + 3 * S(t * TAU * 2)))), ball=(60, 7 - 3 * S(t * TAU * 2), 4 + 2 * S(t * TAU))))
    elif key == "Storm":
        idle = frames(6, lambda t: pose(t=t, y=round(S(t * TAU) * .8 + 1), legs=((6, 0), (-5, 0)), blink=t > .8))
        run = frames(8, lambda t: pose(t=t, y=round(3 - abs(S(t * TAU)) * 2), lean=7, x=2, fx=12, legs=(stride(t, 15, 11), stride(t + .5, 15, 11))))  # low, long skating strides
        dash = [pose(t=k * .4, y=9, lean=13, x=4, fx=24, legs=((18, 3), (-16, 9))) for k in range(2)]
        # quirk: tosses a spark from hand to hand
        quirk = frames(8, lambda t: (lambda h: pose(t=t, y=1, legs=((6, 0), (-5, 0)), blink="happy", arm=(((52, 42), (60, 38 - (2 if h > .5 else 0))), ((40, 43), (48, 41))), spark=(48 + 12 * h, 37 - 13 * S(h * math.pi))))(t * 2 if t < .5 else 2 - t * 2))
        # taunt: beckons with a flick of the hand
        taunt = frames(8, lambda t: pose(t=t, y=round(2 + S(t * TAU * 2)), lean=3, legs=((9, 0), (-6, 0)), blink="x" if t < .3 else "happy", arm=(((54, 36), (62, 33 - 5 * max(0, S(t * TAU * 2)))), ((34, 42), (32, 47)))))
    elif key == "Frost":
        idle = frames(6, lambda t: pose(t=t, y=round(S(t * TAU) * 1), blink=t > .8))
        run = frames(8, lambda t: pose(t=t, y=round(-1 + S(t * TAU) * 1.4), lean=4, x=1, fx=8, legs=((0, 4), (0, 0))))  # no steps: she glides
        dash = [pose(t=k * .4, y=1, lean=9, x=3, fx=18, legs=((0, 8), (0, 0))) for k in range(2)]
        # quirk: pulls out a measuring tape and sizes you up
        quirk = frames(8, lambda t: (lambda k: pose(t=t, arm=(((56, 44), (58 + 8 * k, 36)), ((52, 47), (55, 42))), tape=(55, 41, 58 + 8 * k, 35), look=0, blink=.4 < t < .6))(S(min(1, t * 1.2) * math.pi)))
        # taunt: tips the hat and bows
        taunt = frames(8, lambda t: (lambda k: pose(t=t, y=round(4 * k), lean=8 * k, blink=k > .5, hat=9 * k, arm=(((57 + 4 * k, 36 - 4 * k), (54 + 8 * k, 28 - 16 * k)), ((36, 46), (40, 50)))))(S(t * math.pi)))
    elif key == "Blood":
        idle = frames(6, lambda t: pose(t=t, y=round(S(t * TAU) * .8 + .8), legs=((6, 0), (-5, 0)), blink=t > .8))
        run = frames(8, lambda t: pose(t=t, y=round(1.5 - abs(S(t * TAU)) * 2.5), lean=5, x=1, fx=12, legs=(stride(t, 13, 8), stride(t + .5, 13, 8))))  # long low stalk
        dash = [pose(t=k * .4, y=-4, lean=9, x=5, fx=25, legs=((9, 10), (-10, 8))) for k in range(2)]  # the coat opens into wings
        # quirk: a small glass of something red
        quirk = frames(8, lambda t: (lambda k: pose(t=t, legs=((6, 0), (-5, 0)), blink=k > .7, arm=(((55, 41), (59 - 2 * k, 38 - 8 * k)), ((34, 43), (36, 47))), glass=(60 - 2 * k, 36 - 8 * k)))(S(t * math.pi)))
        # taunt: spins a revolver on one finger
        taunt = frames(8, lambda t: pose(t=t, y=1, lean=1, legs=((8, 0), (-6, 0)), arm=(((56, 38), (62, 31)), ((33, 42), (34, 47))), gun=(62, 28, t * TAU * 2)))
    elif key == "Steel":
        idle = frames(6, lambda t: pose(t=t, y=round(S(t * TAU) * .7 + .7), legs=((0, 0), (0, 0)), blink=t > .85))
        run = frames(8, lambda t: pose(t=t, y=round(1 - abs(S(t * TAU)) * 3), lean=round(5 * S(t * TAU)), fx=5, legs=(stride(t, 6, 7), stride(t + .5, 6, 7))))  # side to side stomp
        dash = [pose(t=k * .4, y=5, lean=11, x=4, fx=16, glow=1, legs=((8, 3), (-9, 5))) for k in range(2)]
        # quirk: raps on his own furnace door until it lights
        quirk = frames(8, lambda t: pose(t=t, legs=((0, 0), (0, 0)), look=-1, glow=t * 1.2, arm=(((72, 50), (62 + 4 * S(t * TAU * 2), 48)), ((26, 46), (29, 54))), grip=3))
        # taunt: beats his chest, eye blazing
        taunt = frames(8, lambda t: pose(t=t, y=round(-2 * abs(S(t * TAU))), lean=round(4 * S(t * TAU)), glow=1.2, legs=((3, 0), (-3, 0)), arm=(((74, 30), (76 - 8 * max(0, S(t * TAU)), 14 + 20 * max(0, S(t * TAU)))), ((24, 30), (22 + 10 * max(0, -S(t * TAU)), 16 + 22 * max(0, -S(t * TAU))))), grip=2))
    return dict(idle=idle, run=run, dash=dash, quirk=quirk, taunt=taunt, **moves(key))


# The rest of the moves share a shape and differ in weight. Hands are given from the middle of the chest, in the character's own canvas.
# chest and feet (front, back) when standing. back: backing up, (lean, reach, lift, bob, wind). arms: how long they are. up: the same when reaching up
# from the floor. glide: no steps. sway: rocks from side to side. slump: how far they hang when almost dead. claw: a clamp for a hand.
BUILD = dict(arms=1, up=1, glide=False, sway=0, slump=5, claw=False)
MOVES = dict(
    Fire=dict(BUILD, chest=(42, 34), feet=(5, -6), back=(-3, 8, 7, 3, -3)),
    Storm=dict(BUILD, chest=(41, 35), feet=(6, -5), back=(-2, 11, 8, 2, -5)),
    Frost=dict(BUILD, chest=(43, 43), feet=(3, -4), back=(-3, 0, 0, 1, -7), glide=True),
    Steel=dict(BUILD, chest=(50, 40), feet=(0, 0), back=(-3, 5, 6, 3, -2), arms=1.5, up=1.2, sway=3, claw=True),
    Blood=dict(BUILD, chest=(42, 35), feet=(6, -5), back=(-3, 9, 7, 2, -6)))
ORB = dict(Fire=("#ff6a1c", "#ffc63c", "#fff6d0"), Storm=("#8a48dc", "#c79bff", "#ffffff"), Frost=("#4aa8d8", "#8fe6ff", "#f2fdff"), Blood=("#a01030", "#d01c3c", "#ff9aac"))


GATHER = (7, 5, 0, (4, -4), 0, (13, 5, 7, 8), (-11, 7, -1, 9), 3, 0)
CASTS = dict(  # body height, lean, wind, legs, hat lift, front arm, back arm, size of the glow in each hand
    Fire=(GATHER, (-3, -2, 5, (4, -4, 5, 8), 0, (15, -3, 24, -10), (-15, -3, -24, -10), 5, 4), (-7, -3, 9, (6, -6, 9, 5), 0, (13, -10, 19, -23), (-13, -10, -19, -22), 6.5, 5.5), (6, 9, 8, (9, -9), 0, (14, 5, 22, 11), (-14, 0, -22, -5), 5, 3)),  # throws the fire up, slams it down
    Storm=(GATHER, (1, 0, 3, (6, -5), 0, (12, -7, 11, -20), (-13, 5, -17, 12), 4, 0), (-6, -2, 10, (4, -4, 8, 3), 0, (11, -12, 13, -29), (-14, 4, -21, 9), 7, 0), (3, 3, 4, (8, -7), 0, (14, -2, 23, -6), (-14, 1, -22, -3), 4, 4)),  # catches lightning in one fist
    Frost=(GATHER, (-1, -1, 2, (0, 0, 3), 2, (13, 6, 20, 3), (-13, 6, -20, 3), 3, 3), (-7, -4, 4, (0, 0, 9), 6, (14, 2, 23, -8), (-14, 2, -23, -8), 5, 5), (2, 6, 3, (0, 0), 0, (14, 5, 21, 12), (-14, 5, -21, 12), 3, 3)),  # palms up, raising the dead
    Blood=(GATHER, (-2, -1, 16, (3, -4, 5, 8), 2, (14, -4, 24, -6), (-14, -4, -24, -6), 3, 3), (-8, -4, 24, (2, -5, 8, 12), 4, (15, -1, 25, 3), (-15, -6, -25, -9), 5, 4), (3, 4, 10, (7, -7), 0, (11, 0, 8, -6), (-12, 6, -3, 7), 5, 0)))  # coat opens into wings, then drinks it all in


def moves(key):
    m = MOVES[key]; (cx, cy), (a, b), big, glide, sway = m["chest"], m["feet"], m["arms"], m["glide"], m["sway"]; lean, reach, lift, bob, wind = m["back"]
    def hands(p, front, back):  # (elbow x, y, hand x, y) for each arm
        x, y = cx + p["x"], cy + p["y"]; p["arm"] = tuple(((x + h[0] * big, y + h[1]), (x + h[2] * big, y + h[3])) for h in (front, back)); return p
    def orbs(p, *rs):  # something glowing in each hand
        p["orbs"] = [(h[1][0], h[1][1] - 4, r) for h, r in zip(p["arm"], rs) if r]; return p
    legs = lambda f, g, fl=0, gl=0: ((a + f, fl), (b + g, gl)) if not glide else ((0, max(fl, gl)), (0, 0))
    out = dict(back=frames(6, lambda t: pose(t=t, x=-1, y=round((1.5 if glide else 2) - (S(t * TAU) if glide else abs(S(t * TAU))) * bob), lean=lean + round(sway * S(t * TAU)), fx=wind, legs=((0, 3), (0, 0)) if glide else (stride(-t, reach, lift), stride(.5 - t, reach, lift)))))
    out["tired"] = [pose(t=.1 + .4 * k, y=4 + 2 * k, lean=m["slump"] + k * 2, legs=legs(3, -3), blink=k == 1, glow=.1 + .3 * k) for k in (0, 1)]
    out["hurt"] = [pose(t=.3, x=-3, y=2, lean=-8, fx=-7, legs=legs(5, -1, 5, 0), blink=True)]
    out["up"] = [pose(t=.1, y=9, lean=8, legs=legs(6, -6), blink=True, fx=2)]
    wind_up = hands(pose(t=.2, x=-2, y=2, lean=-5, fx=3, legs=legs(5, -5, 4)), (13, -1, 20, -5), (-15, -5, -18, -18)); hx, hy = wind_up["arm"][1][1]
    wind_up["held"] = (hx - 1, hy - 5)
    out["throw"] = [wind_up, hands(pose(t=.6, x=3, y=4, lean=8, fx=7, legs=legs(9, -8, 0, 3)), (15, -5, 23, -1), (-12, 3, -17, -3))]
    if key in CASTS:  # Lockdown folds Tetanus into the turret instead
        out["cast"] = [orbs(hands(pose(t=.1 + .22 * i, y=y, lean=ln, fx=fx, legs=legs(*lg), hat=hat, blink=i == 0), front, back), r, q) for i, (y, ln, fx, lg, hat, front, back, r, q) in enumerate(CASTS[key])]
    return out


def props(s, key, p):  # what they hold, drawn last
    for x, y, r in p.get("orbs", ()):
        c, m, l = ORB[key]; s.blob(x, y, r, r, c, .3); s.blob(x, y - r * .2, r * .62, r * .68, m, .4); s.blob(x, y, r * .32, r * .34, l, .5)
        for k in range(3): q = k * 2.1 + p["t"] * 9; s.rect(x + math.cos(q) * r * 1.35, y + math.sin(q) * r * 1.35, 2, 2, m)
    if "held" in p: x, y = p["held"]; s.blob(x, y, 4, 4, "#5d6377"); s.rect(x - 3, y - 1, 7, 2, "#ffc93c"); s.rect(x, y - 6, 2, 2, "#c3cad8")
    return s


def fist(c, claw):  # fingers wrapped around the barrel from below, or a clamp. One thin outline: it sits on top of the gun
    s = Fine(14, pad=0); t = tones(c)
    if claw: s.rect(4, 3, 7, 4, t[2]); s.rect(4, 3, 7, 1, t[4]); s.rect(3, 5, 3, 6, t[2]); s.rect(9, 5, 3, 6, t[1]); s.rect(5, 10, 2, 2, t[3]); s.rect(8, 10, 2, 2, t[1]); s.px(7, 5, INK)
    else:
        s.rect(3, 4, 9, 6, t[2]); s.rect(4, 3, 7, 8, t[2]); s.rect(4, 3, 7, 1, t[4]); s.rect(4, 10, 7, 1, t[0])
        for x in (5, 8): s.rect(x, 5, 1, 5, t[0]); s.rect(x + 1, 4, 2, 1, t[3])
    return s.outline(INK)


def fallen(s):  # on their back, resting on the same floor line
    n = max(s.w, s.h) + 16; o = Image.new("RGBA", (n, n)); o.paste(s.im, ((n - s.w) // 2, (n - s.h) // 2)); o = o.rotate(82, Image.NEAREST)
    floor = n // 2 + FEET + (8 if s.h > 72 + PAD * 2 else 0) - (s.h - PAD * 2) // 2 + 2; r = Fine(n, pad=0); r.im.paste(o, (0, floor - o.getchannel("A").getbbox()[3])); r.p = r.im.load(); return r


# sleeve, cuff, hand and thickness of the arm that holds the gun barrel
GRIPS = dict(Fire=("#dd9166", "#3a2a34", "#dd9166", 3.6), Storm=("#38355c", "#b06bff", "#8a8fb0", 3), Frost=("#2b3a60", "#8a9cc4", "#c3d3e8", 3.2), Steel=("#c4642c", "#4a4f62", "#c3cad8", 4.4), Blood=("#2c2036", "#d01c3c", "#d9cfe2", 3))
HEROES = dict(Fire=cinder, Storm=volt, Frost=mortician, Steel=tetanus, Blood=nocturne)
for key, draw in HEROES.items():
    for name, poses in anims(key).items(): add(f"{key}_{name}", *[props(draw(p), key, p).edge() for p in poses])
    (x, y), up = MOVES[key]["chest"], MOVES[key]["up"]  # down: lying there, then reaching up for help
    add(key + "_down", *[fallen(draw(pose(blink="x", t=t, arm=(((x + a[0] * up, y + a[1]), (x + a[2] * up, y + a[3])), ((x - 11, y + 7), (x - 9, y + 14)))))).edge() for t, a in ((0, (11, 5, 7, 11)), (.5, (14, -2, 23, -6)))])
    sleeve, cuff, hand, r = GRIPS[key]; add(key + "_hand", fist(hand, MOVES[key]["claw"]))
    s = Fine(26, 14, pad=2); s.limb(4, 6.5, 19, 6.5, r, r * .8, sleeve); s.limb(19, 6.5, 21, 6.5, r * .95, r * .95, cuff); add(key + "_arm", s.edge())

# Portraits: the head from the standing pose.
for key, (cx, cy) in dict(Fire=(40, 18), Storm=(43, 21), Frost=(43, 20), Steel=(53, 18), Blood=(43, 20)).items():
    if key in HEROES: f = SHEET[key + "_idle"][0]; add("face_" + key, f.crop((cx + PAD - 31, cy + PAD - 26, cx + PAD + 31, cy + PAD + 30)))


def smooth(im):  # doubles a sprite, rounding stair steps (Scale2x)
    w, h = im.size; a = im.load(); out = Image.new("RGBA", (w * 2, h * 2)); o = out.load(); at = lambda x, y: a[min(w - 1, max(0, x)), min(h - 1, max(0, y))]
    for y in range(h):
        for x in range(w):
            c, u, d, l, r = at(x, y), at(x, y - 1), at(x, y + 1), at(x - 1, y), at(x + 1, y); q = u != d and l != r
            o[x * 2, y * 2] = l if q and l == u else c; o[x * 2 + 1, y * 2] = r if q and u == r else c; o[x * 2, y * 2 + 1] = l if q and l == d else c; o[x * 2 + 1, y * 2 + 1] = r if q and d == r else c
    return out


# Core part outfits and the turret were drawn at normal size; bring them up to match.
def refine():
    for n in [n for n in SHEET if n.startswith("u_") and n.endswith(("_body", "_back"))] + ["Steel_turret"]: SHEET[n] = [smooth(f) for f in SHEET[n]]


# How far the head moves in each frame, in game pixels, so outfits move with it.
def bobs(): return {f"{k}_{a}": [((p["x"] + p["lean"] * .8) / 2, p["y"] / 2) for p in ps] for k in HEROES for a, ps in anims(k).items()}

if __name__ == "__main__":
    for k in HEROES: preview([f"{k}_{a}" for a in ("idle", "run", "back", "dash", "quirk", "taunt", "cast", "throw", "hurt", "tired", "up", "down")], f"/tmp/h_{k}.png", 2, 8)
