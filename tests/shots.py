"""Turns the label dumps from tests/integration.luau into PNG screenshots.  python3 tests/shots.py out_dir [names]"""
import sys, glob, os
from PIL import Image, ImageChops
here = os.path.dirname(os.path.abspath(__file__))
SHEETS = {k: Image.open(f"{here}/../art/{f}.png").convert("RGBA") for k, f in dict(color1="sheet", white1="sheet_white", color2="sheet2", white2="sheet2_white", color3="sheet3", white3="sheet3_white", color4="sheet4", white4="sheet4_white").items()}
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
for path in sorted(glob.glob("/tmp/shots/*.txt")):
    name = os.path.basename(path)[:-4]
    if len(sys.argv) > 2 and not any(name.startswith(n) for n in sys.argv[2:]): continue
    im = Image.new("RGBA", (1440, 810), (255, 0, 255, 255))
    rows = [l.split() for l in open(path) if l.strip()]
    rows.sort(key=lambda r: (int(r[0]), int(float(r[1])), int(r[2])))
    for r in rows:
        kind = r[3]; x, y, w, h, rot, cr, cg, cb, a, ox, oy, rw, rh = map(float, r[4:])
        if a <= 0.004: continue
        w, h = int(w), int(h); col = tuple(round(c * 255) for c in (cr, cg, cb))
        if w > 6000 or h > 6000: continue
        if kind == "rect": s = Image.new("RGBA", (w, h), col + (round(a * 255),))
        else:
            x0, x1 = (ox + rw, ox) if rw < 0 else (ox, ox + rw)
            s = SHEETS[kind].crop((int(x0), int(oy), int(x1), int(oy + rh)))
            if rw < 0: s = s.transpose(Image.FLIP_LEFT_RIGHT)
            s = s.resize((w, h), 0)
            if col != (255, 255, 255) or a < 1: s = ImageChops.multiply(s, Image.new("RGBA", s.size, col + (round(a * 255),)))
        if rot % 360: s = s.rotate(-rot, expand=True)
        px, py = round(x - s.width / 2), round(y - s.height / 2)
        if px >= 1440 or py >= 810 or px + s.width <= 0 or py + s.height <= 0: continue
        crop = (max(0, -px), max(0, -py), min(s.width, 1440 - px), min(s.height, 810 - py))
        im.alpha_composite(s.crop(crop), (max(0, px), max(0, py)))
    im.convert("RGB").save(f"{out}/{name}.png")
    print(name, len(rows))
