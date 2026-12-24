"""Tiny pixel-art toolkit. Everything is drawn at 1:1 pixels with a dark outline added at the end."""
import math
from PIL import Image

INK = "#17121f"
SHEET = {}  # name -> list of frames


def rgb(h):
    if h is None:
        return (0, 0, 0, 0)
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + ((int(h[6:8], 16),) if len(h) == 8 else (255,))


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    return "#%02x%02x%02x" % tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


class Spr:
    def __init__(self, w, h=None):
        self.w, self.h = w, h or w
        self.im = Image.new("RGBA", (self.w, self.h))
        self.p = self.im.load()

    def px(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[x, y] = rgb(c)

    def get(self, x, y):
        return self.p[x, y] if 0 <= x < self.w and 0 <= y < self.h else (0, 0, 0, 0)

    def rect(self, x, y, w, h, c):
        for j in range(int(h)):
            for i in range(int(w)):
                self.px(x + i, y + j, c)
        return self

    # light on top/left edge, shadow on bottom/right edge
    def box(self, x, y, w, h, c, hi=None, lo=None):
        self.rect(x, y, w, h, c)
        hi, lo = hi or mix(c, "#ffffff", .28), lo or mix(c, INK, .4)
        self.rect(x, y, w, 1, hi)
        self.rect(x, y, 1, h, hi)
        self.rect(x, y + h - 1, w, 1, lo)
        self.rect(x + w - 1, y, 1, h, lo)
        return self

    def oval(self, cx, cy, rx, ry, c, where=None):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1 and (not where or where(x, y)):
                    self.px(x, y, c)
        return self

    # ball with 4 tones, lit from the top left
    def ball(self, cx, cy, rx, ry, c):
        tones = [mix(c, "#ffffff", .45), mix(c, "#ffffff", .15), c, mix(c, INK, .3), mix(c, INK, .55)]
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1:
                    d = math.hypot((x - cx) / rx + .4, (y - cy) / ry + .45)
                    self.px(x, y, tones[min(4, int(d / .36))])
        return self

    def line(self, x0, y0, x1, y1, c, w=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) or 1
        for i in range(n + 1):
            x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
            self.rect(x - (w - 1) // 2, y - (w - 1) // 2, w, w, c)
        return self

    # rows of letters; each letter looked up in pal, "." is empty
    def grid(self, x, y, rows, pal):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch != "." and ch != " ":
                    self.px(x + i, y + j, pal[ch])
        return self

    def paste(self, o, x, y):
        self.im.alpha_composite(o.im if isinstance(o, Spr) else o, (int(x), int(y))) if x >= 0 and y >= 0 else self._neg(o, int(x), int(y))
        self.p = self.im.load()
        return self

    def _neg(self, o, x, y):
        im = o.im if isinstance(o, Spr) else o
        t = Image.new("RGBA", self.im.size)
        t.paste(im, (x, y))
        self.im.alpha_composite(t)

    def outline(self, c=INK, diag=False):
        add = []
        near = [(1, 0), (-1, 0), (0, 1), (0, -1)] + ([(1, 1), (-1, 1), (1, -1), (-1, -1)] if diag else [])
        for y in range(self.h):
            for x in range(self.w):
                if self.p[x, y][3] == 0 and any(self.get(x + a, y + b)[3] == 255 for a, b in near):
                    add.append((x, y))
        for x, y in add:
            self.px(x, y, c)
        return self

    # Thick black outline: pads the sprite by 2 on every side (its center stays put), turns the thin
    # outline black and adds another pixel around it.
    def thick(self):
        s = Spr(self.w + 4, self.h + 4)
        s.im.paste(self.im, (2, 2))
        s.p = s.im.load()
        ink = rgb(INK)
        edge = [(x, y) for y in range(s.h) for x in range(s.w) if s.p[x, y] == ink
                and any(s.get(x + a, y + b)[3] == 0 for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        for x, y in edge:
            s.px(x, y, "#000000")
        return s.outline("#000000")

    def flip(self):
        s = Spr(self.w, self.h)
        s.im = self.im.transpose(Image.FLIP_LEFT_RIGHT)
        s.p = s.im.load()
        return s

    def copy(self):
        s = Spr(self.w, self.h)
        s.im = self.im.copy()
        s.p = s.im.load()
        return s


def add(name, *frames):
    SHEET[name] = [f.im if isinstance(f, Spr) else f for f in frames]


def preview(names, path, zoom=6, cols=8, bg="#3a3f55"):
    ims = [(n, f) for n in names for f in SHEET[n]]
    cw, ch = max(f.width for _, f in ims) + 2, max(f.height for _, f in ims) + 2
    rows = -(-len(ims) // cols)
    out = Image.new("RGBA", (cw * cols, ch * rows), rgb(bg))
    for i, (_, f) in enumerate(ims):
        out.alpha_composite(f, (i % cols * cw + 1, i // cols * ch + 1))
    out.resize((out.width * zoom, out.height * zoom), 0).convert("RGB").save(path)
