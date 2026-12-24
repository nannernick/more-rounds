-- The whole game's rules, with no Roblox APIs, so runs can be simulated in tests/.
-- Main.server.luau feeds it player positions and requests, and forwards its events to clients.
local Sim = {}
Sim.__index = Sim

require("./Players")(Sim)
require("./Combat")(Sim)
require("./Enemies")(Sim)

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
		bullets = {}, strikes = {}, pickups = {}, turrets = {}, walls = {}, timers = {}, pendingSpawns = 0,
		damageLog = {}, bulletLog = {}, layoutBag = {}, bossBag = {},
		runTime = 0,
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
	table.insert(self.timers, { at = self.time + delay, fn = fn })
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

-- Grows a map one room at a time. New rooms touch exactly one existing room, which leaves dead ends for
-- the boss (farthest), item room and shop.
function Sim:buildFloor()
	local run = self.defs.Run
	local want = math.min(run.RoomsMax, math.floor(run.RoomsBase + run.RoomsPerFloor * (self.floor - 1)))
	while true do
		self.rooms = {}
		local list = {}
		local function add(x: number, y: number, dist: number)
			local r = { x = x, y = y, dist = dist, kind = "combat", cleared = false, seen = false, links = 0, scrap = {} }
			self.rooms[key(x, y)] = r
			table.insert(list, r)
			return r
		end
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
				if touching == 1 then
					add(x, y, from.dist + 1)
					from.links += 1
				end
			end
		end
		local ends = {}
		for i = 2, #list do
			if list[i].links == 0 then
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
			for _, r in list do
				r.layout = 0
				if r.kind == "combat" then
					r.layout = self:draw(self.layoutBag, self:layoutIds())
				end
			end
			self.roomCount = #list
			return
		end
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
		phase = self.phase, floor = self.floor, floors = self.defs.Run.Stages, chapter = self.chapter, nightmare = self.nightmare,
		kind = "lobby", layout = 0, doors = {}, map = {}, boss = self.bossKind, x = 0, y = 0,
	}
	local room = self.room
	if room then
		info.kind, info.layout, info.x, info.y = room.kind, room.layout, room.x, room.y
		info.exit = room.kind == "boss" and room.cleared or false
		for dir in DIRS do
			local n = self:neighbor(room, dir)
			if n then
				info.doors[dir] = n.kind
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
				table.insert(info.map, { x = r.x, y = r.y, kind = r.kind, seen = r.seen })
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
	self.bullets, self.strikes, self.pickups, self.turrets, self.walls, self.timers = {}, {}, {}, {}, {}, {}
	self.damageLog, self.bulletLog = {}, {}
	self.pendingSpawns = 0
	self.boss, self.spawned = nil, false
end

-- 0 for the first chapter's worth of difficulty, growing with each chapter.
function Sim:chapterHp(): number
	local run, c = self.defs.Run, self.chapter - 1
	return 1 + run.HpPerChapter * math.min(c, 2) + run.HpPerChapterLate * math.max(0, c - 2)
end

function Sim:zone(): any
	local zones = self.defs.Zones
	return zones[(self.chapter - 1) % #zones + 1]
end

function Sim:startRun()
	self.floor, self.runTime = 0, 0
	self.bossBag, self.layoutBag = {}, {}
	for _, p in self.players do
		self:resetPlayer(p)
		if p.core then
			for _ = 1, math.min(self.defs.Run.SkipItemsMax, (self.chapter - 1) * self.defs.Run.Stages) do
				self:addChoice(p, "item")
			end
		end
	end
	self:nextFloor()
end

function Sim:nextFloor()
	self.floor += 1
	self.cleared = 0
	self:buildFloor()
	-- The zone's own boss is saved for the last floor.
	local own = self:zone().boss
	if self.floor >= self.defs.Run.Stages then
		self.bossKind = own
	else
		local others = {}
		for _, id in self.defs.Run.Bosses do
			if id ~= own then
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
	self:clearRoom()
	self.room = room
	room.seen = true
	local rooms = self.defs.Rooms
	self.boxes = if room.kind == "combat" then rooms.Layouts[room.layout] elseif room.kind == "boss" then rooms.Boss else {}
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
		p.shots = {}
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
	-- Scrap you left behind is still here.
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
	local total = math.floor(math.min(run.CountMax * (dark and dark.count or 1), base) * (1 + run.CountPerPlayer * (players - 1)))
	-- Difficulty counts every room so far, so new enemies keep appearing.
	local progress = (self.chapter - 1) * 3 + (self.floor - 1) * 5 + self.cleared
	local pool, sum = {}, 0
	for _, s in self:zone().spawns do
		if progress >= s[2] then
			table.insert(pool, s)
			sum += s[3]
		end
	end
	for i = 1, total do
		local roll = self:rand() * sum
		for _, s in pool do
			roll -= s[3]
			if roll <= 0 then
				local x, z = self:spawnPoint()
				local elite = progress >= 3 and self:rand() < run.EliteChance + run.EliteChancePerFloor * (self.floor - 1) + (dark and dark.elite or 0)
				self:queueSpawn(s[1], elite, x, z, 0.7 + (i % 6) * 0.1)
				break
			end
		end
	end
end

function Sim:roomCleared()
	local run = self.defs.Run
	self.bullets, self.strikes, self.turrets, self.walls = {}, {}, {}, {}
	self.room.cleared = true
	self.emit("clear", { boss = self.room.kind == "boss" })
	local boss = self.room.kind == "boss"
	if not boss then
		self.cleared += 1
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
			self:heal(p, p.maxHp * run.ClearHeal)
			if boss then
				-- First boss: an item. Later bosses: upgrade something. Gun parts drop on top of this.
				self:addChoice(p, if self.floor == 1 then "item" else "upgrade", self.floor == 1)
			elseif self.cleared == 1 then
				local x, z = self.Geo.resolve(-6 + (i % 2) * 12, 10 - (i // 2) * 20, 3, self.boxes, self.T.Half)
				self:addPickup(self:randomSecondary(p.secondary), x, z)
				i += 1
			end
		end
	end
	self:setPhase("clear")
end

function Sim:finish(win: boolean)
	local stats = {}
	for _, p in self.players do
		if p.core then
			table.insert(stats, { name = p.name, core = p.core, skin = p.progress.wearing[p.core], kills = p.kills, damage = math.floor(p.damageDone) })
		end
	end
	self.bullets, self.strikes = {}, {}
	self.emit("results", { win = win, time = math.floor(self.runTime), floor = self.floor, chapter = self.chapter, nightmare = self.nightmare, stats = stats })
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

-- Cleared rooms: walking into a door takes the whole party through it.
function Sim:stepDoors()
	if self.time < (self.lootUntil or 0) then
		return
	end
	local half, w = self.T.Half, self.T.DoorHalf
	for _, p in self.players do
		if p.core and not p.down and self.phaseTime > 0.3 then
			for dir, d in DIRS do
				local along = if d[1] == 0 then p.x else p.z
				local depth = if d[1] == 0 then half.z - p.z * d[2] else half.x - p.x * d[1]
				if math.abs(along) < w and depth < 2.4 then
					local n = self:neighbor(self.room, dir)
					if n then
						self:enterRoom(n, d[3])
						return
					end
				end
			end
		end
	end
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
	for _ in self.players do
		count += 1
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
			else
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
			t.fn()
		end
	end
	self:stepPlayers(dt)
	self:stepCombat(dt)
	self:stepScrap()
	if self.phase == "combat" then
		self:stepEnemies(dt)
		if self:partyDown() then
			self:finish(false)
		elseif not self.spawned then
			if self.phaseTime > 0.5 then
				self:spawnRoom()
			end
		elseif self.pendingSpawns == 0 and self.enemyCount == 0 then
			self:roomCleared()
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
