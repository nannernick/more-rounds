-- The whole game's rules, with no Roblox APIs, so runs can be simulated in tests/.
-- Main.server.luau feeds it player positions and requests, and forwards its events to clients.
local Sim = {}
Sim.__index = Sim

require("./Players")(Sim)
require("./Combat")(Sim)
require("./Enemies")(Sim)
require("./Training")(Sim)
require("./Guests")(Sim)

local DIRS = {
	N = { 0, -1, "S" }, S = { 0, 1, "N" }, E = { 1, 0, "W" }, W = { -1, 0, "E" },
}
local DIR_ORDER = { "N", "S", "E", "W" }

-- defs: { Tuning, Cores, Secondaries, Items, Enemies, Run, Rooms, Geo, Parts, Progress, Zones, Skins }
-- emit(name, data, playerKey?) sends to everyone when playerKey is nil.
function Sim.new(defs: any, seed: number, emit: (string, any, any) -> ()): any
	return setmetatable({
		defs = defs, T = defs.Tuning, Geo = defs.Geo, emit = emit,
		rngState = seed % 2147483647 + 1,
		time = 0, nextId = 1,
		phase = "lobby", phaseTime = 0,
		chapter = 1, nightmare = false, -- set by whoever puts in the first coin
		floor = 0, -- floor of the chapter, 1 to Run.Stages
		 rooms = {}, room = nil, boxes = {}, cleared = 0, roomCount = 0,
		players = {}, enemies = {}, enemyCount = 0,
		bullets = {}, strikes = {}, pickups = {}, barrels = {}, turrets = {}, walls = {}, mines = {}, timers = {}, pendingSpawns = 0, stopUntil = 0,
		damageLog = {}, bulletLog = {}, layoutBag = {}, bossBag = {}, modBag = {}, mixBag = {}, reserve = {}, spots = {},
		runTime = 0,
		quitters = {}, -- who left during which room's fight
	}, Sim) :: any
end

function Sim:rand(): number
	self.rngState = self.rngState * 48271 % 2147483647
	return self.rngState / 2147483647
end

function Sim:randInt(a: number, b: number): number
	return a + math.floor(self:rand() * (b - a + 1))
end

-- Take a random entry; refills from `source` when empty so nothing repeats too soon.
function Sim:draw(bag: { any }, source: { any }): any
	if #bag == 0 then
		for _, v in source do
			table.insert(bag, v)
		end
	end
	return table.remove(bag, self:randInt(1, #bag))
end

function Sim:id(): number
	-- Enemy ids travel as 16-bit numbers in snapshots.
	self.nextId = self.nextId % 65000 + 1
	return self.nextId
end

function Sim:after(delay: number, fn: () -> ())
	table.insert(self.timers, { at = self.time + delay, fn = fn, foe = self.foe })
end

function Sim:playerCount(): number
	local n = 0
	for _, p in self.players do
		if p.core then
			n += 1
		end
	end
	return n
end

---------------------------------------------------------------- floor layout

local function key(x: number, y: number): string
	return `{x},{y}`
end

function Sim:neighbor(room: any, dir: string): any
	local d = DIRS[dir]
	return self.rooms[key(room.x + d[1], room.y + d[2])]
end

-- Grows a map one room at a time. New rooms touch one existing room (one per floor may touch two), which
-- leaves dead ends for the boss (farthest), item room and shop.
function Sim:buildFloor()
	local run = self.defs.Run
	local want = math.min(run.RoomsMax, math.floor(run.RoomsBase + run.RoomsPerFloor * (self.floor - 1)))
	while true do
		self.rooms = {}
		local list = {}
		local function add(x: number, y: number, dist: number)
			local r = { x = x, y = y, dist = dist, kind = "combat", cleared = false, seen = false, links = 0, scrap = {}, pickups = {}, barrels = {}, vents = {} }
			self.rooms[key(x, y)] = r
			table.insert(list, r)
			return r
		end
		local looped = false
		add(0, 0, 0)
		for _ = 1, 400 do
			if #list >= want then
				break
			end
			local from = list[self:randInt(1, #list)]
			local d = DIRS[DIR_ORDER[self:randInt(1, 4)]]
			local x, y = from.x + d[1], from.y + d[2]
			if not self.rooms[key(x, y)] and math.abs(x) <= 4 and math.abs(y) <= 3 then
				local touching = 0
				for _, o in DIRS do
					if self.rooms[key(x + o[1], y + o[2])] then
						touching += 1
					end
				end
				-- One room per floor may close a loop, so there is not always a dead end to walk back from.
				if touching == 1 or touching == 2 and not looped and #list >= 4 then
					looped = looped or touching == 2
					add(x, y, 0)
				end
			end
		end
		-- Doors and distance from the start.
		local queue, reached = { list[1] }, { [list[1]] = true }
		for _, r in queue do
			for _, dir in DIR_ORDER do
				local n = self:neighbor(r, dir)
				if n then
					r.links += 1
					if not reached[n] then
						reached[n], n.dist = true, r.dist + 1
						table.insert(queue, n)
					end
				end
			end
		end
		local ends = {}
		for i = 2, #list do
			if list[i].links == 1 then
				table.insert(ends, list[i])
			end
		end
		table.sort(ends, function(a, b)
			return if a.dist ~= b.dist then a.dist > b.dist elseif a.x ~= b.x then a.x < b.x else a.y < b.y
		end)
		if #list == want and #ends >= 3 and ends[1].dist >= 3 then
			ends[1].kind = "boss"
			table.remove(ends, 1)
			table.remove(ends, self:randInt(1, #ends)).kind = "item"
			table.remove(ends, self:randInt(1, #ends)).kind = "shop"
			list[1].kind = "start"
			local fights = {}
			for _, r in list do
				if r.kind == "combat" and r.dist > 0 then
					table.insert(fights, r)
				end
			end
			if self.floor > 1 or self.chapter > 1 then
				fights[self:randInt(1, #fights)].mod = self:draw(self.modBag, self.defs.Rooms.Mods.Order)
			end
			for _, r in list do
				r.layout = 0
				if r.kind == "combat" then
					r.layout = self:draw(self.layoutBag, self:layoutIds()) + 100 * self:randInt(0, 3)
					self:furnish(r)
				elseif r.kind == "boss" then
					r.layout = self:randInt(1, #self.defs.Rooms.Boss)
				end
			end
			self.roomCount = #list
			return
		end
	end
end

-- Scatters barrels and vents, away from cover, doors and each other.
function Sim:furnish(r: any)
	local rooms, half = self.defs.Rooms, self.T.Half
	local boxes, taken = rooms.boxes(r.kind, r.layout), {}
	local mod = r.mod and rooms.Mods[r.mod]
	local function place(list: { any }, rule: any, apart: number, sure: number?)
		if not sure and self:rand() > rule.chance + 0.05 * (self.floor - 1) then
			return
		end
		for _ = 1, sure or self:randInt(rule.min, rule.max) do
			for _ = 1, 12 do
				local x, z = (self:rand() * 2 - 1) * (half.x - 7), (self:rand() * 2 - 1) * (half.z - 6)
				local cx, cz = self.Geo.resolve(x, z, rule.radius + 1.5, boxes, half)
				local ok = cx == x and cz == z and math.abs(x) + math.abs(z) > 8
				for _, d in DIRS do
					ok = ok and (x - d[1] * half.x) ^ 2 + (z - d[2] * half.z) ^ 2 > 14 ^ 2
				end
				for _, o in taken do
					ok = ok and (x - o.x) ^ 2 + (z - o.z) ^ 2 > apart ^ 2
				end
				if ok then
					local thing = { id = self:id(), x = math.floor(x * 4) / 4, z = math.floor(z * 4) / 4 }
					table.insert(taken, thing)
					list[thing.id] = thing
					break
				end
			end
		end
	end
	place(r.barrels, rooms.Barrels, 9, mod and mod.barrels)
	-- Nobody meets a vent in the very first room.
	if self.floor > 1 or self.chapter > 1 or r.dist > 1 then
		place(r.vents, rooms.Vents, 12)
	end
end

function Sim:layoutIds(): { number }
	local ids = {}
	for i = 1, #self.defs.Rooms.Layouts do
		ids[i] = i
	end
	return ids
end

---------------------------------------------------------------- run flow

function Sim:phaseInfo(): any
	local info: any = {
		phase = self.phase, training = self.training ~= nil or nil, floor = self.floor, floors = self.defs.Run.Stages, chapter = self.chapter, nightmare = self.nightmare,
		kind = "lobby", layout = 0, doors = {}, map = {}, boss = self.bossKind, x = 0, y = 0,
	}
	local room = self.room
	if room then
		info.kind, info.layout, info.x, info.y = room.kind, room.layout, room.x, room.y
		info.guest = room.guest and table.clone(room.guest) or nil
		info.exit = room.kind == "boss" and room.cleared or false
		info.mod, info.rooms, info.seen = room.mod, self.roomCount, 0
		for _, r in self.rooms do
			info.seen += if r.seen then 1 else 0
		end
		info.barrels, info.vents = {}, {}
		for _, b in room.barrels do
			table.insert(info.barrels, { id = b.id, x = b.x, z = b.z })
		end
		for _, v in room.vents do
			table.insert(info.vents, { x = v.x, z = v.z })
		end
		for dir in DIRS do
			local n = self:neighbor(room, dir)
			if n then
				info.doors[dir] = n.kind
				if n.mod and not n.cleared then
					info.doorMods = info.doorMods or {}
					info.doorMods[dir] = n.mod
				end
			end
		end
		-- The map only includes rooms you have been in or next to.
		for _, r in self.rooms do
			local known = r.seen
			for dir in DIRS do
				local n = self:neighbor(r, dir)
				known = known or (n ~= nil and n.seen)
			end
			if known then
				table.insert(info.map, { x = r.x, y = r.y, kind = r.kind, seen = r.seen, mod = not r.cleared and r.mod or nil, left = r ~= room and (next(r.scrap) ~= nil or next(r.pickups) ~= nil) or nil })
			end
		end
	end
	return info
end

function Sim:setPhase(phase: string)
	self.phase, self.phaseTime = phase, 0
	self.exitAt = nil
	self.emit("phase", self:phaseInfo())
end

function Sim:clearRoom()
	self.enemies, self.enemyCount = {}, 0
	self.bullets, self.strikes, self.pickups, self.barrels, self.turrets, self.walls, self.timers = {}, {}, {}, {}, {}, {}, {}
	self.mines, self.stopUntil = {}, 0
	self.damageLog, self.bulletLog = {}, {}
	self.pendingSpawns = 0
	self.boss, self.spawned, self.reserve, self.leaving = nil, false, {}, nil
	self.target, self.huntAt, self.hunting, self.volleyAt = nil, nil, false, 0
end

-- 0 for the first chapter's worth of difficulty, growing with each chapter.
function Sim:chapterHp(): number
	local run, c = self.defs.Run, self.chapter - 1
	return (1 + run.HpPerChapter * c) * run.EnemyHp
end

function Sim:zone(): any
	local zones = self.defs.Zones
	return zones[(self.chapter - 1) % #zones + 1]
end

function Sim:startRun()
	self.floor, self.runTime, self.quitters = 0, 0, {}
	self.bossBag, self.layoutBag, self.mixBag = {}, {}, {}
	for _, p in self.players do
		self:resetPlayer(p)
	end
	if self.training then
		self:startTraining()
		return
	end
	self:nextFloor()
end

function Sim:nextFloor()
	self.floor += 1
	self.cleared = 0
	self:buildFloor()
	self:placeGuest()
	-- The zone's own boss is saved for the last floor.
	local own = self:zone().boss
	-- And the next chapter's stays a surprise until somebody here has met it.
	local zones, best = self.defs.Zones, 0
	for _, p in self.players do
		best = math.max(best, if p.core then p.progress.best else 0)
	end
	local surprise = if best > self.chapter then nil else zones[self.chapter % #zones + 1].boss
	if self.floor >= self.defs.Run.Stages then
		self.bossKind = own
	else
		local others = {}
		for _, id in self.defs.Run.Bosses do
			if id ~= own and id ~= surprise then
				table.insert(others, id)
			end
		end
		self.bossKind = self:draw(self.bossBag, others)
	end
	for _, p in self.players do
		p.looted, p.shop, p.phoenixUsed = false, {}, false
		if self.floor > 1 and p.core then
			self:heal(p, p.maxHp * self.defs.Run.FloorHeal)
		end
	end
	self:enterRoom(self.rooms[key(0, 0)], nil)
end

function Sim:enterRoom(room: any, fromDir: string?)
	if self.room and self.room.guest and self.room.guest.state ~= "waiting" then
		self.room.guest = nil -- they do not hang around once it is settled
	end
	self:clearRoom()
	self.room = room
	room.seen = true
	local rooms = self.defs.Rooms
	self.boxes = rooms.boxes(room.kind, room.layout)
	self.pickups, self.barrels = room.pickups, room.barrels
	self.ventAt = self.time + rooms.Vents.every
	for _, b in room.barrels do
		b.lit = nil -- you left before it blew
	end
	-- Arrive just inside the door you came through.
	local half, x, z, sx, sz = self.T.Half, 0, 6, 1, 0
	if fromDir then
		local d = DIRS[fromDir]
		x, z = d[1] * (half.x - 5), d[2] * (half.z - 5)
		sx, sz = math.abs(d[2]), math.abs(d[1])
	end
	local i = 0
	for _, p in self.players do
		local off = ((i + 1) // 2) * (if i % 2 == 0 then 1 else -1) * 3
		p.x, p.z = x + sx * off, z + sz * off
		p.shots, p.unhurt = {}, true
		p.dirty = true
		if p.down then
			self:revive(p)
		end
		i += 1
	end
	self.entry = { x = x, z = z }
	self.emit("place", {})
	if room.kind ~= "combat" and room.kind ~= "boss" then
		room.cleared = true
	end
	self:setPhase(if room.cleared then "clear" else "combat")
	-- Scrap and guns you left behind are still here.
	for _, pk in room.pickups do
		self.emit("pickup", pk)
	end
	for _, pile in room.scrap do
		self.emit("scrap", pile)
	end
end

function Sim:spawnRoom()
	self.spawned = true
	local run = self.defs.Run
	if self.room.kind == "boss" then
		self:queueSpawn(self.bossKind, false, 0, -4, 1.6)
		return
	end
	local players = math.max(1, self:playerCount())
	local dark = if self.nightmare then run.Nightmare else nil
	local base = (run.CountBase + run.CountPerFloor * (self.floor - 1) + run.CountPerRoom * self.cleared + math.min(6, run.CountPerChapter * (self.chapter - 1))) * (dark and dark.count or 1)
	local mod = self.room.mod and self.defs.Rooms.Mods[self.room.mod]
	local total = math.min(run.CountMax * (dark and dark.count or 1), base) * (1 + run.CountPerPlayer * (players - 1)) * (mod and mod.count or 1)
	-- Difficulty counts every room so far, so new enemies keep appearing.
	local progress = (self.chapter - 1) * 3 + (self.floor - 1) * 5 + self.cleared
	local plan = run.ModMixes[self.room.mod]
	local mix = plan
	if not mix then
		local mixes = {}
		for _, m in run.Mixes do
			if progress >= m.from then
				table.insert(mixes, m)
			end
		end
		mix = self:draw(self.mixBag, mixes)
	end
	local waves = if plan then plan.waves elseif total >= 17 then { 0.5, 0.28, 0.22 } else { run.FirstWave, 1 - run.FirstWave }
	local arrive = if plan then plan.arrive else { if self:rand() < 0.6 then "line" else "sides", "doors", "ring" }
	if not plan and self:rand() < 0.5 then
		arrive[2], arrive[3] = arrive[3], arrive[2]
	end
	self.waveAt = if plan and plan.next then plan.next else run.NextWave
	local eliteChance = if progress >= 3 then run.EliteChance + run.EliteChancePerFloor * (self.floor - 1) + run.EliteChancePerChapter * (self.chapter - 1) + (dark and dark.elite or 0) else 0
	local owed, last = self:rand(), {} -- elites are spread over the waves instead of rolled one by one
	for i, share in waves do
		local squad = self:compose(total * share, mix, progress, last)
		owed += #squad * eliteChance
		while owed >= 1 do
			owed -= 1
			squad[self:randInt(1, #squad)][2] = true
		end
		if i == 1 and self.room.mod == "Bounty" then
			table.insert(squad, 1, { self:bountyKind(progress), true, "front", true })
		end
		table.insert(self.reserve, { squad = squad, style = arrive[i] })
	end
	self:sendWave()
end

-- Enemies this zone has for a role by now. Zones without one get any.
function Sim:pickKind(role: string, progress: number, last: any): string
	local pool, sum = {}, 0
	for _, strict in { true, false } do
		for _, s in self:zone().spawns do
			if progress >= s[2] and (not strict or s[4] == role) then
				local weight = s[3] * (if last[s[1]] then 0.3 else 1)
				table.insert(pool, { s[1], weight })
				sum += weight
			end
		end
		if #pool > 0 then
			break
		end
	end
	local roll = self:rand() * sum
	for _, s in pool do
		roll -= s[2]
		if roll <= 0 then
			return s[1]
		end
	end
	return pool[#pool][1]
end

-- Spends a budget on one kind per role (two once there are many), so a wave has a shape you can read.
function Sim:compose(budget: number, mix: any, progress: number, last: any): { any }
	local squad, count = {}, {}
	local team = 1 + 0.5 * (math.max(1, self:playerCount()) - 1)
	local left = 0
	local before = table.clone(last)
	table.clear(last)
	for _, part in { { "trouble", mix.trouble }, { "ranged", mix.ranged }, { "front", 1 - mix.trouble - mix.ranged } } do
		local role = part[1]
		local money = left + budget * part[2]
		if part[2] <= 0 then
			continue
		end
		local kinds = { if role == "trouble" and mix.kind then mix.kind else self:pickKind(role, progress, before) }
		last[kinds[1]] = true
		if money > 6 or role == "trouble" and money > 3 then
			kinds[2] = self:pickKind(role, progress, last)
		end
		local i = 0
		while money > 0 do
			i += 1
			local kind = kinds[i % #kinds + 1]
			local d = self.defs.Enemies[kind]
			local full = d.most ~= nil and not mix.kind and role ~= "front" and (count[kind] or 0) >= math.ceil(d.most * team)
			if full then
				kind = kinds[(i + 1) % #kinds + 1]
				d = self.defs.Enemies[kind]
				if d.most and (count[kind] or 0) >= math.ceil(d.most * team) then
					break -- the rest goes to the next role
				end
			end
			if money < d.cost * 0.5 then
				break
			end
			money -= d.cost
			count[kind] = (count[kind] or 0) + 1
			table.insert(squad, { kind, false, role })
		end
		left = money
	end
	if #squad == 0 then
		table.insert(squad, { self:pickKind("front", progress, last), false, "front" })
	end
	return squad
end

-- The target of a bounty room is something that can take a beating.
function Sim:bountyKind(progress: number): string
	local best, most = "Chaser", 0
	for _, s in self:zone().spawns do
		local d = self.defs.Enemies[s[1]]
		local score = d.hp * (0.6 + self:rand() * 0.8)
		if progress >= s[2] and d.speed > 0 and d.ai ~= "bomb" and d.ai ~= "hype" and score > most then
			best, most = s[1], score
		end
	end
	return best
end

function Sim:sendWave()
	local wave = table.remove(self.reserve, 1)
	self.wave = #wave.squad
	self:sendSquad(wave.squad, wave.style)
end

-- The next wave arrives once you have thinned out the last one, or when a bounty target is half dead.
function Sim:nextWave()
	if #self.reserve == 0 then
		return
	end
	local call = self.target and self.target.hp < self.target.maxHp / 2
	if self.enemyCount + self.pendingSpawns > self.wave * self.waveAt and not call then
		return
	end
	self:sendWave()
	self.emit("wave", {})
end

function Sim:roomCleared()
	local run = self.defs.Run
	self.bullets, self.strikes, self.turrets, self.walls, self.reserve = {}, {}, {}, {}, {}
	self.mines, self.stopUntil = {}, 0
	self.room.cleared = true
	self.emit("clear", { boss = self.room.kind == "boss" })
	local boss = self.room.kind == "boss"
	local duel = self.room.kind == "start"
	if not boss and not duel then
		self.cleared += 1
	end
	if self.room.mod then
		local pay = self.defs.Rooms.Mods.Pay
		for _, p in self.players do
			if p.core then
				p.scrap += pay
				p.dirty = true
			end
		end
		self.emit("bounty", { amount = pay })
	end
	if boss then
		local P = self.defs.Progress
		local won = self.floor >= run.Stages
		self:awardXp(P.FloorXp + P.FloorXpStep * (self.floor - 1) + P.ChapterXp * (self.chapter - 1) + (if won then P.WinXp else 0))
		self:awardTickets((run.TicketsPerBoss + (if won then run.TicketsPerChapter + run.TicketsPerChapterStep * (self.chapter - 1) else 0)) * (if self.nightmare then run.Nightmare.tickets else 1))
		self:dropParts(self.bossX or 0, self.bossZ or 0, won)
		if won then
			self:chapterBeaten()
			self:finish(true)
			return
		end
	end
	local i = 0
	for _, p in self.players do
		if p.down then
			self:revive(p)
		end
		self:endLockdown(p)
		if p.core then
			self:heal(p, p.maxHp * (run.ClearHeal + self:part(p, "clear")))
			if boss then
				-- First boss: an item. Later bosses: upgrade something. Gun parts drop on top of this.
				self:addChoice(p, if self.floor == 1 then "item" else "upgrade", self.floor == 1)
			elseif self.cleared == 1 and not duel then
				local x, z = self.Geo.resolve(-6 + (i % 2) * 12, 10 - (i // 2) * 20, 3, self.boxes, self.T.Half)
				self:addPickup(self:randomSecondary(p.secondary), x, z)
				i += 1
			end
		end
	end
	self:setPhase("clear")
	self:guestAfterFight()
end

function Sim:finish(win: boolean)
	local stats = {}
	for _, p in self.players do
		-- Items are over, but parts can still be put on.
		for i = #p.choices, 1, -1 do
			if p.choices[i].kind ~= "part" then
				table.remove(p.choices, i)
				p.dirty = true
			end
		end
		if p.core then
			table.insert(stats, { name = p.name, core = p.core, skin = p.progress.wearing[p.core], kills = p.kills, damage = math.floor(p.damageDone) })
		end
	end
	self.bullets, self.strikes = {}, {}
	self.lastResults = { win = win, time = math.floor(self.runTime), floor = self.floor, chapter = self.chapter, nightmare = self.nightmare, stats = stats }
	self.emit("results", self.lastResults)
	self:setPhase("results")
end

function Sim:restart(k: any)
	if self.phase ~= "results" or self.phaseTime < 0.3 or not self.players[k] then
		return
	end
	self:toLobby()
end

function Sim:toLobby()
	self:setPaused(false)
	self:clearRoom()
	self.floor, self.rooms, self.room, self.boxes = 0, {}, nil, {}
	self.chapter, self.nightmare = 1, false
	for _, p in self.players do
		p.core = nil
		self:resetPlayer(p)
		p.x, p.z = 0, 6
	end
	self.emit("place", {})
	self:setPhase("lobby")
end

-- Cleared rooms: walking into a door takes the whole party through it. If someone is far away they get a few seconds first.
function Sim:stepDoors()
	if self.time < (self.lootUntil or 0) or self.phaseTime < 0.3 then
		return
	end
	if self.leaving and self.leaving.room and self.time >= self.leaving.at then
		self:warpTo(self.leaving.room) -- before the doors: whoever waits in one still teleports
		return
	end
	local half, w = self.T.Half, self.T.DoorHalf
	for _, p in self.players do
		if p.core and not p.down then
			for dir, d in DIRS do
				local along = if d[1] == 0 then p.x else p.z
				local depth = if d[1] == 0 then half.z - p.z * d[2] else half.x - p.x * d[1]
				local n = if math.abs(along) < w and depth < 2.4 then self:neighbor(self.room, dir) else nil
				if n then
					local together = true
					for _, o in self.players do
						together = together and (not o.core or (o.x - d[1] * half.x) ^ 2 + (o.z - d[2] * half.z) ^ 2 < 14 ^ 2)
					end
					if not together and (not self.leaving or self.leaving.dir ~= dir) then
						self.leaving = { dir = dir, at = self.time + self.T.DoorWait }
						self.emit("leaving", { name = p.name, wait = self.T.DoorWait })
					end
					if together or self.time >= self.leaving.at then
						self:enterRoom(n, d[3])
					end
					return
				end
			end
		end
	end
	local to = self.leaving
	if to and not to.room then
		self.leaving = nil
		self.emit("leaving", {})
	end
end

-- Teleport from the floor map: any cleared room, as long as nothing is fighting you. Alone it is instant, a team gets a few
-- seconds, like at a door.
function Sim:warp(key: any, x: number, y: number)
	local p = self.players[key]
	if not p or not p.core or p.down or self.phase ~= "clear" then
		return
	end
	local loot = (self.lootUntil or 0) - self.time -- parts are still dropping: leave as soon as they are done
	local n = 0
	for _, o in self.players do
		n += if o.core then 1 else 0
	end
	for _, r in self.rooms do
		if r.x == x and r.y == y and r ~= self.room and r.seen and r.cleared then
			if n == 1 and loot <= 0 then
				self:warpTo(r)
			elseif not self.leaving then
				local wait = if n == 1 then loot else math.max(loot, self.T.DoorWait)
				self.leaving = { room = r, at = self.time + wait }
				self.emit("leaving", { name = p.name, wait = wait, warp = true })
			end
			return
		end
	end
end

function Sim:warpTo(room: any)
	self:enterRoom(room)
	for _, p in self.players do
		p.x, p.z = self.Geo.resolve(p.x, p.z, self.T.PlayerRadius, self.boxes, self.T.Half)
	end
	self.emit("place", {})
	self.emit("teleport", {})
end

-- The hatch after a boss. Everyone inside drops at once; otherwise a countdown starts.
function Sim:stepExit()
	local e = self.T.Exit
	local inside, total = 0, 0
	for _, p in self.players do
		if p.core then
			total += 1
			if (p.x - e.x) ^ 2 + (p.z - e.z) ^ 2 < e.radius ^ 2 then
				inside += 1
			end
		end
	end
	if inside == 0 or self.time < (self.lootUntil or 0) then
		if self.exitAt then
			self.exitAt = nil
			self.emit("exit", {})
		end
		return
	end
	if not self.exitAt then
		self.exitAt = self.time + self.T.ExitWait
		self.emit("exit", { wait = self.T.ExitWait })
	end
	if inside == total or self.time >= self.exitAt then
		self:nextFloor()
	end
end

-- Only a solo run can really pause. With more players the menu opens but the fight goes on.
function Sim:setPaused(on: boolean)
	local count = 0
	for _, p in self.players do
		count += if p.away then 0 else 1
	end
	on = on and count == 1 and (self.phase == "combat" or self.phase == "clear")
	if on ~= (self.paused or false) then
		self.paused = on
		self.emit("paused", { on = on })
	end
end

-- Quit to the menu. The run ends when nobody is left in it.
function Sim:leaveRun(k: any)
	local p = self.players[k]
	if not p or not p.core or self.phase == "lobby" or self.phase == "results" then
		return
	end
	if self.phase == "combat" then
		self.quitters[p.id] = self.room
	end
	self:setPaused(false)
	p.core = nil
	self:resetPlayer(p)
	self.emit("core", { key = k })
	if self:playerCount() == 0 then
		self:toLobby()
	end
end

function Sim:step(dt: number)
	if self.paused then
		return
	end
	self.time += dt
	self.phaseTime += dt
	if self.phase == "lobby" then
		local chosen, waiting = 0, 0
		for _, p in self.players do
			if p.core then
				chosen += 1
			elseif not p.away then -- in training
				waiting += 1
			end
		end
		if chosen > 0 then
			-- Leave time for the coin drop, then start. Others get 12 seconds to pick.
			self.lobbyAt = self.lobbyAt or self.time + 12
			self.readyAt = if waiting == 0 then self.readyAt or self.time + 0.9 else nil
			if (self.readyAt and self.time >= self.readyAt) or self.time >= self.lobbyAt then
				self.lobbyAt, self.readyAt = nil, nil
				self:startRun()
			end
		else
			self.lobbyAt, self.readyAt = nil, nil
		end
		return
	end
	if self.phase == "results" then
		return
	end
	self.runTime += dt

	for i = #self.timers, 1, -1 do
		local t = self.timers[i]
		if t and self.time >= t.at then
			table.remove(self.timers, i)
			self.foe = t.foe -- whatever an enemy's attack sets off still belongs to the enemy
			t.fn()
			self.foe = nil
		end
	end
	self:stepPlayers(dt)
	self:stepCombat(dt)
	self:stepScrap(dt)
	if self.training then
		self:stepTraining(dt)
	elseif self.phase == "combat" then
		if self.time >= self.stopUntil then
			self.foe = true
			self:stepEnemies(dt)
			self:stepVents()
			self.foe = nil
		end
		if self:partyDown() then
			self:finish(false)
		elseif not self.spawned then
			if self.phaseTime > 0.5 then
				self:spawnRoom()
			end
		else
			self:nextWave()
			if self.pendingSpawns == 0 and self.enemyCount == 0 then
				self:roomCleared()
			end
		end
	elseif self.phase == "clear" then
		if self.room.kind == "boss" then
			self:stepExit()
		end
		if self.phase == "clear" then
			self:stepDoors()
		end
	end
	self:flush()
end

function Sim:partyDown(): boolean
	local any = false
	for _, p in self.players do
		if p.core then
			any = true
			if not p.down then
				return false
			end
		end
	end
	return any
end

function Sim:flush()
	if #self.damageLog > 0 then
		self.emit("damage", self.damageLog)
		self.damageLog = {}
	end
	if #self.bulletLog > 0 then
		self.emit("bullets", self.bulletLog)
		self.bulletLog = {}
	end
end

return Sim
