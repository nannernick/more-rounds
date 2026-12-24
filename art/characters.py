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
    s = Spr(32)
    b = pose[2] + up
    D, d, l = "#3c3a56", "#262438", "#5d5a85"
    P, p, pl = "#a86bff", "#6a35c9", "#e2c8ff"
    # scarf trailing behind
    for i in range(4):
        y = 16 + b + i // 2 + (sway if i > 1 else 0) // 2
        s.rect(8 - i * 2, y, 3, 3 - i // 2, p if i % 2 else P)
    legs(s, 15, 24, 29, pose, D, "#1d1b2b")
    for (dx, lift) in (pose[0],):
        s.px(17 + dx, 28 - lift, P)
    # suit
    s.rect(11, 16 + b, 10, 9, D)
    s.rect(11, 16 + b, 2, 9, d)
    s.rect(20, 17 + b, 1, 7, l)
    s.rect(14, 18 + b, 5, 4, d)
    s.rect(15, 19 + b, 3, 2, pl if sway % 2 else P)
    s.line(12, 17 + b, 12, 23 + b, p)
    s.px(13, 24 + b, p); s.px(19, 23 + b, l)
    s.rect(10, 15 + b, 12, 2, P)
    s.rect(10, 16 + b, 12, 1, p)
    # helmet and mask
    s.grid(9, 3 + b, [
        "....llll....",
        "..lDDDDDDl..",
        ".lDDDDDDDDD.",
        ".DDDDDDDDDDd",
        "dDDddddddddd",
        "dDdPPPPPPPPP",
        "dDdVVVVVWWVP",
        "dDdPPPPPPPPP",
        "dDDddddddddd",
        ".dDDlDlDlDd.",
        ".dDDdDdDdDd.",
        "..dddddddd..",
    ], {"l": l, "D": D, "d": d, "P": p, "V": "#ffffff" if blink else pl, "W": "#ffffff"})
    # antenna
    s.line(11, 5 + b, 9, 1 + b, l); s.px(9, 1 + b, pl if sway % 2 else P)
    return s.outline()


def mortician(pose, up=0, sway=0, blink=False):
    s = Spr(32)
    b = pose[2] + up
    C, c, cl = "#33405e", "#212a42", "#5b7096"
    I, i2, w = "#8fe6ff", "#4aa8d8", "#e9fbff"
    K, k = "#cfdcec", "#93a7c4"
    # coffin-shaped cryo tank on her back
    s.grid(3, 9 + b, [
        "..tttt..",
        ".tTTTTt.",
        "tTIIIITt",
        "tTIwIITt",
        "tTIIIITt",
        "tTIIwITt",
        ".tIIIIt.",
        ".tTIITt.",
        ".tTIITt.",
        ".tTTTTt.",
        "..tttt..",
    ], {"t": "#4a3a45", "T": "#76606a", "I": i2 if sway % 2 else I, "w": w})
    # long coat with a swinging hem
    s.rect(11, 16 + b, 10, 6, C)
    for j in range(8):
        half = 5 + j // 3
        s.rect(16 - half - (sway // 2 if j > 4 else 0), 20 + b + j - (1 if b else 0), half * 2, 1, C if j < 7 else cl)
    s.rect(11, 16 + b, 2, 11, c)
    s.rect(16, 17 + b, 1, 10, c)
    s.rect(14, 16 + b, 5, 3, "#e9edf5")
    s.px(16, 17 + b, i2); s.px(16, 18 + b, I)
    s.px(18, 20 + b, w); s.px(18, 23 + b, w)
    s.rect(20, 17 + b, 1, 8, cl)
    (f, fl), (g, gl) = pose[0], pose[1]
    s.rect(16 + f // 2, 28 - fl // 2, 4, 2, "#14121c"); s.rect(11 + g // 2, 28 - gl // 2, 4, 2, "#14121c")
    # white hair and pale face
    s.grid(9, 7 + b, [
        "hHHHHHHHHHH.",
        "hHHKKKKKKKk.",
        "hHKKEEKKEEk.",
        "hHKKIEKKIEk.",
        "hHKKKKKKKKk.",
        "hHkKKKMMKKk.",
        "hH.kKKKKKk..",
        "hH...kkk....",
        "hH..........",
        ".h..........",
    ], {"H": "#f4f8ff", "h": "#a9bbd6", "K": K, "k": k, "E": K if blink else INK, "I": k if blink else i2, "M": "#6c4a66"})
    # top hat
    s.rect(11, 1 + b, 9, 5, c)
    s.rect(18, 1 + b, 1, 4, cl)
    s.rect(11, 1 + b, 9, 1, C)
    s.rect(11, 4 + b, 9, 1, I)
    s.rect(8, 6 + b, 15, 1, c)
    s.rect(8, 5 + b, 15, 1, C)
    return s.outline()


def tetanus(pose, up=0, sway=0, blink=False):
    s = Spr(48)
    b = pose[2] + up
    R, r, rl = "#b5622d", "#7a3b1f", "#e09a52"
    M, m, ml = "#7d8494", "#4d5263", "#b4bccb"
    # smokestack
    s.box(12, 5 + b, 5, 11, m)
    s.rect(11, 4 + b, 7, 2, M)
    if sway:
        s.rect(11 - sway, 1, 3, 2, "#8a8794"); s.rect(14 - sway, 0, 2, 2, "#a9a6b3")
    # piston legs with big feet
    for (dx, lift), dark, hip in ((pose[1], True, 17), (pose[0], False, 28)):
        c = m if dark else M
        fx, fy = hip + dx, 44 - lift
        s.line(hip + 1, 33, fx + 1, fy - 4, c, 4)
        s.line(hip + 1, 33, fx + 1, fy - 4, ml if not dark else M, 1)
        s.box(fx - 4, fy - 3, 11, 5, mix(R, INK, .35) if dark else R)
    # body: big rusty boiler
    s.box(10, 15 + b, 27, 20, R, rl, r)
    s.rect(12, 30 + b, 23, 3, r)
    s.rect(30, 17 + b, 5, 12, rl)
    s.box(17, 19 + b, 12, 9, m, m, "#2f3240")
    for i in range(3):
        s.rect(19, 21 + b + i * 2, 8, 1, "#ff9b3d" if (i + sway) % 3 else "#ffd98a")
    # rivets, patches, rust holes
    for x, y in ((12, 17), (34, 17), (12, 27), (34, 31), (23, 17), (12, 32)):
        s.px(x, y + b, ml); s.px(x, y + 1 + b, r)
    s.box(31, 24 + b, 5, 5, M)
    s.px(32, 25 + b, m); s.px(34, 27 + b, m)
    for x, y in ((14, 24), (15, 25), (14, 26), (27, 31), (28, 30), (21, 31)):
        s.px(x, y + b, "#4d2615")
    # shoulder
    s.ball(11, 19 + b, 5, 5, M)
    # head: dented dome with one eye
    s.oval(26, 13 + b, 9, 8, R, lambda x, y: y <= 14 + b)
    s.oval(24, 10 + b, 5, 4, rl, lambda x, y: y <= 9 + b)
    s.rect(17, 14 + b, 19, 2, m)
    s.rect(17, 14 + b, 19, 1, ml)
    s.box(25, 8 + b, 10, 5, "#231a22", "#3a2c38", "#120e16")
    if not blink:
        s.rect(29, 9 + b, 4, 3, "#ffb03b"); s.rect(30, 9 + b, 2, 2, "#fff1b8")
    s.line(20, 6 + b, 18, 1 + b, ml); s.px(18, 1 + b, "#ff3d55")
    s.px(21, 12 + b, "#4d2615"); s.px(20, 11 + b, "#4d2615")
    return s.outline()


def fallen(draw):
    s = draw(STAND, 0, 0, True)
    im = s.im.rotate(90, resample=0, expand=False)
    o = Spr(s.w)
    o.im.paste(im, (0, s.w // 6))
    o.p = o.im.load()
    return o


for key, draw in (("Fire", cinder), ("Storm", volt), ("Frost", mortician), ("Steel", tetanus)):
    add(key + "_idle", draw(STAND, 0, 0), draw(STAND, 0, 1), draw(STAND, 1, 2), draw(STAND, 1, 1, True))
    add(key + "_run", *[draw(p, 0, 1 + i % 3) for i, p in enumerate(RUN)])
    add(key + "_down", fallen(draw))

if __name__ == "__main__":
    preview([k + "_" + a for k in ("Fire", "Storm", "Frost") for a in ("idle", "run")] , "/tmp/chars.png", 6, 10)
    preview(["Steel_idle", "Steel_run"], "/tmp/steel.png", 5, 5)
