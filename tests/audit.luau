-- Measures what every character, item, part, secondary and ability is worth against standing targets.
--   lune run tests/audit.luau [chapter] [floor] [core] [pairs: every core part with every maxed item]
-- boss: damage per second to one big target. crowd: to 9 normal enemies that come back when killed (overkill does not count).
-- close: the same crowd up in your face. heal: health per second from the crowd. Percentages are against the bare character.
local Sim = require("../src/server/Sim") :: any
local defs = {
	Tuning = require("../src/shared/Tuning"), Cores = require("../src/shared/Cores"), Secondaries = require("../src/shared/Secondaries"),
	Items = require("../src/shared/Items"), Enemies = require("../src/shared/Enemies"), Run = require("../src/shared/Run"),
	Rooms = require("../src/shared/Rooms"), Parts = require("../src/shared/Parts"), Progress = (require("../src/shared/Progress") :: any).use(require("../src/shared/Parts"), require("../src/shared/Skins"), { Enemies = require("../src/shared/Enemies"), Items = require("../src/shared/Items"), Secondaries = require("../src/shared/Secondaries"), Cores = require("../src/shared/Cores") }),
	Zones = require("../src/shared/Zones"), Skins = require("../src/shared/Skins"), Geo = require("../src/shared/Geo"),
}
local T, Geo = defs.Tuning, defs.Geo
local args = require("@lune/process").args
local CHAPTER, FLOOR, ONLY = tonumber(args[1]) or 1, tonumber(args[2]) or 1, args[3]
local DT, SECONDS = 1 / 60, 40
local SPOTS = { { 0, 0 }, { 5, 3 }, { 5, -3 }, { -4, 5 }, { -4, -5 }, { 0, 8 }, { 0, -8 }, { 9, 6 }, { 9, -6 } }

-- o: items, unique, parts (id -> rarity), secondary, idle (no shooting), quiet (no ability)
local function run(core: string, o: any, where: string): (number, number, number)
	local sim = Sim.new(defs, 11, function() end)
	local p = sim:addPlayer(1, "a")
	local wear, xp = { core = o.unique }, {}
	xp[core] = 1e5
	local own = table.clone(o.parts or {})
	for id in own do
		wear[defs.Parts.get(id).slot] = id
	end
	if o.unique then
		own[o.unique] = 3
	end
	sim:setProgress(1, { best = 99, xp = xp, parts = own, loadout = { [core] = wear } })
	sim:selectCore(1, core)
	for _ = 1, 40 do
		sim:step(1 / 30)
	end
	sim.boxes, sim.spawned, sim.phase, sim.pendingSpawns, sim.chapter, sim.floor = {}, true, "combat", 1, CHAPTER, FLOOR
	sim.room.vents, sim.barrels, sim.room.mod = {}, {}, nil
	for id, level in o.items or {} do
		table.insert(p.items, { id = id, level = level })
	end
	p.over.Power = o.power or 0
	sim:recompute(p)
	p.secondary, p.ammo, p.damageDone = o.secondary, p.stats.mag or 0, 0
	local healed = 0
	sim.heal = function(_, _, n)
		healed += n
	end
	local far = if where == "close" then 9 elseif core == "Fire" then 13 else 21
	local slots, due = {}, {}
	local function put(i: number)
		local at = if where == "boss" then { 0, 0 } else SPOTS[i]
		local e = sim:spawn("Charger", false, far + at[1], at[2])
		e.hp = if where == "boss" then 1e9 else 55 * sim:chapterHp() * (1 + defs.Run.HpPerFloor * (FLOOR - 1))
		e.maxHp, e.nextAttack, e.scrap, e.boss = e.hp, math.huge, 0, where == "boss"
		if where == "boss" then
			e.radius = 5
		end
		e.def = setmetatable({ speed = 0, ai = "charge" }, { __index = e.def })
		e.home = { e.x, e.z }
		slots[i] = e
	end
	for i = 1, if where == "boss" then 1 else #SPOTS do
		put(i)
	end
	local shots, nextShot, id, cooling = {}, 0, 0, false
	for _ = 1, SECONDS / DT do
		p.x, p.z, p.hp, p.safeUntil = 0, 0, p.maxHp * (if core == "Blood" then 0.6 else 1), math.huge
		sim:step(DT)
		sim.phase = "combat"
		local best, bestD = nil, math.huge
		for i, e in slots do
			if e.dead then
				due[i] = due[i] or sim.time + 0.7
				if sim.time >= due[i] then
					due[i] = nil
					put(i)
				end
			else
				e.x, e.z = e.home[1], e.home[2]
				local d = math.sqrt(e.x ^ 2 + e.z ^ 2)
				if d < bestD then
					best, bestD = e, d
				end
			end
		end
		if p.reloadAt and not p.reloadTried and sim.time - p.reloadAt > p.stats.reload * 0.57 then
			sim:reload(1)
		end
		if not best then
			continue
		end
		if not o.quiet then
			sim:ability(1)
		end
		if p.secondary then
			sim:useSecondary(1, best.x, best.z)
		end
		if p.dashes >= 1 then
			sim:dash(1, best.x, best.z)
		end
		local s = p.stats
		if s.heat then
			cooling = p.unique ~= "Meltdown" and sim.time > p.lockUntil and (p.heat > 100 - s.heat * 2 or cooling and p.heat > 0)
		end
		if not o.idle and sim.time >= nextShot and not cooling and not p.reloadAt and sim.time >= p.overheatUntil then
			nextShot = math.max(sim.time - DT, nextShot) + 1 / sim:fireRate(p)
			id += 1
			local aim = math.atan2(best.z, best.x)
			sim:fire(1, id, aim, 0, 0)
			if s.heat and p.heat >= 100 then
				sim:reportOverheat(1)
			end
			for pellet = 1, if p.shots[id] then s.pellets else 0 do
				table.insert(shots, { id = id, pellet = pellet, a = Geo.pelletAngle(aim, pellet, s.pellets, s.spread, s.jitter, id), at = sim.time, s = s, d = 0, hit = {}, left = s.pierce + 1 })
			end
		end
		for k = #shots, 1, -1 do
			local b = shots[k]
			local d2 = math.min(b.s.range, (sim.time - b.at) * b.s.speed)
			for _, e in slots do
				if not e.dead and b.left > 0 and not b.hit[e.id] and Geo.distToSeg(e.x, e.z, math.cos(b.a) * b.d, math.sin(b.a) * b.d, math.cos(b.a) * d2, math.sin(b.a) * d2) < e.radius + 0.4 then
					b.hit[e.id] = true
					b.left -= 1
					sim:claimHit(1, b.id, b.pellet, e.id)
				end
			end
			b.d = d2
			if d2 >= b.s.range or b.left <= 0 then
				table.remove(shots, k)
			end
		end
	end
	return p.damageDone / SECONDS, p.kills / SECONDS, healed / SECONDS
end

local base: any
local function row(core: string, label: string, o: any)
	local boss = run(core, o, "boss")
	local crowd, _, heal = run(core, o, "crowd")
	local close = run(core, o, "close")
	base = base or { boss, crowd, close }
	print(string.format("  %-26s boss %5d %+4d%%   crowd %5d %+4d%%   close %5d %+4d%%   heal %4.1f", label, boss, (boss / base[1] - 1) * 100, crowd, (crowd / base[2] - 1) * 100, close, (close / base[3] - 1) * 100, heal))
end

for _, core in defs.Cores.Order do
	if ONLY and ONLY ~= core then
		continue
	end
	base = nil
	if args[4] == "pairs" then
		-- Multiplies out worse than its halves: a core part with a maxed item, against what the two are worth apart.
		for _, unique in defs.Parts.Cores[core] do
			for _, where in { "boss", "crowd" } do
				local bare, alone, out = run(core, {}, where), run(core, { unique = unique }, where), {}
				for _, id in defs.Items.Order do
					local items = { [id] = 3 }
					table.insert(out, string.format("%s %d (x%.2f)", id, run(core, { unique = unique, items = items }, where), run(core, { unique = unique, items = items }, where) / alone / (run(core, { items = items }, where) / bare)))
				end
				print(`{core} {unique} {where} {math.round(alone)}: {table.concat(out, ", ")}`)
			end
		end
		continue
	end
	print(`{core}, chapter {CHAPTER} floor {FLOOR}`)
	row(core, "bare", {})
	row(core, "no ability", { quiet = true })
	for _, id in defs.Parts.Cores[core] do
		row(core, id, { unique = id })
	end
	for _, id in defs.Secondaries.Order do
		row(core, id, { secondary = id })
	end
	for _, id in defs.Items.Order do
		for _, level in { 1, 3 } do
			row(core, `{id} {level}`, { items = { [id] = level }, secondary = if id == "Spinner" then "Blast" else nil })
		end
	end
	for _, id in defs.Parts.Order do
		if defs.Parts[id].slot ~= "grip" or id == "Coil" then
			row(core, `{id} common / legendary`, { parts = { [id] = 1 } })
			row(core, "", { parts = { [id] = 4 } })
		end
	end
end
