"""The four playable characters. 32x32 (Tetanus 48x48), facing right. Guns are separate sprites that
rotate around the hands. Frames: <Key>_idle x4, <Key>_run x6, <Key>_down x1."""
from kit import *

# (front leg x, lift), (back leg x, lift), body bob for each run frame
RUN = [((4, 0), (-4, 1), 0), ((2, 0), (-3, 3), 1), ((-1, 0), (1, 3), 0), ((-4, 1), (4, 0), 0), ((-3, 3), (2, 0), 1), ((1, 3), (-1, 0), 0)]


def legs(s, cx, top, foot, pose, cloth, boot, w=3):
    """Two legs from the hips to the feet; the back leg is darker."""
    for (dx, lift), dark in ((pose[1], True), (pose[0], False)):
        c = mix(cloth, INK, .35) if dark else cloth
        b = mix(boot, INK, .3) if dark else boot
        hip = cx + (-2 if dark else 1)
        fx, fy = hip + dx, foot - lift
        s.line(hip, top, fx, fy - 2, c, w)
        s.rect(fx - 1, fy - 1, w + 1, 2, b)
        s.px(fx - 1, fy - 1, mix(b, "#ffffff", .25))


STAND = ((1, 0), (-1, 0), 0)


def cinder(pose, up=0, sway=0, blink=False):
    s = Spr(32)
    b = pose[2] + up
    H, h, hh, hl = "#ff8a1f", "#d9560f", "#a33a10", "#ffc14d"
    S, sh, sl = "#e8a878", "#b8704f", "#ffcf9e"
    # hair flowing behind
    for i, (x, y, w, c) in enumerate([(5, 9, 7, h), (4, 11, 7, h), (3, 13, 7, H), (3, 15, 6, h), (2, 17, 6, H), (2, 19, 5, h), (2, 21, 4, hh), (3, 23, 2, hh)]):
        k = sway if i > 3 else (sway // 2 if i > 1 else 0)
        s.rect(x - k, y + b, w, 2, c)
        s.px(x - k, y + b, hh)
        if i % 2 == 0:
            s.px(x - k + 2, y + b, hl)
    legs(s, 15, 24, 29, pose, "#5a4332", "#2e2530")
    # torso: bare, with burn scars
    s.rect(11, 17 + b, 10, 7, S)
    s.rect(11, 17 + b, 2, 7, sh)
    s.rect(19, 17 + b, 2, 3, sl)
    s.rect(14, 18 + b, 6, 1, sl)
    s.rect(14, 20 + b, 6, 1, sh)
    s.px(16, 21 + b, sh); s.px(16, 22 + b, sh); s.px(18, 22 + b, sh)
    s.px(13, 21 + b, "#c23b2e"); s.px(14, 22 + b, "#c23b2e"); s.px(13, 23 + b, "#c23b2e")
    s.rect(11, 23 + b, 10, 2, "#2e2530")
    s.rect(17, 23 + b, 2, 2, "#ffc14d")
    # head
    s.grid(8, 4 + b, [
        "...LLHHHL...",
        ".LLHHHHHHL..",
        "LHHHHHHHHHH.",
        "HHHHHHHHHHHh",
        "HHHHHSSHSSSh",
        "hHHHSSSSSSSs",
        "hHHSSEESSEEs",
        "hHHSSWESSWEs",
        "hHhSSSSSSSSs",
        "hHhsSSSMMMSs",
        "hh.sSSSSSSs.",
        "h...ssssss..",
    ], {"L": hl, "H": H, "h": h, "S": S, "s": sh, "E": S if blink else INK, "W": sh if blink else "#ffffff", "M": "#7a2f2a"})
    s.rect(13, 16 + b, 6, 1, sh)
    # lit fuse between his teeth
    s.px(19, 13 + b, "#d8d0c0"); s.px(20, 13 + b, "#d8d0c0"); s.px(21, 12 + b, "#d8d0c0")
    s.px(22, 11 + b, "#ffef9e"); s.px(22, 10 + b, "#ff6a2b" if sway % 2 else "#ffc14d")
    return s.outline()


def volt(pose, up=0, sway=0, blink=False):
    """Slim and hooded, with a tesla coil on the back and a long torn scarf."""
    s = Spr(32)
    b = pose[2] + up
    D, d, l = "#2d2b45", "#1b1930", "#5a5788"
    P, p, pl = "#b06bff", "#6a35c9", "#f0e0ff"
    # scarf: long, split tail
    for i in range(7):
        y = 15 + b + (i * (1 + sway % 2)) // 3
        s.rect(9 - i, y, 2, 3, P if i % 3 else p)
        if i > 3:
            s.rect(9 - i, y + 4 - i % 2, 2, 1, p)
    # coil on the back with a crackling tip
    s.rect(7, 9 + b, 2, 11, "#8a8f9e"); [s.rect(5, 10 + b + k * 3, 6, 1, "#e0a83a") for k in range(3)]
    s.oval(7.5, 7 + b, 2, 2, pl if sway % 2 else P)
    for x, y in (((4, 4), (5, 6), (3, 3)) if sway % 2 else ((10, 3), (9, 5), (4, 7))):
        s.px(x, y + b, "#ffffff")
    legs(s, 16, 23, 29, pose, D, d, 2)
    for dx, lift in pose[:2]:
        s.rect(16 + dx, 28 - lift, 3, 1, P)
    # slim armored suit
    s.rect(12, 16 + b, 8, 8, D); s.rect(12, 16 + b, 2, 8, d); s.rect(19, 17 + b, 1, 6, l)
    s.grid(14, 17 + b, ["..Z.", ".ZZ.", "ZZZZ", ".ZZ.", ".Z.."], {"Z": pl if sway % 2 else P})
    s.rect(11, 14 + b, 10, 2, P); s.rect(11, 15 + b, 10, 1, p)
    # pointed hood and a wide glowing visor
    s.grid(9, 2 + b, [
        "..dd........",
        ".dlDDD......",
        ".dlDDDDDD...",
        "ddDDDDDDDD..",
        "dDDDDDDDDDD.",
        "dDDdddddddd.",
        "dDdPPPPPPPPP",
        "dDdVVVVVWWVV",
        "dDdPPPPPPPPP",
        "dDDddddddddd",
        ".dDdlDlDlDd.",
        "..ddddddddd.",
    ], {"l": l, "D": D, "d": d, "P": P, "V": "#ffffff" if blink else pl, "W": "#ffffff"})
    return s.outline()


def mortician(pose, up=0, sway=0, blink=False):
    """Tall and narrow: stovepipe hat, long coat, silver-blond hair, blank glowing eyes."""
    s = Spr(32, 36)
    b = pose[2] + up + 4
    C, c, cl = "#26314d", "#161d33", "#4d6288"
    I, i2, w = "#8fe6ff", "#4aa8d8", "#f2fdff"
    K, k = "#b9cbe0", "#7f94b5"
    H, h, hh = "#efe5bf", "#cdbd8c", "#fffbe6"
    # coffin on the back, frost leaking out
    s.grid(3, 8 + b, [
        "..tttt..", ".tTTTTt.", "tTTIITTt", "tTTIITTt", "tTIIIITt", "tTIIIITt", ".tTIITt.", ".tTIITt.", ".tTIITt.", ".tTIITt.", ".tTTTTt.", "..tttt..",
    ], {"t": "#3a2a34", "T": "#6b545f", "I": i2 if sway % 2 else I})
    s.px(4 + sway, 6 + b, w); s.px(6 - sway, 4 + b, I)
    # long coat, flared hem
    s.rect(12, 15 + b, 8, 6, C)
    for j in range(9):
        half = 4 + j // 3
        s.rect(16 - half - (sway // 2 if j > 4 else 0), 19 + b + j - (1 if pose[2] or up else 0), half * 2, 1, C if j < 8 else I)
    s.rect(12, 15 + b, 2, 12, c); s.rect(16, 17 + b, 1, 10, c); s.rect(19, 16 + b, 1, 8, cl)
    s.rect(14, 15 + b, 5, 3, "#e9edf5"); s.rect(16, 15 + b, 1, 4, i2)
    s.px(18, 20 + b, w); s.px(18, 23 + b, w)
    (f, fl), (g, gl) = pose[0], pose[1]
    s.rect(16 + f // 2, 32 - fl // 2, 4, 2, "#0f0e16"); s.rect(11 + g // 2, 32 - gl // 2, 4, 2, "#0f0e16")
    # long silver-blond hair, blowing back
    for j in range(13):
        s.rect(9 - (j // 4) - (sway // 2 if j > 6 else 0), 6 + b + j, 4, 1, H if j % 4 else hh)
        s.px(9 - (j // 4) - (sway // 2 if j > 6 else 0), 6 + b + j, h)
    s.grid(10, 6 + b, [
        "hHHHHHHHHH.",
        "HHhKKKKKKk.",
        "HHKkkkKkkk.",
        "HHKWWWKWWWI",
        "HHKWWWKWWWI",
        "HhKKKKKKKk.",
        "Hh.KKkkkKk.",
        "Hh..KKKKk..",
        ".h.........",
    ], {"H": H, "h": h, "K": K, "k": k, "W": k if blink else "#ffffff", "I": K if blink else I})
    # stovepipe hat
    s.rect(11, -3 + b, 9, 8, c); s.rect(11, -3 + b, 9, 1, cl); s.rect(18, -3 + b, 1, 7, cl); s.rect(11, 2 + b, 9, 2, I); s.rect(11, 3 + b, 9, 1, i2)
    s.rect(8, 5 + b, 15, 1, c); s.rect(8, 4 + b, 15, 1, C)
    return s.outline()


RUST, RD, RL = "#c0622a", "#7a3515", "#f0a052"
MET, MD, ML = "#7d8494", "#474c5c", "#c3cad8"


def tetanus(pose, up=0, sway=0, blink=False):
    """Squat rust bucket. 36x36."""
    s = Spr(36)
    b = pose[2] + up
    # smokestack puffing
    s.box(8, 6 + b, 4, 9, MD); s.rect(7, 5 + b, 6, 2, MET)
    if sway:
        s.rect(8 - sway, 2, 3, 2, "#8a8794"); s.rect(10 - sway, 1, 2, 2, "#b7b4c2")
    for (dx, lift), dark, hip in ((pose[1], True, 12), (pose[0], False, 20)):
        c = MD if dark else MET
        fx, fy = hip + dx * 3 // 4, 33 - lift
        s.line(hip + 1, 26, fx + 1, fy - 3, c, 3)
        s.box(fx - 3, fy - 2, 8, 4, mix(RUST, INK, .4) if dark else RUST)
    # boiler body
    s.box(7, 14 + b, 20, 14, RUST, RL, RD); s.rect(9, 25 + b, 16, 2, RD); s.rect(22, 16 + b, 3, 8, RL)
    s.box(12, 17 + b, 9, 7, MD, MD, "#2b2e3b")
    for i in range(2):
        s.rect(14, 19 + b + i * 2, 5, 1, "#ff9b3d" if (i + sway) % 2 else "#ffe08a")
    for x, y in ((9, 16), (24, 16), (9, 23), (24, 24)):
        s.px(x, y + b, ML)
    for x, y in ((10, 20), (11, 21), (10, 22), (21, 25), (22, 24)):
        s.px(x, y + b, "#4d2210")
    s.ball(8, 17 + b, 4, 4, MET)
    # dome head, one eye, bent antenna
    s.oval(18.5, 13 + b, 7.5, 7, RUST, lambda x, y: y <= 13 + b); s.oval(17, 9 + b, 4, 2.5, RL, lambda x, y: y <= 9 + b)
    s.rect(11, 13 + b, 16, 2, MD); s.rect(11, 13 + b, 16, 1, ML)
    s.box(18, 8 + b, 8, 5, "#1c141a", "#3a2c38", "#0d0a10")
    if not blink:
        s.rect(21, 9 + b, 4, 3, "#ffb03b"); s.rect(22, 9 + b, 2, 2, "#fff6c8")
    s.line(14, 7 + b, 12, 3 + b, ML); s.px(12, 3 + b, "#ff3d55")
    return s.outline()


def turret_form(f, drop=0):
    """Lockdown: legs fold out into anchored claws and the boiler becomes a gun emplacement. 44x36."""
    s = Spr(44, 36); d = drop
    for side in (-1, 1):  # claws dug into the floor
        for k in range(2):
            x0, x1 = 21.5 + side * 6, 21.5 + side * (13 + k * 5 - d * 3)
            s.line(x0, 24, x1, 27 + k, MET, 3); s.line(x1, 27 + k, x1 + side * 2, 32, MD, 3); s.rect(x1 + side * 2 - 1, 32, 3, 2, ML)
    s.box(9 + d, 25 - d * 2, 26 - d * 2, 8 + d * 2, RUST, RL, RD)
    for k in range(4):  # hazard stripes
        s.line(12 + k * 6, 31, 15 + k * 6, 27, "#ffc93c", 2)
    s.box(12, 20 - d * 2, 20, 6, MD, ML)
    s.oval(21.5, 20 - d * 2, 9, 9, RUST, lambda x, y: y <= 20 - d * 2); s.oval(19, 14 - d * 2, 5, 3, RL, lambda x, y: y <= 14 - d * 2)
    s.box(19, 13 - d * 2, 11, 5, "#1c141a", "#3a2c38", "#0d0a10"); c = "#ff4a2b" if f % 2 else "#ffb03b"
    s.rect(24, 14 - d * 2, 4, 3, c); s.rect(25, 14 - d * 2, 2, 2, "#fff6c8")
    for x in (14, 29):
        s.px(x, 22 - d * 2, "#ffffff")
    s.rect(15, 8 - d * 2, 4, 5, MD); s.rect(14, 7 - d * 2, 6, 2, MET); s.rect(16, 4 - d * 2, 2, 2, "#ff3d55" if f % 2 else "#ffc93c")
    return s.outline()


def fallen(draw):
    s = draw(STAND, 0, 0, True)
    n = max(s.w, s.h)
    o = Spr(n)
    o.im.paste(s.im, ((n - s.w) // 2, (n - s.h) // 2))
    r = Spr(n)
    r.im.paste(o.im.rotate(90), (0, n // 6))
    r.p = r.im.load()
    return r


for key, draw in (("Fire", cinder), ("Storm", volt), ("Frost", mortician), ("Steel", tetanus)):
    add(key + "_idle", *[f.thick() for f in (draw(STAND, 0, 0), draw(STAND, 0, 1), draw(STAND, 1, 2), draw(STAND, 1, 1, True))])
    add(key + "_run", *[draw(p, 0, 1 + i % 3).thick() for i, p in enumerate(RUN)])
    add(key + "_down", fallen(draw).thick())
add("Steel_turret", turret_form(0).thick(), turret_form(1).thick(), turret_form(0, 1).thick(), turret_form(1, 2).thick())

if __name__ == "__main__":
    preview([k + "_" + a for k in ("Fire", "Storm", "Frost", "Steel") for a in ("idle", "run")] + ["Steel_turret"], "/tmp/chars.png", 4, 10)
