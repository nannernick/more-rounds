"""World guns (small, pointing right, rotate around the grip) and the big animated HUD guns."""
from kit import *

SKIN = "#e8a878"


def small(key):
    s = Spr(34, 16)
    if key == "Fire":
        s.box(6, 6, 9, 5, "#7a3b1f"); s.rect(3, 8, 4, 4, "#5a4332")
        s.box(14, 5, 13, 3, "#8a8f9e"); s.box(14, 8, 13, 3, "#6d7280")
        s.rect(27, 5, 1, 6, "#ff8a1f"); s.ball(12, 8, 3, 3, "#ff7a2b"); s.rect(16, 11, 5, 1, SKIN)
        s.rect(6, 11, 3, 3, SKIN)
    elif key == "Storm":
        s.box(4, 6, 14, 5, "#3c3a56"); s.box(18, 6, 12, 2, "#5d5a85"); s.box(18, 9, 12, 2, "#5d5a85")
        s.rect(19, 8, 10, 1, "#e2c8ff"); s.ball(12, 8, 3, 3, "#a86bff"); s.rect(8, 11, 3, 4, "#262438")
        s.rect(15, 11, 3, 3, "#5d5a85"); s.rect(29, 6, 1, 5, "#a86bff")
    elif key == "Frost":
        s.box(4, 5, 11, 6, "#4a3a45"); s.box(15, 5, 15, 5, "#5b7096"); s.rect(17, 7, 12, 1, "#8fe6ff")
        s.ball(12, 8, 3, 3, "#67d8ff"); s.rect(5, 11, 3, 3, "#cfdcec"); s.rect(18, 10, 3, 2, "#cfdcec")
        for x in (19, 23, 27):
            s.px(x, 10, "#e9fbff"); s.px(x, 11, "#8fe6ff")
    return s.outline()


def minigun(spin):
    s = Spr(44, 20)
    s.box(4, 5, 14, 10, "#7a3b1f", "#e09a52"); s.box(17, 4, 5, 12, "#4d5263")
    for i in range(4):
        y = 5 + (i * 3 + spin) % 11
        s.rect(22, y, 18, 2, "#9aa2b3" if (i + spin) % 2 else "#6d7486"); s.rect(22, y, 18, 1, "#c8cfdd")
    s.box(37, 4, 3, 12, "#4d5263"); s.ball(11, 10, 4, 4, "#e0913f")
    s.rect(8, 2, 7, 3, "#4d5263")
    return s.outline()


for k in ("Fire", "Storm", "Frost"):
    add("gun_" + k, small(k))
add("gun_Steel", minigun(0), minigun(1), minigun(2))


# ---------------------------------------------------------------- HUD guns, 96x48
# frames: 0 idle, 1-2 recoil, 3 open, 4 magazine out, 5 magazine in
def flash(s, x, y, c, r):
    for a in range(8):
        k = r if a % 2 == 0 else r * .55
        s.line(x, y, x + math.cos(a * math.pi / 4) * k, y + math.sin(a * math.pi / 4) * k, c, 3)
    s.oval(x, y, r * .5, r * .5, "#fff6d0")


def core(s, x, y, c, r=7, lit=False):
    s.oval(x, y, r + 2, r + 2, "#231f30"); s.oval(x, y, r + 1, r + 1, "#6d7280")
    s.ball(x, y, r, r, mix(c, "#ffffff", .35) if lit else c)
    s.rect(x - 3, y - 4, 2, 2, "#ffffff")


def hud_fire(f):
    s = Spr(96, 48); r = {1: 5, 2: 2}.get(f, 0)
    o = s if f in (0, 1, 2) else s
    drop = 9 if f in (3, 4, 5) else 0
    # stock and grip
    s.grid(0, 0, [], {})
    for i in range(16):
        s.rect(2 + r + i, 26 - i // 4, 1, 11 - i // 3, "#7a3b1f"); s.px(2 + r + i, 26 - i // 4, "#c97a42")
    s.line(24 + r, 30, 20 + r, 42, "#5a2c18", 7); s.line(24 + r, 30, 21 + r, 40, "#8f4a26", 3)
    # barrels tip down when the shotgun breaks open
    for j, (c, y) in enumerate((("#8a8f9e", 16), ("#6d7280", 23))):
        for x in range(46):
            dy = int(x * drop / 46)
            s.rect(44 + r + x, y + dy, 1, 7, c)
            s.px(44 + r + x, y + dy, "#d5dae6"); s.px(44 + r + x, y + 6 + dy, "#3e4250")
    s.rect(88 + r, 15 + drop, 3, 16, "#ff8a1f"); s.rect(88 + r, 15 + drop, 3, 2, "#ffd08a")
    s.box(48 + r, 29 + drop // 5, 20, 6, "#8f4a26", "#c97a42"); [s.rect(51 + r + i * 4, 30 + drop // 5, 1, 4, "#5a2c18") for i in range(4)]
    s.box(17 + r, 15, 29, 17, "#4a4353"); s.rect(19 + r, 17, 25, 2, "#6d6478")
    core(s, 32 + r, 23, "#ff7a2b", 7, f == 1)
    if f in (3, 4, 5):
        s.rect(42, 14, 5, 3, INK)
        for k in range(2):
            x, y = {3: (36, 6), 4: (28, 3), 5: (43, 8)}[f]
            s.box(x + k * 2, y + k * 6 - 2, 9, 4, "#d23b2e" if f != 3 else "#7a2f2a"); s.rect(x + k * 2, y + k * 6 - 2, 2, 4, "#ffc14d")
    # hand
    s.box(50 + r, 32 + drop // 5, 12, 6, SKIN, "#ffcf9e", "#b8704f"); s.box(19 + r, 30, 9, 8, SKIN, "#ffcf9e", "#b8704f")
    if f == 1:
        flash(s, 90, 22, "#ffb03b", 9)
    return s.outline()


def hud_storm(f):
    s = Spr(96, 48); r = {1: 3, 2: 1}.get(f, 0)
    s.box(2 + r, 20, 18, 9, "#262438"); s.rect(4 + r, 22, 12, 1, "#5d5a85"); s.box(2 + r, 18, 5, 16, "#3c3a56")
    s.box(16 + r, 14, 36, 17, "#3c3a56"); s.rect(18 + r, 16, 32, 2, "#5d5a85"); s.rect(18 + r, 27, 32, 2, "#262438")
    s.box(52 + r, 14, 36, 5, "#5d5a85"); s.box(52 + r, 25, 36, 5, "#5d5a85")
    for x in range(34):
        y = 21 + (2 if (x + f * 3) % 8 < 4 else -1) + ((x + f) % 2)
        s.rect(53 + r + x, y, 1, 2, "#e2c8ff" if f != 1 else "#ffffff")
    s.rect(86 + r, 12, 4, 20, "#a86bff"); s.rect(86 + r, 12, 4, 2, "#e2c8ff")
    s.box(26 + r, 8, 20, 5, "#262438"); s.rect(28 + r, 10, 16, 1, "#a86bff")
    s.line(24 + r, 31, 21 + r, 42, "#262438", 7); s.line(24 + r, 31, 22 + r, 40, "#3c3a56", 3)
    if f != 4:
        y = {3: 36, 5: 33}.get(f, 30)
        s.box(38 + r, y, 10, 13, "#6a35c9", "#e2c8ff"); [s.rect(40 + r, y + 3 + i * 3, 6, 1, "#e2c8ff") for i in range(3)]
    core(s, 34 + r, 22, "#a86bff", 6, f == 1)
    s.box(20 + r, 30, 8, 8, "#262438", "#5d5a85"); s.box(56 + r, 29, 10, 6, "#262438", "#5d5a85")
    if f == 1:
        flash(s, 90, 22, "#c79bff", 7)
    return s.outline()


def hud_frost(f):
    s = Spr(96, 48); r = {1: 6, 2: 3}.get(f, 0)
    for i in range(18):
        s.rect(1 + r + i, 24 - i // 5, 1, 12 - i // 4, "#4a3a45"); s.px(1 + r + i, 24 - i // 5, "#8a6f78")
    s.box(18 + r, 13, 30, 19, "#4a3a45"); s.rect(20 + r, 15, 26, 2, "#76606a")
    s.box(46 + r, 14, 44 - r // 2, 15, "#5b7096"); s.rect(48 + r, 16, 38, 2, "#a9bbd6")
    s.box(50 + r, 20, 34, 4, "#212a42"); s.rect(51 + r, 21, 32 if f != 1 else 10, 2, "#8fe6ff")
    for i, x in enumerate(range(52, 86, 6)):
        h = 3 + (i * 5) % 4
        for k in range(h):
            s.rect(x + r + k // 2, 29 + k, max(1, 3 - k), 1, "#e9fbff" if k == 0 else "#8fe6ff")
    s.rect(87 + r // 2, 12, 4, 19, "#33405e"); s.rect(87 + r // 2, 12, 4, 2, "#a9bbd6")
    if f in (3, 4, 5):  # little coffin cartridge drops in from above
        y = {3: -1, 4: 3, 5: 8}[f]
        s.rect(26, 9, 16, 6, INK); s.box(28, y, 12, 9, "#8a6f78" if f != 3 else "#4a3a45"); s.rect(31, y + 3, 6, 3, "#8fe6ff" if f != 3 else "#33405e")
    else:
        s.box(27 + r, 9, 14, 5, "#76606a")
    core(s, 33 + r, 23, "#67d8ff", 6, f == 1)
    s.line(23 + r, 32, 20 + r, 42, "#4a3a45", 7)
    s.box(18 + r, 31, 9, 8, "#cfdcec", "#ffffff", "#93a7c4"); s.box(52 + r, 30, 11, 6, "#cfdcec", "#ffffff", "#93a7c4")
    if f == 1:
        flash(s, 89, 21, "#8fe6ff", 9)
    return s.outline()


# frames: 0-2 spin, 3-5 spin + flash, 6 overheated
def hud_steel(f):
    s = Spr(96, 48); spin = f % 3; hot = f == 6; r = 2 if f in (3, 5) else 0
    s.box(2 + r, 12, 32, 24, "#b5622d", "#e09a52", "#7a3b1f"); s.rect(4 + r, 31, 28, 3, "#7a3b1f")
    for x, y in ((5, 15), (30, 15), (5, 28), (30, 28)):
        s.px(x + r, y, "#b4bccb")
    s.box(8 + r, 5, 20, 7, "#4d5263"); s.rect(12 + r, 7, 12, 2, INK)
    s.box(33 + r, 9, 9, 30, "#4d5263", "#b4bccb")
    for i in range(5):
        y = 11 + int((i * 5.4 + spin * 1.8) % 25)
        c = "#ff6a2b" if hot else "#8a92a5"
        s.rect(42 + r, y, 46, 4, c); s.rect(42 + r, y, 46, 1, "#ffd08a" if hot else "#d5dae6"); s.rect(42 + r, y + 3, 46, 1, "#a33a10" if hot else "#4d5263")
    s.box(60 + r, 9, 4, 30, "#4d5263", "#b4bccb"); s.box(84 + r, 9, 5, 30, "#4d5263", "#b4bccb")
    # ammo belt
    for i in range(6):
        s.rect(10 + r + i * 3, 36 + (i + spin) % 2 + i // 2, 2, 7, "#e0b03f"); s.px(10 + r + i * 3, 36 + (i + spin) % 2 + i // 2, "#fff1b8")
    core(s, 18 + r, 22, "#ff5a2b" if hot else "#e0913f", 7, f in (3, 4, 5))
    if f in (3, 4, 5):
        flash(s, 89, 15 + spin * 8, "#ffd23c", 7)
    if hot:
        for x, y in ((52, 4), (56, 1), (70, 5), (74, 2), (80, 6)):
            s.rect(x, y, 3, 3, "#cfd3dc")
    return s.outline()


for k, d, n in (("Fire", hud_fire, 6), ("Storm", hud_storm, 6), ("Frost", hud_frost, 6), ("Steel", hud_steel, 7)):
    add("hud_" + k, *[d(i) for i in range(n)])

if __name__ == "__main__":
    preview(["gun_Fire", "gun_Storm", "gun_Frost", "gun_Steel"], "/tmp/guns.png", 5, 6)
    preview(["hud_Fire", "hud_Storm", "hud_Frost", "hud_Steel"], "/tmp/hud.png", 3, 6)
