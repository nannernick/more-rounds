-- Plays full runs with bots, no Studio needed:  lune run tests/run.luau [runs]
local Sim = require("../src/server/Sim") :: any
local defs = {
	Tuning = require("../src/shared/Tuning"), Cores = require("../src/shared/Cores"), Secondaries = require("../src/shared/Secondaries"),
	Items = require("../src/shared/Items"), Enemies = require("../src/shared/Enemies"), Run = require("../src/shared/Run"),
	Rooms = require("../src/shared/Rooms"), Parts = require("../src/shared/Parts"), Progress = (require("../src/shared/Progress") :: any).use(require("../src/shared/Parts"), require("../src/shared/Skins"), { Enemies = require("../src/shared/Enemies"), Items = require("../src/shared/Items"), Secondaries = require("../src/shared/Secondaries"), Cores = require("../src/shared/Cores") }),
	Zones = require("../src/shared/Zones"), Skins = require("../src/shared/Skins"), Geo = require("../src/shared/Geo"),
}
-- Everybody has been found already, unless a test says otherwise.
local meetAll = Sim.addPlayer
function Sim:addPlayer(...)
	local p = meetAll(self, ...)
	p.progress.cores = { Steel = true, Blood = true, Samurai = true }
	return p
end
local T, Geo = defs.Tuning, defs.Geo
local process = require("@lune/process")
local RUNS = tonumber(process.args[1]) or 30
local DT = 1 / 30

local everyLayout = table.clone(defs.Rooms.Layouts)
for _, layout in defs.Rooms.Boss do
	table.insert(everyLayout, layout)
end
for i, layout in everyLayout do
	for _, b in layout do
		for _, spot in { { x = 0, z = 24 }, { x = 0, z = -24 }, { x = 44, z = 0 }, { x = -44, z = 0 } } do
			assert(math.abs(spot.x - b[1]) > b[3] / 2 + 3 or math.abs(spot.z - b[2]) > b[4] / 2 + 3, `layout {i} blocks a door`)
		end
		for axis = 1, 2 do
			assert((b[axis] - b[axis + 2] / 2) % 4 == 0 and b[axis + 2] % 4 == 0, `layout {i} is off the tile grid`)
		end
	end
end

local STEP = { N = { 0, -1 }, S = { 0, 1 }, E = { 1, 0 }, W = { -1, 0 } }
-- Direction toward the closest unvisited room, leaving the boss for last.
local function route(sim: any): string?
	for _, allowBoss in { false, true } do
		local start = sim.room
		local queue, from = { start }, { [start] = "" } :: any
		while #queue > 0 do
			local room = table.remove(queue, 1)
			if not room.seen and (allowBoss or room.kind ~= "boss") then
				return from[room]
			end
			if room.seen then
				for _, dir in { "N", "S", "E", "W" } do
					local n = sim:neighbor(room, dir)
					if n and not from[n] then
						from[n] = if from[room] == "" then dir else from[room]
						table.insert(queue, n)
					end
				end
			end
		end
	end
	return nil
end

local dropped: { [number]: number } = {} -- scrap per floor, summed over all runs of one report
local seenPiles: { [any]: boolean } = {}

-- o: chapter, nightmare, parts (rarity of a full set of gear; leave out for a brand new player)
local EVERYBODY = { Steel = true, Blood = true, Samurai = true }
local found = {} :: any -- what bots that look for new characters got out of it
local function play(cores: { string }, seed: number, skill: number, o: any)
	local parts, chapter = o.parts, o.chapter or 1
	local counts: { [string]: number } = {}
	local results: any = nil
	local sim: any
	sim = Sim.new(defs, seed, function(name, data)
		if name == "scrap" and not seenPiles[data] then
			seenPiles[data] = true
			dropped[math.min(sim.floor, 6)] = (dropped[math.min(sim.floor, 6)] or 0) + data.amount
		end
		counts[name] = (counts[name] or 0) + 1
		if name == "guest" and data.state == "duel" then
			sim.duelAt = sim.time
		elseif name == "unlocked" then
			table.insert(found, `{sim.floor}{if sim.duelAt then ` (duel {math.round(sim.time - sim.duelAt)}s)` else ""}`)
			sim.duelAt, counts._met = nil, 1
		end
		if name == "results" then
			if o.hunt and not counts._met then
				table.insert(found, if sim.duelAt then "lost the duel" else "-")
			end
			results = data
		end
	end)
	local bots = {}
	for i, core in cores do
		local p = sim:addPlayer(i, "bot" .. i)
		p.lag = 0.08
		sim:setProgress(i, { best = 99, cores = if o.hunt then {} else EVERYBODY })
		if parts then
			-- Slots open slowly: a barrel first, the core part next, the rest much later.
			local coreId = defs.Parts.Cores[core][seed % 3 + 1]
			local owned = { Heavy = parts, Extended = parts, Stock = parts, [coreId] = parts }
			local level = ({ 3, 6, 10, 15 })[parts]
			local xp = 0
			for l = 0, level - 1 do
				xp += defs.Progress.need(l)
			end
			sim:setProgress(i, { best = 99, cores = if o.hunt then {} else EVERYBODY, xp = { [core] = xp }, parts = owned, loadout = { [core] = { core = coreId, barrel = "Heavy", mag = "Extended", grip = "Stock" } } })
		end
		table.insert(bots, { p = p, core = core, shots = {}, nextShot = 0, shotId = 0, dashAt = 0, vx = 0, vz = 0 })
	end
	for i, core in cores do
		sim:selectCore(i, core, chapter, o.nightmare)
	end
	local maxEnemies, stageTimes, steps, stageStart = 0, {}, 0, 0
	local lastStage = 0
	while not results and steps < 30 * 60 * 60 do
		steps += 1
		sim:step(DT)
		maxEnemies = math.max(maxEnemies, sim.enemyCount)
		assert(sim.enemyCount >= 0 and sim.pendingSpawns >= 0, "bad enemy count")
		local n = 0
		for _, e in sim.enemies do
			n += 1
			assert(e.x == e.x and math.abs(e.x) <= T.Half.x and math.abs(e.z) <= T.Half.z, "enemy out of bounds")
		end
		assert(n == sim.enemyCount, "enemy count drifted")
		if sim.floor ~= lastStage then
			if lastStage > 0 then
				stageTimes[lastStage] = sim.runTime - stageStart
			end
			lastStage, stageStart = sim.floor, sim.runTime
		end
		for i, bot in bots do
			local p = bot.p
			if p.down or not sim.room then
				continue
			end
			local gx, gz = 0, 0
			if p.reloadAt and not p.reloadTried and sim.time - p.reloadAt > p.stats.reload * 0.58 and sim:rand() < skill then
				sim:reload(i)
			end
			if p.choices[1] then
				local c = p.choices[1]
				local pick = sim:randInt(1, #c.options)
				-- People level what they have more often than not.
				for k, id in c.options do
					if sim:has(p, id) > 0 and sim:rand() < 0.6 then
						pick = k
					end
				end
				sim:pickItem(i, pick, sim:randInt(1, 5))
			end
			if sim.phase == "combat" then
				local best, bestD = nil, math.huge
				for _, e in sim.enemies do
					local d = math.sqrt((e.x - p.x) ^ 2 + (e.z - p.z) ^ 2)
					if d < bestD then
						best, bestD = e, d
					end
					local melee = p.stats.melee or sim.time < p.glovesUntil
					local safe = if melee then (if e.boss then 9 else 5) elseif e.boss then 20 else (if bot.core == "Fire" then 9 else 15)
					if d > 0.01 and d < safe and sim.phaseTime % 14 < 11 then -- stop kiting now and then so bots cannot circle a pillar forever
						gx += (p.x - e.x) / d * (safe - d)
						gz += (p.z - e.z) / d * (safe - d)
					end
				end
				local danger = false
				for _, s in sim.strikes do
					local d = math.sqrt((s.x - p.x) ^ 2 + (s.z - p.z) ^ 2)
					if d < s.r + 2 and sim:rand() < skill then
						gx += (p.x - s.x + 0.1) * 30
						gz += (p.z - s.z) * 30
						danger = danger or s.at - sim.time < 0.25
					end
				end
				for _, b in sim.bullets do
					local a = sim.time - b.at
					local bx, bz = b.x + b.vx * a, b.z + b.vz * a
					if math.abs(bx - p.x) < 10 and math.abs(bz - p.z) < 10 and sim:rand() < skill then
						local side = (p.x - bx) * -b.vz + (p.z - bz) * b.vx >= 0 and 1 or -1
						gx += -b.vz * side
						gz += b.vx * side
					end
				end
				if best then
					local melee = p.stats.melee or sim.time < p.glovesUntil
					local want = if melee then best.radius + 6 elseif bot.core == "Fire" then 13 else 26
					if bestD > want or sim.phaseTime > 40 and Geo.cast(p.x, p.z, best.x, best.z, sim.boxes, 0.6, T.Half) then -- people do not wait behind cover forever
						local dx, dz = sim:steer({ x = p.x, z = p.z, radius = 1.4 }, best.x, best.z)
						local keen = if sim.phaseTime > 40 then 30 else 6
						gx += dx * keen
						gz += dz * keen
					end
					gx -= p.x * 0.12
					gz -= p.z * 0.12
					local s = p.stats
					if bestD < (if melee then best.radius + 8 else s.range) and sim.time >= bot.nextShot and not Geo.cast(p.x, p.z, best.x, best.z, sim.boxes, 0.2, T.Half) then
						bot.nextShot = sim.time + (if melee then 1 / sim:fireRate(p) else s.interval)
						bot.shotId += 1
						local aim = math.atan2(best.z - p.z, best.x - p.x) + (sim:rand() - 0.5) * 0.12
						-- Mirror the client: stop at an empty magazine or a full heat gauge.
						local ready = if melee then true elseif s.heat then sim.time >= p.overheatUntil and p.heat < 99 else not p.reloadAt and p.ammo > 0
						if not ready then
							continue
						end
						sim:fire(i, bot.shotId, aim, p.x, p.z)
						if melee then
							continue
						end
						if s.heat and p.heat >= 99 then
							sim:reportOverheat(i)
						end
						for pellet = 1, s.pellets do
							table.insert(bot.shots, { id = bot.shotId, pellet = pellet, x = p.x, z = p.z, a = Geo.pelletAngle(aim, pellet, s.pellets, s.spread, s.jitter, bot.shotId), at = sim.time, s = s, d = 0, hit = {}, left = s.pierce + 1 })
						end
					end
					if bestD < 14 or sim.boss or sim.enemyCount > 5 and bot.core == "Steel" then
						if sim:ability(i, best.x - p.x, best.z - p.z) then
							local d = math.min(30, bestD + 4)
							p.x, p.z = Geo.resolve(p.x + (best.x - p.x) / bestD * d, p.z + (best.z - p.z) / bestD * d, 1.4, sim.boxes, T.Half)
						end
					end
					if p.secondary and bestD < 18 then
						sim:useSecondary(i, best.x, best.z)
					end
					if danger and p.dashes >= 1 and sim.time > bot.dashAt then
						bot.dashAt = sim.time + 0.4
						local l = math.sqrt(gx * gx + gz * gz) + 0.01
						if sim:dash(i, gx, gz) then
							p.x, p.z = Geo.resolve(p.x + gx / l * 17, p.z + gz / l * 17, 1.4, sim.boxes, T.Half)
						end
					end
				end
			else
				local goal: any = nil
				if sim.room.kind == "item" and not p.looted then
					goal = { x = 0, z = 0 }
					sim:interact(i)
				elseif sim.room.kind == "shop" then
					for item = 1, 4 do
						sim:buy(i, item)
					end
				end
				local g = sim.room.guest
				if o.hunt and p.secondary == "Battery" and sim.room.kind ~= "start" then
					sim:warp(i, 0, 0)
				elseif o.hunt and g and g.state == "waiting" and (g.id == "Blood" or p.secondary == "Battery") then
					goal = g
					sim:interact(i)
				end
				for _, pk in if o.hunt and not goal then sim.pickups else {} do
					if pk.kind == "Battery" then
						goal = pk
						if (pk.x - p.x) ^ 2 + (pk.z - p.z) ^ 2 < 9 then
							sim:interact(i)
						end
					end
				end
				if not p.secondary then
					for _, pk in sim.pickups do
						goal = pk
						sim:interact(i)
					end
				end
				for _, pile in sim.room.scrap do
					goal = goal or pile
				end
				if not goal then
					local dir = route(sim)
					if dir then
						local d = STEP[dir]
						goal = { x = d[1] * (T.Half.x - 1.5), z = d[2] * (T.Half.z - 1.5) }
					else
						goal = T.Exit
					end
				end
				local dx, dz = sim:steer({ x = p.x, z = p.z, radius = 1.4 }, goal.x, goal.z)
				gx, gz = dx, dz
			end
			for k = #bot.shots, 1, -1 do
				local b = bot.shots[k]
				local d2 = math.min(b.s.range, (sim.time - b.at) * b.s.speed)
				local x1, z1 = b.x + math.cos(b.a) * b.d, b.z + math.sin(b.a) * b.d
				local x2, z2 = b.x + math.cos(b.a) * d2, b.z + math.sin(b.a) * d2
				local dead = d2 >= b.s.range or Geo.cast(x1, z1, x2, z2, sim.boxes, 0, T.Half) ~= nil
				for _, e in sim.enemies do
					if b.left > 0 and not b.hit[e.id] and Geo.distToSeg(e.x, e.z, x1, z1, x2, z2) < e.radius + 0.4 then
						b.hit[e.id] = true
						b.left -= 1
						sim:claimHit(i, b.id, b.pellet, e.id)
					end
				end
				b.d = d2
				if dead or b.left <= 0 then
					table.remove(bot.shots, k)
				end
			end
			local l = math.sqrt(gx * gx + gz * gz)
			if l > 0.3 then
				p.x, p.z = Geo.resolve(p.x + gx / l * sim:walkSpeed(p) * DT, p.z + gz / l * sim:walkSpeed(p) * DT, 1.4, sim.boxes, T.Half)
			end
		end
	end
	if not results then
		for _, e in sim.enemies do
			print(e.kind, e.x, e.z, e.state, e.nextAttack - sim.time)
		end
	end
	assert(results, `run stuck: phase {sim.phase} floor {sim.floor} enemies {sim.enemyCount} pending {sim.pendingSpawns} room {sim.room.kind} layout {sim.room.layout} at {bots[1].p.x},{bots[1].p.z} choices {#bots[1].p.choices}`)
	stageTimes[lastStage] = sim.runTime - stageStart
	-- The restart path must work too.
	for _ = 1, 60 do
		sim:step(DT)
	end
	sim.phaseTime = 5
	sim:restart(1)
	assert(sim.phase == "lobby" and sim.players[1].core == nil, "restart failed")
	return results, stageTimes, maxEnemies, counts, sim
end

local function report(label: string, cores: { string }, skill: number, options: any?)
	local o = options or {}
	local wins, floors, winTime, maxE, maxFloor = 0, 0, 0, 0, 0
	local st, sc = {}, {}
	table.clear(dropped)
	table.clear(seenPiles)
	for seed = 1, RUNS do
		local r, stages, m, _, sim = play(cores, seed * 977, skill, o)
		floors += r.floor
		maxFloor = math.max(maxFloor, r.floor)
		maxE = math.max(maxE, m)
		if r.win then
			wins += 1
			winTime += r.time
		end
		for k, v in stages do
			st[k] = (st[k] or 0) + v
			sc[k] = (sc[k] or 0) + 1
		end
	end
	local times, scrap = {}, {}
	for k = 1, defs.Run.Stages do
		table.insert(times, sc[k] and `{math.round(st[k] / sc[k])}` or "-")
		table.insert(scrap, sc[k] and `{math.round((dropped[k] or 0) / sc[k])}` or "-")
	end
	if o.hunt then
		print(`{label}: found on floor {table.concat(found, " ")}`)
		table.clear(found)
		return
	end
	print(`{label}: won {wins}/{RUNS}, avg floor {string.format("%.1f", floors / RUNS)}, best {maxFloor}, winning time {wins > 0 and math.round(winTime / wins) or 0}s, max enemies {maxE}, floor secs {table.concat(times, " ")}, scrap per floor {table.concat(scrap, " ")}`)
end

-- What a player usually wears by the time they start this chapter.
local function gear(chapter: number): number?
	return if chapter == 1 then nil elseif chapter < 4 then 1 elseif chapter < 7 then 2 else 3
end

if process.args[2] == "hunt" then
	for chapter, core in { "Fire", "Fire", "Frost" } do
		for _, skill in { 0.35, 0.9 } do
			report(`{core} in chapter {chapter}, bot skill {skill}`, { core }, skill, { chapter = chapter, parts = gear(chapter), hunt = true })
		end
	end
	return
end
local only = process.args[2] -- lune run tests/run.luau 12 zones | cores | 7 (every character in that chapter)
local at = tonumber(only)
if at then
	for _, core in defs.Cores.Order do
		report(`{core}, chapter {at}, bot skill 0.9`, { core }, 0.9, { chapter = at, parts = gear(at) })
	end
end
if only ~= "zones" and not at then
	for _, skill in { 0.35, 0.9 } do
		for _, core in defs.Cores.Order do
			report(`{core} solo, bot skill {skill}`, { core }, skill)
		end
	end
	report("4-player, bot skill 0.6", { "Fire", "Frost", "Storm", "Steel" }, 0.6)
	report("4-player with Blood, bot skill 0.6", { "Blood", "Frost", "Storm", "Blood" }, 0.6)
end
if only ~= "cores" and not at then
	-- every zone, geared the way a player who got there would be
	for chapter, core in { "Samurai", "Fire", "Frost", "Storm", "Blood", "Samurai", "Steel", "Blood" } do
		report(`{core}, chapter {chapter} {defs.Zones[chapter].short}, bot skill 0.9`, { core }, 0.9, { chapter = chapter, parts = gear(chapter) })
	end
	report("Steel, chapter 9, legendary parts, bot skill 0.9", { "Steel" }, 0.9, { chapter = 9, parts = 4 })
	report("Fire, nightmare 1, epic parts, bot skill 0.9", { "Fire" }, 0.9, { nightmare = true, parts = 3 })
	report("Steel, nightmare 3, legendary parts, bot skill 0.9", { "Steel" }, 0.9, { chapter = 3, nightmare = true, parts = 4 })
end
print("all runs finished cleanly")
