-- Enemy AI, enemy bullets, telegraphed strikes and the boss.
-- Lag fairness: strikes and bullets are checked against each player `p.lag` seconds late,
-- so you get hit by what was on your screen, not by what the server saw.
return function(Sim: any)
	------------------------------------------------------------ spawning

	function Sim:spawnPoint(): (number, number)
		local half = self.T.Half
		local x, z = 0, 0
		for _ = 1, 24 do
			x, z = (self:rand() * 2 - 1) * (half.x - 4), (self:rand() * 2 - 1) * (half.z - 4)
			x, z = self.Geo.resolve(x, z, 3, self.boxes, half)
			local _, d = self:nearestPlayer(x, z)
			if d > 22 then
				break
			end
		end
		return x, z
	end

	function Sim:queueSpawn(kind: string, elite: boolean?, x: number, z: number, delay: number)
		if self.enemyCount + self.pendingSpawns >= self.T.MaxEnemies then
			return
		end
		self.pendingSpawns += 1
		self.emit("warn", { x = x, z = z, time = delay, r = self.defs.Enemies[kind].radius + 1.5 })
		self:after(delay, function()
			self.pendingSpawns -= 1
			self:spawn(kind, elite, x, z)
		end)
	end

	function Sim:spawn(kind: string, elite: boolean?, x: number, z: number): any
		local d, run = self.defs.Enemies[kind], self.defs.Run
		local el = if elite then self.defs.Enemies.Elite else nil
		local coop = 1 + run.HpPerPlayer * (math.max(1, self:playerCount()) - 1)
		local dark = if self.nightmare then run.Nightmare else nil
		local small = d.boss and self.floor < run.Stages
		local hp = d.hp * coop * self:chapterHp() * (1 + (if d.boss then run.BossHpPerFloor else run.HpPerFloor) * (self.floor - 1)) * (dark and dark.hp or 1)
			* (if small then run.SmallBossHp elseif d.boss then run.BigBossHp else 1 + run.HpPerRoom * self.cleared) * (el and el.hp or 1)
		local e = {
			id = self:id(), kind = kind, def = d, boss = d.boss, elite = elite or false,
			x = x, z = z, face = 0, hp = hp, maxHp = hp,
			radius = d.radius * (el and el.scale or 1), dmg = d.damage * (el and el.damage or 1) * (1 + run.DamagePerFloor * (self.floor - 1) + run.DamagePerChapter * (self.chapter - 1)) * (dark and dark.damage or 1),
			speed = d.speed * (dark and dark.speed or 1), small = small,
			scrap = d.scrap * (el and el.scrap or 1), 
			-- Helpers a boss calls in drop nothing, or stalling the fight would pay.
			drop = if d.boss then 1 elseif self.room.kind == "boss" then 0 elseif elite then 1 else d.drop,
			burn = 0, burnUntil = 0, burnTick = 0, chill = 0, frozenUntil = 0, shieldUntil = 0,
			state = "move", stateEnd = 0, nextAttack = self.time + 0.6 + self:rand() * 1.2,
			history = {}, side = self:rand() < 0.5 and 1 or -1,
		}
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
		return { id = e.id, kind = e.kind, x = e.x, z = e.z, elite = e.elite, small = e.small }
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
	function Sim:laser(x: number, z: number, a: number, len: number, w: number, delay: number, dmg: number)
		local dx, dz = math.cos(a), math.sin(a)
		table.insert(self.strikes, { id = self:id(), x = x, z = z, x2 = x + dx * len, z2 = z + dz * len, r = w / 2, at = self.time + delay, dmg = dmg, done = {} })
		self.emit("line", { x = x, z = z, dx = dx, dz = dz, len = len, w = w, time = delay, beam = true })
	end

	-- Killing or freezing an enemy mid wind-up cancels its attack.
	function Sim:cancelAttack(e: any)
		if e.state ~= "windup" then
			return
		end
		if e.strike then
			local i = table.find(self.strikes, e.strike)
			if i then
				table.remove(self.strikes, i)
			end
			self.emit("unwarn", { id = e.strike.id })
			e.strike = nil
		end
		if e.lineId then
			self.emit("unwarn", { id = e.lineId })
			e.lineId = nil
		end
		e.state, e.nextAttack = "move", math.max(self.time, e.frozenUntil) + 0.5
	end

	function Sim:shoot(x: number, z: number, a: number, speed: number, dmg: number, r: number)
		local vx, vz = math.cos(a) * speed, math.sin(a) * speed
		local far = 130
		local t = self.Geo.cast(x, z, x + math.cos(a) * far, z + math.sin(a) * far, self.boxes, 0, self.T.Half) or 1
		local b = { id = self:id(), x = x, z = z, vx = vx, vz = vz, at = self.time, life = t * far / speed, r = r, dmg = dmg }
		table.insert(self.bullets, b)
		table.insert(self.bulletLog, { b.id, x, z, vx, vz, b.life, r })
	end

	function Sim:stepAttacks(dt: number)
		for i = #self.strikes, 1, -1 do
			local s = self.strikes[i]
			local open = false
			for key, p in self.players do
				if not s.done[key] then
					if self.time >= s.at + p.lag then
						s.done[key] = true
						local d = if s.x2 then self.Geo.distToSeg(p.x, p.z, s.x, s.z, s.x2, s.z2) else math.sqrt((p.x - s.x) ^ 2 + (p.z - s.z) ^ 2)
						if d < s.r + 0.5 then
							self:hurt(p, s.dmg, s.x, s.z)
						end
					else
						open = true
					end
				end
			end
			if not open then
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
			for step = 1, 14 do
				local n = flow[at]
				if not n or n == at then
					break
				end
				at = n
				local x, z = self:tileCenter(n)
				x, z = self.Geo.resolve(x, z, e.radius, self.boxes, self.T.Half)
				if step > 1 and self.Geo.cast(e.x, e.z, x, z, self.boxes, pad, self.T.Open) then
					break
				end
				tx, tz = x, z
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
		speed *= 1 - 0.5 * math.min(1, e.chill / 100)
		e.x, e.z = self.Geo.resolve(e.x + dx * speed * dt, e.z + dz * speed * dt, e.radius, self.boxes, self.T.Half)
	end

	function Sim:separate()
		local list = {}
		for _, e in self.enemies do
			table.insert(list, e)
		end
		for i = 1, #list do
			local a = list[i]
			for j = i + 1, #list do
				local b = list[j]
				local min = (a.radius + b.radius) * 0.9
				local dx, dz = b.x - a.x, b.z - a.z
				if math.abs(dx) < min and math.abs(dz) < min then
					local d = math.sqrt(dx * dx + dz * dz)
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
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	function AI.ranged(self: any, e: any, p: any, d: number, dt: number)
		local clear = not self.Geo.cast(e.x, e.z, p.x, p.z, self.boxes, 0.6, self.T.Open)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.state = "move"
				e.nextAttack = self.time + e.def.interval * (0.8 + self:rand() * 0.4)
				self:shoot(e.x, e.z, math.atan2(p.z - e.z, p.x - e.x), e.def.shotSpeed, e.dmg, 0.8)
			end
			return
		end
		if clear and d < 45 and self.time >= e.nextAttack then
			e.state, e.stateEnd = "windup", self.time + 0.45
			return
		end
		if not clear or d > e.def.keep + 4 then
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		elseif d < e.def.keep - 6 then
			self:move(e, (e.x - p.x) / d, (e.z - p.z) / d, e.speed, dt)
		else
			self:move(e, -(p.z - e.z) / d * e.side, (p.x - e.x) / d * e.side, e.speed * 0.6, dt)
		end
	end

	local function startCharge(self: any, e: any, p: any, windup: number, reach: number)
		local d = math.max(0.1, math.sqrt((p.x - e.x) ^ 2 + (p.z - e.z) ^ 2))
		e.cx, e.cz = (p.x - e.x) / d, (p.z - e.z) / d
		e.state, e.stateEnd = "windup", self.time + windup
		e.struck = {}
		e.lineId = self:id()
		self.emit("line", { id = e.lineId, x = e.x, z = e.z, dx = e.cx, dz = e.cz, len = reach, w = e.radius * 2, time = windup })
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
			stepCharge(self, e, e.def.chargeSpeed, dt)
			if self.time >= e.stateEnd then
				e.state, e.stateEnd = "rest", self.time + e.def.rest
			end
		elseif e.state == "rest" then
			if self.time >= e.stateEnd then
				e.state = "move"
			end
		elseif d < 30 and self.time >= e.nextAttack and not self.Geo.cast(e.x, e.z, p.x, p.z, self.boxes, e.radius, self.T.Open) then
			startCharge(self, e, p, e.def.windup, e.def.chargeSpeed * e.def.chargeTime)
		else
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	function AI.bomb(self: any, e: any, p: any, d: number, dt: number)
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				self.emit("ring", { x = e.x, z = e.z, r = e.def.blast, style = "enemy" })
				self:kill(e, nil)
			end
		elseif d < e.def.trigger then
			e.state, e.stateEnd = "windup", self.time + e.def.fuse
			e.strike = self:strike(e.x, e.z, e.def.blast, e.def.fuse, e.dmg)
		else
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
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

	function Boss.charge(self: any, e: any, p: any)
		startCharge(self, e, p, if e.def.chargeSpeed > 65 then 0.6 else 0.8, 0.7 * e.def.chargeSpeed)
		return 1.9
	end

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
		if e.state == "windup" then
			if self.time >= e.stateEnd then
				e.state, e.stateEnd = "charge", self.time + 0.7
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
			local wait = Boss[pattern[e.step]](self, e, p)
			e.nextAttack = self.time + wait * (if e.bossPhase == 3 then 0.85 else 1) * (if self.nightmare then self.defs.Run.Nightmare.bossWait else 1)
			return
		end
		if d > 14 and self.time >= e.shieldUntil then
			local dx, dz = self:steer(e, p.x, p.z)
			self:move(e, dx, dz, e.speed, dt)
		end
	end

	------------------------------------------------------------ per-step

	function Sim:stepEnemies(dt: number)
		for _, e in table.clone(self.enemies) do
			if e.dead then
				continue
			end
			if self:isFrozen(e) then
				-- Freezing interrupts wind-ups, including a lit Volatile.
				self:cancelAttack(e)
			else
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
