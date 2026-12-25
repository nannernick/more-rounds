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
		local hp = d.hp * coop * (if d.boss then self:chapterHp() / run.EnemyHp else self:chapterHp()) * (1 + (if d.boss then run.BossHpPerFloor else run.HpPerFloor) * (self.floor - 1)) * (dark and dark.hp or 1)
			* (if small then run.SmallBossHp elseif d.boss then run.BigBossHp else 1 + run.HpPerRoom * self.cleared) * (el and el.hp or 1) * (if mini then 0.35 else 1)
		local e = {
			id = self:id(), kind = kind, def = d, boss = d.boss, elite = elite or false,
			x = x, z = z, face = 0, hp = hp, maxHp = hp,
			radius = d.radius * (el and el.scale or 1) * (if mini then 0.7 else 1), dmg = d.damage * (if d.boss then 1 else run.EnemyDamage) * (el and el.damage or 1) * (if mini then 0.7 else 1) * (1 + run.DamagePerFloor * (self.floor - 1) + run.DamagePerChapter * (self.chapter - 1)) * (dark and dark.damage or 1),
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
			e.bossPhase, e.step, e.nextAttack = 1, 0, self.time + 1.8
		end
		self.emit("spawn", self:enemyInfo(e))
		for _, p in self.players do
			if p.core then
				self:discover(p, kind)
			end
		end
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
			e.x, e.z = self.Geo.resolve(e.x, e.z, e.radius, if e.fly then {} else self.boxes, self.T.Half)
		end
	end

	------------------------------------------------------------ behaviors

	local AI = {} :: any

	-- Training targets just stand there.
	function AI.dummy() end

	-- Ranged and charging attacks take turns, so a full room is a rhythm and not one wall of shots.
	local function myTurn(self: any, e: any): boolean
		if self.time < e.nextAttack or self.time < (self.volleyAt or 0) then
			return false
		end
		self.volleyAt = self.time + 0.2 * math.min(1, 8 / math.max(1, self.enemyCount))
		return true
	end

	local function rest(self: any, e: any)
		e.state = "move"
		e.nextAttack = self.time + e.def.interval / self.defs.Run.EnemyHaste * (0.8 + self:rand() * 0.4)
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
								self:shoot(e.x, e.z, a, e.def.shotSpeed * self.defs.Run.EnemyHaste, e.dmg, 0.8, e.def.shot)
							end
						end)
					else
						self:shoot(e.x, e.z, a, e.def.shotSpeed * self.defs.Run.EnemyHaste, e.dmg, 0.8, e.def.shot)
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
					self:shoot(e.x, e.z, start + i / e.def.ring * math.pi * 2, e.def.shotSpeed * self.defs.Run.EnemyHaste, e.dmg, 0.8)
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
		e.x, e.z = self.Geo.resolve(e.x + e.cx * speed * dt, e.z + e.cz * speed * dt, e.radius, if e.fly then {} else self.boxes, self.T.Half)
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
					e.state, e.stateEnd = "rest", self.time + e.def.rest / self.defs.Run.EnemyHaste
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
	-- An attack returns how long the boss waits before its next one, and optionally a part of that which rage cannot shorten
	-- (its last warning must have landed by then). Every attack is either announced by the boss rearing back (TELL) or by marks on the floor.

	local Boss = {} :: any

	-- Like Sim:after, but dropped when the boss dies or changes phase.
	local function cue(self: any, e: any, delay: number, fn: () -> ())
		local cast = e.cast
		self:after(delay, function()
			if not e.dead and e.cast == cast then
				fn()
			end
		end)
	end

	-- Holds the wind-up pose; the strike pose follows by itself. Lets go just before the hit, because clients see bosses a moment late.
	local function rear(self: any, e: any, time: number)
		e.castUntil = self.time + time - 0.12
	end

	local function standing(self: any): { any }
		local list = {}
		for _, p in self.players do
			if p.core and not p.down then
				table.insert(list, p)
			end
		end
		return list
	end

	-- Someone to aim at. Takes turns, so in co-op nobody is safe and nobody gets everything.
	local function target(self: any, e: any): any
		local list = standing(self)
		e.turn = (e.turn or self:randInt(0, 3)) + 1
		return list[e.turn % math.max(1, #list) + 1]
	end

	-- For bullets that do not come out of the boss: never on top of somebody.
	local function clearOf(self: any, x: number, z: number, room: number): boolean
		for _, p in standing(self) do
			if (p.x - x) ^ 2 + (p.z - z) ^ 2 < room * room then
				return false
			end
		end
		return true
	end

	-- A bullet that stops after `reach` studs.
	local function shootTo(self: any, x: number, z: number, a: number, speed: number, dmg: number, reach: number, look: string?)
		self:shoot(x, z, a, speed, dmg, 0.9, look)
		local b, log = self.bullets[#self.bullets], self.bulletLog[#self.bulletLog]
		b.life = math.min(b.life, reach / speed)
		log[6] = b.life
	end

	-- Worn out after something big: the time to hit back.
	local function daze(self: any, e: any, time: number)
		e.state, e.stateEnd, e.castUntil = "dazed", self.time + time, 0
		e.rested = true
		self.emit("daze", { id = e.id, time = time })
	end

	-- How far it can go in a direction before a wall or crate stops it.
	local function freePath(self: any, e: any, a: number, boxes: any): number
		local half, pad = self.T.Half, e.radius - 0.3
		return 130 * (self.Geo.cast(e.x, e.z, e.x + math.cos(a) * 130, e.z + math.sin(a) * 130, boxes, pad, { x = half.x - pad, z = half.z - pad }) or 1)
	end

	-- Charges `reach` studs towards (x, z), then calls finish.
	local function rush(self: any, e: any, x: number, z: number, windup: number, reach: number, finish: (() -> ())?)
		e.castUntil = 0
		startCharge(self, e, { x = x, z = z }, windup, reach + e.radius)
		e.rushTime, e.finish = reach / e.def.chargeSpeed, finish
	end

	local function hop(self: any, e: any, x: number, z: number, time: number)
		self.emit("ring", { x = e.x, z = e.z, r = 8, style = "enemy" })
		self.emit("warn", { x = x, z = z, time = time, r = 6 })
		e.shieldUntil = self.time + time
		cue(self, e, time, function()
			e.x, e.z, e.history = x, z, {}
			self.emit("warp", { id = e.id })
		end)
	end

	-- Fills up to a limit instead of piling on, so a slow fight does not drown you.
	function Boss.summon(self: any, e: any)
		local cap = 3 + e.bossPhase + 2 * (#standing(self) - 1)
		for _ = 1, math.min(2 + e.bossPhase, cap - (self.enemyCount - 1 + self.pendingSpawns)) do
			local x, z = self:spawnPoint()
			self:queueSpawn(e.def.minion, false, x, z, 0.9)
		end
		return 1.5
	end

	------------------------------ The Warden: locks you up

	function Boss.volley(self: any, e: any)
		for burst = 0, e.bossPhase do
			cue(self, e, burst * 0.45, function()
				local p = target(self, e)
				if p then
					rear(self, e, 0.4)
					local a = math.atan2(p.z - e.z, p.x - e.x)
					for i = -2, 2 do
						self:shoot(e.x, e.z, a + math.rad(13) * i, 31, e.dmg, 0.9)
					end
				end
			end)
		end
		return 0.45 * e.bossPhase + 1.1
	end

	-- Bars come down around everyone, then the floor of the cell goes. Wait for the bars, then get out.
	function Boss.cell(self: any, e: any)
		local cells = math.min(2, e.bossPhase)
		for n = 0, cells - 1 do
			cue(self, e, n * 2, function()
				rear(self, e, 1)
				local made = {}
				for _, p in standing(self) do
					local x, z, shared = p.x, p.z, false
					for _, c in made do
						shared = shared or (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 14 * 14
					end
					if not shared then
						table.insert(made, { x, z })
						for _, side in { -9, 9 } do
							self:laser(x + side, z - 10, math.pi / 2, 20, 2, 1, e.dmg * 1.2, e.def.color)
							self:laser(x - 10, z + side, 0, 20, 2, 1, e.dmg * 1.2, e.def.color)
						end
						cue(self, e, 0.6, function()
							self:strike(x, z, 8, 1.3, e.dmg * 1.7)
						end)
					end
				end
			end)
		end
		return 2.2 + 2 * (cells - 1), 1.9 + 2 * (cells - 1)
	end

	-- The ball on its chain goes around him, further out each time. Right next to him it cannot reach you.
	function Boss.ball(self: any, e: any)
		local x, z, p = e.x, e.z, target(self, e)
		if not p then
			return 0.5
		end
		local start, dir = math.atan2(p.z - z, p.x - x) - 1.2, e.side
		e.still = self.time + 1.1 * e.bossPhase
		for lap = 1, e.bossPhase do
			cue(self, e, (lap - 1) * 1.1, function()
				rear(self, e, 0.8)
				local out = 2 + lap * 11
				local steps = math.ceil(out * math.pi * 2 / 7)
				for i = 0, steps - 1 do
					cue(self, e, i / steps, function()
						local a = start + dir * (if lap % 2 == 0 then -1 else 1) * i / steps * math.pi * 2
						local bx, bz = x + math.cos(a) * out, z + math.sin(a) * out
						if math.abs(bx) < self.T.Half.x + 3 and math.abs(bz) < self.T.Half.z + 3 then
							self:strike(bx, bz, 4.6, 0.8, e.dmg * 1.5)
						end
					end)
				end
			end)
		end
		return 1.1 * e.bossPhase + 0.8, 1.1 * e.bossPhase + 0.4
	end

	-- Walls of bars cross the room. Each has one open door, never far from the last one.
	function Boss.lockdown(self: any, e: any)
		local side = if self:rand() < 0.5 then 1 else -1
		local half, p = self.T.Half, target(self, e)
		local x, door = side * (half.x - 1), math.clamp(if p then p.z else 0, -18, 18)
		e.still = self.time + 5
		self.emit("line", { id = self:id(), x = x, z = -half.z, dx = 0, dz = 1, len = half.z * 2, w = 5, time = 1 })
		for wall = 0, 3 do
			cue(self, e, 0.6 + wall * 1.25, function()
				rear(self, e, 0.4)
			end)
			cue(self, e, 1 + wall * 1.25, function()
				if wall > 0 then
					door = math.clamp(door + (self:rand() * 2 - 1) * 14, -20, 20)
				end
				for i = 0, 13 do
					local z = -26 + i * 4
					if math.abs(z - door) > 7 and clearOf(self, x, z, 5) then
						self:shoot(x, z, if side > 0 then math.pi else 0, 21, e.dmg * 1.2, 0.9, "bar")
					end
				end
			end)
		end
		cue(self, e, 5, function()
			daze(self, e, 2)
		end)
		return 6, 6
	end

	function Boss.charge(self: any, e: any, p: any)
		local reach = math.min(43, freePath(self, e, math.atan2(p.z - e.z, p.x - e.x), if e.def.digSpeed then {} else self.boxes))
		rush(self, e, p.x, p.z, 0.8, reach)
		return 1.9
	end

	------------------------------ The Grinder: a bull. Let it hit the wall

	function Boss.ram(self: any, e: any)
		local left = e.bossPhase
		local function go(windup: number)
			local p = target(self, e)
			if not p then
				return
			end
			left -= 1
			rush(self, e, p.x, p.z, windup, freePath(self, e, math.atan2(p.z - e.z, p.x - e.x), self.boxes), function()
				self.emit("crash", { x = e.x + e.cx * e.radius, z = e.z + e.cz * e.radius })
				if left > 0 then
					go(0.75)
					return
				end
				if e.bossPhase > 1 then
					-- Scrap flies back off the wall.
					local back = math.atan2(-e.cz, -e.cx)
					for i = -3, 3 do
						self:shoot(e.x, e.z, back + i * 0.36, 20, e.dmg, 0.9)
					end
				end
				daze(self, e, 1.7)
			end)
		end
		go(0.9)
		return 1
	end

	-- Big slow sawblades. They come back off the walls once.
	function Boss.saws(self: any, e: any)
		local half = self.T.Half
		for i = 0, 2 + e.bossPhase do
			cue(self, e, i * 0.3, function()
				local p = target(self, e)
				if not p then
					return
				end
				rear(self, e, 0.3)
				local a = math.atan2(p.z - e.z, p.x - e.x) + (i % 3 - 1) * 0.4
				self:shoot(e.x, e.z, a, 26, e.dmg * 1.2, 2)
				local b = self.bullets[#self.bullets]
				cue(self, e, b.life, function()
					local x, z = b.x + b.vx * (b.life - 0.05), b.z + b.vz * (b.life - 0.05)
					local vx, vz = -b.vx, -b.vz
					if math.abs(x) > half.x - 2 then
						vz = b.vz
					elseif math.abs(z) > half.z - 2 then
						vx = b.vx
					end
					if clearOf(self, x, z, 6) then
						self:shoot(x, z, math.atan2(vz, vx), 22, e.dmg * 1.2, 2)
					end
				end)
			end)
		end
		return 2 + 0.3 * e.bossPhase
	end

	-- Shockwave of circles spreading outward.
	function Boss.quake(self: any, e: any)
		local x, z = e.x, e.z
		for ring = 1, 3 do
			cue(self, e, (ring - 1) * 0.4, function()
				rear(self, e, 0.4)
				local count = 5 * ring
				for i = 1, count do
					local a = i / count * math.pi * 2 + ring
					self:strike(x + math.cos(a) * ring * 10, z + math.sin(a) * ring * 10, 4.5, 0.8, e.dmg * 1.4)
				end
			end)
		end
		return 2.2, 1.7
	end

	-- The whole floor is a press: every other lane comes down, then the ones in between.
	function Boss.press(self: any, e: any)
		local first = self:randInt(0, 1)
		e.still = self.time + 4
		for beat = 0, 3 do
			cue(self, e, beat, function()
				rear(self, e, 1)
				for lane = 0, 5 do
					if (lane + beat + first) % 2 == 0 then
						self:laser(-40 + lane * 16, -self.T.Half.z, math.pi / 2, self.T.Half.z * 2, 15, 1, e.dmg * 1.7, e.def.color)
					end
				end
			end)
		end
		cue(self, e, 4.2, function()
			daze(self, e, 1.8)
		end)
		return 5, 5
	end

	------------------------------ Motherboard: everything on a grid

	-- Lines sweep over the room and leave lanes to stand in, then the lanes swap.
	function Boss.scan(self: any, e: any)
		local half = self.T.Half
		local function down(shift: number)
			for i = 0, 8 do
				cue(self, e, i * 0.09, function()
					local x = -48 + shift + i * 12
					if x < half.x then
						self:laser(x, -half.z, math.pi / 2, half.z * 2, 3, 1, e.dmg * 1.5, e.def.color)
					end
				end)
			end
		end
		local function across(shift: number)
			for i = 0, 4 do
				cue(self, e, i * 0.09, function()
					self:laser(-half.x, -28 + shift + i * 12, 0, half.x * 2, 3, 1, e.dmg * 1.5, e.def.color)
				end)
			end
		end
		local passes = 1 + e.bossPhase
		for n = 0, passes - 1 do
			cue(self, e, n * 1.35, function()
				rear(self, e, 1)
				if e.bossPhase == 3 then
					down(n % 2 * 6)
					across(2 + n % 2 * 6)
				elseif n == 1 and e.bossPhase == 2 then
					across(4)
				else
					down(if n == 0 then 0 else 6)
				end
			end)
		end
		return 1.35 * passes + 0.9, 1.35 * passes + 0.4
	end

	-- A checkerboard of tiles, then the other half of it.
	function Boss.defrag(self: any, e: any)
		local first, beats = self:randInt(0, 1), 1 + e.bossPhase
		for beat = 0, beats - 1 do
			cue(self, e, beat * 1.05, function()
				rear(self, e, 0.95)
				for col = 0, 7 do
					for row = 0, 3 do
						if (col + row + beat + first) % 2 == 0 then
							self:strike(-42 + col * 12, -21 + row * 14, 6, 0.95, e.dmg * 1.4)
						end
					end
				end
			end)
		end
		return 1.05 * beats + 0.6, 1.05 * beats
	end

	function Boss.lasers(self: any, e: any)
		for burst = 0, e.bossPhase - 1 do
			cue(self, e, burst * 0.95, function()
				local p = target(self, e)
				if p then
					rear(self, e, 0.9)
					e.still = self.time + 0.9
					local a, arms = math.atan2(p.z - e.z, p.x - e.x), 2 + e.bossPhase
					for i = 0, arms - 1 do
						self:laser(e.x, e.z, a + i / arms * math.pi * 2, 110, 3.2, 0.9, e.dmg * 1.6, e.def.color)
					end
				end
			end)
		end
		return 1.4 + 0.95 * (e.bossPhase - 1), 0.95 * e.bossPhase
	end

	function Boss.blink(self: any, e: any)
		local x, z = self:spawnPoint()
		x, z = self.Geo.resolve(x * 0.7, z * 0.6, e.radius, self.boxes, self.T.Half)
		hop(self, e, x, z, 0.5)
		return 0.9, 0.7
	end

	-- She freezes in the middle and her beams go around like a loading wheel, then back. Walk with them.
	function Boss.crash(self: any, e: any)
		local start, dir = self:rand() * math.pi * 2, e.side
		hop(self, e, 0, 0, 0.6)
		e.still = self.time + 8
		local at, angle = 0.7, start
		for step = 1, 24 do
			if step == 13 then
				at += 0.6
				dir = -dir
			end
			local a = angle
			cue(self, e, at, function()
				rear(self, e, 0.75)
				for arm = 0, 2 do
					self:laser(e.x, e.z, a + arm * math.pi * 2 / 3, 110, 3, 0.75, e.dmg * 1.5, "#6aa8ff")
				end
			end)
			angle += dir * math.rad(9.5)
			at += 0.24
		end
		cue(self, e, at + 0.8, function()
			daze(self, e, 2.2)
		end)
		return at + 1.5, at + 1.5
	end

	------------------------------ The Rat King: the room is his

	-- A wall of sewage crosses the room. One gap, within reach.
	function Boss.flood(self: any, e: any)
		local side = if self:rand() < 0.5 then 1 else -1
		for wave = 0, math.min(2, e.bossPhase) - 1 do
			cue(self, e, wave * 1.7, function()
				rear(self, e, 1.1)
				local p = target(self, e)
				local row0 = if p then math.floor(p.z / 11.2 + 2.5) else 2
				local gap = math.clamp(row0 + self:randInt(-2, 1), 0, 3)
				local dir = if wave == 1 then -side else side -- the second one is the first coming back
				for col = 0, 8 do
					cue(self, e, col * 0.16, function()
						for row = 0, 4 do
							if row ~= gap and row ~= gap + 1 then
								self:strike((col - 4) * 10.6 * dir, (row - 2) * 11.2, 5.2, 1.1, e.dmg * 1.3)
							end
						end
					end)
				end
			end)
		end
		return 2.7 + 1.7 * (math.min(2, e.bossPhase) - 1), 2.4 + 1.7 * (math.min(2, e.bossPhase) - 1)
	end

	-- Rats run in from the wall along the marked lanes. There are seven; `open` and the one after it stay free.
	local function rats(self: any, e: any, open: number, full: number, dir: number)
		local half, lanes = self.T.Half, {}
		for lane = 0, 6 do
			if lane ~= open and lane ~= open + 1 then
				table.insert(lanes, lane)
			end
		end
		while #lanes > full do
			table.remove(lanes, self:randInt(1, #lanes))
		end
		for _, lane in lanes do
			local z, x = -24 + lane * 8, -dir * (half.x - 1)
			self.emit("line", { id = self:id(), x = x, z = z, dx = dir, dz = 0, len = half.x * 2 - 2, w = 3.4, time = 0.9 })
			for i = 0, 5 do
				cue(self, e, 0.9 + i * 0.14, function()
					self:shoot(x, z, if dir > 0 then 0 else math.pi, 34, e.dmg, 0.9, "rat")
				end)
			end
		end
	end

	function Boss.rats(self: any, e: any)
		for n = 0, e.bossPhase - 1 do
			cue(self, e, n * 1.2, function()
				rear(self, e, 0.9)
				rats(self, e, self:randInt(0, 5), 4 + math.min(1, e.bossPhase - 1), if (n + e.id) % 2 == 0 then 1 else -1)
			end)
		end
		return 1.8 + 1.2 * (e.bossPhase - 1), 1.2 * e.bossPhase
	end

	-- All of them. The way through moves over by one lane at a time.
	function Boss.stampede(self: any, e: any)
		local p, dir = target(self, e), if self:rand() < 0.5 then 1 else -1
		local open = math.clamp(if p then math.floor((p.z + 24) / 8) else 3, 0, 5)
		e.still = self.time + 6.5
		for n = 0, 4 do
			cue(self, e, n * 1.25, function()
				rear(self, e, 0.9)
				if n > 0 then
					open = math.clamp(open + (if self:rand() < 0.5 then -1 else 1), 0, 5)
				end
				rats(self, e, open, 5, dir)
			end)
		end
		cue(self, e, 6.4, function()
			daze(self, e, 2)
		end)
		return 7.5, 7.5
	end

	-- Belly flop: he lands where the circle is.
	function Boss.flop(self: any, e: any)
		local p = target(self, e)
		if not p then
			return 0.5
		end
		local a = math.atan2(p.z - e.z, p.x - e.x)
		local reach = math.min(math.sqrt((p.x - e.x) ^ 2 + (p.z - e.z) ^ 2), 40, freePath(self, e, a, self.boxes))
		self:strike(e.x + math.cos(a) * reach, e.z + math.sin(a) * reach, 11, 0.95 + reach / e.def.chargeSpeed, e.dmg * 1.7)
		rush(self, e, p.x, p.z, 0.95, reach, function()
			self.emit("crash", { x = e.x, z = e.z, r = 11 })
			local count = 9 + e.bossPhase * 3
			for i = 1, count do
				self:shoot(e.x, e.z, i / count * math.pi * 2, 21, e.dmg, 0.9)
			end
			daze(self, e, 1)
		end)
		return 1
	end

	------------------------------ Lady Luck: gambles

	-- Two hands of cards that sweep past each other.
	function Boss.cards(self: any, e: any, p: any)
		local a = math.atan2(p.z - e.z, p.x - e.x)
		local count = 9 + e.bossPhase * 3
		e.still = self.time + count * 0.09
		for i = 0, count do
			cue(self, e, i * 0.09, function()
				local sweep = math.rad(-75 + 150 * i / count)
				for _, dir in { 1, -1 } do
					self:shoot(e.x, e.z, a + sweep * dir, 30, e.dmg, 0.9, "card")
				end
			end)
		end
		return 1.2 + count * 0.09
	end

	-- Throws a die: the spots land in the pattern it shows.
	local PIPS = { { { 0, 0 } }, { { -1, -1 }, { 1, 1 } }, { { -1, -1 }, { 0, 0 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } }, { { -1, -1 }, { 1, -1 }, { -1, 0 }, { 1, 0 }, { -1, 1 }, { 1, 1 } } }
	function Boss.dice(self: any, e: any)
		for n = 0, e.bossPhase do
			cue(self, e, n * 0.7, function()
				local p = target(self, e)
				if p then
					local x, z, face = p.x, p.z, self:randInt(3, 6)
					rear(self, e, 0.5)
					self.emit("dice", { x1 = e.x, z1 = e.z - 6, x2 = x, z2 = z, n = face, time = 0.95 })
					for _, pip in PIPS[face] do
						self:strike(x + pip[1] * 8, z + pip[2] * 7, 4, 0.95, e.dmg * 1.4)
					end
				end
			end)
		end
		return 1.3 + 0.7 * e.bossPhase, 0.7 * e.bossPhase + 0.7
	end

	-- `reel` rings of coins, each with a gap to stand in. The gap of the next one is close by.
	local function payout(self: any, e: any, reel: number, step: () -> number)
		local p = target(self, e)
		local gap = (if p then math.atan2(p.z - e.z, p.x - e.x) / math.pi * 13 else 0) - 2 + (self:rand() * 2 - 1) * 4
		e.still = self.time + 0.5 + reel * 0.55
		self.emit("jackpot", { id = e.id, n = reel })
		for ring = 1, reel do
			cue(self, e, 0.2 + ring * 0.55, function()
				rear(self, e, 0.35)
			end)
			cue(self, e, 0.5 + ring * 0.55, function()
				gap += step()
				for i = 0, 25 do
					if (i - gap) % 26 > 4 then
						self:shoot(e.x, e.z, i / 26 * math.pi * 2, 21, e.dmg, 0.9, "chip")
					end
				end
			end)
		end
	end

	-- The reels stop on a number: that many rings are coming.
	function Boss.jackpot(self: any, e: any)
		local reel = self:randInt(1, 1 + e.bossPhase)
		payout(self, e, reel, function()
			return (self:rand() * 2 - 1) * 2
		end)
		return 1.6 + 0.55 * reel
	end

	-- Three sevens. The way out winds around her; follow it. Then she is broke for a while.
	function Boss.sevens(self: any, e: any)
		local dir = e.side
		payout(self, e, 7, function()
			return dir * 1.5
		end)
		cue(self, e, 4.9, function()
			daze(self, e, 2.4)
		end)
		return 6, 6
	end

	------------------------------ Mother Thorn: grows over the floor

	-- Bullets open like a flower, with five clear valleys between the petals.
	function Boss.petals(self: any, e: any)
		for burst = 0, e.bossPhase do
			cue(self, e, math.max(0, burst * 0.8 - 0.35), function()
				rear(self, e, 0.4)
			end)
			cue(self, e, burst * 0.8, function()
				local turn = self:rand() * math.pi
				for i = 0, 34 do
					local a = i / 35 * math.pi * 2
					local open = math.abs(math.sin(a * 2.5))
					if open > 0.3 then
						self:shoot(e.x, e.z, a + turn, 14 + 13 * open, e.dmg, 0.8, "petal")
					end
				end
			end)
		end
		return 1.3 + 0.8 * e.bossPhase
	end

	-- Thorns race along the floor towards everyone.
	function Boss.roots(self: any, e: any)
		for n = 0, e.bossPhase do
			cue(self, e, n * 0.6, function()
				rear(self, e, 0.5)
				for _, p in standing(self) do
					local a = math.atan2(p.z - e.z, p.x - e.x)
					for i = 1, 11 do
						cue(self, e, i * 0.05, function()
							local x, z = e.x + math.cos(a) * (3 + i * 5), e.z + math.sin(a) * (3 + i * 5)
							if math.abs(x) < self.T.Half.x and math.abs(z) < self.T.Half.z then
								self:strike(x, z, 3.2, 0.75, e.dmg * 1.3)
							end
						end)
					end
				end
			end)
		end
		return 1.6 + 0.6 * e.bossPhase, 0.6 * e.bossPhase + 1
	end

	-- Throws seed pods. They land, sit for a moment and burst into six petals.
	function Boss.pods(self: any, e: any)
		for i = 0, 2 + e.bossPhase do
			cue(self, e, i * 0.3, function()
				local p = target(self, e)
				if not p then
					return
				end
				rear(self, e, 0.35)
				local a, off = self:rand() * math.pi * 2, if i % 3 == 0 then 0 else 9 + self:rand() * 7
				local x, z = self.Geo.resolve(p.x + math.cos(a) * off, p.z + math.sin(a) * off, 3, self.boxes, self.T.Half)
				self.emit("goo", { x1 = e.x, z1 = e.z - 9, x2 = x, z2 = z, time = 1, r = 4.5 })
				self:strike(x, z, 4.5, 1, e.dmg * 1.3)
				cue(self, e, 1, function()
					self.emit("warn", { x = x, z = z, time = 0.6, r = 3, danger = true })
				end)
				cue(self, e, 1.6, function()
					local turn = self:rand() * math.pi
					for k = 1, 6 do
						self:shoot(x, z, turn + k / 6 * math.pi * 2, 15, e.dmg, 0.8, "petal")
					end
				end)
			end)
		end
		return 2.1 + 0.3 * e.bossPhase, 1.4 + 0.3 * e.bossPhase
	end

	-- Six huge petals of thorns open across the whole floor, then six more in between them.
	function Boss.bloom(self: any, e: any)
		local x, z, turn, half = e.x, e.z, self:rand() * math.pi, self.T.Half
		e.still = self.time + 5
		for beat = 0, 3 do
			cue(self, e, beat * 1.15, function()
				rear(self, e, 1.1)
				for petal = 0, 5 do
					local a = turn + (petal + beat % 2 / 2) * math.pi / 3
					for _, d in { 9, 14.5, 22, 32, 46, 66 } do
						local px, pz, r = x + math.cos(a) * d, z + math.sin(a) * d, d * 0.23
						if math.abs(px) < half.x + r and math.abs(pz) < half.z + r then
							self:strike(px, pz, r, 1.1, e.dmg * 1.5)
						end
					end
				end
			end)
		end
		cue(self, e, 4.7, function()
			daze(self, e, 2)
		end)
		return 6, 6
	end

	------------------------------ The Stowaway: folds the room and reads your mind

	-- A ring of bullets closes in around you. Slip out through the gap.
	function Boss.collapse(self: any, e: any)
		for burst = 0, e.bossPhase - 1 do
			cue(self, e, burst * 1.2, function()
				local p = target(self, e)
				if not p then
					return
				end
				rear(self, e, 0.75)
				local x, z, gap = p.x, p.z, self:rand() * math.pi * 2
				-- The gap never faces a wall you are standing against.
				if math.abs(x) > 34 then
					gap = if x > 0 then math.pi else 0
				elseif math.abs(z) > 14 then
					gap = if z > 0 then -math.pi / 2 else math.pi / 2
				end
				self.emit("warn", { x = x, z = z, time = 0.75, r = 20, danger = true })
				cue(self, e, 0.75, function()
					for i = 0, 19 do
						local a = i / 20 * math.pi * 2
						local bx, bz = x + math.cos(a) * 20, z + math.sin(a) * 20
						if math.cos(a - gap) < 0.7 and math.abs(bx) < self.T.Half.x and math.abs(bz) < self.T.Half.z and clearOf(self, bx, bz, 8) then
							self:shoot(bx, bz, a + math.pi, 15, e.dmg, 0.9)
						end
					end
				end)
			end)
		end
		return 1.9 + 1.2 * (e.bossPhase - 1), 1.2 * e.bossPhase
	end

	-- Hits every place you have just been. Keep walking, and do not turn back.
	function Boss.echo(self: any, e: any)
		local steps = 8 + e.bossPhase * 3
		rear(self, e, steps * 0.24)
		for i = 0, steps - 1 do
			cue(self, e, i * 0.24, function()
				for _, p in standing(self) do
					self:strike(p.x, p.z, 3.8, 0.8, e.dmg * 1.3)
				end
			end)
		end
		return steps * 0.24 + 1.2, steps * 0.24 + 0.6
	end

	-- Gone, and the place where it was caves in. It lets go of a ring wherever it turns up.
	function Boss.fold(self: any, e: any)
		for n = 0, e.bossPhase - 1 do
			cue(self, e, n * 1.35, function()
				local x, z = self:spawnPoint()
				x, z = self.Geo.resolve(x * 0.8, z * 0.7, e.radius, self.boxes, self.T.Half)
				self:strike(e.x, e.z, 10, 1, e.dmg * 1.6)
				hop(self, e, x, z, 0.5)
				cue(self, e, 0.55, function()
					rear(self, e, 0.5)
				end)
				cue(self, e, 1, function()
					local count, turn = 12 + e.bossPhase * 2, self:rand() * math.pi
					for i = 1, count do
						self:shoot(e.x, e.z, turn + i / count * math.pi * 2, 22, e.dmg, 0.9)
					end
				end)
			end)
		end
		return 1.35 * e.bossPhase + 0.5, 1.35 * e.bossPhase
	end

	-- A black hole in the middle of the room. Everything falls towards it, also what comes from the walls behind you.
	function Boss.hole(self: any, e: any)
		local half = self.T.Half
		hop(self, e, 0, 0, 0.6)
		e.still = self.time + 6
		cue(self, e, 0.7, function()
			local x, z, gap = e.x, e.z, self:rand() * 18
			rear(self, e, 4)
			self.emit("pull", { x = x, z = z, time = 4.2, power = 6 })
			for ring = 0, 4 do
				cue(self, e, ring * 0.7, function()
					gap += (self:rand() * 2 - 1) * 2.5
					for i = 0, 17 do
						local a = i / 18 * math.pi * 2
						local d = math.min(36, 130 * (self.Geo.cast(x, z, x + math.cos(a) * 130, z + math.sin(a) * 130, {}, 0, half) or 1) - 1)
						if (i - gap) % 18 > 4 then
							local bx, bz = x + math.cos(a) * d, z + math.sin(a) * d
							self.emit("warn", { x = bx, z = bz, time = 0.6, r = 1.6, danger = true })
							cue(self, e, 0.6, function()
								if clearOf(self, bx, bz, 7) then
									shootTo(self, bx, bz, a + math.pi, 14, e.dmg, d - 4)
								end
							end)
						end
					end
				end)
			end
			cue(self, e, 3, function()
				self:strike(x, z, 15, 1.3, e.dmg * 2)
			end)
			cue(self, e, 4.5, function()
				daze(self, e, 2.2)
			end)
		end)
		return 6, 6
	end

	------------------------------ Old Swallower: under your feet

	-- Down into the sand, after you, and up under your feet. Again for every phase it is in.
	function Boss.burrow(self: any, e: any)
		e.state, e.stateEnd, e.dives = "under", self.time + 1.3, e.bossPhase
		e.leaps, e.fly = 0, nil -- a hunt cut short by a freeze
		self.emit("dig", { x = e.x, z = e.z })
		return 0.5
	end

	-- Three leaps from wall to wall, straight through where someone stands. The last one leaves it stranded.
	function Boss.hunt(self: any, e: any)
		e.state, e.stateEnd, e.leaps, e.dives = "under", self.time + 0.8, 3, 0
		self.emit("dig", { x = e.x, z = e.z })
		return 0.5
	end

	local function leap(self: any, e: any)
		local p = target(self, e)
		if not p then
			e.state, e.leaps = "move", 0
			return
		end
		e.leaps -= 1
		-- Mostly lengthwise: across the short side there is no room to see it coming.
		local a = (self:rand() - 0.5) * 1.4 + (if p.x > 0 then 0 else math.pi)
		e.x, e.z = self.Geo.resolve(p.x, p.z, e.radius, {}, self.T.Half)
		local back = freePath(self, e, a + math.pi, {})
		e.x, e.z = self.Geo.resolve(e.x - math.cos(a) * back, e.z - math.sin(a) * back, e.radius, {}, self.T.Half)
		e.history = {}
		e.fly, e.shieldUntil = true, self.time + 0.95
		self.emit("dig", { x = e.x, z = e.z })
		rush(self, e, e.x + math.cos(a), e.z + math.sin(a), 0.95, freePath(self, e, a, {}), function()
			e.fly = nil
			self.emit("dig", { x = e.x, z = e.z, up = true })
			if e.leaps > 0 then
				e.state, e.stateEnd = "under", self.time + 0.35
			else
				e.x, e.z = self.Geo.resolve(e.x, e.z, e.radius, self.boxes, self.T.Half)
				daze(self, e, 2.4)
			end
		end)
	end

	local function stepBurrow(self: any, e: any, p: any, dt: number)
		if e.state ~= "up" then
			e.shieldUntil = self.time + 0.12
		end
		if e.state == "under" and (e.leaps or 0) > 0 then
			if self.time >= e.stateEnd then
				leap(self, e)
			end
		elseif e.state == "under" then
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
				local count, turn = 9 + e.bossPhase * 2, self:rand() * math.pi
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
		rear(self, e, 0.45)
		for i = 1, 3 + 2 * e.bossPhase do
			cue(self, e, 0.3 + i * 0.13, function()
				local p = target(self, e)
				if p then
					local a, off = self:rand() * math.pi * 2, if i % 3 == 1 then 0 else 6 + self:rand() * 6
					local x, z = self.Geo.resolve(p.x + math.cos(a) * off, p.z + math.sin(a) * off, 0.5, {}, self.T.Half)
					self.emit("goo", { x1 = e.x, z1 = e.z - 9, x2 = x, z2 = z, time = 0.95, r = 5, style = "sand" })
					self:strike(x, z, 5, 0.95, e.dmg * 1.3)
				end
			end)
		end
		return 1.8 + 0.26 * e.bossPhase, 1.1 + 0.26 * e.bossPhase
	end

	-- The floor runs towards its mouth. Walk away from it, then get clear of the bite.
	function Boss.quicksand(self: any, e: any)
		self.emit("pull", { x = e.x, z = e.z, time = 2.6, power = 6 + e.bossPhase })
		rear(self, e, 2.6)
		for i = 1, 5 do
			cue(self, e, i * 0.4, function()
				for k = 1, 5 do
					self:shoot(e.x, e.z, k / 5 * math.pi * 2 + i * 0.35, 18, e.dmg, 0.9, "clod")
				end
			end)
		end
		cue(self, e, 1.4, function()
			self:strike(e.x, e.z, 13, 1.2, e.dmg * 1.9)
		end)
		return 3.4, 2.8
	end

	-- These start firing at once, so the boss rears back first. The others draw their own warnings.
	local TELL: { [string]: boolean } = { volley = true, saws = true, cards = true, petals = true }
	local TELL_TIME = 0.45

	-- For tests/rules.luau.
	Sim.BossAttacks = Boss

	function AI.boss(self: any, e: any, p: any, d: number, dt: number)
		local frac = e.hp / e.maxHp
		local phase = if e.small then (if frac > 0.5 then 1 else 2) elseif frac > 0.66 then 1 elseif frac > 0.33 then 2 else 3
		if phase > e.bossPhase and e.state == "move" then
			e.bossPhase, e.step = phase, 0
			e.cast = (e.cast or 0) + 1 -- whatever it was in the middle of is off
			e.castUntil, e.still = self.time + 1.2, 0
			e.shieldUntil = self.time + 1.2
			e.nextAttack = self.time + 1.6
			self.emit("bossPhase", { phase = phase, x = e.x, z = e.z })
			return
		end
		if e.state == "under" or e.state == "rise" or e.state == "up" then
			stepBurrow(self, e, p, dt)
			return
		end
		local function start(name: string, spent: number)
			e.castUntil = 0
			local wait, least = Boss[name](self, e, p)
			e.nextAttack = self.time + math.max(0.3, wait * e.hurry - spent, least or 0)
			if e.state == "move" and e.castUntil == 0 and spent == 0 then
				e.castUntil = self.time + 0.7 -- rear back while the warnings on the floor fill up, then strike
			end
		end
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				if e.pending then
					local name = e.pending
					e.state, e.pending = "move", nil
					start(name, TELL_TIME)
				else
					e.state, e.stateEnd = "charge", self.time + e.rushTime
				end
			end
			return
		elseif e.state == "charge" then
			stepCharge(self, e, e.def.chargeSpeed, dt)
			if self.time >= e.stateEnd then
				e.state = "move"
				if e.finish then
					e.finish()
				end
			end
			return
		elseif e.state == "dazed" then
			if self.time >= e.stateEnd then
				e.state, e.nextAttack = "move", self.time + 0.4
			end
			return
		end
		if self.time >= e.nextAttack then
			local pattern = e.def.patterns[e.bossPhase]
			if e.step == #pattern and not e.rested then -- every boss stops for breath at least once per round
				e.step = 0
				daze(self, e, 1.3)
				return
			end
			e.step = e.step % #pattern + 1
			if e.step == 1 then
				e.rested = false
			end
			e.hurry = (if e.bossPhase == 3 then 0.8 else 0.9) * (if self.nightmare then self.defs.Run.Nightmare.bossWait else 1)
			if TELL[pattern[e.step]] then
				e.state, e.stateEnd, e.pending, e.cx = "windup", self.time + TELL_TIME, pattern[e.step], nil
				return
			end
			start(pattern[e.step], 0)
			return
		end
		if d > 14 and self.time >= e.shieldUntil and self.time >= (e.castUntil or 0) and self.time >= (e.still or 0) then
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	------------------------------------------------------------ the duel

	local Duel = {} :: any
	local DUEL = { { "volley", "draw", "fan", "bats" }, { "fan", "draw", "volley", "draw", "bats" } }

	local function able(self: any, e: any): boolean
		return not e.dead and not self:isFrozen(e)
	end

	-- Both revolvers in turn, right at you.
	function Duel.volley(self: any, e: any): number
		local n = if e.bossPhase == 2 then 10 else 7
		for i = 1, n do
			self:after(0.45 + i * 0.13, function()
				local p = self:nearestPlayer(e.x, e.z)
				if p and able(self, e) then
					local a = math.atan2(p.z - e.z, p.x - e.x)
					local side = if i % 2 == 0 then 1.2 else -1.2
					self:shoot(e.x - math.sin(a) * side, e.z + math.cos(a) * side, a + math.rad((self:rand() - 0.5) * 9), 36, e.dmg, 0.8)
				end
			end)
		end
		return 0.45 + n * 0.13
	end

	function Duel.fan(self: any, e: any): number
		local n = if e.bossPhase == 2 then 7 else 5
		for wave = 0, 1 do
			self:after(0.5 + wave * 0.4, function()
				local p = self:nearestPlayer(e.x, e.z)
				if p and able(self, e) then
					local a = math.atan2(p.z - e.z, p.x - e.x)
					for i = 1, n - wave do -- the second one fills the gaps of the first
						self:shoot(e.x, e.z, a + math.rad(14 * (i - (n - wave + 1) / 2)), 30, e.dmg, 0.8)
					end
				end
			end)
		end
		return 1
	end

	-- High noon: he stops, a line shows where, and then it is there.
	function Duel.draw(self: any, e: any): number
		local n = if e.bossPhase == 2 then 3 else 1
		e.still = self.time + 0.85 + (n - 1) * 0.5
		for i = 0, n - 1 do
			self:after(i * 0.5, function()
				local p = self:nearestPlayer(e.x, e.z)
				if p and able(self, e) then
					self:laser(e.x, e.z, math.atan2(p.z - e.z, p.x - e.x), 110, 2.4, 0.8, e.dmg * 1.8, "#ff3a5a")
				end
			end)
		end
		return 0.85 + (n - 1) * 0.5
	end

	function Duel.bats(self: any, e: any): number
		local rings = e.bossPhase
		for r = 0, rings - 1 do
			self:after(0.55 + r * 0.45, function()
				if able(self, e) then
					for i = 1, 14 do
						self:shoot(e.x, e.z, (i + r / 2) / 14 * math.pi * 2, 20, e.dmg, 0.9, "bat")
					end
				end
			end)
		end
		return 0.55 + rings * 0.45
	end

	-- Circles you, shoots, and slips to the side after every attack.
	function AI.duel(self: any, e: any, p: any, d: number, dt: number)
		if e.bossPhase == 1 and e.hp < e.maxHp / 2 then
			e.bossPhase, e.step = 2, 0
			e.shieldUntil, e.nextAttack = self.time + 1, self.time + 1.2
			self.emit("bossPhase", { phase = 2, x = e.x, z = e.z })
			return
		end
		if e.state == "charge" then
			self:move(e, e.dashX, e.dashZ, 72, dt)
			if self.time >= e.stateEnd then
				e.state = "move"
			end
			return
		elseif e.state == "windup" then
			if self.time < e.stateEnd then
				if self.time >= (e.still or 0) then
					keepAway(self, e, p, d, true, e.def.keep, dt)
				end
				return
			end
			local side = if self:rand() < 0.5 then 1 else -1
			local far = math.max(d, 0.1)
			e.dashX, e.dashZ = -(p.z - e.z) / far * side, (p.x - e.x) / far * side
			if math.abs(e.x + e.dashX * 14) > self.T.Half.x - 4 or math.abs(e.z + e.dashZ * 14) > self.T.Half.z - 4 then
				e.dashX, e.dashZ = -e.dashX, -e.dashZ
			end
			e.state, e.stateEnd = "charge", self.time + 0.17
			e.nextAttack = self.time + (if e.bossPhase == 2 then 0.55 else 0.9) * (if self.nightmare then self.defs.Run.Nightmare.bossWait else 1)
			return
		end
		if self.time >= e.nextAttack then
			local list = DUEL[e.bossPhase]
			e.step = e.step % #list + 1
			e.state, e.stateEnd = "windup", self.time + Duel[list[e.step]](self, e)
			return
		end
		keepAway(self, e, p, d, true, e.def.keep, dt)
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
