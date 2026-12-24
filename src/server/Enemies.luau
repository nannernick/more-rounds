-- Enemy AI, enemy bullets, telegraphed strikes and the boss.
-- Lag fairness: strikes and bullets are checked against each player `p.lag` seconds late,
-- so you get hit by what was on your screen, not by what the server saw.
return function(Sim: any)
	------------------------------------------------------------ spawning

	-- A free spot, at least `near` studs from every player. Give x, z and spread to look around one place only.
	function Sim:spawnPoint(near: number?, ax: number?, az: number?, spread: number?): (number, number)
		local half, least = self.T.Half, near or 22
		local bestX, bestZ, bestScore = 0, 0, -math.huge
		for _ = 1, 24 do
			local x, z = (self:rand() * 2 - 1), (self:rand() * 2 - 1)
			if ax and az and spread then
				x, z = ax + x * spread, az + z * spread
			else
				x, z = x * (half.x - 4), z * (half.z - 4)
			end
			x, z = self.Geo.resolve(x, z, 3, self.boxes, half)
			local _, d = self:nearestPlayer(x, z)
			local score = math.min(0, d - least)
			for _, o in self.spots do -- not on top of others from the same group
				score = math.min(score, math.sqrt((o[1] - x) ^ 2 + (o[2] - z) ^ 2) - 5)
			end
			if score > bestScore then
				bestX, bestZ, bestScore = x, z, score
			end
			if score == 0 then
				break
			end
		end
		if ax and bestScore < -2 then -- no room over there
			return self:spawnPoint(near)
		end
		return bestX, bestZ
	end

	function Sim:queueSpawn(kind: string, elite: boolean?, x: number, z: number, delay: number, bounty: boolean?)
		if self.enemyCount + self.pendingSpawns >= self.T.MaxEnemies then
			return
		end
		self.pendingSpawns += 1
		self.emit("warn", { x = x, z = z, time = delay, r = (self.defs.Enemies[kind].radius + 1.5) * (if bounty then 2 elseif elite then 1.5 else 1) })
		self:after(delay, function()
			self.pendingSpawns -= 1
			self:spawn(kind, elite, x, z, nil, bounty)
		end)
	end

	-- A group arrives together. squad: { { kind, elite, role, bounty? } }
	-- line: from one side, shooters behind. sides: from both. doors: one after another. ring: all around you, with more time to see it.
	function Sim:sendSquad(squad: { any }, style: string)
		local half = self.T.Half
		self.spots = {}
		local alive = {}
		for _, p in self.players do
			if p.core and not p.down then
				table.insert(alive, p)
			end
		end
		local target = alive[self:randInt(1, math.max(1, #alive))] or { x = 0, z = 0 }
		local doors = {}
		for dir, at in { N = { 0, -half.z + 5 }, S = { 0, half.z - 5 }, E = { half.x - 5, 0 }, W = { -half.x + 5, 0 } } do
			local _, d = self:nearestPlayer(at[1], at[2])
			if self:neighbor(self.room, dir) and d > 20 then
				table.insert(doors, at)
			end
		end
		if style == "doors" and #doors == 0 then
			style = "sides"
		end
		-- The way they come from, as seen by the player: across the room, or from left and right of that.
		local fx, fz = self:spawnPoint(34)
		local d = math.max(1, math.sqrt((fx - target.x) ^ 2 + (fz - target.z) ^ 2))
		local ux, uz = (fx - target.x) / d, (fz - target.z) / d
		for i, s in squad do
			local x, z
			local delay = 0.8 + (i % 5) * 0.12 + (if s[2] then 0.3 else 0)
			local shy = s[3] == "ranged"
			if s[4] then
				x, z = fx, fz
			elseif style == "doors" then
				local at = doors[i % #doors + 1]
				delay = 0.8 + (i - 1) // #doors * 0.4
				x, z = self:spawnPoint(16, at[1], at[2], 4)
			elseif style == "ring" and not shy then
				local a = i / #squad * math.pi * 2
				delay = 1.3
				x, z = self:spawnPoint(16, target.x + math.cos(a) * 21, target.z + math.sin(a) * 21, 3)
			elseif style == "sides" or style == "ring" then
				local side = if i % 2 == 0 then 1 else -1
				x, z = self:spawnPoint(22, target.x - uz * side * 32, target.z + ux * side * 32, if shy then 14 else 9)
			else
				local back = if shy then 9 elseif s[3] == "front" then -5 else 0
				x, z = self:spawnPoint(22, fx + ux * back, fz + uz * back, if s[3] == "trouble" then 15 else 9)
			end
			table.insert(self.spots, { x, z })
			self:queueSpawn(s[1], s[2], x, z, delay, s[4])
		end
		self.spots = {}
	end

	-- mini: the smaller half of something that split
	function Sim:spawn(kind: string, elite: boolean?, x: number, z: number, mini: boolean?, bounty: boolean?): any
		local d, run = self.defs.Enemies[kind], self.defs.Run
		local el = if elite then self.defs.Enemies.Elite else nil
		local coop = 1 + run.HpPerPlayer * (math.max(1, self:playerCount()) - 1)
		local dark = if self.nightmare then run.Nightmare else nil
		local small = d.boss and self.floor < run.Stages
		local hp = d.hp * coop * self:chapterHp() * (1 + (if d.boss then run.BossHpPerFloor else run.HpPerFloor) * (self.floor - 1)) * (dark and dark.hp or 1)
			* (if small then run.SmallBossHp elseif d.boss then run.BigBossHp else 1 + run.HpPerRoom * self.cleared) * (el and el.hp or 1) * (if mini then 0.35 else 1)
		local e = {
			id = self:id(), kind = kind, def = d, boss = d.boss, elite = elite or false,
			x = x, z = z, face = 0, hp = hp, maxHp = hp,
			radius = d.radius * (el and el.scale or 1) * (if mini then 0.7 else 1), dmg = d.damage * (el and el.damage or 1) * (if mini then 0.7 else 1) * (1 + run.DamagePerFloor * (self.floor - 1) + run.DamagePerChapter * (self.chapter - 1)) * (dark and dark.damage or 1),
			speed = d.speed * (dark and dark.speed or 1) * (if mini then 1.5 else 1), small = small, mini = mini,
			scrap = d.scrap * (el and el.scrap or 1), 
			-- Helpers a boss calls in drop nothing, or stalling the fight would pay.
			drop = if d.boss then 1 elseif self.room.kind == "boss" or mini then 0 elseif elite then 1 else d.drop,
			burn = 0, burnUntil = 0, burnTick = 0, chill = 0, frozenUntil = 0, shieldUntil = 0,
			state = "move", stateEnd = 0, nextAttack = self.time + 0.6 + self:rand() * 1.2,
			history = {}, side = self:rand() < 0.5 and 1 or -1, flank = self:rand(), hx = 0, hz = 0,
		}
		local mod = self.room.mod and not d.boss and self.defs.Rooms.Mods[self.room.mod]
		if mod then
			e.hp *= mod.hp
			if bounty then
				e.hp *= mod.bossHp
				e.scrap, e.bounty = mod.scrap, true
				self.target = e
			end
			e.maxHp = e.hp
		end
		if elite and self.floor > 1 then
			-- Not one that does what they do anyway.
			local trait
			repeat
				trait = self.defs.Enemies.Traits[self:randInt(1, #self.defs.Enemies.Traits)].id
			until not (trait == "split" and d.split or trait == "bomb" and d.ai == "bomb")
			e.trait = trait
			e.shieldNext = self.time + 3
		end
		self.enemies[e.id] = e
		self.enemyCount += 1
		if d.boss then
			self.boss = e
			e.bossPhase, e.step, e.nextAttack = 1, 0, self.time + 1.5
		end
		self.emit("spawn", self:enemyInfo(e))
		return e
	end

	function Sim:enemyInfo(e: any): any
		return { id = e.id, kind = e.kind, x = e.x, z = e.z, elite = e.elite, small = e.small, mini = e.mini, trait = e.trait, bounty = e.bounty }
	end

	------------------------------------------------------------ attacks

	-- Damages players in a circle after `delay`. Shown on the ground the whole time.
	function Sim:strike(x: number, z: number, r: number, delay: number, dmg: number): any
		local s = { id = self:id(), x = x, z = z, r = r, at = self.time + delay, dmg = dmg, done = {} }
		table.insert(self.strikes, s)
		self.emit("warn", { id = s.id, x = x, z = z, time = delay, r = r, danger = true })
		return s
	end

	-- A straight laser. `w` is its full width.
	function Sim:laser(x: number, z: number, a: number, len: number, w: number, delay: number, dmg: number, color: string?): any
		local dx, dz = math.cos(a), math.sin(a)
		local s = { id = self:id(), x = x, z = z, x2 = x + dx * len, z2 = z + dz * len, r = w / 2, at = self.time + delay, dmg = dmg, done = {} }
		table.insert(self.strikes, s)
		self.emit("line", { id = s.id, x = x, z = z, dx = dx, dz = dz, len = len, w = w, time = delay, beam = true, color = color })
		return s
	end

	-- Killing or freezing an enemy mid wind-up cancels its attack.
	function Sim:cancelAttack(e: any)
		if e.state ~= "windup" or e.pending then -- a frozen boss finishes its attack afterwards
			return
		end
		for _, s in e.strikes or { e.strike } do
			local i = table.find(self.strikes, s)
			if i then
				table.remove(self.strikes, i)
			end
			self.emit("unwarn", { id = s.id })
		end
		e.strike, e.strikes = nil, nil
		if e.lineId then
			self.emit("unwarn", { id = e.lineId })
			e.lineId = nil
		end
		e.state, e.nextAttack = "move", math.max(self.time, e.frozenUntil) + 0.5
	end

	-- look: sprite for the bullet, if it is not the usual orb
	function Sim:shoot(x: number, z: number, a: number, speed: number, dmg: number, r: number, look: string?)
		local vx, vz = math.cos(a) * speed, math.sin(a) * speed
		local far = 130
		local t = self.Geo.cast(x, z, x + math.cos(a) * far, z + math.sin(a) * far, self:cover(), 0, self.T.Half) or 1
		local b = { id = self:id(), x = x, z = z, vx = vx, vz = vz, at = self.time, life = t * far / speed, r = r, dmg = dmg }
		table.insert(self.bullets, b)
		table.insert(self.bulletLog, { b.id, x, z, vx, vz, b.life, r, look })
	end

	function Sim:stepAttacks(dt: number)
		-- A copy: being hit can set off things that cancel other attacks.
		for _, s in table.clone(self.strikes) do
			local open = false
			for key, p in self.players do
				if not s.done[key] then
					if self.time >= s.at + p.lag then
						s.done[key] = true
						local d = if s.x2 then self.Geo.distToSeg(p.x, p.z, s.x, s.z, s.x2, s.z2) else math.sqrt((p.x - s.x) ^ 2 + (p.z - s.z) ^ 2)
						if d < s.r + 0.5 then
							if s.slow and self:canHit(p) then
								p.slowUntil = self.time + s.slow
							end
							self:hurt(p, s.dmg, s.x, s.z)
						end
					else
						open = true
					end
				end
			end
			local i = if open then nil else table.find(self.strikes, s)
			if i then
				table.remove(self.strikes, i)
			end
		end
		for i = #self.bullets, 1, -1 do
			local b = self.bullets[i]
			local age = self.time - b.at
			local gone = age > b.life + 0.4
			for _, w in self.walls do
				local a = math.min(age, b.life)
				if self.Geo.distToSeg(b.x + b.vx * a, b.z + b.vz * a, w.x1, w.z1, w.x2, w.z2) < 1.2 then
					gone = true
					self.emit("unbullet", { id = b.id })
					break
				end
			end
			if not gone then
				for _, p in self.players do
					local a = age - p.lag
					if a > 0 and a < b.life and self:canHit(p) then
						local a0 = math.max(0, a - dt)
						local d = self.Geo.distToSeg(p.x, p.z, b.x + b.vx * a0, b.z + b.vz * a0, b.x + b.vx * a, b.z + b.vz * a)
						if d < b.r + self.T.PlayerRadius * 0.7 then
							self:hurt(p, b.dmg, b.x + b.vx * a, b.z + b.vz * a)
							self.emit("unbullet", { id = b.id })
							gone = true
							break
						end
					end
				end
			end
			if gone then
				table.remove(self.bullets, i)
			end
		end
	end

	------------------------------------------------------------ movement

	-- Tile paths. Each target tile gets one flood fill, cached until the room changes.
	local COLS, ROWS = 24, 14
	function Sim:tile(x: number, z: number): number
		local c = math.clamp(math.floor((x + self.T.Half.x) / 4), 0, COLS - 1)
		local r = math.clamp(math.floor((z + self.T.Half.z) / 4), 0, ROWS - 1)
		return r * COLS + c
	end

	function Sim:tileCenter(i: number): (number, number)
		return i % COLS * 4 + 2 - self.T.Half.x, i // COLS * 4 + 2 - self.T.Half.z
	end

	-- next[tile] = the neighboring tile to walk to.
	function Sim:flow(target: number): { [number]: number }
		if self.flowFor ~= self.boxes then
			self.flowFor, self.flows, self.solid = self.boxes, {}, {}
			for i = 0, COLS * ROWS - 1 do
				local x, z = self:tileCenter(i)
				for _, b in self.boxes do
					if math.abs(x - b[1]) < b[3] / 2 and math.abs(z - b[2]) < b[4] / 2 then
						self.solid[i] = true
					end
				end
			end
		end
		local flow = self.flows[target]
		if flow then
			return flow
		end
		flow = { [target] = target }
		self.flows[target] = flow
		local queue, head = { target }, 1
		while queue[head] do
			local i = queue[head]
			head += 1
			local c, r = i % COLS, i // COLS
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
				local nc, nr = c + d[1], r + d[2]
				local n = nr * COLS + nc
				if nc >= 0 and nc < COLS and nr >= 0 and nr < ROWS and not self.solid[n] and not flow[n]
					and not self.solid[r * COLS + nc] and not self.solid[nr * COLS + c] then
					flow[n] = i
					table.insert(queue, n)
				end
			end
		end
		return flow
	end

	-- Direction to walk to reach (tx, tz): straight if possible, else to the farthest visible tile on the path.
	function Sim:steer(e: any, tx: number, tz: number): (number, number)
		local pad = e.radius * 0.9
		tx, tz = self.Geo.resolve(tx, tz, e.radius, self.boxes, self.T.Half)
		if #self.boxes > 0 and self.Geo.cast(e.x, e.z, tx, tz, self.boxes, pad, self.T.Open) then
			local flow = self:flow(self:tile(tx, tz))
			local at = self:tile(e.x, e.z)
			local found = false
			for _ = 1, 14 do
				local n = flow[at]
				if not n or n == at then
					break
				end
				at = n
				local x, z = self:tileCenter(n)
				x, z = self.Geo.resolve(x, z, e.radius, self.boxes, self.T.Half)
				if (x - e.x) ^ 2 + (z - e.z) ^ 2 < 0.5 then
					continue -- pressed against cover right where the next tile is: look further along
				end
				if found and self.Geo.cast(e.x, e.z, x, z, self.boxes, pad, self.T.Open) then
					break
				end
				tx, tz, found = x, z, true
			end
		end
		local dx, dz = tx - e.x, tz - e.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 0.05 then
			return 0, 0
		end
		return dx / len, dz / len
	end

	function Sim:move(e: any, dx: number, dz: number, speed: number, dt: number)
		if not e.boss then
			-- Keep some room between each other, and turn instead of snapping around.
			dx, dz = dx + (e.awayX or 0) * 0.9, dz + (e.awayZ or 0) * 0.9
			local k = math.min(1, dt * 9)
			e.hx += (dx - e.hx) * k
			e.hz += (dz - e.hz) * k
			dx, dz = e.hx, e.hz
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 1 then
				dx, dz = dx / len, dz / len
			end
			speed *= (if self.time < (e.hypeUntil or 0) then self.defs.Enemies.Boombox.hype else 1) * (if self.hunting then 1.35 else 1)
		end
		speed *= (1 - 0.5 * math.min(1, e.chill / 100)) * (if self.time < (e.slowUntil or 0) then 0.65 else 1)
		e.x, e.z = self.Geo.resolve(e.x + dx * speed * dt, e.z + dz * speed * dt, e.radius, self.boxes, self.T.Half)
	end

	function Sim:separate()
		local list = {}
		for _, e in self.enemies do
			table.insert(list, e)
			e.awayX, e.awayZ = 0, 0
		end
		for i = 1, #list do
			local a = list[i]
			for j = i + 1, #list do
				local b = list[j]
				local min = (a.radius + b.radius) * 0.9
				local dx, dz = b.x - a.x, b.z - a.z
				local wide = min + 3
				if math.abs(dx) < wide and math.abs(dz) < wide then
					local d = math.sqrt(dx * dx + dz * dz)
					if d < wide and d > 0.01 then
						local away = (wide - d) / wide / d
						a.awayX -= dx * away
						a.awayZ -= dz * away
						b.awayX += dx * away
						b.awayZ += dz * away
					end
					if d < min then
						if d < 0.01 then
							dx, dz, d = 0.01, 0.01 * a.side, 0.0141
						end
						local push = (min - d) * 0.3 / d
						if not a.boss then
							a.x -= dx * push
							a.z -= dz * push
						end
						if not b.boss then
							b.x += dx * push
							b.z += dz * push
						end
					end
				end
			end
		end
		for _, e in list do
			e.x, e.z = self.Geo.resolve(e.x, e.z, e.radius, self.boxes, self.T.Half)
		end
	end

	------------------------------------------------------------ behaviors

	local AI = {} :: any

	-- Ranged and charging attacks take turns, so a full room is a rhythm and not one wall of shots.
	local function myTurn(self: any, e: any): boolean
		if self.time < e.nextAttack or self.time < (self.volleyAt or 0) then
			return false
		end
		self.volleyAt = self.time + 0.24 * math.min(1, 8 / math.max(1, self.enemyCount))
		return true
	end

	local function rest(self: any, e: any)
		e.state = "move"
		e.nextAttack = self.time + e.def.interval * (0.8 + self:rand() * 0.4)
	end

	-- Everyone bends their way in a little differently, so a pack closes around you instead of queueing up.
	local function walkUp(self: any, e: any, p: any, d: number, dt: number)
		local turn = e.side * e.flank * 1.1 * math.clamp((d - 7) / 14, 0, 1)
		local a = math.atan2(e.z - p.z, e.x - p.x) + turn
		local x, z = p.x + math.cos(a) * d * 0.55, p.z + math.sin(a) * d * 0.55
		local boxes, half = self.boxes, self.T.Half
		if turn == 0 or self.Geo.cast(e.x, e.z, x, z, boxes, e.radius, half) or self.Geo.cast(x, z, p.x, p.z, boxes, e.radius, half) then
			x, z = p.x, p.z
		end
		local dx, dz = self:steer(e, x, z)
		self:move(e, dx, dz, e.speed, dt)
	end

	function AI.melee(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.state = "move"
				e.nextAttack = self.time + 0.7
			end
			return
		end
		if d < e.def.reach + e.radius and self.time >= e.nextAttack then
			e.state, e.stateEnd = "windup", self.time + e.def.windup
			local dx, dz = (p.x - e.x) / math.max(d, 0.1), (p.z - e.z) / math.max(d, 0.1)
			e.strike = self:strike(e.x + dx * 2.5, e.z + dz * 2.5, 3.6 * e.radius / e.def.radius, e.def.windup, e.dmg)
			return
		end
		if d > e.radius + 2 then
			walkUp(self, e, p, d, dt)
		end
	end

	-- Walks into range, backs off when crowded and circles in between.
	local function keepAway(self: any, e: any, p: any, d: number, clear: boolean, keep: number, dt: number)
		d = math.max(d, 0.1)
		if self.hunting then
			keep = math.min(keep, 14)
		end
		local x, z = e.x, e.z
		if not clear or d > keep + 4 then
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		elseif d < keep - 6 then
			self:move(e, (e.x - p.x) / d, (e.z - p.z) / d, e.speed, dt)
		else
			self:move(e, -(p.z - e.z) / d * e.side, (p.x - e.x) / d * e.side, e.speed * 0.6, dt)
			-- Walked into something: go around the other way.
			if (e.x - x) ^ 2 + (e.z - z) ^ 2 < (e.speed * 0.12 * dt) ^ 2 then
				e.stuckFor = (e.stuckFor or 0) + dt
				if e.stuckFor > 0.3 then
					e.side, e.stuckFor = -e.side, 0
				end
			else
				e.stuckFor = 0
			end
		end
	end

	function AI.ranged(self: any, e: any, p: any, d: number, dt: number)
		local clear = not self.Geo.cast(e.x, e.z, p.x, p.z, self:cover(), 0.6, self.T.Open)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				rest(self, e)
				local n, aim = e.def.shots or 1, math.atan2(p.z - e.z, p.x - e.x)
				for i = 1, n do
					local a = aim + math.rad((e.def.fan or 0) * (i - (n + 1) / 2)) * e.side
					if e.def.deal and i > 1 then -- one card at a time, sweeping across you
						self:after((i - 1) * e.def.deal, function()
							if not e.dead and not self:isFrozen(e) then
								self:shoot(e.x, e.z, a, e.def.shotSpeed, e.dmg, 0.8, e.def.shot)
							end
						end)
					else
						self:shoot(e.x, e.z, a, e.def.shotSpeed, e.dmg, 0.8, e.def.shot)
					end
				end
			end
			return
		end
		if clear and d < 45 and myTurn(self, e) then
			e.state, e.stateEnd = "windup", self.time + 0.45
			return
		end
		keepAway(self, e, p, d, clear, e.def.keep, dt)
	end

	-- Throws something over cover, onto where you are standing.
	function AI.lob(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				rest(self, e)
				local n = e.def.lobs or 1
				local a, off = self:rand() * math.pi * 2, if n == 1 then self:rand() * 3 else 0
				local cx, cz = p.x + math.cos(a) * off, p.z + math.sin(a) * off
				local across = math.atan2(p.z - e.z, p.x - e.x) + math.pi / 2
				for i = 1, n do -- several land in a row across your path: step forward or back
					local k = (i - (n + 1) / 2) * e.def.blast * 1.7
					local x, z = cx + math.cos(across) * k, cz + math.sin(across) * k
					if n == 1 or math.abs(x) < self.T.Half.x and math.abs(z) < self.T.Half.z then
						x, z = self.Geo.resolve(x, z, 0.5, {}, self.T.Half)
						self.emit("goo", { x1 = e.x, z1 = e.z, x2 = x, z2 = z, time = 0.95, r = e.def.blast })
						self:strike(x, z, e.def.blast, 0.95, e.dmg)
					end
				end
			end
			return
		end
		if d < 48 and myTurn(self, e) then
			e.state, e.stateEnd = "windup", self.time + 0.45
			return
		end
		keepAway(self, e, p, d, true, e.def.keep, dt)
	end

	-- Never moves. Sends a row of thorns up through the floor towards you.
	function AI.root(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				rest(self, e)
				local a = math.atan2(p.z - e.z, p.x - e.x)
				local from = math.max(2, d - 24) -- far away they come up closer to you
				for i = 1, 7 do
					local x, z = e.x + math.cos(a) * (from + i * 5), e.z + math.sin(a) * (from + i * 5)
					if math.abs(x) < self.T.Half.x and math.abs(z) < self.T.Half.z then
						self:after(i * 0.07, function()
							if not e.dead then
								self:strike(x, z, 2.8, 0.7, e.dmg)
							end
						end)
					end
				end
			end
		elseif myTurn(self, e) then
			e.state, e.stateEnd = "windup", self.time + 0.4
		end
	end

	-- Drifts, then folds space: appears somewhere near you and lets go of a ring of bullets.
	function AI.warp(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				rest(self, e)
				self.emit("ring", { x = e.x, z = e.z, r = 3, style = "shock" })
				e.x, e.z, e.history = e.tx, e.tz, {}
				self.emit("warp", { id = e.id })
				local start = self:rand() * math.pi
				for i = 1, e.def.ring do
					self:shoot(e.x, e.z, start + i / e.def.ring * math.pi * 2, e.def.shotSpeed, e.dmg, 0.8)
				end
			end
		elseif myTurn(self, e) then
			for _ = 1, 6 do -- somewhere it can see you from, and not in your face
				local a = self:rand() * math.pi * 2
				e.tx, e.tz = self.Geo.resolve(p.x + math.cos(a) * 14, p.z + math.sin(a) * 14, e.radius, self.boxes, self.T.Half)
				if (e.tx - p.x) ^ 2 + (e.tz - p.z) ^ 2 > 100 and not self.Geo.cast(e.tx, e.tz, p.x, p.z, self:cover(), 0.6, self.T.Open) then
					break
				end
			end
			e.state, e.stateEnd = "windup", self.time + 0.75
			self.emit("warn", { x = e.tx, z = e.tz, time = 0.75, r = e.radius + 1.5 })
		else
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	-- Locks a beam onto where you are now. Step out of the line.
	function AI.laser(self: any, e: any, p: any, d: number, dt: number)
		local clear = not self.Geo.cast(e.x, e.z, p.x, p.z, self:cover(), 0.6, self.T.Open)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.strike = nil
				rest(self, e)
			end
			return
		end
		if clear and d < 45 and myTurn(self, e) then
			e.state, e.stateEnd = "windup", self.time + e.def.windup
			local a = math.atan2(p.z - e.z, p.x - e.x)
			local t = self.Geo.cast(e.x, e.z, e.x + math.cos(a) * 110, e.z + math.sin(a) * 110, self:cover(), 0, self.T.Half) or 1
			e.strike = self:laser(e.x, e.z, a, 110 * t, 2, e.def.windup, e.dmg, e.def.color)
			return
		end
		keepAway(self, e, p, d, clear, e.def.keep, dt)
	end

	local function startCharge(self: any, e: any, p: any, windup: number, reach: number)
		local d = math.max(0.1, math.sqrt((p.x - e.x) ^ 2 + (p.z - e.z) ^ 2))
		e.cx, e.cz = (p.x - e.x) / d, (p.z - e.z) / d
		e.state, e.stateEnd = "windup", self.time + windup
		e.struck = {}
		e.lineId = self:id()
		-- The line ends where cover will stop them.
		local half = { x = self.T.Half.x - e.radius, z = self.T.Half.z - e.radius }
		local t = self.Geo.cast(e.x, e.z, e.x + e.cx * reach, e.z + e.cz * reach, self.boxes, e.radius, half) or 1
		self.emit("line", { id = e.lineId, x = e.x, z = e.z, dx = e.cx, dz = e.cz, len = reach * t + e.radius, w = e.radius * 2, time = windup })
	end

	local function stepCharge(self: any, e: any, speed: number, dt: number)
		-- Not slowed by chill, so the line on the ground is always honest.
		e.x, e.z = self.Geo.resolve(e.x + e.cx * speed * dt, e.z + e.cz * speed * dt, e.radius, self.boxes, self.T.Half)
		for key, p in self.players do
			if not e.struck[key] and (p.x - e.x) ^ 2 + (p.z - e.z) ^ 2 < (e.radius + self.T.PlayerRadius) ^ 2 and self:canHit(p) then
				e.struck[key] = true
				self:hurt(p, e.dmg, e.x, e.z)
			end
		end
	end

	function AI.charge(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.state, e.stateEnd = "charge", self.time + e.def.chargeTime
			end
		elseif e.state == "charge" then
			local x, z = e.x, e.z
			stepCharge(self, e, e.def.chargeSpeed, dt)
			local crashed = (e.x - x) * e.cx + (e.z - z) * e.cz < e.def.chargeSpeed * dt * 0.4
			if crashed and e.def.dizzy then
				-- Ran into a wall and has to shake it off.
				self.emit("ring", { x = e.x + e.cx * e.radius, z = e.z + e.cz * e.radius, r = 3, style = "boom" })
				e.state, e.stateEnd = "rest", self.time + e.def.dizzy
			elseif crashed or self.time >= e.stateEnd then
				if (e.chained or 0) < (e.def.again or 0) then
					-- Bounces straight into another one.
					e.chained = (e.chained or 0) + 1
					startCharge(self, e, p, 0.35, e.def.chargeSpeed * e.def.chargeTime)
				else
					e.chained = 0
					e.state, e.stateEnd = "rest", self.time + e.def.rest
				end
			end
		elseif e.state == "rest" then
			if self.time >= e.stateEnd then
				e.state = "move"
			end
		elseif d < 30 and self.time >= e.nextAttack and not self.Geo.cast(e.x, e.z, p.x, p.z, self.boxes, e.radius, self.T.Open) and myTurn(self, e) then
			local lead = e.def.lead or 0 -- some run at where you are going
			startCharge(self, e, { x = p.x + (p.goX or 0) * lead, z = p.z + (p.goZ or 0) * lead }, e.def.windup, e.def.chargeSpeed * e.def.chargeTime)
		elseif e.def.orbit then
			keepAway(self, e, p, d, d < e.def.orbit + 10, e.def.orbit, dt)
		else
			walkUp(self, e, p, d, dt)
		end
	end

	function AI.bomb(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				self.emit("ring", { x = e.x, z = e.z, r = e.def.blast, style = "enemy" })
				e.state = "move" -- the blast is already on its way
				self:kill(e, nil)
				for _, o in self:enemiesNear(e.x, e.z, e.def.blast - 1) do -- it does not care who is standing there
					if not o.boss then
						self:damage(o, math.max(25, o.maxHp * 0.35), nil, "boom")
					end
				end
			end
		elseif d < e.def.trigger then
			e.state, e.stateEnd = "windup", self.time + e.def.fuse
			e.strike = self:strike(e.x, e.z, e.def.blast, e.def.fuse, e.dmg)
		else
			walkUp(self, e, p, d, dt)
		end
	end

	-- Opens up and breathes a widening cone of cold. It is slow to turn: walk around it.
	function AI.breath(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				local far = e.strikes[#e.strikes]
				self.emit("ring", { x = (e.x + far.x) / 2, z = (e.z + far.z) / 2, r = 6, style = "Frost" })
				e.strikes = nil
				rest(self, e)
			end
		elseif d < e.def.reach and self.time >= e.nextAttack and not self.Geo.cast(e.x, e.z, p.x, p.z, self:cover(), 0.6, self.T.Open) then
			e.state, e.stateEnd, e.strikes = "windup", self.time + e.def.windup, {}
			e.cx, e.cz = (p.x - e.x) / math.max(d, 0.1), (p.z - e.z) / math.max(d, 0.1)
			for i = 1, 3 do
				local x, z = e.x + e.cx * (i * 5 - 0.5), e.z + e.cz * (i * 5 - 0.5)
				if i > 1 and self.Geo.cast(e.x, e.z, x, z, self:cover(), 0, self.T.Half) then
					break
				end
				local s = self:strike(x, z, 2 + i, e.def.windup, e.dmg)
				s.slow = 1.2
				table.insert(e.strikes, s)
			end
		elseif d > e.radius + 4 then
			walkUp(self, e, p, d, dt)
		end
	end

	-- Hangs back and plays: everyone near it speeds up, and standing right next to it hurts. Shoot it first.
	function AI.hype(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.strike = nil
				rest(self, e)
				local ids = {}
				for _, o in self:enemiesNear(e.x, e.z, e.def.range) do
					if o.kind ~= e.kind and not o.boss then
						o.hypeUntil = self.time + e.def.hypeTime
						o.nextAttack = math.min(o.nextAttack, self.time + 0.9)
						table.insert(ids, o.id)
					end
				end
				self.emit("hype", { id = e.id, x = e.x, z = e.z, r = e.def.range, time = e.def.hypeTime, ids = ids })
			end
			return
		end
		if self.time >= e.nextAttack then
			local crowd = d < e.def.blast + 2
			for _, o in self:enemiesNear(e.x, e.z, e.def.range) do
				crowd = crowd or o.kind ~= e.kind and not o.boss
			end
			if crowd and myTurn(self, e) then
				e.state, e.stateEnd = "windup", self.time + e.def.windup
				e.strike = self:strike(e.x, e.z, e.def.blast, e.def.windup, e.dmg)
				return
			end
		end
		keepAway(self, e, p, d, d < e.def.keep + 8, e.def.keep, dt)
	end

	------------------------------------------------------------ boss

	local Boss = {} :: any

	function Boss.fan(self: any, e: any, p: any)
		for burst = 0, e.bossPhase do
			self:after(burst * 0.35, function()
				local target = self:nearestPlayer(e.x, e.z)
				if target and not e.dead then
					local a = math.atan2(target.z - e.z, target.x - e.x)
					for i = -2, 2 do
						self:shoot(e.x, e.z, a + math.rad(13) * i, 29, e.dmg, 0.9)
					end
				end
			end)
		end
		return 0.35 * e.bossPhase + 1.1
	end

	function Boss.slam(self: any, e: any)
		for n = 0, e.bossPhase - 1 do
			self:after(n * 0.45, function()
				if e.dead then
					return
				end
				for _, target in self.players do
					if target.core and not target.down then
						self:strike(target.x, target.z, 10, 0.85, e.dmg * 1.7)
					end
				end
			end)
		end
		return 1.3 + 0.45 * (e.bossPhase - 1)
	end

	function Boss.ring(self: any, e: any)
		local count = 14 + e.bossPhase * 4
		for burst = 0, e.bossPhase - 1 do
			self:after(burst * 0.55, function()
				if not e.dead then
					for i = 1, count do
						self:shoot(e.x, e.z, (i + burst * 0.5) / count * math.pi * 2, 24, e.dmg, 0.9)
					end
				end
			end)
		end
		return 1.2 + 0.55 * (e.bossPhase - 1)
	end

	function Boss.summon(self: any, e: any)
		for _ = 1, 2 + e.bossPhase do
			local x, z = self:spawnPoint()
			self:queueSpawn(e.def.minion, false, x, z, 0.9)
		end
		return 1.5
	end

	-- Big slow sawblades.
	function Boss.saws(self: any, e: any)
		for i = 0, 3 + e.bossPhase * 2 do
			self:after(i * 0.16, function()
				local target = self:nearestPlayer(e.x, e.z)
				if target and not e.dead then
					local a = math.atan2(target.z - e.z, target.x - e.x)
					self:shoot(e.x, e.z, a + (i % 3 - 1) * 0.4, 26, e.dmg * 1.2, 2)
				end
			end)
		end
		return 1.6 + 0.32 * e.bossPhase
	end

	-- Shockwave of circles spreading outward.
	function Boss.quake(self: any, e: any)
		local x, z = e.x, e.z
		for ring = 1, 3 do
			self:after((ring - 1) * 0.4, function()
				if not e.dead then
					local count = 5 * ring
					for i = 1, count do
						local a = i / count * math.pi * 2 + ring
						self:strike(x + math.cos(a) * ring * 10, z + math.sin(a) * ring * 10, 4.5, 0.8, e.dmg * 1.4)
					end
				end
			end)
		end
		return 2.2
	end

	function Boss.lasers(self: any, e: any)
		for burst = 0, e.bossPhase - 1 do
			self:after(burst * 0.7, function()
				local target = self:nearestPlayer(e.x, e.z)
				if target and not e.dead then
					local a = math.atan2(target.z - e.z, target.x - e.x)
					local arms = 2 + e.bossPhase
					for i = 0, arms - 1 do
						self:laser(e.x, e.z, a + i / arms * math.pi * 2, 110, 3.2, 0.9, e.dmg * 1.6)
					end
				end
			end)
		end
		return 1.4 + 0.7 * (e.bossPhase - 1)
	end

	function Boss.blink(self: any, e: any)
		local x, z = self:spawnPoint()
		x, z = self.Geo.resolve(x * 0.7, z * 0.6, e.radius, self.boxes, self.T.Half)
		self.emit("ring", { x = e.x, z = e.z, r = 8, style = "enemy" })
		self.emit("warn", { x = x, z = z, time = 0.5, r = 6 })
		e.shieldUntil = self.time + 0.5
		self:after(0.5, function()
			if not e.dead then
				e.x, e.z = x, z
				e.history = {}
				self.emit("warp", { id = e.id })
			end
		end)
		return 0.9
	end

	function Boss.rain(self: any, e: any)
		for i = 1, 6 + e.bossPhase * 4 do
			self:after(i * 0.1, function()
				if e.dead then
					return
				end
				local target = self:nearestPlayer(e.x, e.z)
				local x, z = (self:rand() * 2 - 1) * 44, (self:rand() * 2 - 1) * 24
				if target and i % 3 == 0 then
					x, z = target.x, target.z
				end
				self:strike(x, z, 5.5, 0.85, e.dmg * 1.4)
			end)
		end
		return 1.8 + 0.3 * e.bossPhase
	end

	function Boss.spiral(self: any, e: any)
		local start = self:rand() * math.pi * 2
		for i = 0, 24 do
			self:after(i * 0.1, function()
				if not e.dead then
					for arm = 0, 2 do
						self:shoot(e.x, e.z, start + i * 0.21 + arm * math.pi * 2 / 3, 25, e.dmg, 0.9)
					end
				end
			end)
		end
		return 3.2
	end

	-- Rat King: a wall of sewage crosses the room. One gap.
	function Boss.flood(self: any, e: any)
		local side = if self:rand() < 0.5 then 1 else -1
		for wave = 0, e.bossPhase - 1 do
			self:after(wave * 1.5, function()
				local gap = math.floor(self:rand() * 5)
				for col = 0, 8 do
					self:after(col * 0.16, function()
						if e.dead then
							return
						end
						for row = 0, 4 do
							if row ~= gap and row ~= gap + 1 then
								self:strike((col - 4) * 10.6 * side, (row - 2) * 11.2, 5.2, 0.95, e.dmg * 1.3)
							end
						end
					end)
				end
			end)
		end
		return 2.4 + 1.5 * (e.bossPhase - 1)
	end

	-- Lady Luck: two hands of cards that sweep past each other.
	function Boss.cards(self: any, e: any, p: any)
		local a = math.atan2(p.z - e.z, p.x - e.x)
		local count = 9 + e.bossPhase * 3
		for i = 0, count do
			self:after(i * 0.09, function()
				if not e.dead then
					local sweep = math.rad(-75 + 150 * i / count)
					for _, dir in { 1, -1 } do
						self:shoot(e.x, e.z, a + sweep * dir, 30, e.dmg, 0.9, "card")
					end
				end
			end)
		end
		return 1.2 + count * 0.09
	end

	-- Throws a die: the spots land in the pattern it shows.
	local PIPS = { { { 0, 0 } }, { { -1, -1 }, { 1, 1 } }, { { -1, -1 }, { 0, 0 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } } }
	function Boss.dice(self: any, e: any)
		for n = 0, e.bossPhase do
			self:after(n * 0.6, function()
				local target = self:nearestPlayer(e.x, e.z)
				if target and not e.dead then
					local x, z = target.x, target.z
					for _, pip in PIPS[self:randInt(3, 6)] do
						self:strike(x + pip[1] * 8, z + pip[2] * 7, 4, 0.85, e.dmg * 1.4)
					end
				end
			end)
		end
		return 1.3 + 0.6 * e.bossPhase
	end

	-- The reels stop on a number: that many rings of coins, each with a gap to stand in.
	function Boss.jackpot(self: any, e: any)
		local reel = self:randInt(1, 1 + e.bossPhase)
		self.emit("jackpot", { id = e.id, n = reel })
		for ring = 1, reel do
			self:after(0.5 + ring * 0.55, function()
				if not e.dead then
					local gap = self:randInt(0, 25)
					for i = 0, 25 do
						if (i - gap) % 26 > 3 then
							self:shoot(e.x, e.z, i / 26 * math.pi * 2, 21, e.dmg, 0.9, "chip")
						end
					end
				end
			end)
		end
		return 1.6 + 0.55 * reel
	end

	-- Mother Thorn: bullets open like a flower.
	function Boss.petals(self: any, e: any)
		for burst = 0, e.bossPhase - 1 do
			self:after(burst * 0.7, function()
				if not e.dead then
					local turn = self:rand() * math.pi
					for i = 0, 34 do
						local a = i / 35 * math.pi * 2
						self:shoot(e.x, e.z, a + turn, 15 + 12 * math.abs(math.sin(a * 2.5)), e.dmg, 0.8, "petal")
					end
				end
			end)
		end
		return 1.4 + 0.7 * (e.bossPhase - 1)
	end

	-- Thorns race along the floor towards everyone.
	function Boss.roots(self: any, e: any)
		for n = 0, e.bossPhase do
			self:after(n * 0.55, function()
				if e.dead then
					return
				end
				for _, target in self.players do
					if target.core and not target.down then
						local a = math.atan2(target.z - e.z, target.x - e.x)
						for i = 1, 11 do
							self:after(i * 0.05, function()
								local x, z = e.x + math.cos(a) * (3 + i * 5), e.z + math.sin(a) * (3 + i * 5)
								if not e.dead and math.abs(x) < self.T.Half.x and math.abs(z) < self.T.Half.z then
									self:strike(x, z, 3.2, 0.75, e.dmg * 1.3)
								end
							end)
						end
					end
				end
			end)
		end
		return 1.6 + 0.55 * e.bossPhase
	end

	-- The Stowaway: a ring of bullets closes in around you. Slip out through the gap.
	function Boss.collapse(self: any, e: any)
		for burst = 0, e.bossPhase - 1 do
			self:after(burst * 1.1, function()
				local target = self:nearestPlayer(e.x, e.z)
				if not target or e.dead then
					return
				end
				local x, z, gap = target.x, target.z, self:rand() * math.pi * 2
				self.emit("warn", { x = x, z = z, time = 0.7, r = 20, danger = true })
				self:after(0.7, function()
					if e.dead then
						return
					end
					for i = 0, 19 do
						local a = i / 20 * math.pi * 2
						local bx, bz = x + math.cos(a) * 20, z + math.sin(a) * 20
						if math.cos(a - gap) < 0.7 and math.abs(bx) < self.T.Half.x and math.abs(bz) < self.T.Half.z then
							self:shoot(bx, bz, a + math.pi, 15, e.dmg, 0.9)
						end
					end
				end)
			end)
		end
		return 1.9 + 1.1 * (e.bossPhase - 1)
	end

	-- Old Swallower: down into the sand, after you, and up under your feet. Again for every phase it is in.
	function Boss.burrow(self: any, e: any)
		e.state, e.stateEnd, e.dives = "under", self.time + 1.3, e.bossPhase
		self.emit("dig", { x = e.x, z = e.z })
		return 0.5
	end

	local function stepBurrow(self: any, e: any, p: any, dt: number)
		if e.state ~= "up" then
			e.shieldUntil = self.time + 0.12
		end
		if e.state == "under" then
			local dx, dz = p.x - e.x, p.z - e.z
			local d = math.sqrt(dx * dx + dz * dz)
			local step = math.min(d, e.def.digSpeed * dt) / math.max(d, 0.1)
			e.x, e.z = self.Geo.resolve(e.x + dx * step, e.z + dz * step, e.radius, {}, self.T.Half)
			if self.time >= e.stateEnd then
				e.x, e.z = self.Geo.resolve(e.x, e.z, e.radius, self.boxes, self.T.Half)
				e.state, e.stateEnd = "rise", self.time + 0.75
				self:strike(e.x, e.z, 9, 0.75, e.dmg * 1.6)
			end
		elseif self.time >= e.stateEnd then
			if e.state == "rise" then
				self.emit("dig", { x = e.x, z = e.z, up = true })
				local count, turn = 10 + e.bossPhase * 3, self:rand() * math.pi
				for i = 1, count do
					self:shoot(e.x, e.z, turn + i / count * math.pi * 2, 22, e.dmg, 0.9, "clod")
				end
				e.dives -= 1
				e.state, e.stateEnd = "up", self.time + 1.1
			elseif e.dives > 0 then
				e.state, e.stateEnd = "under", self.time + 1
				self.emit("dig", { x = e.x, z = e.z })
			else
				e.state, e.nextAttack = "move", self.time + 0.9
			end
		end
	end

	function Boss.spit(self: any, e: any)
		for i = 1, 3 + 2 * e.bossPhase do
			self:after(0.3 + i * 0.13, function()
				local target = self:nearestPlayer(e.x, e.z)
				if target and not e.dead then
					local a, off = self:rand() * math.pi * 2, if i % 3 == 1 then 0 else 4 + self:rand() * 8
					local x, z = self.Geo.resolve(target.x + math.cos(a) * off, target.z + math.sin(a) * off, 0.5, {}, self.T.Half)
					self.emit("goo", { x1 = e.x, z1 = e.z - 9, x2 = x, z2 = z, time = 0.95, r = 5, style = "sand" })
					self:strike(x, z, 5, 0.95, e.dmg * 1.3)
				end
			end)
		end
		return 1.8 + 0.26 * e.bossPhase
	end

	-- The floor runs towards its mouth. Walk away from it, then get clear of the bite.
	function Boss.quicksand(self: any, e: any)
		self.emit("pull", { x = e.x, z = e.z, time = 2.6, power = 8 + e.bossPhase })
		for i = 1, 5 do
			self:after(i * 0.4, function()
				if not e.dead then
					for k = 1, 5 do
						self:shoot(e.x, e.z, k / 5 * math.pi * 2 + i * 0.35, 18, e.dmg, 0.9, "clod")
					end
				end
			end)
		end
		self:after(1.5, function()
			if not e.dead then
				self:strike(e.x, e.z, 13, 1.1, e.dmg * 1.9)
			end
		end)
		return 3.4
	end

	function Boss.charge(self: any, e: any, p: any)
		startCharge(self, e, p, if e.def.chargeSpeed > 65 then 0.6 else 0.8, 0.7 * e.def.chargeSpeed)
		return 1.9
	end

	-- These start firing at once, so the boss rears back first. The others draw their own warnings.
	local TELL: { [string]: boolean } = { fan = true, ring = true, spiral = true, saws = true, cards = true, petals = true }
	local TELL_TIME = 0.4

	function AI.boss(self: any, e: any, p: any, d: number, dt: number)
		local frac = e.hp / e.maxHp
		local phase = if e.small then (if frac > 0.5 then 1 else 2) elseif frac > 0.66 then 1 elseif frac > 0.33 then 2 else 3
		if phase > e.bossPhase and e.state == "move" then
			e.bossPhase, e.step = phase, 0
			e.shieldUntil = self.time + 1.2
			e.nextAttack = self.time + 1.4
			self.emit("bossPhase", { phase = phase, x = e.x, z = e.z })
			return
		end
		if e.state == "under" or e.state == "rise" or e.state == "up" then
			stepBurrow(self, e, p, dt)
			return
		end
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				if e.pending then
					local wait = Boss[e.pending](self, e, p)
					e.state, e.pending = "move", nil
					e.nextAttack = self.time + math.max(0.3, wait * e.hurry - TELL_TIME)
				else
					e.state, e.stateEnd = "charge", self.time + 0.7
				end
			end
			return
		elseif e.state == "charge" then
			stepCharge(self, e, e.def.chargeSpeed, dt)
			if self.time >= e.stateEnd then
				e.state = "move"
			end
			return
		end
		if self.time >= e.nextAttack then
			local pattern = e.def.patterns[e.bossPhase]
			e.step = e.step % #pattern + 1
			e.hurry = (if e.bossPhase == 3 then 0.85 else 1) * (if self.nightmare then self.defs.Run.Nightmare.bossWait else 1)
			if TELL[pattern[e.step]] then
				e.state, e.stateEnd, e.pending, e.cx = "windup", self.time + TELL_TIME, pattern[e.step], nil
				return
			end
			local wait = Boss[pattern[e.step]](self, e, p)
			e.nextAttack = self.time + wait * e.hurry
			if e.state == "move" then
				e.castUntil = self.time + 0.7 -- rear back while the warnings on the floor fill up, then strike
			end
			return
		end
		if d > 14 and self.time >= e.shieldUntil then
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	------------------------------------------------------------ per-step

	function Sim:stepEnemies(dt: number)
		for _, p in self.players do -- where each player is heading, for enemies that aim ahead
			local vx, vz = (p.x - (p.wasX or p.x)) / dt, (p.z - (p.wasZ or p.z)) / dt
			if vx * vx + vz * vz < 40 ^ 2 then -- not a dash or a door
				p.goX, p.goZ = (p.goX or 0) * 0.8 + vx * 0.2, (p.goZ or 0) * 0.8 + vz * 0.2
			end
			p.wasX, p.wasZ = p.x, p.z
		end
		-- The last ones come and find you.
		if self.enemyCount <= 2 and self.pendingSpawns == 0 and #self.reserve == 0 and not self.boss then
			self.huntAt = self.huntAt or self.time + 2
			self.hunting = self.time >= self.huntAt
		else
			self.huntAt, self.hunting = nil, false
		end
		for _, e in table.clone(self.enemies) do
			if e.dead then
				continue
			end
			if self:isFrozen(e) then
				-- Freezing interrupts wind-ups, including a lit Volatile.
				self:cancelAttack(e)
			else
				if e.trait == "shield" and self.time >= e.shieldNext then
					e.shieldUntil, e.shieldNext = self.time + 1, self.time + 5
				end
				local p, d = self:nearestPlayer(e.x, e.z)
				if p then
					e.face = if e.state == "windup" and e.cx and e.def.ai ~= "melee" then math.atan2(e.cz, e.cx) else math.atan2(p.z - e.z, p.x - e.x)
					AI[e.def.ai](self, e, p, d, dt)
				end
			end
		end
		self:separate()
		for _, e in self.enemies do
			table.insert(e.history, 1, { e.x, e.z })
			e.history[14] = nil
		end
		self:stepAttacks(dt)
	end
end
