"""Small synthesizer for the game's music and effects. Everything is made from oscillators and noise, no samples.
Song buffers are circular: notes, filters and reverb wrap around the end, so loops have no seam."""
import subprocess, os
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
hz = lambda note: 440 * 2 ** ((note - 69) / 12)
secs = lambda t: int(round(t * SR))


# ------------------------------------------------ oscillators (f: a frequency or an array of them)
def phase(f, n): return np.cumsum(np.broadcast_to(np.asarray(f, float), (n,))) / SR
def _blep(p, dt):
    out = np.zeros_like(p); a = p < dt; b = p > 1 - dt
    x = p[a] / dt[a]; out[a] = x + x - x * x - 1
    x = (p[b] - 1) / dt[b]; out[b] = x * x + x + x + 1
    return out
def saw(f, n, ph=0.0):
    dt = np.broadcast_to(np.asarray(f, float), (n,)) / SR; p = (phase(f, n) + ph) % 1; return 2 * p - 1 - _blep(p, dt)
def pulse(f, n, duty=.5, ph=0.0):
    dt = np.broadcast_to(np.asarray(f, float), (n,)) / SR; p = (phase(f, n) + ph) % 1; q = (p + 1 - duty) % 1
    return np.where(p < duty, 1., -1.) + _blep(p, dt) - _blep(q, dt)
def sine(f, n, ph=0.0): return np.sin(2 * np.pi * (phase(f, n) + ph))
def tri(f, n): p = phase(f, n) % 1; return 4 * np.abs(p - .5) - 1
def chiptri(f, n): return np.round(tri(f, n) * 7.5) / 7.5  # stepped like an old console
def noise(n, hold=1):  # hold > 1 gives crunchy 8-bit noise
    return np.repeat(rng.uniform(-1, 1, n // hold + 1), hold)[:n]
def fm(f, n, ratio=2., depth=2., fall=8.):
    t = np.arange(n) / SR; return np.sin(2 * np.pi * phase(f, n) + depth * np.exp(-t * fall) * np.sin(2 * np.pi * phase(np.asarray(f) * ratio, n)))


# ------------------------------------------------ shaping
def decay(n, rate): return np.exp(-np.arange(n) / SR * rate)
def sweep(a, b, n, rate): return b + (a - b) * decay(n, rate)
def adsr(n, a=.004, d=.08, s=.6, r=.03):
    e = np.full(n, float(s)); A, D, R = min(secs(a), n), secs(d), min(secs(r), n)
    e[:A] = np.linspace(0, 1, A); m = min(D, n - A)
    if m > 0: e[A:A + m] = 1 + (s - 1) * np.linspace(0, 1, m)
    if R: e[-R:] *= np.linspace(1, 0, R)
    return e
def fade(x, a=.001, r=.004):
    x = x.copy(); A, R = min(secs(a), len(x)), min(secs(r), len(x)); x[:A] *= np.linspace(0, 1, A)
    if R: x[-R:] *= np.linspace(1, 0, R)
    return x
def crush(x, bits=5, hold=3): q = 2 ** (bits - 1); return np.round(np.repeat(x[::hold], hold)[:len(x)] * q) / q
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def filt(x, lo=None, hi=None, order=4, res=0.):  # keeps lo..hi; circular
    n = x.shape[-1]; f = np.fft.rfftfreq(n, 1 / SR); g = np.ones_like(f)
    if hi: g = g / np.sqrt(1 + (f / hi) ** (2 * order)); g = g * (1 + res * np.exp(-((np.log2(np.maximum(f, 1) / hi)) * 4) ** 2))
    if lo: g = g * (1 - 1 / np.sqrt(1 + (f / lo) ** (2 * order)))
    return np.fft.irfft(np.fft.rfft(x) * g, n)
def tilt(x):  # a little less sub, a little more air, so small speakers still hear the tune
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); g = 1 / (1 + (90 / np.maximum(f, 1)) ** 1.5) * .45 + .55; g = g * (1 + .75 * f ** 2 / (f ** 2 + 700 ** 2)) * (1 + .7 * f ** 2 / (f ** 2 + 3500 ** 2)); return np.fft.irfft(np.fft.rfft(x) * g, n)
def acid(x, cut, res=.86):  # swept resonant low pass, sample by sample in blocks
    lo = band = 0.; out = np.empty_like(x); cut = np.broadcast_to(cut, x.shape); f = 2 * np.sin(np.pi * np.minimum(cut, 7000) / SR); q = 1 - res
    for i in range(len(x)):
        lo += f[i] * band; high = x[i] - lo - q * band; band += f[i] * high; out[i] = lo
    return out
def reverb(x, length=1.6, bright=5000, pre=.012):  # stereo in, stereo out, circular
    n = x.shape[1]; m = min(n, secs(length)); r = np.random.default_rng(3); out = np.zeros_like(x)
    for c in range(2):
        ir = np.zeros(n); k = min(n, secs(pre)); tail = r.normal(size=m) * np.exp(-np.arange(m) / m * 6.5); ir[k:k + m] = tail[:n - k]
        ir = filt(ir, 250, bright, 1); ir /= np.sqrt(np.sum(ir ** 2)); out[c] = np.fft.irfft(np.fft.rfft(x[c]) * np.fft.rfft(ir), n)
    return out
def stereo(x, pan=0.): a = (pan + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)]) * 1.2


# ------------------------------------------------ drums
def kick(soft=False):
    n = secs(.26); x = sine(sweep(170 if not soft else 110, 47, n, 32), n) * decay(n, 13); return fade(drive(x, 1 if soft else 2.2) + (0 if soft else .25) * noise(n) * decay(n, 400), .0008)
def snare(bright=1.):
    n = secs(.22); return fade(drive(filt(noise(n) * decay(n, 22), 900, 9500) * 1.1 * bright + filt(noise(n, 4), 500, 6000) * decay(n, 30) * .5 + sine(sweep(330, 185, n, 60), n) * decay(n, 26) * .8, 1.6), .0005)
def rim(): n = secs(.05); return fade(sine(1650, n) * decay(n, 110) + filt(noise(n), 2500) * decay(n, 160) * .6)
def hat(open_=False): n = secs(.16 if open_ else .045); return fade(filt(noise(n, 2) * decay(n, 20 if open_ else 75), 7000, 15000), .0005)
def clang(note=62): n = secs(.35); f = hz(note); return fade(sum(sine(f * r, n, r) * decay(n, 9 + i * 3) / (i + 1.4) for i, r in enumerate((1, 1.51, 2.27, 3.13, 4.41))) * .6 + filt(noise(n), 3000) * decay(n, 90) * .4)
def crash(): n = secs(1.5); return fade(filt(noise(n, 2) * decay(n, 3.2), 3500, 13000), .001, .05)
def riser(t): n = secs(t); k = np.linspace(0, 1, n); return fade(filt(noise(n), 1500, 11000) * k ** 2.5 * .5 + pulse(200 * 2 ** (k * 2.5), n, .25) * k ** 3 * .16, .01, .002)


# ------------------------------------------------ songs
class Song:
    """bpm, length in bars, and named buses. Positions are 16th note steps."""
    def __init__(self, bpm, bars, swing=0.):
        self.bpm, self.bars, self.swing = bpm, bars, swing; self.step = 60 / bpm / 4; self.n = secs(bars * 16 * self.step); self.bus = {}; self.kicks = []
    def add(self, bus, x, step, gain=1., pan=0.):
        b = self.bus.setdefault(bus, np.zeros((2, self.n))); s = stereo(x, pan) * gain if x.ndim == 1 else x * gain
        if s.shape[1] > self.n: s = s[:, :self.n]
        at = secs((step + (self.swing if int(step) % 2 else 0)) * self.step) % self.n; m = min(s.shape[1], self.n - at); b[:, at:at + m] += s[:, :m]
        if m < s.shape[1]: b[:, :s.shape[1] - m] += s[:, m:]
    def dur(self, steps): return secs(steps * self.step)
    def kick(self, step, gain=1., soft=False): self.add("drums", KICK_SOFT if soft else KICK, step, gain); self.kicks.append(step)
    def duck(self, depth=.65, length=.2):  # everything breathes around the kick
        e = np.ones(self.n); m = secs(length); shape = 1 - depth * (1 - np.linspace(0, 1, m) ** .6)
        for k in self.kicks:
            i = (secs(k * self.step) + np.arange(m)) % self.n; e[i] = np.minimum(e[i], shape)
        return e
    def echo(self, bus, steps=3, back=.42, times=4):  # ping pong delay
        x = self.bus[bus]; out = x.copy(); d = secs(steps * self.step)
        for k in range(1, times + 1): y = np.roll(x, d * k, 1) * back ** k; out += y if k % 2 == 0 else np.stack([y[1] * .5 + y[0] * .2, y[0] * 1.0])
        self.bus[bus] = out
    def mix(self, wet, ducked, level=.17):  # wet: {bus: reverb send}; ducked: buses that move with the kick
        d = self.duck(); total = np.zeros((2, self.n)); send = np.zeros((2, self.n))
        for name, b in self.bus.items():
            if name in ducked: b = b * d
            total += b; send += b * wet.get(name, 0)
        total += reverb(send); total = np.stack([tilt(filt(c, 28, 16500, 2)) for c in total])
        total = np.tanh(total * level / np.sqrt(np.mean(total ** 2)) * 1.15) / 1.15
        return total * min(1, .89 / np.abs(total).max())
KICK, KICK_SOFT = kick(), kick(True)


def save(path, x, quality=4):
    """Write a stereo or mono float array as .ogg."""
    x = np.atleast_2d(x); raw = (np.clip(x, -1, 1).T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(x.shape[0]), "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), path], input=raw, check=True)
