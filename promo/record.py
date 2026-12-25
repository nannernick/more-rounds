"""Films the real game, no Studio needed: the client and server scripts from tests/integration.luau with somebody better at the
controls, one scene at a time. Scenes are in SCENES. Writes frames (one text file per scene) and a list of every sound that played.
   python3 promo/record.py <where> [scene ...]        needs lune, or LUNE=path"""
import os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SCENES = dict(
    fire='core="Fire", chapter=1, floor=3, room="combat", layout=5, skip=2.6, len=6, ability={2.0}, items={Barrel=1,Boots=1}, more={"Chaser","Chaser","Shooter","Chaser","Exploder","Chaser"}',
    coin='core="Frost", chapter=1, menu=true, len=4',
    arcade='core="Fire", chapter=1, menu=true, idle=true, len=2',
    volt='core="Storm", chapter=4, floor=3, room="combat", layout=8, skip=2.4, len=6, ability={0.4}, items={Fork=1,Drill=1}, more={"Icebox","Chaser","Chaser","Shooter","Chaser","Orbiter"}',
    frost='core="Frost", chapter=3, floor=3, room="combat", layout=3, skip=2.6, len=6, ability={2.2}, items={Drill=2,Ball=1}, more={"Scarab","Scarab","Prickler","Scarab","Stinger","Chaser"}',
    chest='core="Storm", chapter=4, floor=2, room="item", len=6, items={Drill=1}',
    board='core="Fire", chapter=1, floor=2, room="boss", boss="Motherboard", skip=5.5, len=10, ability={2.5}, items={Barrel=2,Keg=1,Boots=2}, second="Turret", throw={1}',
    thorn='core="Storm", chapter=7, floor=5, room="boss", boss="MotherThorn", skip=5, len=10, ability={1.5}, items={Fork=2,Trigger=1,Boots=2}',
    worm='core="Fire", chapter=3, floor=5, room="boss", boss="SandWorm", skip=4.5, len=10, ability={4}, items={Barrel=2,Boots=2}',
    ronin='core="Samurai", chapter=2, floor=3, room="combat", layout=5, skip=2.6, len=7, super=1.2, items={Boots=1,Fang=1}, more={"Sludge","Chaser","Sludge","Chaser","Spitter","Sludge","Chaser"}',
    rat='core="Blood", chapter=2, floor=5, room="boss", boss="RatKing", skip=5, len=10, ability={3}, items={Trigger=1,Boots=2}',
    stow='core="Frost", chapter=8, floor=5, room="boss", boss="Stowaway", skip=5, len=10, ability={3}, items={Drill=2,Boots=2}',
)
BLOCK = r'''
	if PLAN.menu and s and not s.core and Menu.selected() == PLAN.core and Game.progress and (Menu.coinBusy() or PLAN.idle and clock > 101.2 and Menu.current() == "arcade") or PLAN.menu and #FILM > 0 then
		keep()
	end
	if not PLAN.menu and s and s.core and Game.playing() then
		local gx, gz = direct(s, info, pos, screen)
		local walk = character:FindFirstChild("Humanoid").WalkSpeed
		heading = Vector3.new(gx, 0, gz)
		root.AssemblyLinearVelocity = Vector3.new(gx * walk, 0, gz * walk)
		run.PreSimulation:Fire(DT)
		local v = root.AssemblyLinearVelocity
		local x, z = Game.Geo.resolve(pos.X + v.X * DT, pos.Z + v.Z * DT, 1.4, Game.boxes, Game.Tuning.Half)
		root.CFrame = CFrame.new(x, 3, z)
		renderStep(DT)
		run.Heartbeat:Fire(DT)
		if rolling then
			keep()
		end
		continue
	end
'''
HELP = r'''
FILM, HEARD, filmFrom, filmed, rolling = {}, {}, nil, 0, false
local set, away, side, turnAt, dashed, doneThings, ax, az = false, 0, 1, 0, 0, {}, nil, nil
local openAt = 0
function keep()
	filmFrom = filmFrom or clock
	filmed += 1
	if clock - filmFrom > PLAN.len then
		fs.writeFile(OUT .. ".txt", table.concat(FILM, "\n"))
		fs.writeFile(OUT .. ".snd", table.concat(HEARD, "\n"))
		process.exit(0)
	end
	if filmed % 2 == 1 then
		local hx, hy = View.screen(root.CFrame.Position.X, root.CFrame.Position.Z)
		table.insert(FILM, `F {hx * Draw.scale} {hy * Draw.scale}`)
		shot("*")
	end
end
local function once2(key, when)
	if when and not doneThings[key] then
		doneThings[key] = true
		return true
	end
	return false
end
function direct(s, info, pos, screen)
	local p = Server.players[me]
	if not set then
		if clock - Game.phaseAt < 0.6 then
			return 0, 0
		end
		set = true
		local g = p.progress
		g.trained, g.xp[PLAN.core] = 1, 60000
		for _, list in { Game.Items.Order, Game.Secondaries.Order } do for _, id in list do g.seen[id] = true end end
		for id, d in Game.Enemies do if Game.Progress.kind(id) then g.seen[id] = true end end
		for _, slot in { "barrel", "mag", "grip" } do
			local list = Game.Parts.list(slot, PLAN.core)
			local id = list[(#PLAN.core * 3 + PLAN.chapter) % 10 + 1]
			g.parts[id], g.loadout[PLAN.core][slot] = 3, id
		end
		Server:progressChanged(p)
		while Server.floor < PLAN.floor do
			Server:nextFloor()
		end
		Server.lootUntil = 0
		for id, level in PLAN.items or {} do
			assert(Game.Items[id], id)
			table.insert(p.items, { id = id, level = level })
		end
		p.secondary = PLAN.second
		Server:recompute(p)
		p.hp, p.ammo = p.maxHp, p.stats.mag or 0
		local to
		for _, r in Server.rooms do
			if r.kind == PLAN.room then to = r end
		end
		if PLAN.boss then Server.bossKind = PLAN.boss end
		if PLAN.layout then to.layout = PLAN.layout end
		to.mod, to.guest = nil, nil
		for _, r in Server.rooms do r.guest = nil; r.battery = nil end
		Server:enterRoom(to, "S")
		return 0, 0
	end
	local t = clock - Game.phaseAt
	if PLAN.room == "item" then
		if t > 1 then rolling = true end
		local at = clock - (filmFrom or clock)
		if screen == "choice" then
			if openAt == 0 then openAt = clock end
			local k = clock - openAt
			mouse = Vector2.new(960 + math.sin(math.min(1, k / 2.6) * 3) * 300, 600)
			if k > 2.7 and once2("take", true) then clickMouse(true); clickMouse(false) end
			return 0, 0
		end
		if pos.X ^ 2 + (pos.Z - 3) ^ 2 < 16 then
			if t > 1.2 and frames % 25 == 0 then press("F") end
			return 0, 0
		end
		return -pos.X / 20, (3 - pos.Z) / math.max(1, math.abs(3 - pos.Z))
	end
	if info.phase ~= "combat" then
		if filmFrom then keep() end
		return 0, 0
	end
	if PLAN.more and once2("more", t > 1.6) then
		for i, kind in PLAN.more do
			local x, z = Server:spawnPoint(16)
			Server:queueSpawn(kind, false, x, z, 0.5 + i * 0.1)
		end
	end
	if t > PLAN.skip then rolling = true end
	local at = if filmFrom then clock - filmFrom else -1
	if PLAN.super and once2("super", at > PLAN.super) then
		Server:addRage(p, 100)
	end
	for i, when in PLAN.ability or {} do
		if once2("q" .. i, at > when) then p.abilityAt = 0; press("Q") end
	end
	for i, when in PLAN.throw or {} do
		if once2("e" .. i, at > when) then p.secondaryAt = 0; press("E") end
	end
	-- who to shoot
	local best, bestD = nil, 1e9
	for _, e in World.enemies do
		local d = math.sqrt((e.x - pos.X) ^ 2 + (e.z - pos.Z) ^ 2) - (if e.id == lastTarget then 5 else 0)
		if d < bestD then best, bestD = e, d end
	end
	if not best then
		return 0, 0
	end
	lastTarget = best.id
	bestD = math.sqrt((best.x - pos.X) ^ 2 + (best.z - pos.Z) ^ 2)
	ax, az = (ax or best.x), (az or best.z)
	ax += (best.x - ax) * 0.2
	az += (best.z - az) * 0.2
	point(View.screen(ax, az))
	if not firing then firing = true; clickMouse(true) end
	local rp = Gun.progress()
	if rp and rp > 0.57 and not Gun.tried then press("R") end
	-- circle at a good distance, away from what is about to land
	local melee = Gun.melee()
	local want = if melee then best.radius + 4.5 elseif PLAN.core == "Fire" then best.radius + 12 else best.radius + 19
	local ux, uz = (pos.X - best.x) / math.max(bestD, 0.1), (pos.Z - best.z) / math.max(bestD, 0.1)
	if clock > turnAt then
		turnAt = clock + 1.6 + math.random() * 1.6
		if math.random() < 0.4 then side = -side end
	end
	local half = Game.Tuning.Half
	local tx, tz = -uz * side, ux * side
	if math.abs(pos.X + tx * 9) > half.x - 5 or math.abs(pos.Z + tz * 9) > half.z - 4 then side = -side; tx, tz = -tx, -tz end
	local mx = tx * (if melee then 0.35 else 0.9) + ux * math.clamp((want - bestD) * 0.16, -1.2, 1.2) - (pos.X + 3) / half.x * 1.1
	local mz = tz * (if melee then 0.35 else 0.9) + uz * math.clamp((want - bestD) * 0.16, -1.2, 1.2) - (pos.Z + 3) / half.z * 1.1
	local danger = false
	for _, k in Server.strikes do
		local nx, nz = k.x, k.z
		if k.x2 then
			local lx, lz = k.x2 - k.x, k.z2 - k.z
			local f = math.clamp(((pos.X - k.x) * lx + (pos.Z - k.z) * lz) / (lx * lx + lz * lz), 0, 1)
			nx, nz = k.x + lx * f, k.z + lz * f
		end
		local dx, dz = pos.X - nx, pos.Z - nz
		local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		if d < k.r + 3 then
			mx += dx / d * 2.4; mz += dz / d * 2.4
			danger = danger or d < k.r + 1 and k.at - Server.time < 0.22
		end
	end
	for _, b in Server.bullets do
		local age = Server.time - b.at
		local bx, bz = b.x + b.vx * age, b.z + b.vz * age
		local rx, rz = pos.X - bx, pos.Z - bz
		local sp = math.sqrt(b.vx ^ 2 + b.vz ^ 2) + 0.01
		local along = (rx * b.vx + rz * b.vz) / sp
		if along > 0 and along < 16 then
			local across = (rx * -b.vz + rz * b.vx) / sp
			if math.abs(across) < b.r + 2.6 then
				local w = (if across >= 0 then 1 else -1) * 1.8
				mx += -b.vz / sp * w; mz += b.vx / sp * w
				danger = danger or along < 4 and math.abs(across) < b.r + 1
			end
		end
	end
	local len = math.sqrt(mx * mx + mz * mz)
	if len > 1 then mx, mz = mx / len, mz / len end
	lastX, lastZ = (lastX or 0) + (mx - (lastX or 0)) * 0.22, (lastZ or 0) + (mz - (lastZ or 0)) * 0.22
	character:FindFirstChild("Humanoid").MoveDirection = Vector3.new(lastX, 0, lastZ)
	if (danger or clock - dashed > 2.6) and clock - dashed > 0.9 and len > 0.5 then
		dashed = clock
		press("Space")
	end
	-- take corners without getting stuck on cover
	local sx, sz = lastX, lastZ
	if Game.Geo.cast(pos.X, pos.Z, pos.X + lastX * 5, pos.Z + lastZ * 5, Game.boxes, 1.4, half) then
		sx, sz = Server:steer({ x = pos.X, z = pos.Z, radius = 1.4 }, best.x, best.z)
	end
	return sx, sz
end
'''


def sub(s, a, b, n=1):
    assert a in s, a[:60]
    return s.replace(a, b, n)


def film(name, out):
    s = open(ROOT + "/tests/integration.luau").read()
    s = sub(s, "local VIEW = Vector2.new(1440, 810)", f'local PLAN = {{ {SCENES[name]} }} :: any\nlocal OUT = "{out}/{name}"\nlocal FILM, HEARD, filmFrom, filmed, rolling, keep, direct, lastTarget, lastX, lastZ\nlocal VIEW = Vector2.new(1920, 1080)')
    s = sub(s, 'source = if process.env.HUNT then source else', 'source = if true then source else')
    s = sub(s, '	source = source:gsub("Players%.LocalPlayer([^%w:])", "ME%1")', '''	if file:find("client/Hud") then
		source = source:gsub('\\n[^\\n]*l:sprite%("cross"[^\\n]*', "")
	end
	source = source:gsub("Players%.LocalPlayer([^%w:])", "ME%1")''')
    s = sub(s, "	played[key] = (played[key] or 0) + 1\n", "	played[key] = (played[key] or 0) + 1\n	if HEARD and not s.Looped then\n		table.insert(HEARD, `{clock - (filmFrom or clock + 99)} {s.SoundId:match(\"%d+$\")} {s.PlaybackRegion.Min} {s.PlaybackRegion.Max} {s.Volume} {s.PlaybackSpeed}`)\n	end\n")
    s = sub(s, '	fs.writeFile(`{SHOTS}/{name}.txt`, table.concat(out, "\\n"))', '	if name == "*" then\n		table.insert(FILM, table.concat(out, "\\n"))\n	end')
    s = sub(s, "local mouse = Vector2.new(640, 300)", "local mouse = Vector2.new(960, 500)")
    s = sub(s, 'local frames, lastClick, runs, seen,', HELP + '\nlocal frames, lastClick, runs, seen,') if False else s
    at = s.index("while (runs < RUNS or learned < #LEARN)")
    # HELP uses names that exist by then
    s = s[:at] + HELP + s[at:]
    s = sub(s, "	local core = CORES[runs + 1] or CORES[1]\n", "	local core = CORES[runs + 1] or CORES[1]\n" + BLOCK)
    path = f"{ROOT}/tests/film_{name}.luau"
    open(path, "w").write(s)
    core, chapter = SCENES[name].split('"')[1], SCENES[name].split("chapter=")[1].split(",")[0]
    try:
        r = subprocess.run([os.environ.get("LUNE", "lune"), "run", path, core, chapter], capture_output=True, text=True, cwd=ROOT, timeout=280, env=dict(os.environ, SHOTS=out + "/s"))
    finally: os.remove(path)
    ok = os.path.exists(f"{out}/{name}.txt")
    print(name, "ok" if ok else "FAILED " + (r.stdout + r.stderr)[-900:], flush=True)


if __name__ == "__main__":
    out = os.path.abspath(sys.argv[1]); os.makedirs(out + "/s", exist_ok=True)
    with ThreadPoolExecutor(2) as pool: list(pool.map(lambda n: film(n, out), sys.argv[2:] or SCENES))
