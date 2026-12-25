"""Pictures for the store page out of the filmed scenes: abilities, menus and bosses, with no gun pointed at anybody and no cursor.
   python3 promo/stills.py <where record.py wrote>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frames as F
HERE, D = os.path.dirname(os.path.abspath(__file__)), sys.argv[1]
for i, (name, at, zoom, hud) in enumerate((("fire", 2.34, 1.25, False), ("frost", 2.41, 1, True), ("stow", 3.47, 1, True), ("chest", 2.95, 1, True), ("arcade", .55, 1, True)), 2):
    spot, rows = F.scene(f"{D}/{name}.txt")[int(at * 30)]
    rows = [r for r in rows if not (r[3] == "color1" and r[13:15] == ["289", "794"])]  # the mouse pointer
    hw, hh = F.W / 2 / zoom, F.H / 2 / zoom
    F.draw(rows, zoom, (round(min(max(spot[0], 130 + hw), 1790 - hw)) if zoom > 1 else F.W / 2, round(min(max(spot[1], hh), F.H - hh)) if zoom > 1 else F.H / 2), hud).save(f"{HERE}/thumbnail{i}.png")
