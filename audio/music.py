"""Writes every song. Each file holds two mixes of the same loop, [calm][combat], which the game fades between.
   python3 music.py            all songs
   python3 music.py foundry    just one"""
import sys, json
from synth import *

MIN = [0, 2, 3, 5, 7, 8, 10]
def deg(scale, d): return scale[d % len(scale)] + 12 * (d // len(scale))

# key: midi root. chords: one per bar, 4 or 8 bars, semitones above the key. lead: (step, scale degree, length) over 4 bars.
SONGS = dict(
    menu=dict(bpm=128, key=53, scale=MIN, house=True, chords=[(0, 3, 7, 10), (8, 12, 15, 19), (3, 7, 10, 14), (10, 14, 17, 20)], arp=[0, 2, 4, 7, 4, 2, 5, 4],
              lead=[(0, 7, 3), (3, 9, 3), (6, 11, 2), (10, 9, 4), (16, 8, 3), (19, 7, 3), (22, 5, 6), (32, 7, 3), (35, 9, 3), (38, 11, 2), (42, 13, 4), (48, 11, 3), (51, 10, 3), (54, 8, 8)], flavor="arcade"),
    foundry=dict(bpm=172, key=50, scale=MIN, chords=[(0, 3, 7, 10), (0, 3, 7, 10), (8, 12, 15, 19), (10, 14, 17, 20)], arp=[0, 4, 7, 4, 2, 4, 9, 7],
                 lead=[(0, 7, 2), (3, 7, 2), (6, 9, 4), (12, 8, 3), (16, 7, 2), (19, 4, 6), (32, 7, 2), (35, 9, 2), (38, 11, 4), (44, 10, 3), (48, 8, 4), (54, 6, 4), (60, 4, 4)], flavor="metal"),
    cold=dict(bpm=172, key=47, scale=MIN, chords=[(0, 7, 10, 14, 15), (8, 12, 15, 19, 22), (5, 8, 12, 15, 19), (3, 7, 10, 14, 17)], arp=[0, 4, 9, 7, 11, 9, 4, 8],
              lead=[(0, 11, 6), (8, 9, 4), (14, 8, 2), (16, 7, 10), (32, 9, 6), (40, 11, 4), (46, 13, 2), (48, 14, 6), (56, 11, 8)], flavor="glass"),
    neon=dict(bpm=172, key=52, scale=[0, 1, 3, 5, 7, 8, 10], chords=[(0, 3, 7, 10), (1, 5, 8, 12), (0, 3, 7, 10), (-2, 1, 5, 8)], arp=[0, 0, 7, 0, 5, 0, 8, 7],
              lead=[(0, 7, 1), (2, 7, 1), (4, 8, 2), (7, 7, 3), (12, 5, 4), (18, 7, 2), (22, 10, 2), (26, 8, 6), (32, 7, 1), (34, 7, 1), (36, 11, 2), (39, 10, 3), (44, 8, 4), (50, 7, 4), (56, 4, 8)], flavor="acid"),
    sewer=dict(bpm=170, key=48, scale=[0, 1, 3, 5, 7, 8, 10], chords=[(0, 3, 7, 10), (0, 3, 7, 10), (1, 5, 8, 12), (3, 7, 10, 13)], arp=[0, 7, 2, 7, 4, 9, 7, 5],
               lead=[(0, 7, 3), (4, 8, 1), (6, 7, 2), (10, 5, 4), (16, 4, 6), (26, 5, 2), (28, 7, 4), (32, 8, 3), (36, 10, 1), (38, 8, 4), (44, 7, 3), (48, 5, 4), (54, 4, 8)], flavor="drip"),
    casino=dict(bpm=174, key=53, scale=[0, 2, 3, 5, 7, 9, 10], chords=[(0, 3, 7, 10, 14), (5, 9, 12, 15, 19), (10, 14, 17, 21, 24), (7, 11, 14, 17, 20)], arp=[0, 2, 4, 7, 9, 7, 4, 2],
                lead=[(0, 9, 2), (3, 10, 1), (4, 11, 3), (8, 9, 2), (11, 7, 4), (18, 8, 2), (21, 9, 1), (22, 7, 6), (32, 11, 2), (35, 12, 1), (36, 13, 3), (40, 11, 2), (43, 9, 4), (50, 10, 2), (53, 8, 1), (54, 7, 8)], flavor="swing"),
    greenhouse=dict(bpm=170, key=50, scale=[0, 2, 3, 5, 7, 9, 10], chords=[(0, 3, 7, 10, 14), (3, 7, 10, 14, 17), (5, 9, 12, 15, 19), (10, 14, 17, 19, 22)], arp=[0, 4, 7, 9, 11, 9, 7, 4],
                    lead=[(0, 7, 4), (6, 9, 2), (8, 10, 6), (16, 11, 4), (22, 9, 2), (24, 8, 6), (32, 7, 4), (38, 11, 2), (40, 13, 6), (48, 12, 4), (54, 9, 8)], flavor="bloom"),
    desert=dict(bpm=168, key=50, scale=[0, 1, 4, 5, 7, 8, 10], chords=[(0, 4, 7, 10), (0, 4, 7, 10), (1, 5, 8, 12), (-2, 1, 5, 8)], arp=[0, 4, 7, 5, 4, 1, 2, 4],
                lead=[(0, 7, 3), (3, 8, 1), (4, 9, 2), (6, 8, 1), (7, 7, 5), (14, 6, 2), (16, 7, 4), (22, 5, 2), (24, 4, 6), (32, 9, 3), (35, 10, 1), (36, 11, 4), (42, 10, 1), (43, 9, 1), (44, 8, 4), (48, 9, 2), (50, 8, 2), (52, 7, 3), (56, 4, 8)], flavor="dune"),
    station=dict(bpm=174, key=49, scale=MIN, chords=[(0, 7, 10, 14, 19), (0, 7, 10, 15, 19), (8, 12, 15, 19, 22), (5, 8, 12, 15, 19)], arp=[0, 7, 11, 14, 11, 7, 9, 4],
                 lead=[(0, 11, 10), (12, 12, 4), (16, 9, 12), (32, 11, 6), (38, 13, 4), (42, 14, 6), (48, 16, 8), (58, 14, 6)], flavor="space"),
    shop=dict(bpm=122, key=51, scale=MIN, house=True, chords=[(0, 3, 7, 10, 14), (5, 8, 12, 15, 19), (10, 14, 17, 20, 24), (3, 7, 10, 14, 17)], arp=[0, 4, 2, 7, 4, 9, 7, 4],
              lead=[(2, 9, 2), (5, 8, 1), (6, 7, 4), (14, 4, 2), (18, 7, 2), (22, 8, 6), (34, 11, 2), (37, 9, 1), (38, 8, 4), (46, 7, 2), (50, 9, 8)], flavor="lounge", bars=16),
    boss=dict(bpm=176, key=54, scale=[0, 1, 3, 5, 7, 8, 11], chords=[(0, 3, 7), (0, 3, 7), (1, 5, 8), (-1, 3, 7)], arp=[0, 7, 3, 7, 0, 8, 3, 7],
              lead=[(0, 7, 3), (3, 8, 3), (6, 7, 2), (8, 11, 6), (16, 10, 3), (19, 9, 3), (22, 8, 8), (32, 7, 3), (35, 8, 3), (38, 11, 2), (40, 14, 6), (48, 13, 3), (51, 11, 3), (54, 10, 10)], flavor="boss"),
)


def bass_note(note, n, kind):
    f = hz(note)
    if kind == "sub": return sine(f, n) * .8 + tri(f, n) * .3
    x = sum(saw(f * d, n, p) for d, p in ((1, 0), (1.011, .3), (.99, .7), (2.004, .1))) / 3  # detuned reese
    t = np.arange(n) / SR; wob = .5 + .5 * np.sin(2 * np.pi * (2.87 if kind == "reese" else 5.73) * t)
    dark, open_ = filt(x, None, 320), filt(x, None, 1500 if kind == "reese" else 2600, res=1.2)
    return drive(dark * (1 - wob) + open_ * wob, 2.4) * .55 + sine(f, n) * .75


def build(name, combat):
    c = SONGS[name]; flavor, house = c["flavor"], c.get("house"); bars = c.get("bars", 32); s = Song(c["bpm"], bars, .12 if house else .06); key = c["key"]; full = combat or flavor == "boss"
    for bar in range(bars):
        at, sec = bar * 16, bar * 4 // bars; ch = c["chords"][bar % len(c["chords"])]; root = key + ch[0]; last = bar % 8 == 7
        # ---- drums
        if house:
            for b in range(4): s.kick(at + b * 4, .8 if combat else .5, not combat); s.add("drums", hat(True), at + b * 4 + 2, .3 if combat or sec else .16, .2)
            if combat or sec: s.add("drums", snare(.7) if combat else rim(), at + 4, .5); s.add("drums", snare(.7) if combat else rim(), at + 12, .5)
            for k in range(0, 16, 1 if combat else 2): s.add("drums", hat(), at + k, .16 * (1.3 if k % 4 == 2 else .8), -.3)
        elif full:
            hit = combat and flavor == "boss"; pat = ([0, 10], [0, 6, 10], [0, 3, 10], [0, 10, 13])[bar % 4]
            for k in pat: s.kick(at + k, .95)
            for k in (4, 12): s.add("drums", snare(), at + k, .85)
            for k in ((7, 9, 15), (7, 14), (2, 9, 15), (6, 9, 14, 15))[bar % 4]: s.add("drums", snare(.5), at + k, .22, .15)
            for k in range(16):
                if k % 2 == 0 or rng.random() < (.75 if hit else .45): s.add("drums", hat(k % 8 == 6), at + k, .3 * (1.25 if k % 4 == 2 else .75), -.25 if k % 4 else .2)
            if sec >= 2 or hit:  # house kick pulse underneath, the "housey" half
                for b in range(4): s.add("drums", hat(True), at + b * 4 + 2, .24, .3)
            if last: [s.add("drums", snare(), at + k, .35 + .05 * i) for i, k in enumerate((11, 13, 14, 15))]
            if bar % 8 == 0: s.add("drums", crash(), at, .3, .2)
            if last and sec < 3: s.add("fx", riser(8 * s.step), at + 8, .5)
        else:
            if sec: [s.kick(at + b * 4, .5, True) for b in range(4)]
            for k in range(2, 16, 4): s.add("drums", hat(sec >= 2), at + k, .22, .2)
            for k in (4, 12): s.add("drums", rim(), at + k, .28 if sec else .14, -.2)
        if flavor == "metal":
            for k in ((3, 11), (6,), (3, 14), (6, 10, 13))[bar % 4]: s.add("drums", clang(62 + (bar * 5 + k) % 9), at + k, .3 if full else .14, .5 if k % 2 else -.5)
        if flavor == "drip":  # water in the pipes, and someone hitting one
            for k in ((3, 13), (7,), (5, 11), (2, 9, 14))[bar % 4]: m = s.dur(1.2); f0 = 700 + 130 * ((bar * 7 + k * 3) % 8); s.add("fx", sine(f0 * (1 + 1.1 * np.linspace(0, 1, m) ** 2), m) * decay(m, 20), at + k, .3, .6 if k % 2 else -.6)
            if bar % 4 == 2: s.add("drums", clang(50 + bar % 5), at + 6, .2, -.5)
        if flavor == "swing" and bar % 4 == 3:  # a payout
            for i, d in enumerate((7, 9, 11, 14, 11, 14, 16, 18)): m = s.dur(1.5); s.add("fx", fm(hz(key + 24 + deg(c["scale"], d - 7)), m, 3.5, 1.2, 14) * decay(m, 10), at + 8 + i, .3, .5 * (-1) ** i)
        if flavor == "dune":  # goblet drum (dum on the skin, tek on the rim, quiet ghost notes between), finger cymbals, a jingle, and a roll into every eighth bar
            for k, kind in (((0, 2), (2, 1), (3, 0), (6, 1), (8, 2), (10, 0), (11, 0), (12, 1), (15, 0)), ((0, 2), (3, 0), (4, 1), (6, 1), (8, 2), (9, 0), (12, 1), (14, 0), (15, 0)))[bar % 2] + (((13, 1), (13.5, 0), (14, 1), (14.5, 0), (15, 1), (15.5, 0)) if last else ()):
                m = s.dur(2.4 if kind == 2 else 1); k2 = np.arange(m) / SR; f0 = (460, 390, 92)[kind]
                x = sine(f0 * (1 + (.55 if kind == 2 else .2) * np.exp(-k2 * 55)), m) * decay(m, 13 if kind == 2 else 46) + filt(rng.standard_normal(m), 1100, 6000) * decay(m, 90) * (.2 if kind == 2 else .42)
                s.add("drums", x, at + k, (.17, .4, .5)[kind] * (1 if full else 1.15), (.35, -.35, .1)[kind])
            for k in (4, 12): m = s.dur(2.6); s.add("fx", (fm(3100, m, 1.41, 1.2, 9) + sine(4650, m) * .4) * decay(m, 13), at + k, .1, .5)
            if full:
                for k in range(2, 16, 4): m = s.dur(.9); s.add("drums", filt(rng.standard_normal(m), 5500, 12000) * decay(m, 34) * (.7 + .3 * np.sign(np.sin(np.arange(m) / SR * 2 * np.pi * 95))), at + k, .16, -.45)
            for k, v in ((0, 0), (6, 7), (8, 0), (14, 12)) if not full else ((0, 0), (8, 7)):  # a low string that never changes chord
                m = s.dur(7); s.add("arp", filt(saw(hz(key + v), m) * .5 + pulse(hz(key + v) * 1.003, m, .1) * .4, 90, 2600) * decay(m, 4.2), at + k, .24 if full else .3, -.25)
            if bar % 8 in (3, 7):  # a run down the strings before the phrase turns over
                for i, d in enumerate((14, 12, 11, 10, 9, 8, 7, 5)):
                    m = s.dur(1.6); f0 = hz(key + 12 + deg(c["scale"], d)); s.add("arp", fade((saw(f0, m) * .35 + fm(f0, m, 2, 2.4, 26) * .6) * decay(m, 11)), at + 8 + i, .3 if full else .24, .5 - i * .14)
            if not full and sec in (1, 2) and bar % 4 < 2:  # a flute far off, while the strings rest
                for k, d, ln in (((0, 11, 5), (5, 10, 1), (6, 9, 6)), ((0, 8, 3), (3, 9, 1), (4, 7, 10)))[bar % 4]:
                    m = s.dur(ln); k2 = np.arange(m) / SR; f = hz(key + 12 + deg(c["scale"], d)) * (1 - .055 * np.exp(-k2 * 26)) * (1 + .007 * np.sin(2 * np.pi * 5.2 * k2) * np.minimum(1, k2 * 4))
                    s.add("lead", (sine(f, m) * .8 + sine(f * 2, m) * .22 + filt(noise(m), 900, 4200) * .09) * adsr(m, .05, .12, .8, .08), at + k, .34, .2)
        if flavor == "space" and bar % 4 == 0:  # a ping from far away
            m = s.dur(14); s.add("fx", sine(hz(key + 48), m) * decay(m, 2.2) * (.6 + .4 * np.sin(2 * np.pi * 6 * np.arange(m) / SR)), at + 6, .2, .6 if bar % 8 else -.6)
        # ---- bass
        low = root - 12 if root >= 50 else root
        while low > 45: low -= 12
        if house:
            for k in (2, 6, 10, 14) if not combat else (2, 3, 6, 10, 11, 14): s.add("bass", bass_note(low, s.dur(1.6), "sub") * adsr(s.dur(1.6), .003, .05, .7, .02), at + k, .75)
        elif full:
            kind = "growl" if flavor in ("boss", "metal", "drip") and sec % 2 else "reese"
            for k, ln, up in (((0, 6, 0), (6, 4, 0), (10, 6, 0)), ((0, 3, 0), (3, 3, 12), (6, 4, 0), (10, 4, 7), (14, 2, 12)))[(bar + sec) % 2]:
                n = s.dur(ln * .94); s.add("bass", bass_note(low + up, n, kind) * adsr(n, .004, .1, .85, .015), at + k, .62)
        elif sec: n = s.dur(15); s.add("bass", bass_note(low, n, "sub") * adsr(n, .02, .2, .8, .1), at, .55)
        # ---- chords: soft pad when calm, house stabs when busy
        voices = [key + 12 + v for v in ch]
        n = s.dur(16); pad = sum(filt(saw(hz(v) * d, n, .13 * i), 180, 1500 if not full else 1000) for i, v in enumerate(voices) for d in (.996, 1.004)) / len(voices)
        s.add("pad", np.stack([pad, np.roll(pad, 430)]) * adsr(n, .15, .2, .85, .2), at, (.26 if full else .4) * (.7 if flavor == "dune" else 1))
        if house or (full and sec in (1, 2, 3)) or (not full and sec >= 2):
            for k in ((0, 3, 6, 10), (2, 5, 8, 11, 14))[bar % 2] if house or full else (0, 6): 
                n = s.dur(1.3); st = sum(fm(hz(v), n, 2, 1.8, 14) * .6 + pulse(hz(v), n, .25) * .22 for v in voices) / len(voices); s.add("stab", st * decay(n, 9) * adsr(n, .002, .05, .9, .02), at + k, .5 if full else .34, .15 * (-1) ** k)
        # ---- 8-bit arpeggio
        if full or sec != 1 or flavor == "glass":
            for k in range(0, 16, 1 if full or house else 2):
                if flavor == "lounge" and k % 4 == 3: continue
                d = c["arp"][(k + bar) % 8 if full else k // 2 % 8]; v = key + 24 + deg(c["scale"], d + c["scale"].index(ch[0] % 12)); n = s.dur(1.1)
                while v > key + 43: v -= 12
                if flavor == "glass": x = fm(hz(v + 12), s.dur(3), 3.01, 1.6, 10) * decay(s.dur(3), 7) * .9
                elif flavor == "bloom": m = s.dur(2.4); x = (sine(hz(v), m) * .8 + fm(hz(v), m, 5.4, .9, 30) * .4) * decay(m, 9)  # kalimba
                elif flavor == "dune": m = s.dur(1.8); x = (saw(hz(v), m) * .35 + fm(hz(v), m, 2, 2.2, 26) * .6 + pulse(hz(v), m, .12) * .2) * decay(m, 10)  # plucked strings
                elif flavor == "space": m = s.dur(3); x = (pulse(hz(v), m, .5) * .3 + tri(hz(v) * 1.004, m) * .7) * decay(m, 5) * .7
                elif flavor == "acid":
                    m = s.dur(1); x = acid(saw(hz(v - 24), m) * .5, sweep(500 + 2600 * (.5 + .5 * np.sin((bar + k / 16) / 8 * 2 * np.pi)), 260, m, 16)) * adsr(m, .002, .05, .8, .01) * 1.1
                else: x = pulse(hz(v), n, .125 if (bar // 2) % 2 else .25) * decay(n, 11) * .62
                s.add("arp", fade(x), at + k + (.32 if flavor == "swing" and k % 2 else 0), (.3 if full else .26) * (1.2 if k % 4 == 0 else .85), .45 * (-1) ** (k // 2))
        # ---- lead
        if (full and sec in ((3,) if flavor == "boss" and not combat else (1, 2, 3) if flavor == "boss" else (1, 3))) or (not full and sec == 3) or (house and sec in (1, 3)):
            for k, d, ln in c["lead"]:
                if k // 16 != bar % 4: continue
                v = key + 12 + deg(c["scale"], d); n = s.dur(ln * .92); t = np.arange(n) / SR; vib = 1 + .006 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(1, t * 5); f = hz(v) * vib
                x = (pulse(f, n, .5) * .5 + pulse(f * 2, n, .25) * .2) if full else (chiptri(f, n) * .9 + fm(f, n, 2, .8, 6) * .3)
                if flavor == "dune":  # a reed: thin, nasal, sliding up into each note, with a flick above it on the long ones
                    f = f * (1 - .06 * np.exp(-t * 34)); flick = (t > .055) & (t < .1) if ln >= 3 else t < 0; f = np.where(flick, f * 2 ** (1 / 12), f) * (1 + .009 * np.sin(2 * np.pi * 6.1 * t) * np.minimum(1, t * 4))
                    x = filt(pulse(f, n, .3) * .6 + pulse(f * 1.006, n, .18) * .4, 350, 5200, 2, .8) * 1.1 if full else chiptri(f, n) * .7 + filt(pulse(f, n, .3), 500, 2600, 2) * .5
                s.add("lead", x * adsr(n, .004, .12, .62, .03), at + k % 16, .36 if full else .32)
        if flavor == "boss" and sec % 2 == 0 and bar % 4 == 3: n = s.dur(16); s.add("fx", filt(pulse(hz(key + 24) * (1 + .12 * np.sign(np.sin(2 * np.pi * np.arange(n) / SR * (c["bpm"] / 60)))), n, .5), 400, 3000) * adsr(n, .1, .1, .9, .2), at, .14)
    for b in ("arp", "lead"):
        if b in s.bus: s.echo(b, 3)
    if "arp" in s.bus: s.bus["arp"] = np.stack([filt(x, 180 if flavor == "acid" else 300, 7500 if full else 5200, 2) for x in s.bus["arp"]])
    if "lead" in s.bus: s.bus["lead"] = np.stack([filt(x, 200, 6500, 2) for x in s.bus["lead"]])
    if not full and "drums" in s.bus: s.bus["drums"] = np.stack([filt(x, None, 9000, 2) for x in s.bus["drums"]])
    return s.mix(dict(pad=.5, stab=.35, arp=.7 if flavor in ("glass", "space", "bloom") else .35, lead=.3, drums=.06, fx=.3), ("bass", "pad", "stab", "arp"), .185 if full else .125), s.n


if __name__ == "__main__":
    for name in sys.argv[1:] or SONGS:
        rng = np.random.default_rng(11); parts = []; info = []; at = 0
        for combat in (False, True):
            x, n = build(name, combat); post = secs(.6); part = np.concatenate([np.zeros((2, secs(.4))), x, x[:, :post] * np.linspace(1, 0, post) ** .3], 1)  # the loop runs on past its end, so a late jump is not heard
            info.append((at + secs(.4)) / SR); parts.append(part); at += part.shape[1]
        save(name + ".ogg", np.concatenate(parts, 1), 4)
        print(json.dumps(dict(name=name, calm=round(info[0], 5), combat=round(info[1], 5), length=round(n / SR, 5), bpm=SONGS[name]["bpm"])), flush=True)
