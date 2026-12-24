-- The training floor: four small rooms that teach one thing at a time, each done by doing it. It is an ordinary Sim with `training` set.
-- Main.server.luau gives everyone in training a Sim of their own, so a run going on next to it never notices.
-- Nothing in here gives XP or parts. What a step says on screen is in client/Lessons.luau, under the same id.
return function(Sim: any)
	local ROOMS = { "combat", "item", "shop", "combat" }
	local LINE = -8 -- where the red line runs in the first room

	------------------------------------------------------------ props

	-- Something to shoot at that does not mind.
	function Sim:putTarget(x: number, z: number, hp: number)
		local e = self:spawn("Dummy", false, x, z)
		e.hp, e.maxHp = hp, hp
		table.insert(e.history, { x, z })
	end

	function Sim:clearTargets()
		for _, e in self.enemies do
			e.dead = true
			self.emit("die", { id = e.id, x = e.x, z = e.z })
		end
		self.enemies, self.enemyCount = {}, 0
	end

	-- A remark in place of the step's second line. Short ids; the words are on the client.
	local function note(self: any, id: string)
		self.emit("lesson", { note = id })
	end

	------------------------------------------------------------ steps
	-- start: sets the step up. done: called every step until it returns true. mark: where to go, as { x, z, radius }.

	local STEPS: { any } = {
		{
			id = "move", room = 1, mark = { -20, 0, 4 },
			done = function(_, t, p)
				return (p.x - t.mark[1]) ^ 2 + (p.z - t.mark[2]) ^ 2 < t.mark[3] ^ 2
			end,
		},
		{
			id = "dash", room = 1, mark = { 4, 0, 4 },
			start = function(_, t, p)
				t.beamAt, t.dashes, t.dashAt, t.side = 0, p.dashes, -9, if p.x < LINE then -1 else 1
			end,
			-- Only a dash through the line counts. Whoever walks through gets to come back the other way.
			done = function(self, t, p)
				if self.time >= t.beamAt then
					t.beamAt = self.time + 1.5
					self:laser(LINE, -self.T.Half.z, math.pi / 2, self.T.Half.z * 2, 2.4, 1, 4, "#ff3d55")
				end
				if p.dashes < t.dashes - 0.5 then
					t.dashAt = self.time
				end
				t.dashes = p.dashes
				local side = if p.x < LINE then -1 else 1
				if side ~= t.side then
					t.side = side
					if self.time - t.dashAt < 0.6 then
						return true
					end
					self:point({ if side < 0 then 4 else -20, 0, 4 })
					note(self, "walked")
				end
				return false
			end,
			finish = function(self)
				for _, s in self.strikes do
					self.emit("unwarn", { id = s.id })
				end
				self.strikes = {}
			end,
		},
		{
			id = "shoot", room = 1,
			start = function(self)
				self:putTarget(24, -11, 40)
				self:putTarget(30, 0, 40)
				self:putTarget(24, 11, 40)
			end,
			done = function(self)
				return self.enemyCount == 0
			end,
		},
		{ -- a gun with a magazine
			id = "reload", room = 1,
			fits = function(p)
				return p.stats.mag ~= nil
			end,
			start = function(self, t, p)
				t.tries = 0
				-- Slower than usual, for the first time.
				p.stats = table.clone(p.stats)
				p.stats.reload *= 1.5
				p.dirty = true
				self:putTarget(24, 0, 150)
			end,
			done = function(self, t, p)
				if p.power then
					return true
				end
				if p.reloadTried and p.reloadAt and t.failed ~= p.reloadAt then
					t.failed = p.reloadAt
					t.tries += 1
					note(self, "jam")
				end
				if not p.reloadAt then
					if t.tries >= 3 then
						return true -- they know how it works
					end
					local low = math.max(1, p.stats.mag // 3)
					if p.ammo > low then
						p.ammo = low
						self:sendAmmo(p)
					end
				end
				return false
			end,
			finish = function(self, _, p)
				self:recompute(p)
				self:clearTargets()
			end,
		},
		{ -- a gun that overheats
			id = "heat", room = 1,
			fits = function(p)
				return p.stats.heat ~= nil
			end,
			start = function(self, t)
				t.peak, t.tries = 0, 0
				self:putTarget(24, 0, 4000)
			end,
			done = function(self, t, p)
				t.peak = math.max(t.peak, p.heat)
				if p.overheatUntil > self.time and t.failed ~= p.overheatUntil then
					t.failed, t.peak = p.overheatUntil, 0
					t.tries += 1
					note(self, "hot")
				end
				return t.tries >= 2 and p.overheatUntil <= self.time or t.peak >= 55 and p.overheatUntil <= self.time and p.heat < t.peak - 20
			end,
			finish = function(self)
				self:clearTargets()
			end,
		},
		{ -- a blade and a temper
			id = "rage", room = 1,
			fits = function(p)
				return p.stats.melee ~= nil
			end,
			start = function(self, _, p)
				p.rage = math.max(p.rage, 40)
				for i = -1, 1 do
					self:putTarget(22, i * 5, 4000)
				end
			end,
			done = function(self, _, p)
				return p.superUntil > self.time
			end,
			after = 2.5,
			finish = function(self)
				self:clearTargets()
			end,
		},
		{
			id = "barrel", room = 1,
			start = function(self, t, p)
				local side = if p.x > 0 then -1 else 1
				local b = { id = self:id(), x = side * 26, z = 0 }
				self.barrels[b.id] = b
				t.barrel = b.id
				self:setPhase(self.phase) -- barrels travel with the room
				self:point({ b.x, b.z - 2, 0 })
				for _, at in { { 31, -5 }, { 33, 1 }, { 30, 6 }, { 26, -6 } } do
					self:putTarget(side * at[1], at[2], 60)
				end
			end,
			done = function(self, t)
				return self.barrels[t.barrel] == nil
			end,
			finish = function(self)
				self:clearTargets()
			end,
		},
		{
			id = "ability", room = 1, mark = { 0, 0, 5 },
			start = function(self, _, p)
				p.abilityAt = 0
				p.dirty = true
				for i = 1, 6 do
					local a = i / 6 * math.pi * 2
					self:putTarget(math.cos(a) * 11, math.sin(a) * 9, 40)
				end
			end,
			done = function(self, _, p)
				if p.abilityAt <= self.time then
					return false
				elseif #self:enemiesNear(p.x, p.z, 18) >= 2 or self.enemyCount < 5 then
					return true
				end
				p.abilityAt = 0 -- nobody was near: have another one
				p.dirty = true
				note(self, "alone")
				return false
			end,
			after = 2.2,
			finish = function(self, _, p)
				self:endLockdown(p)
				self:clearTargets()
			end,
		},
		{ id = "door", room = 1 },
		{
			id = "take", room = 2, mark = { -26, 0, 0 },
			start = function(self, _, p)
				if not p.secondary then
					self:addPickup("Grenade", -26, 0)
				end
			end,
			done = function(_, _, p)
				return p.secondary ~= nil
			end,
		},
		{
			id = "throw", room = 2, mark = { 4, -17, 0 },
			start = function(self, t, p)
				p.secondaryAt = 0
				p.dirty = true
				t.usedAt = nil
				for _, at in { { 0, -20 }, { 8, -20 }, { 0, -14 }, { 8, -14 } } do
					self:putTarget(at[1], at[2], 90)
				end
			end,
			done = function(self, t, p)
				if p.secondaryAt > self.time then
					t.usedAt = t.usedAt or self.time
					if self.enemyCount <= 2 then
						return true
					elseif self.time - t.usedAt > 1.3 then -- missed
						t.usedAt, p.secondaryAt = nil, 0
						p.dirty = true
						note(self, "missed")
					end
				elseif self.enemyCount == 0 then -- shot them instead
					t.step.start(self, t, p)
				end
				return false
			end,
			finish = function(self)
				self:clearTargets()
			end,
		},
		{
			id = "chest", room = 2, mark = { 0, 0, 0 },
			done = function(_, _, p)
				return p.looted and #p.choices == 0
			end,
		},
		{ id = "door", room = 2 },
		{
			id = "scrap", room = 3, mark = { -24, 0, 0 },
			start = function(self, t)
				t.pile = { id = self:id(), x = -24, z = 0, amount = 20 }
				self.room.scrap[t.pile.id] = t.pile
				self.emit("scrap", t.pile)
			end,
			done = function(self, t)
				return self.room.scrap[t.pile.id] == nil
			end,
		},
		{
			id = "shop", room = 3, mark = { 0, 0, 0 },
			done = function(_, _, p)
				return next(p.shop) ~= nil and #p.choices == 0
			end,
		},
		{ id = "door", room = 3 },
		{
			id = "fight", room = 4,
			start = function(self, t, p)
				self:heal(p, p.maxHp)
				t.wave = 0
			end,
			done = function(self, t)
				if self.enemyCount + self.pendingSpawns > 1 then
					return false
				elseif t.wave == 2 then
					return self.enemyCount + self.pendingSpawns == 0
				end
				t.wave += 1
				local squad = if t.wave == 1
					then { { "Chaser", false, "front" }, { "Chaser", false, "front" }, { "Chaser", false, "front" }, { "Shooter", false, "ranged" } }
					else { { "Chaser", false, "front" }, { "Chaser", false, "front" }, { "Shooter", false, "ranged" }, { "Shooter", false, "ranged" } }
				self:sendSquad(squad, if t.wave == 1 then "line" else "sides")
				return false
			end,
		},
		{ id = "exit", room = 4 },
	}

	------------------------------------------------------------ flow

	-- Called by startRun once the coin has landed.
	function Sim:startTraining()
		local t = self.training
		self.floor, self.roomCount = 1, #ROOMS
		t.steps = {}
		local _, p = next(self.players)
		for _, step in STEPS do
			if not step.fits or step.fits(p) then
				table.insert(t.steps, step)
			end
		end
		self:trainingRoom(1)
		p.x, p.z = -36, 0
		self.emit("place", {})
		self:lesson(1, 1.6)
	end

	function Sim:trainingRoom(n: number)
		-- Far from where real floors are, so nothing on the client takes one for the other. The way back is walled up.
		local room = { x = n, y = 9, dist = n, kind = ROOMS[n] or "start", layout = if ROOMS[n] == "combat" then 1 else 0, cleared = false, seen = false, links = 1, scrap = {}, pickups = {}, barrels = {}, vents = {} }
		self.rooms = { [`{n},9`] = room }
		self.training.room = n
		self:enterRoom(room, if n > 1 then "W" else nil)
	end

	-- Moves the marker of the current step.
	function Sim:point(mark: { number })
		self.training.mark = mark
		self.emit("lesson", { mark = mark })
	end

	function Sim:lesson(i: number, wait: number)
		local t = self.training
		t.at, t.step, t.startAt, t.doneAt = i, nil, self.time + wait, nil
	end

	-- One room further. Only the last door leads out.
	local function openDoor(self: any)
		local n = self.training.room + 1
		if self.phase == "combat" then
			self.emit("clear", {})
		end
		self.rooms[`{n},9`] = { x = n, y = 9, kind = ROOMS[n] or "start", cleared = false, seen = false, scrap = {}, pickups = {} }
		self.room.cleared = true
		self:setPhase("clear")
	end

	-- In place of the usual phases. Returns once everything is done, with an event for whoever runs this Sim.
	function Sim:stepTraining(dt: number)
		local t = self.training
		local _, p = next(self.players)
		if not p or not p.core or t.over then
			return
		end
		-- Nobody stays down in here.
		if p.down then
			t.downAt = t.downAt or self.time
			if self.time - t.downAt > 1 then
				t.downAt = nil
				self:revive(p)
				self:heal(p, p.maxHp)
				note(self, "down")
			end
		end
		if self.time >= self.stopUntil then
			self.foe = true
			self:stepEnemies(dt)
			self.foe = nil
		end
		local step = t.step
		if not step then
			if self.time < t.startAt then
				return
			end
			step = t.steps[t.at]
			t.step, t.mark, t.doneAt = step, step.mark, nil
			self.emit("lesson", { id = step.id, n = t.at, of = #t.steps, mark = step.mark })
			if step.start then
				step.start(self, t, p)
			elseif not step.done then
				openDoor(self)
			end
			return
		end
		if t.doneAt then
			if self.time - t.doneAt > (step.after or 0.9) then
				if step.finish then
					step.finish(self, t, p)
				end
				self:lesson(t.at + 1, 0.2)
			end
			return
		end
		if step.done then
			if not p.down and step.done(self, t, p) then
				t.doneAt = self.time
				self.emit("lesson", { done = true })
			end
		elseif self.phaseTime > 0.3 and math.abs(p.z) < self.T.DoorHalf and self.T.Half.x - p.x < 2.4 then
			if t.at == #t.steps then
				t.over = true
				self.emit("trained", {}, p.key)
				return
			end
			self:trainingRoom(t.room + 1)
			self:lesson(t.at + 1, 0.8)
		end
	end
end
