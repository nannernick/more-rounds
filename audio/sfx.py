"""Draws the first file of sound effects, effects.ogg. It is uploaded, so nothing here may change except the volumes (the last number of
each line, which only lands in Sounds.luau). New sounds go in sfx2.py. The volumes are set by measuring: a hit -27 dB, a kill -20, an explosion -16.
Guns are short, soft and low because you hear them thousands of times. Kills, crits and reloads get the crunch."""
from synth import *


class Sig(np.ndarray):
    """A sound that can be added to one of a different length."""
    def __add__(self, o):
        o = np.asarray(o); a = np.asarray(self); n = max(len(a), len(o)) if o.ndim else len(a)
        return (np.pad(a, (0, n - len(a))) + (np.pad(o, (0, n - len(o))) if o.ndim else o)).view(Sig)
    __radd__ = __add__
def sig(fn): return lambda *a, **k: np.asarray(fn(*a, **k)).view(Sig)
S = {}  # name -> (samples, volume)
def add(name, x, vol=1.): x = fade(np.asarray(x, float), .001, .008); S[name] = (x / max(1e-6, np.abs(x).max()), vol)
def seq(*parts):  # (time, sound) pairs mixed together
    out = np.zeros(max(secs(t) + len(x) for t, x in parts))
    for t, x in parts: out[secs(t):secs(t) + len(x)] += x
    return out
def note(m, t, duty=.25, rate=9): n = secs(t); return pulse(hz(m), n, duty) * decay(n, rate) * .7 + chiptri(hz(m), n) * decay(n, rate) * .5
def thump(a, b, t, rate, fall=30): n = secs(t); return sine(sweep(a, b, n, fall), n) * decay(n, rate)
def hiss(t, lo, hi, rate, hold=1): n = secs(t); return filt(np.concatenate([noise(n, hold) * decay(n, rate), np.zeros(n)]), lo, hi, 2)[:n]
def slide(a, b, t, duty=.5, rate=0): n = secs(t); return pulse(a * (b / a) ** np.linspace(0, 1, n), n, duty) * decay(n, rate)

note, thump, hiss, slide, seq, fm, crush, clang, crash = map(sig, (note, thump, hiss, slide, seq, fm, crush, clang, crash))

# ---- guns: soft
add("shot_Fire", thump(210, 62, .24, 17) + hiss(.24, 160, 1700, 19) * 1.5, .6)
add("shot_Storm", thump(520, 210, .09, 42, 60) * .8 + hiss(.09, 700, 3200, 60) * .5 + slide(900, 420, .07, .5, 50) * .12, .34)
add("shot_Frost", thump(330, 118, .3, 13) + fm(hz(79), secs(.3), 2.76, 1.1, 16) * decay(secs(.3), 15) * .26 + hiss(.12, 500, 2800, 40) * .5, .5)
add("shot_Steel", thump(260, 95, .08, 45, 60) + hiss(.08, 250, 2100, 60) * .7, .36)
add("shot_Blood", thump(300, 80, .16, 24, 45) + hiss(.16, 300, 2400, 34) * .9, .5)
add("shot_Dragon", hiss(.16, 120, 1300, 14) * 1.4 + thump(120, 60, .12, 20) * .4, .4)
add("shot_Railgun", thump(900, 60, .5, 9, 16) * .8 + hiss(.5, 200, 3000, 12) * .8 + slide(1400, 90, .32, .5, 14) * .15, .5)
# ---- hits and deaths: crunchy
add("hit", crush(hiss(.05, 700, 5200, 75, 2) + thump(420, 180, .05, 70), 5, 2), .42)
add("shield", crush(clang(80)[:secs(.12)], 5, 2), .4)
add("crit", crush(seq((0, hiss(.12, 900, 7000, 30, 2)), (0, thump(700, 150, .12, 24)), (.025, note(88, .14, .125, 20) * .5)), 5, 2), .55)
add("kill", crush(hiss(.17, 300, 5200, 21, 5) + thump(330, 60, .17, 19) * 1.1, 4, 3), .62)
add("kill_big", crush(hiss(.45, 120, 3800, 9, 7) + thump(260, 38, .45, 8, 14) * 1.3, 4, 3), .85)
add("boom", crush(hiss(.7, 60, 2600, 6.5, 6) * 1.2 + thump(170, 32, .7, 6, 12) * 1.4, 5, 3), .9)
add("ice", seq(*[(k * .022, fm(hz(84 + (k * 5) % 13), secs(.2), 3.7, 2, 20) * decay(secs(.2), 22) * .5) for k in range(6)], (0, hiss(.25, 2500, 9000, 16))), .42)
add("zap", crush(np.concatenate([pulse(900 + 700 * noise(secs(.13), 180), secs(.13), .3)]) * decay(secs(.13), 20), 5, 2) * .6 + hiss(.13, 2000, 7000, 26) * .5, .3)
add("burn", hiss(.35, 400, 3500, 8, 3), .3)
# ---- player
add("dash", filt(noise(secs(.22)), 300, 3600, 2) * np.sin(np.linspace(0, np.pi, secs(.22))) ** 1.5 + slide(240, 620, .18, .5, 12) * .1, .4)
add("hurt", crush(thump(300, 70, .28, 12, 18) * 1.2 + slide(420, 110, .25, .25, 10) * .5 + hiss(.2, 300, 2500, 18, 4) * .6, 4, 3), .95)
add("down", seq(*[(k * .13, note(62 - k * 4, .3, .5, 7)) for k in range(4)]), .7)
add("revive", seq(*[(k * .07, note(60 + (0, 4, 7, 12, 16)[k], .35, .25, 7)) for k in range(5)]), .7)
add("reload", crush(seq((0, hiss(.05, 900, 5000, 70)), (.005, thump(240, 130, .05, 60)), (.09, hiss(.04, 1500, 6000, 90) * .6)), 5, 2), .62)
add("loaded", crush(seq((0, thump(320, 140, .07, 45)), (0, hiss(.05, 1200, 6500, 70)), (.05, clang(74)[:secs(.1)] * .35)), 5, 2), .65)
add("perfect", seq((0, crush(clang(76)[:secs(.12)], 5, 2) * .5), (0, note(79, .1, .25, 12)), (.06, note(86, .3, .25, 9))), .45)
add("jam", crush(seq((0, slide(150, 95, .09, .5, 12)), (.11, slide(140, 80, .16, .5, 10)), (0, hiss(.06, 800, 4000, 50))), 4, 3), .5)
add("overheat", seq((0, hiss(.9, 1800, 9000, 3.4)), (0, slide(700, 120, .5, .5, 5) * .3)), .48)
add("lockdown", crush(seq((0, clang(50) * .8), (.12, clang(45)), (.12, thump(180, 45, .4, 9))), 5, 2), .95)
add("overcharge", seq((0, slide(180, 1400, .4, .25, 0) * np.linspace(.1, .8, secs(.4))), (.36, hiss(.3, 1000, 8000, 12))), .36)
add("heal", seq((0, note(72, .2, .5, 10)), (.07, note(79, .3, .5, 9))), .35)
# ---- interface
add("ui", thump(620, 420, .05, 60) + note(76, .05, .5, 50) * .3, .4)
add("hover", thump(880, 760, .025, 120), .14)
add("coin", seq((0, note(83, .08, .5, 8)), (.07, note(88, .42, .5, 7))), .4)
add("flip", seq(*[(k * .055, fm(hz(91 + k % 2 * 2), secs(.09), 2.4, 1, 20) * decay(secs(.09), 40) * (.35 + .1 * (k % 2))) for k in range(17)], (0, fm(hz(86), secs(.5), 3.1, 1.5, 9) * decay(secs(.5), 8))), .32)
add("clink", fm(hz(96), secs(.3), 1.47, 1.4, 20) * decay(secs(.3), 17) + hiss(.02, 3000, 9000, 150), .38)
add("insert", crush(seq((0, hiss(.12, 800, 4500, 22)), (.1, thump(190, 70, .2, 18)), (.1, clang(66)[:secs(.2)] * .5)), 5, 2), .8)
add("start", seq(*[(k * .075, note((57, 64, 69, 72, 76, 81, 88)[k], .28, .25 if k % 2 else .5, 8)) for k in range(7)], (.45, crash()[:secs(.7)] * .5)), .5)
add("switch", seq((0, note(81, .06, .5, 30)), (.03, hiss(.05, 1500, 6000, 60) * .5)), .35)
add("deny", crush(seq((0, slide(180, 160, .09, .5, 6)), (.12, slide(140, 125, .14, .5, 8))), 4, 3), .32)
add("buy", seq((0, clang(84)[:secs(.1)] * .5), (.05, note(76, .1, .25, 14)), (.11, note(83, .3, .25, 9))), .42)
add("scrap", crush(fm(hz(88), secs(.09), 1.8, 2, 30) * decay(secs(.09), 34) + hiss(.03, 3000, 9000, 100) * .5, 5, 2), .32)
# ---- rooms and rewards
add("door", crush(seq((0, hiss(.3, 150, 1500, 9, 4)), (.16, thump(140, 50, .25, 14))), 5, 2), .55)
add("clear", seq(*[(k * .09, note((65, 69, 72, 77)[k], .4, .25, 7)) for k in range(4)]), .5)
add("ladder", seq(*[(k * .06, note(77 - k * 3, .16, .5, 14)) for k in range(6)], (.1, hiss(.5, 200, 1500, 6))), .5)
add("rattle", crush(seq(*[(k * .06, thump(210 - k * 6, 90, .06, 50) + hiss(.04, 600, 3000, 70) * .6) for k in range(6)]), 5, 2), .8)
add("burst", seq((0, crush(hiss(.5, 100, 4000, 8, 5) + thump(190, 40, .5, 8), 5, 3)), (.04, crash()[:secs(1)] * .5), *[(.06 + k * .05, note(72 + (0, 4, 7, 12, 16, 19)[k], .5, .25, 6) * .6) for k in range(6)]), .7)
add("item", seq(*[(k * .055, note((72, 76, 79, 84)[k], .3, .25, 8)) for k in range(4)]), .5)
for i, (chord, name) in enumerate((((60, 67), "common"), ((60, 67, 72), "rare"), ((62, 69, 74, 77, 81), "epic"), ((60, 67, 72, 76, 79, 84, 88, 91), "legendary"))):  # longer and brighter the better the drop
    tail = .4 + i * .35; add("drop_" + name, seq((0, thump(150, 45, .3, 12)), *[(k * .07, note(m, tail, .25, 5 - i * .8)) for k, m in enumerate(chord)], *([(.1, crash()[:secs(.6 + i * .25)] * .22 * i)] if i > 1 else [])), .5 + i * .1)
add("snap", crush(seq((0, clang(64)[:secs(.15)]), (.06, clang(71)[:secs(.25)]), (.06, thump(200, 80, .15, 20))), 5, 2), .75)
add("level", seq(*[(k * .08, note((65, 69, 72, 77, 81)[k], .5, .5, 6)) for k in range(5)]), .55)
add("win", seq(*[(t, note(m, d, .25, 4)) for t, m, d in ((0, 65, .3), (.14, 65, .2), (.28, 69, .3), (.42, 72, .4), (.42, 65, .4), (.7, 77, 1.3), (.7, 72, 1.3), (.7, 69, 1.3))], (.7, crash())), .8)
add("lose", seq(*[(k * .24, note((64, 60, 57, 52)[k], .7, .5, 4)) for k in range(4)], (.72, thump(90, 35, 1, 3))), .8)
# ---- enemies and bosses
add("spawn", slide(120, 480, .16, .5, 6) * .4 + hiss(.16, 500, 3000, 16) * .5, .28)
add("warn", seq((0, note(74, .07, .5, 22)), (.08, note(74, .07, .5, 22))), .22)
add("enemy_shot", thump(480, 170, .11, 32, 40) + crush(hiss(.08, 500, 2600, 45, 3), 5, 2) * .4, .32)
add("fuse", seq(*[(k * .075, note(76 + k * 2, .05, .25, 30)) for k in range(8)]), .3)
add("charge", crush(slide(70, 230, .45, .5, 0) * np.linspace(.2, 1, secs(.45)) + hiss(.45, 100, 900, 2) * .5, 5, 3), .34)
add("laser", crush(seq((0, sum(saw(110 * d, secs(.6)) for d in (1, 1.01, 1.5)) * decay(secs(.6), 4) * .4), (0, hiss(.3, 800, 5000, 12))), 5, 2), .5)
add("teleport", slide(1200, 200, .2, .25, 8) * .5 + slide(200, 1500, .24, .5, 4) * .3 + hiss(.24, 1500, 6000, 10) * .4, .4)
add("boss_in", seq((0, thump(110, 30, 1.6, 2.2, 5) * 1.3), (0, crush(sum(saw(hz(38) * d, secs(1.5)) for d in (1, 1.012, .5, 1.498)) * decay(secs(1.5), 2.2) * .4, 5, 3)), *[(k * .3, note(62 if k % 2 else 63, .28, .5, 5) * .5) for k in range(4)]), 1)
add("boss_phase", seq((0, crush(slide(90, 420, .7, .5, 0) * np.linspace(.3, 1, secs(.7)), 4, 4) * .6), (.65, crush(hiss(.8, 60, 3000, 5, 6) + thump(150, 30, .8, 5, 10) * 1.4, 4, 3))), .8)
add("boss_die", seq(*[(k * .11, crush(hiss(.3, 100, 3000, 13, 5) + thump(200 - k * 8, 45, .3, 13), 4, 3) * .5) for k in range(10)], (1.15, crush(hiss(1.6, 40, 3500, 2.6, 7) + thump(120, 26, 1.6, 2.4, 6) * 1.5, 5, 3)), (1.15, crash() * .6)), .95)
add("rain", hiss(.22, 200, 2200, 20, 3) + thump(900, 180, .22, 14, 20) * .5, .3)
# ---- saved for crates and nightmare mode
add("tick", thump(900, 600, .03, 100) + hiss(.02, 2000, 7000, 150) * .5, .4)
add("nightmare", seq((0, crush(sum(saw(hz(32) * d, secs(1.8)) for d in (1, 1.06, 1.414)) * decay(secs(1.8), 1.7) * .4, 4, 4)), (0, thump(80, 28, 1.8, 2, 4)), (.5, filt(noise(secs(1.2)), 1500, 6000) * np.linspace(0, 1, secs(1.2)) ** 2 * .3)), 1)
# ---- taunts, one per character
add("taunt_Fire", seq((0, hiss(.5, 300, 3000, 6, 2)), *[(k * .1, note((69, 72, 69, 76)[k], .12, .25, 14)) for k in range(4)]), .4)
add("taunt_Storm", crush(seq(*[(k * .06, pulse((hz(81), hz(93), hz(86), hz(98))[k % 4], secs(.05), .125) * decay(secs(.05), 20)) for k in range(8)]), 5, 2), .3)
add("taunt_Frost", seq((0, fm(hz(62), secs(1.2), 1.41, 3, 3) * decay(secs(1.2), 3)), (.35, fm(hz(61), secs(1.2), 1.41, 3, 3) * decay(secs(1.2), 3))), .4)
add("taunt_Steel", crush(seq((0, slide(160, 110, .2, .5, 3)), (.26, slide(130, 210, .3, .5, 3)), (0, hiss(.5, 1500, 6000, 5) * .3)), 4, 4), .4)
add("taunt_Blood", seq(*[(k * .11, chiptri(hz((74, 73, 71, 68)[k]) * (1 + .02 * np.sin(np.arange(secs(.2)) / SR * 45)), secs(.2)) * decay(secs(.2), 9)) for k in range(4)]), .45)


def pack(write=False):
    gap = secs(.12); at = secs(.1); chunks = [np.zeros(at)]; out = {}
    for name, (x, vol) in S.items():
        out[name] = (at / SR, len(x) / SR, vol); chunks += [x * .85, np.zeros(gap)]; at += len(x) + gap
    if write: save("effects.ogg", np.concatenate(chunks), 6)
    return out
