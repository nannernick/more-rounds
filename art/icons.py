"""20x20 icons for the 16 items, 12 uniques, 4 secondaries and shop goods, plus small HUD bits."""
from kit import *

M, m, ml = "#8a92a5", "#555b6e", "#dfe5f0"
Y, y, yl = "#ffc93c", "#b8801a", "#fff0b0"
R, r, rl = "#ff4d5e", "#a3243a", "#ffb0b8"
W, w = "#a8653a", "#6b3a20"


def icon(name, fn, size=20):
    s = Spr(size)
    fn(s)
    add("icon_" + name, s.outline())


def fork(s): s.rect(9, 10, 3, 8, M); s.rect(5, 8, 11, 3, M); s.rect(5, 2, 3, 7, ml); s.rect(13, 2, 3, 7, ml); s.rect(9, 10, 1, 8, ml); s.px(3, 3, Y); s.px(2, 5, Y); s.px(17, 3, Y); s.px(18, 5, Y)
def slugs(s):
    for x, d in ((3, 2), (8, 0), (13, 2)): s.rect(x, 7 + d, 4, 9, Y); s.rect(x, 7 + d, 1, 9, yl); s.rect(x, 3 + d, 4, 4, "#c56a3a"); s.rect(x + 1, 2 + d, 2, 1, "#e89a68"); s.rect(x, 14 + d, 4, 1, y)
def trigger(s): s.oval(10, 11, 7, 6, m); s.oval(10, 11, 5, 4, "#00000000"); s.rect(3, 3, 14, 4, M); s.rect(3, 3, 14, 1, ml); s.line(11, 7, 9, 13, R, 2); s.px(8, 14, rl)
def drill(s):
    s.box(2, 7, 6, 7, R)
    for i in range(10): s.rect(8 + i, 7 + i // 3, 1, 7 - i // 3 * 2, ml if i % 3 == 0 else M)
    s.px(18, 10, ml)
def barrel(s): s.box(3, 4, 14, 4, M, ml, m); s.box(3, 10, 14, 4, M, ml, m); s.rect(15, 4, 2, 4, "#2b2836"); s.rect(15, 10, 2, 4, "#2b2836"); s.rect(5, 15, 8, 2, W); s.rect(6, 3, 1, 12, W)
def knuckles(s):
    s.rect(2, 9, 16, 6, Y); s.rect(2, 9, 16, 1, yl); s.rect(2, 14, 16, 1, y)
    for x in (2, 6, 10, 14): s.box(x, 5, 4, 5, Y, yl, y); s.rect(x + 1, 11, 2, 2, "#3b2f42")
def keg(s): s.oval(10, 11, 7, 7, W); s.rect(3, 8, 14, 1, M); s.rect(3, 14, 14, 1, M); s.rect(6, 5, 2, 12, "#c98a5a"); s.rect(8, 10, 5, 3, R); s.line(11, 4, 14, 1, "#d8d0c0"); s.px(15, 1, Y)
def boots(s): s.rect(5, 3, 6, 9, W); s.rect(5, 3, 6, 2, "#c98a5a"); s.rect(5, 11, 11, 4, W); s.rect(5, 14, 12, 1, w); [s.rect(x, 15, 1, 3, ml) for x in (6, 9, 12, 15)]; s.px(17, 12, ml); s.px(18, 11, ml)
def energy(s): s.box(6, 3, 9, 15, "#38d67a", "#b8ffd4", "#167a44"); s.rect(6, 2, 9, 1, M); s.grid(8, 6, ["..Y..", ".YY..", "YYYY.", "..YY.", "..Y..", ".Y..."], {"Y": "#fff36b"})
def spinner(s):
    for a in (-90, 30, 150): s.ball(10 + math.cos(math.radians(a)) * 5.5, 10 + math.sin(math.radians(a)) * 5.5, 4, 4, "#3d9bff")
    s.ball(10, 10, 3, 3, ml)
def tags(s): s.line(4, 2, 9, 7, M); s.line(15, 2, 10, 7, M); s.box(3, 7, 7, 10, M, ml, m); s.box(10, 8, 7, 10, M, ml, m); [s.rect(5, 10 + i * 2, 3, 1, m) for i in range(3)]; [s.rect(12, 11 + i * 2, 3, 1, m) for i in range(3)]
def plate(s):
    s.grid(3, 2, ["MMMMMMMMMMMMMM"] * 9 + [".MMMMMMMMMMMM.", "..MMMMMMMMMM..", "...MMMMMMMM...", "....MMMMMM....", ".....MMMM.....", "......MM......"], {"M": "#4a78c8"}); s.rect(4, 3, 2, 9, "#9cc0ff"); s.rect(4, 3, 12, 1, "#9cc0ff"); s.rect(9, 5, 2, 8, ml); s.rect(6, 8, 8, 2, ml)
def mag(s): s.ball(10, 11, 8, 8, m); s.oval(10, 11, 5, 5, "#2b2836"); [s.rect(10 + math.cos(a * 1.05) * 5 - 1, 11 + math.sin(a * 1.05) * 5 - 1, 2, 2, Y) for a in range(6)]; s.rect(7, 1, 6, 4, M); s.oval(10, 11, 1.5, 1.5, ml)
def fang(s): s.rect(3, 3, 14, 4, R); s.rect(3, 3, 14, 1, rl); s.grid(4, 7, ["WWWW...WWWW", "WWWW...WWWW", ".WWW...WWW.", ".WWs...sWW.", "..Ws...sW..", "..W.....W.."], {"W": "#ffffff", "s": "#c3cbdb"}); s.px(6, 14, R); s.px(6, 16, R); s.px(6, 17, r)
def coin(s): s.ball(10, 10, 8, 8, Y); s.oval(10, 10, 6, 6, y); s.oval(10, 10, 5, 5, Y); s.grid(7, 6, [".GG.GG.", "GGG.GGG", ".GGGGG.", "GGG.GGG", ".G.G.G.", "...G..."], {"G": "#2f9b55"})
def drone(s): s.rect(2, 4, 6, 1, ml); s.rect(12, 4, 6, 1, ml); s.rect(4, 5, 2, 3, m); s.rect(14, 5, 2, 3, m); s.box(4, 8, 12, 6, M, ml, m); s.rect(7, 10, 6, 3, "#2b2836"); s.rect(9, 10, 2, 2, R); s.rect(9, 14, 2, 3, m)


def dragon(s): s.grid(2, 3, ["...GG....G....", "..GGGG..GG....", ".GGgGGGGGG....", "GGGGGYEGGGGG..", "GGGGGGGGGGGGG.", ".GGGWGWGWGWRRR", "..GG..RRRRYYYR", "..GGGWGWGWRYYR", "...GGGGGGG.RRR", "....gggg......"], {"G": "#d8432e", "g": "#8a2018", "Y": "#ffe27a", "E": INK, "W": "#ffffff", "R": "#ff9a2b"})
def phoenix(s): s.oval(7, 8, 5, 5, "#ff6a2b"); s.oval(13, 8, 5, 5, "#ff6a2b"); [s.rect(3 + i, 10 + i, 14 - i * 2, 1, "#ff6a2b") for i in range(8)]; s.oval(7, 8, 3, 3, "#ffc14d"); s.oval(13, 8, 3, 3, "#ffc14d"); s.grid(7, 7, ["..Y...", ".YWY..", ".YWWY.", "YWWWWY", "YWWWWY", ".YWWY."], {"Y": "#ffe27a", "W": "#ffffff"})
def meteor(s): s.line(17, 2, 10, 9, "#ffc14d", 5); s.line(18, 5, 10, 12, "#ff6a2b", 3); s.line(13, 1, 7, 9, "#ff6a2b", 3); s.ball(7, 12, 6, 6, "#8a4a35"); s.px(5, 12, "#3a1c18"); s.px(8, 14, "#3a1c18"); s.px(9, 10, "#3a1c18")
def railgun(s): [s.box(3 + i * 4, 5 + (i % 2), 3, 9, "#a86bff", "#e2c8ff", "#5a2ab0") for i in range(4)]; s.rect(1, 9, 18, 2, "#ffffff"); s.rect(1, 8, 18, 1, "#e2c8ff")
def tesla(s): s.box(5, 14, 10, 4, m); s.rect(9, 7, 2, 7, "#c56a3a"); [s.rect(7, 8 + i * 2, 6, 1, "#e89a68") for i in range(3)]; s.ball(10, 5, 4, 3, "#b78bff"); s.line(4, 2, 1, 6, "#e2c8ff"); s.line(16, 2, 18, 7, "#e2c8ff"); s.px(3, 9, "#e2c8ff")
def blink(s): s.grid(3, 2, [".......PP.....", "......PPP.....", ".....PPP......", "....PPPP......", "...PPPPPPPP...", "..PPPPWWPPP...", ".....WWPP.....", "....WWPP......", "....WPP.......", "...PPP........", "...PP.........", "..PP..........", "..P..........."], {"P": "#a86bff", "W": "#ffffff"}); [s.rect(14, 6 + i * 4, 4, 1, "#e2c8ff") for i in range(3)]
def avalanche(s):
    [s.line(10, 10, 10 + math.cos(a * math.pi / 3) * 8, 10 + math.sin(a * math.pi / 3) * 8, "#8fe6ff", 2) for a in range(6)]; s.oval(10, 10, 4, 4, "#e9fbff"); s.oval(10, 10, 2, 2, "#4aa8d8")
def casket(s): s.grid(4, 1, ["...WWWWWW...", "..WTTTTTTW..", ".WTTTIITTTW.", "WTTTTIITTTTW", "WTTIIIIIITTW", "WTTIIIIIITTW", ".WTTTIITTTW.", ".WTTTIITTTW.", ".WTTTIITTTW.", ".WTTTIITTTW.", "..WTTIITTW..", "..WTTTTTTW..", "..WTTTTTTW..", "..WTTTTTTW..", "...WWWWWW..."], {"W": "#8a6f78", "T": "#4a3a45", "I": "#8fe6ff"})
def winter(s): s.grid(4, 3, ["..WWWWWWWW..", ".WWWWWWWWWW.", "WWWWWWWWWWWW", "WWIIWWWWIIWW", "WWIEIWWIEIWW", "WWIIIWWIIIWW", "WWWWWiiWWWWW", ".WWWWiiWWWW.", "..WWWWWWWW..", "..WiWiWiWW..", "..WiWiWiWW..", "...WWWWWW..."], {"W": "#dff4ff", "I": "#2f6fa8", "E": "#8fe6ff", "i": "#4a6f95"})
def twin(s): [s.rect(6, yy, 12, 2, ml if k % 2 else M) for k, yy in enumerate((3, 5, 7, 12, 14, 16))]; s.box(2, 2, 6, 8, "#b5622d", "#e09a52", "#7a3b1f"); s.box(2, 11, 6, 8, "#b5622d", "#e09a52", "#7a3b1f")
def meltdown(s): s.ball(10, 10, 8, 8, "#ffd23c"); s.oval(10, 10, 2, 2, INK); [s.line(10 + math.cos(math.radians(a)) * 4, 10 + math.sin(math.radians(a)) * 4, 10 + math.cos(math.radians(a)) * 7, 10 + math.sin(math.radians(a)) * 7, INK, 4) for a in (-90, 30, 150)]
def redhot(s): [s.rect(x, 6 + d, 4, 10, "#ff5a2b") or s.rect(x, 6 + d, 1, 10, "#ffd08a") or s.rect(x + 1, 3 + d, 2, 3, "#ffef9e") for x, d in ((3, 2), (8, 0), (13, 2))]; s.px(5, 1, "#ff9a2b"); s.px(15, 1, "#ff9a2b"); s.px(10, 0, "#ff9a2b")


def grenade(s): s.box(2, 8, 12, 5, "#5a7a45", "#a8cf80", "#31482a"); s.box(13, 7, 5, 7, m); s.rect(4, 13, 3, 4, w); s.ball(8, 11, 4, 4, "#7a9e5a"); s.rect(5, 6, 6, 2, m)
def blast(s): s.box(6, 5, 12, 4, M, ml, m); s.box(6, 9, 12, 4, M, ml, m); s.rect(2, 8, 5, 6, W); s.rect(2, 8, 5, 1, "#c98a5a"); s.rect(17, 5, 1, 8, "#2b2836"); s.rect(9, 13, 5, 2, w)
def turret(s): s.line(6, 18, 10, 11, m, 2); s.line(14, 18, 10, 11, m, 2); s.box(5, 5, 9, 7, "#4a78c8", "#9cc0ff", "#28457d"); s.rect(14, 7, 5, 3, M); s.rect(7, 7, 3, 2, Y)
def wall(s): s.box(3, 3, 14, 14, "#2fb5a5", "#b0fff2", "#14635a"); s.rect(5, 5, 4, 1, "#ffffff"); s.rect(5, 5, 1, 4, "#ffffff"); s.line(6, 14, 14, 6, "#8af0e2"); s.line(9, 15, 15, 9, "#8af0e2")


def mystery(s): s.box(3, 6, 14, 11, W, "#c98a5a", w); s.rect(3, 10, 14, 1, w); s.grid(8, 7, [".YY.", "Y..Y", "..Y.", "..Y.", "....", "..Y."], {"Y": yl}); s.rect(2, 4, 16, 3, "#c98a5a")
def wrench(s): s.line(5, 16, 13, 7, M, 3); s.line(4, 15, 12, 7, ml); s.oval(14, 6, 4, 4, M); s.rect(14, 1, 4, 5, "#00000000"); s.oval(5, 16, 2, 2, m)
def can(s): s.box(4, 4, 12, 14, R, rl, r); s.rect(4, 3, 12, 2, ml); s.rect(4, 17, 12, 1, M); s.rect(6, 8, 8, 6, "#fff6d0"); s.rect(9, 9, 2, 4, R); s.rect(8, 10, 4, 2, R)
def crate(s): s.box(2, 5, 16, 12, "#5a7a45", "#a8cf80", "#31482a"); s.rect(2, 10, 16, 1, "#31482a"); s.rect(8, 8, 4, 4, Y); s.grid(4, 6, ["Y..Y", ".YY.", "Y..Y"], {"Y": "#a8cf80"})


for n, f in dict(Fork=fork, Slugs=slugs, Trigger=trigger, Drill=drill, Barrel=barrel, Knuckles=knuckles, Keg=keg, Boots=boots, Energy=energy, Spinner=spinner,
                 Tags=tags, Plate=plate, Mag=mag, Fang=fang, Coin=coin, Drone=drone, Dragon=dragon, Phoenix=phoenix, Meteor=meteor, Railgun=railgun, Tesla=tesla,
                 Blink=blink, Avalanche=avalanche, Casket=casket, Winter=winter, Twin=twin, Meltdown=meltdown, RedHot=redhot, Grenade=grenade, Blast=blast,
                 Turret=turret, Wall=wall, Item=mystery, Upgrade=wrench, Repair=can, Secondary=crate).items():
    icon(n, f)

s = Spr(11, 10); s.grid(1, 1, [".RR.RR...", "RLLRRRR..", "RLRRRRR..", "RRRRRRR..", ".RRRRR...", "..RRR....", "...R....."], {"R": R, "L": "#ffffff"}); add("heart", s.outline())
# Scrap: five kinds of junk that make up the piles, and a gear with a bolt for the counter
def gear(s, x=0, y=0):
    s.grid(x, y, ["....LYY....", ".LY.LYY.YY.", ".LYYYYYYYD.", "..YLLYYYYD.", "LLYLIIIYYDD", "YYYYIIIYYDD", "YYYYIIIYYDD", "..YYYYYYDD.", ".YYYYYYYDD.", ".YD.YDD.DD.", "....DDD...."], {"L": "#fff3b0", "Y": "#ffb03b", "D": "#a8700f", "I": INK})
def hexbolt(s, x, y):  # head up left, thread down right
    [s.rect(x + 3 + k, y + 3 + k, 3, 2, "#dfe6f2" if k % 2 else "#6d7890") for k in range(5)]
    s.grid(x, y, [".LLL.", "LLMMD", "LMMMD", "MMMDD", ".DDD."], {"L": "#ffffff", "M": "#a9b4ca", "D": "#5a6480"})
def spring(s):  # coil: bright front turns, dark ones behind
    for k in range(4): y = 1 + k * 3; s.line(2, y + 2, 9, y + 4, "#3a5a78"); s.line(1, y + 1, 9, y, "#c8f4ff" if k % 2 == 0 else "#8ad0f0"); s.line(1, y + 2, 9, y + 1, "#5a8fb8")
def shard(s):  # torn hazard plate
    s.grid(1, 1, ["..YYYYYYY..", ".YYKKYYKKY.", "YYKKYYKKYYY", "YKKYYKKYYKK", ".KYYKKYYKK.", "..YKKYY.K..", "...KYY....."], {"Y": "#ffc93c", "K": "#3a3140"}); s.rect(3, 1, 7, 1, "#fff0a8"); s.px(3, 3, "#ffffff"); s.px(9, 4, "#ffffff")
def chip(s):  # snapped circuit board
    s.grid(1, 1, [".GGGGGGG", "GGgGGGGG", "GgBBBGgG", "GGBbBGgG", "GgBBBGG.", "GGgGgG..", "O.O.O..."], {"G": "#37b56a", "g": "#8cf0ae", "B": "#1a1626", "b": "#ff5a4a", "O": "#ffd97a"})
s = Spr(13); gear(s, 1, 1); add("scrap_1", s.outline())
s = Spr(12); hexbolt(s, 1, 1); add("scrap_2", s.outline())
s = Spr(12, 17); spring(s); add("scrap_3", s.outline())
s = Spr(13, 9); shard(s); add("scrap_4", s.outline())
s = Spr(10, 9); chip(s); add("scrap_5", s.outline())
s = Spr(15, 14); gear(s, 1, 1); hexbolt(s, 6, 5); add("scrap", s.outline())
s = Spr(9); s.grid(1, 1, [".WWWWW.", "WWWWWWW", "WIWWWIW", "WIIWIIW", "WWWIWWW", ".WWWWW.", ".WIWIW."], {"W": "#ffd0d6", "I": INK}); add("map_boss", s)
s = Spr(9); s.grid(2, 1, [".QQQ.", "Q...Q", "...Q.", "..Q..", ".....", "..Q.."], {"Q": "#a79fc0"}); add("map_unknown", s)
s = Spr(9); s.grid(1, 1, ["...S...", "..SSS..", ".SSSSS.", "SS.S.SS", "...S...", "...S..."], {"S": "#7fdcff"}); add("map_start", s)
s = Spr(9); s.grid(1, 1, ["...M...", "..M.M..", ".M.M.M.", "M..M..M", "M.....M", "M..M..M", "MMMMMMM"], {"M": "#ffffff"}); add("map_mod", s)
s = Spr(9); s.grid(1, 1, ["...Y...", "...Y...", "YYYYYYY", ".YYYYY.", "..YYY..", ".YY.YY.", ".Y...Y."], {"Y": yl}); add("map_item", s)
s = Spr(9); s.grid(1, 0, ["...G...", ".GGGGG.", "GG.G...", ".GGGGG.", "...G.GG", ".GGGGG.", "...G..."], {"G": "#b8ffd4"}); add("map_shop", s)

def ab_fire(s):
    for a in range(10):
        t = a * math.pi / 5; s.line(9.5 + math.cos(t) * 6, 9.5 + math.sin(t) * 6, 9.5 + math.cos(t + .3) * 9, 9.5 + math.sin(t + .3) * 9, "#ff6a2b", 3)
    s.oval(9.5, 9.5, 7, 7, "#ff9a2b"); s.oval(9.5, 9.5, 5, 5, "#ffe27a"); s.oval(9.5, 9.5, 3.4, 3.4, "#5a1c12")
def ab_storm(s): s.grid(4, 1, ["......PPPP..", ".....PPPP...", "....PPPP....", "...PPPP.....", "..PPPPPPPP..", ".PPPPPPPPP..", "....WPPPP...", "....WPPP....", "...WPPP.....", "...WPP......", "..WPP.......", "..WP........", ".WP........."], {"P": "#c79bff", "W": "#ffffff"})
def ab_frost(s): s.rect(8, 1, 4, 17, "#8fe6ff"); s.rect(4, 5, 12, 4, "#8fe6ff"); s.rect(8, 1, 1, 17, "#ffffff"); s.rect(4, 5, 12, 1, "#ffffff"); s.rect(6, 16, 8, 2, "#4aa8d8"); s.px(3, 13, "#e9fbff"); s.px(16, 12, "#e9fbff"); s.px(15, 2, "#e9fbff")
def ab_steel(s): s.rect(8, 5, 4, 12, M); s.rect(8, 5, 1, 12, ml); s.oval(9.5, 3.5, 3, 3, M); s.oval(9.5, 3.5, 1.2, 1.2, INK); s.rect(5, 7, 10, 2, "#e0913f"); s.line(3, 11, 5, 16, M, 2); s.line(16, 11, 14, 16, M, 2); s.rect(5, 16, 10, 2, M); s.px(2, 10, ml); s.px(17, 10, ml)


def ab_blood(s): s.oval(9.5, 12, 6, 6, "#ff3a5a"); [s.rect(9.5 - k * .6, 1 + k, 1 + k * 1.2, 1, "#ff3a5a") for k in range(8)]; s.rect(6, 10, 2, 5, "#ffc0cc"); s.rect(9, 11, 2, 3, "#ffffff"); s.rect(13, 11, 2, 3, "#ffffff"); s.px(9, 14, "#ffffff"); s.px(14, 14, "#ffffff"); s.px(3, 4, "#ff3a5a"); s.px(16, 5, "#ff3a5a")


def ab_samurai(s):  # one line through everything, and where he stood
    for k in range(15): s.rect(2 + k, 16 - k, 3, 2, "#58e08a"); s.px(3 + k, 16 - k, "#f2fff4")
    s.line(1, 9, 7, 3, "#1f8f5c", 2); s.line(12, 18, 18, 12, "#1f8f5c", 2); s.rect(15, 1, 4, 1, "#ffffff"); s.rect(17, 0, 1, 4, "#ffffff"); s.line(4, 13, 7, 16, "#ffc93c", 2); s.rect(2, 16, 3, 3, "#dc2c40")


for n, f in dict(ab_Samurai=ab_samurai, ab_Blood=ab_blood, ab_Fire=ab_fire, ab_Storm=ab_storm, ab_Frost=ab_frost, ab_Steel=ab_steel).items():
    icon(n, f)
s = Spr(13, 16); s.grid(1, 1, ["W..........", "WW.........", "WWW........", "WWWW.......", "WWWWW......", "WWWWWW.....", "WWWWWWW....", "WWWWWWWW...", "WWWWWWWWW..", "WWWWWWsss..", "WWsWWW.....", "Ws.sWWW....", "s...sWWW...", ".....sWs..."], {"W": "#ffffff", "s": "#ffc93c"}); add("pointer", s.outline())

if __name__ == "__main__":
    preview([n for n in SHEET if n.startswith("icon_")], "/tmp/icons.png", 5, 12)
