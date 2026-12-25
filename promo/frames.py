"""Draws the frames record.py wrote, at 1920x1080, with the game's own art."""
import math, os, sys
from PIL import Image, ImageChops
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault("SHOTS", "/nonexistent")
_argv = sys.argv; sys.argv = ["shots", "/tmp/unused_shots"]; sys.path.insert(0, HERE + "/../tests"); import shots; sys.argv = _argv
W, H = 1920, 1080
cache = {}


def scene(path):
    """The scene's frames: (where the player is on screen, a sorted list of rows)."""
    frames = []
    for block in ("\n" + open(path).read()).split("\nF ")[1:]:
        head, *lines = block.split("\n"); at = tuple(map(float, head.split()[:2])); rows = [l.split() for l in lines if l]
        rows.sort(key=lambda r: (int(r[0]), int(float(r[1])), int(r[2]))); frames.append((at, rows))
    return frames


def piece(kind, w, h, ox, oy, rw, rh, col, a, rot):
    key = (kind, w, h, ox, oy, rw, rh, col, round(a * 255), rot)
    s = cache.get(key)
    if s is None:
        if kind == "rect": s = Image.new("RGBA", (w, h), col + (round(a * 255),))
        else:
            x0, x1 = (ox + rw, ox) if rw < 0 else (ox, ox + rw)
            s = shots.sheet(kind).crop((int(x0), int(oy), int(x1), int(oy + rh)))
            if rw < 0: s = s.transpose(Image.FLIP_LEFT_RIGHT)
            s = s.resize((w, h), 0)
            if col != (255, 255, 255) or a < 1: s = ImageChops.multiply(s, Image.new("RGBA", s.size, col + (round(a * 255),)))
        if rot % 360: s = s.rotate(-rot, expand=True)
        if len(cache) > 6000: cache.clear()
        cache[key] = s
    return s


def draw(rows, zoom=1, at=(W / 2, H / 2), hud=True):
    """zoom, at: move the camera in on a spot. hud: False leaves the interface out."""
    im = Image.new("RGBA", (W, H), (5, 4, 10, 255))
    for r in rows:
        if not hud and r[0] == "2": continue
        x, y, w, h, rot, cr, cg, cb, a, ox, oy, rw, rh = map(float, r[4:])
        if zoom != 1: x, y, w, h = (x - at[0]) * zoom + W / 2, (y - at[1]) * zoom + H / 2, math.ceil(w * zoom), math.ceil(h * zoom)
        w, h = int(w), int(h)
        if a <= .004 or w > 9000 or h > 9000 or w < 1 or h < 1: continue
        s = piece(r[3], w, h, ox, oy, rw, rh, tuple(round(c * 255) for c in (cr, cg, cb)), a, rot)
        px, py = round(x - s.width / 2), round(y - s.height / 2)
        if px >= W or py >= H or px + s.width <= 0 or py + s.height <= 0: continue
        im.alpha_composite(s, (max(0, px), max(0, py)), (max(0, -px), max(0, -py), min(s.width, W - px), min(s.height, H - py)))
    return im.convert("RGB")


if __name__ == "__main__":  # a contact sheet: frames.py <dir> <out.png> <every nth> scene...
    d, out, step = sys.argv[1:4]; ims = []
    for n in sys.argv[4:]:
        f = scene(f"{d}/{n}.txt"); ims += [draw(f[i][1]).resize((640, 360), Image.BOX) for i in range(0, len(f), int(step))]
    sheet = Image.new("RGB", (640 * 4, 360 * -(-len(ims) // 4)))
    for i, im in enumerate(ims): sheet.paste(im, (i % 4 * 640, i // 4 * 360))
    sheet.save(out); print(len(ims))
