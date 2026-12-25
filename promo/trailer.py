"""Cuts the filmed scenes into promo/trailer.mp4: every cut lands on a bar of the foundry song, and every sound is the one the game
played at that moment. No voice, no lyrics.   python3 promo/trailer.py <where record.py wrote> [stills]"""
import math, os, re, subprocess, sys
import numpy as np
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frames as F
HERE = os.path.dirname(os.path.abspath(__file__)); D = sys.argv[1] if len(sys.argv) > 1 else "/tmp/film"
FPS, RATE, BAR = 30, 48000, 60 / 172 * 4
# scene, seconds into it, bars, zoom (steps of 0.25 keep the pixels even), interface, caption
CUT = [("fire", 1.2, 2, 1, True, None), ("coin", .75, 2, 1, True, "PICK A CHARACTER"), ("volt", .2, 2, 1.5, False, None), ("frost", 1.6, 2, 1, True, None),
       ("chest", .35, 3, 1, True, "STACK ITEMS"), ("board", 1.1, 2, 1, True, "BEAT THE BOSS"), ("thorn", 6.9, 1, 1.25, False, None), ("worm", 2, 1, 1.25, False, None),
       ("ronin", 1.3, 2, 1.5, False, None), ("rat", 2.6, 1, 1.25, False, None), ("stow", 3, 1, 1, True, None), ("ronin", 4.1, 2, 1, True, "1-4 PLAYERS")]
FONT = [int(float(x)) for x in re.findall(r"\bfont = \{ ([\d, ]+)", open(HERE + "/../src/client/Art.luau").read())[-1].split(",") if x.strip()]
starts = [0]
for c in CUT: starts.append(starts[-1] + c[2] * BAR)
TOTAL = starts[-1]


def text(words, size):
    sheet = Image.open(f"{HERE}/../art/sheet{'' if FONT[0] == 1 else FONT[0]}.png").convert("RGBA"); parts = []
    for ch in words:
        i = ord(ch) - 32; g = sheet.crop((FONT[3 + i * 2], FONT[4 + i * 2], FONT[3 + i * 2] + FONT[1], FONT[4 + i * 2] + FONT[2])); box = g.getbbox(); parts.append(g.crop((0, 0, box[2], g.height)) if box else Image.new("RGBA", (4, g.height)))
    im = Image.new("RGBA", (sum(p.width - 1 for p in parts) + 2, FONT[2])); x = 0
    for p in parts: im.alpha_composite(p, (x, 0)); x += p.width - 1
    return im.resize((im.width * size, im.height * size), 0)


def frame(n, films):
    t = n / FPS; k = next(i for i in range(len(CUT)) if t < starts[i + 1] - 1e-6); name, frm, bars, zoom, hud, words = CUT[k]
    at, rows = films[name][min(len(films[name]) - 1, int((frm + t - starts[k]) * FPS))]
    if zoom > 1:  # follow the player, a little behind, without leaving the room
        near = films[name][max(0, int((frm + t - starts[k]) * FPS) - 9): int((frm + t - starts[k]) * FPS) + 10]
        x, y = sum(a[0] for a, _ in near) / len(near), sum(a[1] for a, _ in near) / len(near)
        hw, hh = F.W / 2 / zoom, F.H / 2 / zoom; at = (round(min(max(x, 130 + hw), 1790 - hw)), round(min(max(y, hh), F.H - hh)))
    im = F.draw(rows, zoom, at, hud); since, last = t - starts[k], k == len(CUT) - 1
    if last:
        im = Image.blend(im, Image.new("RGB", im.size, (8, 6, 18)), min(.72, since * 3)); g = min(1, since / .18); size = 5 * (1 + .5 * (1 - g))
        logo = LOGO.resize((int(LOGO.width * size), int(LOGO.height * size)), 0); im.paste(logo, ((F.W - logo.width) // 2, 440 - logo.height // 2), logo)
    if words and since > (.35 if last else .12) and not (name == "chest" and 1 < since < 3.1):  # the cards need the room
        w = text(words, 11 if last else 9); y = 700 if last else 890
        im.paste(w, ((F.W - w.width) // 2, y), w)
    return im


LOGO = None
def load(names):
    global LOGO
    if LOGO is None:
        v = [int(float(x)) for x in re.findall(r"\blogo = \{ ([\d, .]+) \}", open(HERE + "/../src/client/Art.luau").read())[-1].split(",")]
        LOGO = Image.open(f"{HERE}/../art/sheet{'' if v[0] == 1 else v[0]}.png").convert("RGBA").crop((v[3], v[4], v[3] + v[1], v[4] + v[2]))
    return {n: F.scene(f"{D}/{n}.txt") for n in names}


def part(job):
    """One stretch of the film as its own file."""
    i, a, b = job; films = load({CUT[k][0] for k in range(len(CUT)) if starts[k] * FPS < b and starts[k + 1] * FPS > a - 1}); tmp = f"{D}/p{i}.tmp.mp4"
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1920x1080", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-crf", "17", "-preset", "veryfast", "-pix_fmt", "yuv420p", tmp], stdin=subprocess.PIPE)
    for n in range(a, b): p.stdin.write(frame(n, films).tobytes())
    p.stdin.close(); assert p.wait() == 0; os.rename(tmp, f"{D}/p{i}.mp4"); return i


def wav(name): return np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", f"{HERE}/../audio/{name}.ogg", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)


def sound():
    ids = {i: n for n, i in re.findall(r"(\w+) = (\d+),", open(HERE + "/../src/shared/AudioIds.luau").read())}; files = {n: wav(n) for n in ("effects", "effects2")}
    out = np.zeros((int(TOTAL * RATE) + RATE, 2), np.float32); song = wav("foundry"); a = int(46.05116 * RATE); n = int(TOTAL * RATE)
    fx = np.zeros_like(out)
    for k, (name, frm, *_ ) in enumerate(CUT):
        end = starts[k + 1]
        for line in open(f"{D}/{name}.snd"):
            at, sid, lo, hi, vol, speed = line.split(); at = float(at) - frm
            if not 0 <= at < end - starts[k] or sid not in ids or k == len(CUT) - 1 and at > .4: continue
            src = files[ids[sid]][int(float(lo) * RATE):int(float(hi) * RATE)]; m = int(len(src) / float(speed)); pos = np.linspace(0, len(src) - 1.001, m); i = pos.astype(int); f = (pos - i)[:, None]
            s = (src[i] * (1 - f) + src[i + 1] * f) * float(vol); j = int((starts[k] + at) * RATE); room = min(len(s), int((end + .25) * RATE) - j, len(fx) - j); fx[j:j + room] += s[:room]
    out[:n] += song[a:a + n] * .62; out += fx * .55
    fade = np.ones(len(out), np.float32); e = int(TOTAL * RATE); r = int(.5 * RATE); fade[e - r:e] = np.linspace(1, 0, r); fade[e:] = 0
    out = np.tanh(out * fade[:, None] * 1.15)[:e]; peak = abs(out).max(); out = out / peak * .8
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "aac", "-b:a", "192k", f"{D}/sound.m4a"], input=out.tobytes(), check=True)


if __name__ == "__main__":
    N = int(TOTAL * FPS); print("seconds", round(TOTAL, 2), "frames", N)
    if len(sys.argv) > 2:
        films = load({c[0] for c in CUT}); ims = [frame(int((starts[k] + (starts[k + 1] - starts[k]) * f) * FPS), films).resize((640, 360), Image.BOX) for k in range(len(CUT)) for f in (.15, .5, .9)]
        o = Image.new("RGB", (640 * 6, 360 * -(-len(ims) // 6))); [o.paste(im, (i % 6 * 640, i // 6 * 360)) for i, im in enumerate(ims)]; o.save(sys.argv[2])
    else:
        step = -(-N // 8); jobs = [(i, a, min(N, a + step)) for i, a in enumerate(range(0, N, step))]
        with ProcessPoolExecutor(2) as pool: list(pool.map(part, jobs))
        sound(); open(f"{D}/list.txt", "w").write("".join(f"file 'p{i}.mp4'\n" for i, *_ in jobs))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", f"{D}/list.txt", "-i", f"{D}/sound.m4a", "-map", "0:v", "-map", "1:a", "-c", "copy", "-movflags", "+faststart", HERE + "/trailer.mp4"], check=True)
