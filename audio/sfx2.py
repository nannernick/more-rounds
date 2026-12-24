"""The second file of sound effects, effects2.ogg. effects.ogg is already uploaded and can never change, so new sounds go here.
Sfx.luau says which older sound stands in for each of these until this file is uploaded."""
from sfx import *

N = {}  # name -> (samples, volume)
def aweight(f): f = np.maximum(f, 1) ** 2; return 13682 ** 2 * f ** 2 / ((f + 20.6 ** 2) * np.sqrt((f + 107.7 ** 2) * (f + 737.9 ** 2)) * (f + 12194 ** 2))
def loudness(x):  # the loudest 50 ms the way ears weigh it, in dB
    n = len(x) + 4410; y = np.fft.irfft(np.fft.rfft(x, n) * aweight(np.fft.rfftfreq(n, 1 / SR)), n); return 10 * np.log10(np.convolve(y ** 2, np.ones(2205) / 2205).max())
def new(name, x, loud, cut=8500):  # loud: how loud it ends up in the game. A hit is -27, a kill -20, an explosion -15.
    x = fade(filt(np.concatenate([np.asarray(x, float), np.zeros(secs(.03))]), 35, cut, 2), .001, .012); x = x / np.abs(x).max()
    N[name] = (x, round(min(1.3, 10 ** ((loud - loudness(x * .85)) / 20)), 2))
def swell(t, up=.3): k = np.linspace(0, 1, secs(t)); return np.minimum(k / up, 1) * np.minimum((1 - k) / (1 - up), 1)
def grit(t, lo, hi, hold=4): n = secs(t); return filt(noise(n, hold), lo, hi, 2)
def grains(t, count, lo, hi, seed=5):  # sand, gravel, coins: many tiny clicks at random moments
    r = np.random.default_rng(seed); return seq(*[(r.uniform(0, t - .03) , hiss(.025, lo, hi, 140) * r.uniform(.3, 1)) for _ in range(count)], (t - .001, np.zeros(44)))
def growl(a, b, t, rough=31): n = secs(t); f = a * (b / a) ** np.linspace(0, 1, n); return drive(saw(f, n) + saw(f * 1.013, n, .4) + .6 * pulse(f * .5, n, .3), 1.8) * (.72 + .28 * np.sign(sine(rough, n)))
def ping(m, t): return fade(np.asarray(clang(m))[:secs(t)], .0005, .03)  # a short piece of metal
swell, grit, grains, growl, ping = map(sig, (swell, grit, grains, growl, ping))
bell = lambda m, t, rate=9, bite=1.3: sig(lambda: fm(hz(m), secs(t), 3.5, bite, 14) * decay(secs(t), rate))()

# ---- rooms and hazards
new("barrel_lit", crush(seq((0, ping(76, .07) * .8), (.03, hiss(.17, 1800, 7000, 9, 3) * np.linspace(.4, 1, secs(.17)))), 5, 2), -20)
new("barrel_boom", seq((0, crush(hiss(.85, 70, 3600, 6, 6) * 1.3 + thump(210, 34, .85, 5, 13) * 1.5, 4, 3)), (.015, crush(clang(52) * .5, 5, 2)), (.16, crush(hiss(.5, 200, 2600, 7, 8), 4, 3) * .4), (.34, ping(67, .18) * .16), (.47, ping(63, .2) * .1)), -14.5)
new("vent", crush(hiss(.5, 500, 5200, 6.5, 2) * 1.1 + thump(190, 80, .2, 18) * .8, 6, 2), -20)
new("vent_frost", seq((0, hiss(.5, 1300, 6500, 7) * .7), (0, thump(260, 120, .16, 22) * .5), *[(.02 + k * .035, fm(hz(86 + (k * 7) % 12), secs(.22), 3.7, 1.5, 22) * decay(secs(.22), 17) * .32) for k in range(6)]), -19.5)
n = secs(.9); k = np.linspace(0, 1, n)
new("beam_up", crush((pulse(130 * 2 ** (k * 2.6), n, .25) * .5 + saw(131 * 2 ** (k * 2.6), n) * .4) * (.15 + .85 * k ** 1.6) * (.75 + .25 * sine(9 + 22 * k, n)), 5, 2), -21.5, 5200)
new("beam", crush(sum(saw(sweep(520, 105, secs(.42), 26) * d, secs(.42)) for d in (1, 1.012, 1.5)) * decay(secs(.42), 8) * .5 + hiss(.42, 500, 4200, 12, 2) * .8 + thump(260, 60, .3, 14) * .9, 5, 2), -17, 6500)
new("wave", crush(seq(*[(t, sum(saw(hz(m) * d, secs(.3)) for m, d in ((41, 1), (48, 1.004), (53, .997))) * adsr(secs(.3), .012, .1, .6, .09) * .5) for t, m in ((0, 0), (.3, 1))], (0, thump(130, 45, .3, 12)), (.3, thump(130, 45, .35, 10)), (.3, clang(57) * .3)), 5, 2), -17, 4200)
new("twist", seq((0, crush(slide(620, 95, .3, .5, 5) * .6 + hiss(.3, 300, 3000, 12, 4) * .5, 4, 3)), (.26, thump(150, 38, .6, 7) * 1.2), (.26, note(50, .6, .5, 5)), (.27, note(56, .6, .25, 5) * .8), (.42, note(62, .5, .25, 6) * .5)), -17)
n = secs(1.05); k = np.linspace(0, 1, n)
new("blackout", seq((0, clang(48) * .6), (0, crush((pulse(230 * 2 ** (-k * 3.2), n, .5) * .5 + saw(116 * 2 ** (-k * 3.2), n) * .5) * (1 - k) ** .7, 5, 3)), (.62, thump(90, 34, .4, 8) * .9)), -18)
new("bounty", seq(*[(j * .05, bell((83, 88, 86, 90, 88, 93, 91, 95)[j], .25, 15) * (.45 + .06 * j)) for j in range(8)], (0, crush(ping(60, .12), 5, 2) * .5), (.4, note(76, .4, .25, 7) * .6), (.4, note(83, .4, .25, 7) * .6)), -16.5)
new("warp", seq((0, crush(slide(160, 1300, .34, .25, 0) * np.linspace(.15, .7, secs(.34)), 5, 3)), (0, hiss(.34, 600, 4000, 1) * np.linspace(0, .5, secs(.34)) ** 2), (.34, thump(420, 55, .4, 10)), *[(.34 + j * .05, note(81 - j * 5, .3, .25, 9) * .6) for j in range(4)]), -16.5)
# ---- things you pick up
new("scrap_slide", crush(sig(filt)(slide(420, 880, .16, .25, 0), 200, 3500) * swell(.16, .8) * .5 + grains(.16, 9, 2000, 6000) * .6, 5, 2), -27)
new("weapon", crush(seq((0, hiss(.05, 700, 4500, 60)), (0, ping(55, .12) * .6), (.13, thump(230, 75, .2, 20) * 1.1), (.13, ping(62, .22) * .7), (.13, hiss(.07, 1000, 6000, 45))), 5, 2) + seq((.2, note(67, .16, .25, 12) * .6), (.29, note(74, .34, .25, 8) * .7)), -17)
new("weapon_drop", crush(seq((0, thump(200, 80, .12, 26)), (0, ping(52, .12) * .5), (.13, thump(170, 85, .09, 34) * .5), (.13, ping(57, .09) * .25)), 5, 2), -21)
new("lesson", seq((0, crush(ping(79, .05), 5, 2) * .3), (.02, note(79, .12, .5, 12)), (.12, note(84, .28, .5, 9))), -18.5)
# ---- secondaries
new("lob", crush(thump(260, 110, .14, 24) * 1.1 + hiss(.12, 300, 2600, 26, 3) * .8, 5, 2) + seq((.03, slide(260, 520, .16, .5, 9) * .16)), -21)
new("blast", crush(hiss(.38, 120, 3600, 12, 5) * 1.2 + thump(250, 42, .38, 11, 18) * 1.4, 4, 3) + seq((.24, ping(58, .12) * .2)), -16)
new("turret_up", crush(seq((0, thump(170, 70, .14, 20)), (0, ping(50, .14) * .5), (.12, slide(180, 420, .16, .5, 3) * .35), (.27, ping(69, .12) * .7), (.27, hiss(.05, 1200, 5000, 60))), 5, 2), -19)
new("turret_shot", thump(420, 170, .07, 55, 60) + hiss(.06, 500, 2600, 70) * .5, -29)
new("wall_up", crush(slide(130, 520, .2, .25, 0) * np.linspace(.2, .8, secs(.2)), 5, 2) + seq((.18, fm(hz(74), secs(.35), 1.5, 1.2, 7) * decay(secs(.35), 8) * .7), (.18, fm(hz(67), secs(.35), 1.5, 1, 7) * decay(secs(.35), 8) * .5), (.18, thump(220, 90, .15, 20) * .6)), -19)
# ---- enemies
new("skitter", crush(seq(*[(j * .034 + .006 * (j % 3), hiss(.022, 900 + 260 * (j % 4), 4800, 150) + thump(520 + 70 * (j % 3), 260, .022, 90) * .7) for j in range(12)]) * np.linspace(.45, 1, secs(11 * .034 + .012 + .022)), 5, 2), -20.5)
new("needles", seq(*[(j * .016, thump(900 - j * 60, 340, .06, 60, 70) * .7 + hiss(.045, 1400, 5200, 80) * .8) for j in range(5)]), -22.5)
new("venom", crush(thump(200, 420, .1, 16, 30) * .6 + hiss(.1, 500, 2800, 28, 5), 5, 2) + seq((.05, sig(lambda: sine(420 + 260 * sine(27, secs(.2)), secs(.2)) * decay(secs(.2), 15))() * .5)), -21.5)
new("splat", crush(hiss(.2, 200, 2400, 22, 6) * 1.1 + thump(260, 75, .2, 20) * .9, 5, 2) + seq((.05, thump(520, 900, .05, 50, 40) * .25), (.1, thump(430, 760, .05, 50, 40) * .2)), -21.5)
new("card", hiss(.08, 900, 4600, 55) * swell(.08, .2) * 1.3 + thump(620, 300, .05, 70) * .5, -24)
new("saw", crush(sig(lambda: sum(pulse(f, secs(.3), .2) for f in (310, 437, 581)) * decay(secs(.3), 9))() * .3 + hiss(.3, 900, 4200, 11, 2) * .7, 5, 2), -21.5, 6000)
new("shield_up", seq(*[(j * .045, fm(hz((69, 76, 81)[j]), secs(.3), 2, 1, 8) * decay(secs(.3), 8) * .6) for j in range(3)]) + slide(300, 900, .14, .25, 6) * .2, -20)
new("shield_down", crush(seq((0, ping(81, .1) * .5), *[(j * .025, fm(hz(88 - j * 4), secs(.14), 2.7, 1.6, 20) * decay(secs(.14), 24) * .5) for j in range(5)], (0, hiss(.06, 1500, 6000, 50) * .6)), 5, 2), -20.5)
new("bomber", crush(seq(*[(.76 * (1 - .8 ** j), slide(520 + j * 45, 480 + j * 45, .045, .5, 20) + thump(300, 180, .045, 60) * .4) for j in range(11)]), 5, 2), -20)
new("thud", crush(thump(210, 62, .17, 20) * 1.2 + hiss(.17, 180, 2200, 26, 5) * .9, 5, 2), -22)
new("slam", crush(thump(170, 34, .55, 8, 13) * 1.5 + hiss(.55, 80, 2800, 10, 6) * 1.1, 4, 3) + seq((.12, grains(.4, 26, 500, 3500) * .35)), -16)
# ---- bosses
new("boss_wind", (crush(growl(62, 128, .4), 5, 2) * .6 + grit(.4, 200, 1500) * .5) * np.linspace(.12, 1, secs(.4)) ** 1.3, -18, 4500)
new("boss_strike", crush(hiss(.34, 250, 4200, 13, 4) + thump(330, 48, .34, 12, 22) * 1.3, 4, 3) + growl(150, 70, .22) * decay(secs(.22), 14) * .35, -17)
new("worm_dig", (grit(.95, 120, 1900, 5) * .8 + thump(75, 42, .95, 1, 4) * .5) * swell(.95, .12) + seq((0, thump(190, 45, .4, 9)), (.05, grains(.85, 70, 700, 4200) * .5)), -18.5, 5500)
falling = grains(.8, 80, 900, 5200, 8)
new("worm_rise", seq((0, crush(hiss(1.05, 70, 3400, 5, 6) * 1.2 + thump(150, 30, 1.05, 4, 9) * 1.5, 4, 3)), (.04, growl(70, 165, .28) * .32), (.32, growl(165, 62, .5) * decay(secs(.5), 4) * .36), (.2, falling * np.linspace(.4, .08, len(falling)))), -14.5)
new("worm_leap", seq((0, crush(growl(85, 190, .3, 24), 5, 2) * np.linspace(.3, 1, secs(.3)) * .6), (.3, crush(growl(190, 58, .5, 24), 5, 2) * decay(secs(.5), 4) * .6), (.05, hiss(.75, 200, 2600, 3, 3) * swell(.75, .4) * .8)), -16.5, 5000)
n = secs(2.55); k = np.linspace(0, 1, n); churn = .6 + .4 * sine(3.4 + 2.2 * k, n)
new("quicksand", (filt(noise(n, 4), 140, 1500, 2) * churn * .9 + sine(58 + 14 * sine(1.7, n), n) * .55 + filt(noise(n), 1400, 4200, 2) * .22 * (1.6 - churn)) * np.minimum(k * 7, 1) * np.minimum((1 - k) * 5, 1), -20, 4500)
new("reels", crush(seq(*[(j * .04, thump(560 + 40 * (j % 3), 320, .025, 80) + hiss(.02, 1200, 5000, 150) * .6) for j in range(20)]) , 5, 2) * .8 + slide(210, 330, .8, .5, 0)[:secs(.785)] * .06, -21.5)
new("reel_stop", crush(thump(280, 95, .12, 26) + ping(72, .12) * .6 + hiss(.03, 1200, 6000, 90) * .6, 5, 2) + bell(84, .2, 14) * .35, -18.5)
new("jackpot", seq(*[(j * .06, bell((79, 83, 86, 91)[j % 4], .3, 10) * .5) for j in range(12)], *[(t, note(m, .5, .25, 6) * .55) for t, m in ((0, 67), (.12, 71), (.24, 74), (.36, 79))], (0, crush(clang(60), 5, 2) * .4)), -15.5)
# ---- the samurai: swings are air, not steel, because they repeat fast
def swish(t, lo, mid, up=.35):  # a band of noise that sweeps up and down as the blade passes
    n = secs(t); x = noise(n, 2); out = np.zeros(n); k = np.linspace(0, 1, n); c = np.where(k < up, lo + (mid - lo) * k / up, mid + (lo - mid) * (k - up) / (1 - up))
    for f in np.geomspace(lo, mid, 6): out += filt(x, f * .75, f * 1.35, 2) * np.exp(-(np.log2(c / f) * 1.8) ** 2)
    return out * np.minimum(k / up, 1) ** 1.5 * np.minimum((1 - k) / (1 - up), 1) ** 1.3
swish = sig(swish)
def steel(m, t, rate=9): return sum(fm(hz(m) * r, secs(t), 1.41, .8, 20) * decay(secs(t), rate + i * 4) / (i + 1.3) for i, r in enumerate((1, 1.503, 2.76)))
steel = sig(steel)
new("slash_1", crush(swish(.15, 420, 1900), 6, 2) + thump(300, 140, .09, 34) * .35, -24.5, 5000)
new("slash_2", crush(swish(.15, 520, 2300, .3), 6, 2) + thump(360, 170, .09, 34) * .35, -24.5, 5000)
new("slash_3", crush(swish(.25, 260, 1700, .4), 5, 2) * 1.1 + seq((.05, thump(230, 60, .2, 17) * .75)), -21.5, 4800)
new("slash_hit", crush(hiss(.1, 500, 4200, 42, 3) * 1.1 + thump(380, 85, .12, 28) * 1.1, 4, 2) + seq((.012, steel(76, .09, 30) * .22)), -23.5, 6000)
new("deflect", crush(steel(86, .4, 11) + hiss(.03, 2000, 7000, 110) * .9, 6, 2) + thump(520, 220, .07, 50) * .7 + seq((.03, steel(93, .3, 14) * .35)), -18.5)
new("rage_up", crush(note(69, .06, .25, 34) + thump(420, 260, .04, 70) * .5, 5, 2), -27, 5000)
new("rage_full", seq((0, thump(120, 48, .35, 11) * 1.1), (0, crush(growl(90, 190, .22), 5, 2) * .3), (.1, steel(74, .5, 6) * .45), *[(.1 + j * .06, note(m, .45, .25, 6) * .6) for j, m in enumerate((62, 63, 69, 74))]), -17)
# the burst lands 0.62 seconds in
new("super_start", seq((0, crush(hiss(.17, 1200, 5200, 9, 2) * 1.5 * np.linspace(.4, 1, secs(.17)), 6, 2)), (.17, crush(ping(74, .1) * .9 + thump(240, 110, .07, 40) * 1.4, 5, 2)), (.27, grit(.34, 350, 1500, 2) * swell(.34, .75) * 1.1), (.62, crush(hiss(.7, 90, 3600, 7, 6) * 1.1 + thump(220, 34, .7, 6, 12) * 1.5, 4, 3)), (.62, steel(69, .7, 5) * .5), (.62, note(50, .6, .5, 5) * .5)), -15.5)
new("super_cut", crush(swish(.09, 800, 3200, .25) * 1.2 + thump(700, 180, .06, 55) * .6, 5, 2) + seq((.015, steel(83, .12, 26) * .3)), -21, 6500)
# slides home, then the click everyone waits for, 0.3 seconds in
new("super_end", seq((0, crush(hiss(.28, 900, 4200, 2, 2) * swell(.28, .8) * 1, 6, 2)), (.3, crush(ping(69, .12) * .8 + thump(260, 80, .13, 24) * 1.2 + hiss(.03, 1200, 6000, 90) * .7, 5, 2)), (.31, steel(81, .7, 5) * .28)), -18)
def pluck(m, t): n = secs(t); return (saw(hz(m) * (1 + .03 * decay(n, 40)), n) * .4 + fm(hz(m), n, 2, 2.4, 24) * .6) * decay(n, 8)
pluck = sig(pluck)
new("taunt_Samurai", seq((0, crush(swish(.16, 500, 2200), 6, 2) * .5), *[(.14 + a, pluck(m, .45) * g) for a, m, g in ((0, 74, 1), (.13, 75, .7), (.2, 74, .8), (.36, 69, 1), (.5, 62, 1))], (.5, crush(ping(66, .12), 5, 2) * .4)), -18.5)


def pack(write=True):
    gap = secs(.12); at = secs(.1); chunks = [np.zeros(at)]; out = {}
    for name, (x, vol) in N.items():
        out[name] = (at / SR, len(x) / SR, vol); chunks += [x * .85, np.zeros(gap)]; at += len(x) + gap
    if write: save("effects2.ogg", np.concatenate(chunks), 6)
    return out
if __name__ == "__main__":
    for name, (x, v) in N.items(): print(f"{name:14s}{len(x) / SR:5.2f}s volume {v:.2f}" + ("  CANNOT GET LOUD ENOUGH" if v >= 1.3 else ""))
