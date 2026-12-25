-- Shots, elements, abilities, secondaries and everything that damages enemies.
return function(Sim: any)
	local function dist(a: any, b: any): number
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end

	------------------------------------------------------------ enemies in range

	function Sim:enemiesNear(x: number, z: number, radius: number): { any }
		local out = {}
		for _, e in self.enemies do
			if math.sqrt((e.x - x) ^ 2 + (e.z - z) ^ 2) <= radius + e.radius then
				table.insert(out, e)
			end
		end
		return out
	end

	function Sim:isFrozen(e: any): boolean
		return self.time < e.frozenUntil
	end

	------------------------------------------------------------ damage

	-- Growth of everything that does not come out of the gun.
	function Sim:flat(): number
		local run = self.defs.Run
		return 1 + run.FlatPerFloor * (self.floor - 1) + run.FlatPerChapter * (self.chapter - 1)
	end

	-- Damage growth of your ability and of your secondary, with the items that feed them.
	function Sim:abilityPower(p: any): number
		return self:flat() * (1 + 0.2 * self:has(p, "Tags"))
	end

	function Sim:secondaryPower(p: any): number
		return self:flat() * (1 + 0.25 * self:has(p, "Spinner"))
	end

	-- What stops bullets and sight: the room's boxes without its pits.
	function Sim:cover(): { any }
		return self.defs.Rooms.cover(self.boxes)
	end

	-- kind only changes the damage number color: "hit", "crit", "burn", "ice", "shock", "boom"
	function Sim:damage(e: any, amount: number, p: any, kind: string)
		if e.dead or self.time < e.shieldUntil then
			return
		end
		if p then
			amount *= 1 + 0.05 * p.over.Power
			if p.unique == "Winter" and self:isFrozen(e) then
				amount *= 1.3
			end
			if e.boss then
				amount *= self:bonus(p, "boss")
			end
			if e.hp >= e.maxHp then
				amount *= self:bonus(p, "first")
			end
			if p.hp < p.maxHp * 0.3 then
				amount *= self:bonus(p, "low")
			end
			local crit = 0.08 * self:has(p, "Coin") + self:part(p, "crit")
			if crit > 0 and kind ~= "burn" and self:rand() < crit then
				amount *= 2.5
				kind = "crit"
			end
			p.damageDone += math.min(amount, e.hp)
		end
		e.hp -= amount
		table.insert(self.damageLog, { e.id, math.max(1, math.floor(amount + 0.5)), kind, p and p.key })
		if e.hp <= 0 then
			self:kill(e, p)
		end
	end

	function Sim:kill(e: any, p: any)
		e.dead = true
		self.enemies[e.id] = nil
		self.enemyCount -= 1
		self.emit("die", { id = e.id, x = e.x, z = e.z })
		-- Later floors and bigger teams kill far more enemies, so each one drops less often.
		local run = self.defs.Run
		local crowd = if e.boss then 1 else (1 + run.ScrapPerFloor * (self.floor - 1)) * (1 + run.ScrapPerPlayer * (math.max(1, self:playerCount()) - 1))
		if e.boss then
			self.bossX, self.bossZ = e.x, e.z -- parts drop here
		end
		if e.scrap > 0 and self:rand() < e.drop / crowd then
			-- Bosses scatter a few piles; everyone else leaves one.
			local piles = if e.boss then 4 else 1
			for i = 1, piles do
				local a = i / piles * math.pi * 2
				local x, z = e.x + (if e.boss then math.cos(a) * 6 else 0), e.z + (if e.boss then math.sin(a) * 6 else 0)
				x, z = self.Geo.resolve(x, z, 1.5, self.boxes, self.T.Half)
				local pile = { id = self:id(), x = x, z = z, amount = e.scrap / piles }
				self.room.scrap[pile.id] = pile
				self.emit("scrap", pile)
			end
		end
		if e.boss then
			-- Boss death ends the room, adds included.
			for _, other in self.enemies do
				other.dead = true
				self.emit("die", { id = other.id, x = other.x, z = other.z })
			end
			self.enemies, self.enemyCount, self.pendingSpawns = {}, 0, 0
			self.timers = {}
			return
		end
		self:cancelAttack(e)
		self:splitUp(e)
		if not p then
			return
		end
		p.kills += 1
		if p.core == "Blood" then
			self:heal(p, self.defs.Cores.Blood.blood.drink)
		end
		if self:has(p, "Tags") > 0 then
			p.abilityAt -= 0.5 * self:has(p, "Tags")
		end
		if p.stats.melee then
			self:addRage(p, self.defs.Cores[p.core].rage.kill)
			if p.unique == "Oni" and self.time < p.superUntil then
				p.superUntil = math.min(p.superUntil + 0.4, self.time + 8)
				p.dirty = true
			end
		end
		local heal = 0.9 * self:has(p, "Fang") + self:part(p, "heal")
		if heal > 0 then
			self:heal(p, heal)
		end
		local x, z = e.x, e.z
		-- Chain reactions are delayed slightly: it looks better and can't recurse.
		if self:has(p, "Keg") > 0 then
			local dmg = e.maxHp * 0.11 * self:has(p, "Keg")
			self:after(0.08, function()
				self:explode(x, z, 8, dmg, p, "boom")
			end)
		end
		if e.burn > 0 and p.unique == "Phoenix" then
			for _, o in self:enemiesNear(x, z, 12) do
				self:burn(o, e.burn, p)
			end
			self.emit("ring", { x = x, z = z, r = 12, style = "Fire" })
		end
		if self:isFrozen(e) and p.unique == "Casket" then
			for _ = 1, 2 do
				self:ghost(x, z, p)
			end
		end
	end

	-- Some enemies fall apart into smaller ones.
	function Sim:splitUp(e: any)
		if e.trait == "bomb" then
			self:strike(e.x, e.z, 7, 0.8, e.dmg)
		end
		local parts = e.def.split or (if e.trait == "split" then 2 else nil)
		if not parts or e.mini then
			return
		end
		for i = 1, parts do
			local a = i / parts * math.pi * 2 + e.x
			if self.enemyCount + self.pendingSpawns < self.T.MaxEnemies then
				local x, z = self.Geo.resolve(e.x + math.cos(a) * 2.5, e.z + math.sin(a) * 2.5, 1.4, self.boxes, self.T.Half)
				self.pendingSpawns += 1 -- keeps the room from counting as cleared
				self:after(0.12, function()
					self.pendingSpawns -= 1
					self:spawn(e.kind, false, x, z, true)
				end)
			end
		end
	end

	-- A bat leaves the gun, bites someone and comes home with a little blood.
	function Sim:bat(p: any, target: any)
		self.emit("bat", { key = p.key, x = p.x, z = p.z, id = target.id, time = 0.45 })
		self:after(0.45, function()
			if not target.dead then
				self:damage(target, 45 * self:flat(), p, "Blood")
				self:heal(p, 1)
			end
		end)
	end

	-- A ghost flies to a random nearby enemy and hits it.
	function Sim:ghost(x: number, z: number, p: any)
		local near = self:enemiesNear(x, z, 45)
		if #near == 0 then
			return
		end
		local target = near[self:randInt(1, #near)]
		self.emit("ghost", { x = x, z = z, id = target.id, time = 0.6 })
		self:after(0.6, function()
			self:damage(target, 70 * self:flat(), p, "ice")
			self:chill(target, 40, p)
		end)
	end

	function Sim:explode(x: number, z: number, r: number, dmg: number, p: any, style: string)
		self.emit("ring", { x = x, z = z, r = r, style = style })
		for _, e in self:enemiesNear(x, z, r) do
			self:damage(e, dmg, p, style)
		end
		self:popBarrels(x, z, r, p)
	end

	------------------------------------------------------------ barrels and vents

	function Sim:popBarrels(x: number, z: number, r: number, p: any)
		for _, b in table.clone(self.barrels) do
			if (b.x - x) ^ 2 + (b.z - z) ^ 2 < (r + self.defs.Rooms.Barrels.radius) ^ 2 then
				self:popBarrel(b, p)
			end
		end
	end

	-- Hurts everyone near it, you included, and sets off its neighbours.
	function Sim:popBarrel(b: any, p: any)
		if b.lit then
			return
		end
		b.lit = true
		self.emit("barrel", { id = b.id })
		self:after(0.18, function()
			local rule = self.defs.Rooms.Barrels
			self.barrels[b.id] = nil
			self.emit("ring", { x = b.x, z = b.z, r = rule.blast, style = "boom" })
			for _, e in self:enemiesNear(b.x, b.z, rule.blast) do
				self:damage(e, if e.boss then rule.damage else math.max(rule.damage, e.maxHp * rule.share), p, "boom")
			end
			for _, o in self.players do
				if self:canHit(o) and (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2 < (rule.blast * 0.75) ^ 2 then
					self:hurt(o, rule.hurt, b.x, b.z)
				end
			end
			self:popBarrels(b.x, b.z, rule.blast, p)
		end)
	end

	-- The zone's hazard. Vents and lasers all go off together, on a beat you can learn, and hurt enemies too.
	function Sim:stepVents()
		local rule, kind = self.defs.Rooms.Vents, self:zone().hazard
		if kind == "slime" or kind == "sand" then
			for _, v in self.room.vents do
				for _, p in self.players do
					if p.core and (p.x - v.x) ^ 2 + (p.z - v.z) ^ 2 < (rule.radius + 0.5) ^ 2 then
						p.slowUntil = self.time + 0.15
					end
				end
				for _, e in self.enemies do
					if not e.boss and not e.def.float and (e.x - v.x) ^ 2 + (e.z - v.z) ^ 2 < rule.radius ^ 2 then
						e.slowUntil = self.time + 0.15
					end
				end
			end
			return
		end
		if self.time < self.ventAt then
			return
		end
		self.ventAt = self.time + rule.every
		local vents = {}
		for _, v in self.room.vents do
			table.insert(vents, v)
		end
		if kind == "laser" and #vents > 2 then -- two rows at a time, taking turns
			table.sort(vents, function(a, b)
				return a.id < b.id
			end)
			self.ventTurn = (self.ventTurn or 0) + 2
			vents = { vents[self.ventTurn % #vents + 1], vents[(self.ventTurn + 1) % #vents + 1] }
		end
		for _, v in vents do
			if kind == "laser" then
				self:laser(-self.T.Half.x, v.z, 0, self.T.Half.x * 2, 2.4, rule.delay, rule.hurt, self:zone().color)
			else
				self:strike(v.x, v.z, rule.radius, rule.delay, if kind == "frost" then rule.hurt * 0.5 else rule.hurt)
			end
			self:after(rule.delay, function()
				if kind ~= "laser" then
					self.emit("vent", { x = v.x, z = v.z })
				end
				for _, e in self.enemies do
					local hit = if kind == "laser" then math.abs(e.z - v.z) < 1.2 + e.radius else (e.x - v.x) ^ 2 + (e.z - v.z) ^ 2 < (rule.radius - 1 + e.radius) ^ 2
					if hit and not e.boss and not e.dead then
						if kind == "frost" then
							self:chill(e, 45, nil)
						else
							self:damage(e, math.max(20, e.maxHp * rule.share), nil, "boom")
						end
					end
				end
				if kind == "frost" then
					for _, p in self.players do
						if p.core and (p.x - v.x) ^ 2 + (p.z - v.z) ^ 2 < rule.radius ^ 2 then
							p.slowUntil = self.time + 1.2
						end
					end
				elseif kind == "vent" then
					self:popBarrels(v.x, v.z, rule.radius, nil)
				end
			end)
		end
	end

	------------------------------------------------------------ elements

	function Sim:burn(e: any, stacks: number, p: any)
		if e.dead then
			return
		end
		e.burn = math.min(self.T.BurnMaxStacks, math.max(e.burn, 0) + stacks)
		e.burnUntil = self.time + self.T.BurnTime
		e.burnOwner = p
	end

	function Sim:chill(e: any, amount: number, p: any)
		if e.dead or self:isFrozen(e) then
			return
		end
		e.chill += if e.boss then amount * 0.35 else amount
		if e.chill >= 100 then
			e.chill = 0
			-- The boss shrugs off a freeze quickly.
			e.frozenUntil = self.time + (if e.boss then 0.6 else self.T.FreezeTime) + (if p and p.unique == "Winter" then 1 else 0)
			if e.boss and p and p.unique == "Casket" then
				for _ = 1, 2 do
					self:ghost(e.x, e.z, p)
				end
			end
			if p and p.unique == "Winter" then
				self.emit("ring", { x = e.x, z = e.z, r = 11, style = "Frost" })
				for _, o in self:enemiesNear(e.x, e.z, 11) do
					if o ~= e then
						self:chill(o, 55, p)
					end
				end
			end
		end
	end

	-- Returns how many it reached. each: also called on everyone it jumps to.
	function Sim:chain(from: any, targets: number, dmg: number, p: any, kind: string, each: ((any) -> ())?): number
		local hit, points, at = { [from.id] = true }, { from.x, from.z }, from
		for _ = 1, targets do
			local best, bestD = nil, self.T.ChainRange
			for _, e in self.enemies do
				if not hit[e.id] then
					local d = dist(at, e) - e.radius
					if d < bestD then
						best, bestD = e, d
					end
				end
			end
			if not best then
				break
			end
			hit[best.id] = true
			table.insert(points, best.x)
			table.insert(points, best.z)
			at = best
			if each then
				each(best)
			end
			self:damage(best, dmg, p, kind)
		end
		if #points > 2 then
			self.emit("arc", { points = points, style = kind })
		end
		return #points / 2 - 1
	end

	-- Secondaries call this so every weapon matches your core.
	function Sim:applyElement(e: any, p: any, power: number)
		if p.core == "Fire" then
			self:burn(e, power, p)
		elseif p.core == "Frost" then
			self:chill(e, 30 * power, p)
		elseif p.core == "Storm" then
			self:chain(e, 1, 9 * power * self:flat(), p, "shock")
		elseif p.core == "Steel" then
			self:damage(e, 10 * power * self:flat(), p, "hit") -- no element, just more bullets
		elseif p.core == "Samurai" then
			self:damage(e, 11 * power * self:flat(), p, "hit")
			self:addRage(p, 1.5 * power)
		elseif p.core == "Blood" then
			self:damage(e, 8 * power * self:flat(), p, "Blood")
			self:heal(p, 0.4 * power)
		end
	end

	------------------------------------------------------------ gun

	function Sim:canAct(p: any): boolean
		return not self.paused and p ~= nil and p.core ~= nil and not p.down and (self.phase == "combat" or self.phase == "clear")
	end

	-- The client shows its shot instantly and reports hits; the server owns timing and damage.
	function Sim:fire(key: any, shotId: number, aim: number, x: number, z: number)
		local p = self.players[key]
		if not self:canAct(p) or p.fireTokens < 1 or p.shots[shotId] then
			return
		end
		if (x - p.x) ^ 2 + (z - p.z) ^ 2 > 8 ^ 2 then
			x, z = p.x, p.z
		end
		local s, T = p.stats, self.T
		if s.melee or self.time < p.glovesUntil then
			self:swing(p, shotId, aim, x, z)
			return
		end
		local bonus = 1
		if s.heat then
			-- The client locks at 100. The server allows a little extra for network jitter.
			if self.time < p.overheatUntil - 0.15 then
				return
			end
			-- Lockdown counts as fully hot.
			local hot = if self.time < p.lockUntil then 1 else math.min(1, p.heat / 100)
			if p.unique == "RedHot" then
				bonus = 1 + 0.6 * hot
			end
			if hot > 2 / 3 then
				bonus *= self:lastThird(p)
			end
			if self.time >= p.lockUntil then
				p.heat += s.heat
				if p.heat >= 100 + s.heat * 2 then
					self:overheat(p)
				end
			end
		else
			if p.reloadAt and self.time - p.reloadAt >= p.stats.reload - 0.15 then
				p.ammo, p.reloadAt, p.power = s.mag, nil, false
			end
			if p.reloadAt or p.ammo <= 0 then
				if not p.reloadAt then
					self:startReload(p)
				end
				self:sendAmmo(p)
				return
			end
			bonus = (if p.power then T.PerfectBonus else 1) * (if p.ammo <= s.mag / 3 then self:lastThird(p) else 1)
			p.ammo -= 1
			if p.ammo <= 0 then
				self:startReload(p)
			end
		end
		if p.core == "Blood" then
			bonus *= self:payBlood(p)
		end
		p.lastShot = self.time
		p.fireTokens -= 1
		p.shots[shotId] = { x = x, z = z, aim = aim, at = self.time, stats = s, hits = {}, bonus = bonus }
		self.emit("shot", { key = key, id = shotId, aim = aim, x = x, z = z, core = p.core, pellets = s.pellets, spread = s.spread, jitter = s.jitter, range = s.range, speed = s.speed, bend = s.bend })
		for id, shot in p.shots do
			if shot == true or self.time - shot.at > 3 then
				p.shots[id] = nil
			end
		end
	end

	-- What bigger magazines add to their last third, or to a gun that is nearly too hot.
	function Sim:lastThird(p: any): number
		return 1 + 0.18 * self:has(p, "Mag") + self:part(p, "last")
	end

	-- Bonus for hitting someone from this far away.
	function Sim:upClose(p: any, d: number): number
		return if d < 12 then 1 + 0.28 * self:has(p, "Knuckles") + self:part(p, "close") else 1
	end

	-- Nocturne's price for a shot. Returns the damage multiplier it bought.
	function Sim:payBlood(p: any): number
		local b = self.defs.Cores.Blood.blood
		local vein = p.unique == "Vein"
		local mul = if vein then 1 + 1.2 * (1 - p.hp / p.maxHp) else 1
		local least = if vein then 1 else p.maxHp * b.floor
		if self.phase == "combat" and p.hp - b.cost >= least then
			p.hp -= b.cost
			p.dirty = true
			mul *= 1 + b.bonus
		end
		return mul
	end

	-- The client reports this the moment its own gauge fills, so both sides stay in step.
	function Sim:reportOverheat(key: any)
		local p = self.players[key]
		if self:canAct(p) and p.stats.heat and p.heat >= 85 and self.time >= p.overheatUntil then
			self:overheat(p)
		end
	end

	function Sim:overheat(p: any)
		if p.unique == "Meltdown" then
			p.heat = 40
			self:explode(p.x, p.z, 18, 160 * self:flat(), p, "boom")
		else
			p.heat = 0
			p.overheatUntil = self.time + p.stats.overheat
		end
	end

	function Sim:claimHit(key: any, shotId: number, pellet: number, enemyId: number)
		local p, e = self.players[key], self.enemies[enemyId] or self.barrels[enemyId]
		local shot = p and p.shots[shotId]
		if not shot or shot == true or not e or e.dead or pellet % 1 ~= 0 or pellet < 1 or pellet > shot.stats.pellets then
			return
		end
		local s = shot.stats
		local hits = shot.hits[pellet]
		if not hits then
			hits = {}
			shot.hits[pellet] = hits
		end
		if #hits > s.pierce or table.find(hits, enemyId) then
			return
		end
		-- Was the enemy near this pellet's path recently? History covers what the player saw on their screen.
		local a = self.Geo.pelletAngle(shot.aim, pellet, s.pellets, s.spread, s.jitter, shotId)
		local ex, ez = shot.x + math.cos(a) * (s.range + 3), shot.z + math.sin(a) * (s.range + 3)
		local bestD, bx, bz = math.huge, e.x, e.z
		for _, h in e.history or { { e.x, e.z } } do
			local d = self.Geo.distToSeg(h[1], h[2], shot.x, shot.z, ex, ez)
			if d < bestD then
				bestD, bx, bz = d, h[1], h[2]
			end
		end
		if bestD > (e.radius or self.defs.Rooms.Barrels.radius) + 2.5 then
			-- Magnetized Rounds: anywhere inside the cone they can bend to.
			local off = math.atan2(bz - shot.z, bx - shot.x) - a
			off = math.abs((off + math.pi) % (math.pi * 2) - math.pi)
			local far = math.sqrt((bx - shot.x) ^ 2 + (bz - shot.z) ^ 2)
			if s.bend == 0 or e.kind == nil or far > s.range + 4 or off > math.rad(s.bend) + ((e.radius or 2) + 2) / math.max(4, far) then
				return
			end
		end
		local travelled = math.sqrt((bx - shot.x) ^ 2 + (bz - shot.z) ^ 2)
		if self.time - shot.at < (travelled - (e.radius or 2)) / s.speed - 0.15 then
			return
		end
		for _, b in self:cover() do
			if self.Geo.segBox(shot.x, shot.z, bx, bz, b, -1.5) then
				return
			end
		end
		table.insert(hits, enemyId)
		if self.barrels[enemyId] then
			self:popBarrel(e, p)
			return
		end
		-- Drill Bits: every enemy it already went through makes the bullet hit harder.
		self:bulletHit(p, e, s.damage * shot.bonus * (1 + s.through * (#hits - 1)), travelled, s)
	end

	function Sim:bulletHit(p: any, e: any, dmg: number, travelled: number, s: any)
		dmg *= self:upClose(p, travelled)
		if travelled > 28 then
			dmg *= self:bonus(p, "far")
		end
		if self:has(p, "Skates") > 0 and p.speed > 14 then
			dmg *= 1 + 0.1 * self:has(p, "Skates")
		end
		if p.core == "Fire" then
			self:burn(e, s.burn, p)
		elseif p.core == "Frost" then
			self:chill(e, self.defs.Cores.Frost.chill, p)
			if p.unique == "Avalanche" then
				self.emit("ring", { x = e.x, z = e.z, r = 8, style = "Frost" })
				for _, o in self:enemiesNear(e.x, e.z, 8) do
					if o ~= e then
						self:damage(o, dmg * 0.5, p, "ice")
						self:chill(o, 25, p)
					end
				end
			end
		elseif p.core == "Storm" then
			p.hitCount += 1
			if self.time < p.overcharge or p.hitCount >= s.chainEvery then
				p.hitCount = 0
				local power = dmg * (if p.unique == "Railgun" then 0.4 else 1.2)
				if self:chain(e, self.defs.Cores.Storm.chainTargets, power, p, "shock") == 0 then
					self:damage(e, power * 0.35, p, "shock") -- nobody to jump to, so it jumps back
				end
			end
		end
		if p.unique == "Colony" then
			p.hitCount += 1
			if p.hitCount >= 5 then
				p.hitCount = 0
				self:bat(p, e)
			end
		end
		if self:has(p, "Fork") > 0 then
			self:chain(e, self:has(p, "Fork"), dmg * 0.3, p, "hit", if p.core == "Fire" then function(o)
				self:burn(o, s.burn * 0.3, p)
			end elseif p.core == "Frost" then function(o)
				self:chill(o, self.defs.Cores.Frost.chill * 0.3, p)
			end else nil)
		end
		self:damage(e, dmg, p, "hit")
	end

	------------------------------------------------------------ dash and core ability

	-- Returns true if the dash was allowed.
	function Sim:dash(key: any, dx: number, dz: number): boolean
		local p = self.players[key]
		local len = math.sqrt(dx * dx + dz * dz)
		if not self:canAct(p) or p.dashes < 0.9 or len < 0.1 or self.time < p.lockUntil then
			return false
		end
		local T = self.T
		p.dashes = math.max(0, p.dashes - 1)
		p.safeUntil = math.max(p.safeUntil, self.time + T.DashInvuln)
		self.emit("dash", { key = key })
		local reach = T.DashSpeed * T.DashTime
		local x2, z2 = p.x + dx / len * reach, p.z + dz / len * reach
		if self:has(p, "Boots") > 0 then
			for _, e in self:enemiesNear(p.x, p.z, reach + 4) do
				if self.Geo.distToSeg(e.x, e.z, p.x, p.z, x2, z2) < e.radius + 3 then
					self:damage(e, 80 * self:flat() * self:has(p, "Boots") * self:upClose(p, 0), p, "boom")
				end
			end
		end
		if p.stats.melee then
			-- The blade is out during a dash.
			for _, e in self:enemiesNear(p.x, p.z, reach + 4) do
				if self.Geo.distToSeg(e.x, e.z, p.x, p.z, x2, z2) < e.radius + 2.5 then
					self:damage(e, 40 * self:flat() * self:bonus(p, "damage"), p, "hit")
					self:addRage(p, self.defs.Cores[p.core].rage.hit)
				end
			end
		end
		if p.unique == "Blink" then
			self:explode(p.x, p.z, 10, 45 * self:flat(), p, "shock")
			self:explode(x2, z2, 10, 45 * self:flat(), p, "shock")
			p.overcharge = math.max(p.overcharge, self.time + 1.2)
		end
		return true
	end

	-- dx, dz: where they aim, for abilities that go somewhere. Returns true if it moves them.
	function Sim:ability(key: any, dx: number?, dz: number?): boolean?
		local p = self.players[key]
		if not self:canAct(p) or self.time < p.abilityAt or (p.core == "Steel" and self.phase ~= "combat") then
			return
		end
		local a = self.defs.Cores[p.core].ability
		local len = math.sqrt((dx or 0) ^ 2 + (dz or 0) ^ 2)
		if len > 0.01 then
			dx, dz = (dx :: number) / len, (dz :: number) / len
		else
			dx, dz = 1, 0
		end
		self.emit("cast", { key = key, core = p.core, x = p.x, z = p.z, r = a.radius or 9, dx = dx, dz = dz })
		p.abilityAt = self.time + a.cooldown / self:bonus(p, "ability")
		p.dirty = true
		if p.core == "Fire" then
			local function ring()
				self:explode(p.x, p.z, a.radius, a.damage * self:abilityPower(p), p, "Fire")
				for _, e in self:enemiesNear(p.x, p.z, a.radius) do
					self:burn(e, 3, p)
				end
			end
			ring()
			if p.unique == "Meteor" then
				local near = self:enemiesNear(p.x, p.z, 50)
				for i = 1, 5 do
					self:after(0.15 * i, function()
						local t = near[(i - 1) % math.max(1, #near) + 1]
						local x, z = if t then t.x else p.x + (i - 3) * 8, if t then t.z else p.z - 12
						self.emit("meteor", { x = x, z = z, time = 0.45, r = 8 })
						self:after(0.45, function()
							self:explode(x, z, 8, 90 * self:abilityPower(p), p, "Fire")
							for _, e in self:enemiesNear(x, z, 8) do
								self:burn(e, 2, p)
							end
						end)
					end)
				end
			end
		elseif p.core == "Frost" then
			local r = a.radius
			self.emit("ring", { x = p.x, z = p.z, r = r, style = "Frost" })
			for _, e in self:enemiesNear(p.x, p.z, r) do
				local frozen = self:isFrozen(e)
				self:damage(e, (if frozen then a.shatter else a.damage) * self:abilityPower(p), p, "ice")
				if not frozen then
					self:chill(e, 70, p)
				end
			end
		elseif p.core == "Storm" then
			p.overcharge = self.time + a.duration
			p.rateUntil, p.rateMul = p.overcharge, 1.25
			self.emit("buff", { key = key, time = a.duration, kind = "overcharge" })
		elseif p.core == "Blood" then
			local near = self:enemiesNear(p.x, p.z, a.radius)
			local drained = 0
			for _, e in near do
				drained += if e.boss then 4 else 1
				self.emit("drain", { key = key, x = e.x, z = e.z })
				self:damage(e, a.damage * self:abilityPower(p), p, "Blood")
			end
			self:heal(p, math.min(a.max, a.heal * drained))
			if p.unique == "Noon" then
				for i = 1, 12 do
					self:after(0.25 + i * 0.06, function()
						if p.down then
							return
						end
						local seen = {}
						for _, e in self:enemiesNear(p.x, p.z, 55) do
							if not self.Geo.cast(p.x, p.z, e.x, e.z, self:cover(), 0, self.T.Half) then
								table.insert(seen, e)
							end
						end
						if #seen > 0 then
							local e = seen[(i - 1) % #seen + 1]
							self.emit("noon", { key = key, x = e.x, z = e.z })
							self:damage(e, 42 * self:abilityPower(p), p, "Blood")
						end
					end)
				end
			end
		elseif p.core == "Steel" then
			p.lockUntil = self.time + a.duration
			p.rateUntil, p.rateMul = p.lockUntil, a.rate
			p.heat, p.overheatUntil = 0, 0
			self.emit("buff", { key = key, time = a.duration, kind = "lockdown" })
		elseif p.core == "Samurai" then
			-- Last Step: across the room in one line. The cuts land a moment after he has passed.
			local far = a.range * (self.Geo.cast(p.x, p.z, p.x + dx * a.range, p.z + dz * a.range, self.boxes, 1.4, self.T.Half) or 1)
			local x1, z1, x2, z2 = p.x, p.z, p.x + dx * far, p.z + dz * far
			p.safeUntil = math.max(p.safeUntil, self.time + a.time + 0.3)
			self:cutBullets(p, x1, z1, x2, z2, a.width)
			self:after(a.time + 0.12, function()
				for _, e in self:enemiesNear((x1 + x2) / 2, (z1 + z2) / 2, far / 2 + a.width) do
					if self.Geo.distToSeg(e.x, e.z, x1, z1, x2, z2) < e.radius + a.width then
						self:damage(e, a.damage * self:abilityPower(p), p, "crit")
					end
				end
				self:popBarrels(x2, z2, a.width, p)
			end)
			self:addRage(p, a.rage)
			return true
		end
		return nil
	end

	------------------------------------------------------------ blade, fists and rage

	function Sim:addRage(p: any, amount: number)
		if not p.stats.melee or self.time < p.superUntil or self.phase ~= "combat" then
			return
		end
		p.rage = math.min(100, p.rage + amount * p.stats.rage)
		p.rageAt = self.time
		p.dirty = true
		if p.rage >= 100 then
			local time = self.defs.Cores[p.core].super.duration + (if p.unique == "Oni" then 3 else 0)
			p.superUntil = self.time + time
			p.safeUntil = math.max(p.safeUntil, self.time + 0.6)
			self.emit("buff", { key = p.key, time = time, kind = "super" })
		end
	end

	function Sim:stepRage(p: any, dt: number)
		if p.fury > 0 and self.time >= p.glovesUntil then
			p.fury = 0
			p.dirty = true
		end
		if p.rage <= 0 or not p.stats.melee then
			return
		end
		local rule = self.defs.Cores[p.core].rage
		if p.superUntil > 0 then
			if self.time >= p.superUntil then
				p.superUntil, p.rage = 0, 0
				p.dirty = true
				self.emit("buffend", { key = p.key })
			end
		elseif self.time - p.rageAt > rule.wait then
			p.rage = math.max(0, p.rage - rule.drain * (if p.unique == "Oni" then 2 else 1) * dt)
			p.dirty = true
		end
	end

	-- How long an enemy bullet has been flying. Stopped time does not count.
	function Sim:bulletAge(b: any): number
		return (if self.time < self.stopUntil then self.stopUntil else self.time) - b.at
	end

	-- Removes enemy bullets around a line and returns how many.
	function Sim:cutBullets(p: any, x1: number, z1: number, x2: number, z2: number, width: number, inside: ((number, number) -> boolean)?): number
		local n = 0
		for i = #self.bullets, 1, -1 do
			local b = self.bullets[i]
			local age = math.min(self:bulletAge(b), b.life)
			local x, z = b.x + b.vx * age, b.z + b.vz * age
			if age > 0 and b.r < 1.5 and self.Geo.distToSeg(x, z, x1, z1, x2, z2) < width and (not inside or inside(x, z)) then
				table.remove(self.bullets, i)
				self.emit("unbullet", { id = b.id, cut = true })
				n += 1
				if p.unique == "Mirror" then
					local target = self:enemiesNear(x, z, 40)[1]
					if target then
						self.emit("arc", { points = { x, z, target.x, target.z }, style = "hit" })
						self:damage(target, 45 * self:flat(), p, "crit")
					end
				end
			end
		end
		return n
	end

	-- One cut or punch: everyone inside the arc, on what the player saw a moment ago.
	function Sim:swing(p: any, shotId: number, aim: number, x: number, z: number)
		local s, gloves = p.stats, self.time < p.glovesUntil
		local w, core = self.defs.Secondaries.Gloves, self.defs.Cores[p.core]
		local super = not gloves and self.time < p.superUntil
		p.fireTokens -= 1
		p.shots[shotId] = true
		p.combo = if self.time - p.lastShot < 1 then p.combo % 3 + 1 else 1
		p.lastShot = self.time
		local heavy = not gloves and p.combo == 3
		local reach, arc, dmg
		if gloves then
			reach, arc, dmg = w.reach, w.arc, w.damage * self:secondaryPower(p) * (1 + 0.28 * self:has(p, "Knuckles"))
		else
			reach = s.range * (if super then core.super.reach else 1) * (if heavy then s.melee.heavyReach else 1)
			arc = if heavy then s.melee.heavyArc else s.melee.arc
			dmg = s.damage * (if heavy then s.melee.heavy else 1) * (if super or p.rage > 200 / 3 then self:lastThird(p) else 1)
		end
		self.emit("swing", { key = p.key, x = x, z = z, aim = aim, n = p.combo, reach = reach, arc = arc, super = super, fist = gloves })
		local least = math.cos(math.rad(arc / 2))
		local ax, az = math.cos(aim), math.sin(aim)
		local function inArc(ex: number, ez: number, r: number): boolean
			local dx, dz = ex - x, ez - z
			local d = math.sqrt(dx * dx + dz * dz)
			return d < reach + r and (d < r + 2.5 or (dx * ax + dz * az) / d > least)
		end
		local hits = {}
		for _, e in self.enemies do
			local touched = inArc(e.x, e.z, e.radius)
			for i = 1, math.min(8, #e.history) do
				touched = touched or inArc(e.history[i][1], e.history[i][2], e.radius)
			end
			if touched and not self.Geo.cast(x, z, e.x, e.z, self:cover(), 0, self.T.Half) then
				table.insert(hits, e)
			end
		end
		for i, e in hits do
			if e.dead then
				continue
			end
			if gloves then
				p.fury = math.min(100, p.fury + w.fury)
				if not e.boss then
					e.x, e.z = self.Geo.resolve(e.x + ax * 1.6, e.z + az * 1.6, e.radius, self.boxes, self.T.Half)
				end
				self:damage(e, dmg, p, if p.fury >= 100 then "crit" else "hit")
				if not e.dead and p.combo == 3 then
					self:applyElement(e, p, 1)
				end
			else
				self:addRage(p, core.rage.hit)
				self:bulletHit(p, e, dmg * (1 + math.min(0.6, s.through * (i - 1))), 0, s)
			end
		end
		if super and #hits > 0 then
			self:heal(p, math.min(core.super.healMax, core.super.heal * #hits))
		end
		for _, b in table.clone(self.barrels) do
			if inArc(b.x, b.z, 1.5) then
				self:popBarrel(b, p)
			end
		end
		-- Bullets are cut by the front of the blade only.
		local cut = self:cutBullets(p, x, z, x + ax * reach, z + az * reach, reach * 0.55)
		if cut > 0 and not gloves then
			self:addRage(p, cut * (core.rage.cut + (if p.unique == "Mirror" then 3 else 0)))
		end
		if super or heavy and p.unique == "Moon" then
			self:bladeWave(p, x, z, aim, if super then core.super.wave else 26, dmg * (if super then core.super.waveDamage else 0.7), hits)
		end
		p.dirty = true
	end

	-- A cut that leaves the blade. already: enemies the blade itself hit.
	function Sim:bladeWave(p: any, x: number, z: number, aim: number, len: number, dmg: number, already: { any })
		local dx, dz = math.cos(aim), math.sin(aim)
		len *= self.Geo.cast(x, z, x + dx * len, z + dz * len, self:cover(), 0, self.T.Half) or 1
		self.emit("wave_cut", { key = p.key, x = x, z = z, aim = aim, len = len })
		self:after(0.1, function()
			for _, e in self:enemiesNear(x + dx * len / 2, z + dz * len / 2, len / 2 + 3) do
				if not table.find(already, e) and self.Geo.distToSeg(e.x, e.z, x, z, x + dx * len, z + dz * len) < e.radius + 2.5 then
					self:damage(e, dmg, p, "hit")
				end
			end
		end)
	end


	------------------------------------------------------------ secondaries

	function Sim:secondaryCooldown(p: any): number
		return self.defs.Secondaries[p.secondary].cooldown * 0.75 ^ self:has(p, "Spinner") / self:bonus(p, "secondary")
	end

	function Sim:useSecondary(key: any, tx: number, tz: number)
		local p = self.players[key]
		if not self:canAct(p) or not p.secondary or self.time < p.secondaryAt then
			return
		end
		if self:powerUp(p) then
			return
		end
		local kind = p.secondary
		local w = self.defs.Secondaries[kind]
		p.secondaryAt = self.time + self:secondaryCooldown(p)
		p.dirty = true
		local dx, dz = tx - p.x, tz - p.z
		local len = math.max(0.01, math.sqrt(dx * dx + dz * dz))
		local aim = math.atan2(dz, dx)
		if kind == "Grenade" then
			local d = math.min(len, w.range)
			local x, z = p.x + dx / len * d, p.z + dz / len * d
			self.emit("lob", { x1 = p.x, z1 = p.z, x2 = x, z2 = z, time = w.delay, r = w.radius, core = p.core })
			self:after(w.delay, function()
				self:explode(x, z, w.radius, w.damage * self:secondaryPower(p), p, "boom")
				for _, e in self:enemiesNear(x, z, w.radius) do
					self:applyElement(e, p, 2)
				end
			end)
		elseif kind == "Blast" then
			self.emit("cone", { x = p.x, z = p.z, aim = aim, range = w.range, arc = w.arc, core = p.core })
			for _, e in self:enemiesNear(p.x, p.z, w.range) do
				local ex, ez = e.x - p.x, e.z - p.z
				local el = math.max(0.01, math.sqrt(ex * ex + ez * ez))
				local facing = (ex * dx + ez * dz) / (el * len)
				if el < e.radius + 3 or facing > math.cos(math.rad(w.arc / 2)) then
					if not e.boss then
						e.x, e.z = self.Geo.resolve(e.x + ex / el * w.knock, e.z + ez / el * w.knock, e.radius, self.boxes, self.T.Half)
					end
					self:damage(e, w.damage * self:secondaryPower(p) * self:upClose(p, el - e.radius), p, "boom")
					if not e.dead then
						self:applyElement(e, p, 2)
					end
				end
			end
		elseif kind == "Turret" then
			local t = { id = self:id(), x = p.x, z = p.z, owner = p, untilT = self.time + w.duration, nextShot = 0, shots = 0 }
			table.insert(self.turrets, t)
			self.emit("turret", { id = t.id, x = t.x, z = t.z, time = w.duration, core = p.core })
		elseif kind == "Wall" then
			local cx, cz = p.x + dx / len * 5, p.z + dz / len * 5
			local nx, nz = -dz / len * w.half, dx / len * w.half
			local wall = { x1 = cx - nx, z1 = cz - nz, x2 = cx + nx, z2 = cz + nz, untilT = self.time + w.duration, owner = p, nextTick = 0 }
			table.insert(self.walls, wall)
			self.emit("wall", { x1 = wall.x1, z1 = wall.z1, x2 = wall.x2, z2 = wall.z2, time = w.duration, core = p.core })
		elseif kind == "Guitar" then
			self.emit("guitar", { key = key, time = w.waves * w.every, core = p.core })
			for i = 1, w.waves do
				self:after((i - 1) * w.every, function()
					if p.down then
						return
					end
					self.emit("chord", { key = key, x = p.x, z = p.z, r = w.radius, n = i, core = p.core })
					for _, e in self:enemiesNear(p.x, p.z, w.radius) do
						if not e.boss then
							e.slowUntil = math.max(e.slowUntil or 0, self.time + w.slow)
						end
						self:damage(e, w.damage * self:secondaryPower(p), p, "shock")
						if not e.dead and i == w.waves then
							self:applyElement(e, p, 2)
						end
					end
				end)
			end
		elseif kind == "Battery" then
			self:explode(p.x, p.z, w.radius, w.damage * self:secondaryPower(p), p, "shock")
			for _, e in self:enemiesNear(p.x, p.z, w.radius) do
				self:applyElement(e, p, 2)
			end
		elseif kind == "Gloves" then
			p.glovesUntil, p.fury, p.reloadAt = self.time + w.duration, 0, nil
			p.overheatUntil, p.heat = 0, 0
			p.lockUntil = math.min(p.lockUntil, self.time)
			if p.stats.mag then
				p.ammo = p.stats.mag
				self:sendAmmo(p)
			end
			self.emit("buff", { key = key, time = w.duration, kind = "gloves" })
		elseif kind == "Watch" then
			self:stopTime(w.duration)
			self.emit("timestop", { key = key, time = w.duration })
		elseif kind == "Saw" then
			local ux, uz, power = dx / len, dz / len, w.damage * self:secondaryPower(p)
			local x1, z1 = p.x, p.z
			local reach = w.range * (self.Geo.cast(x1, z1, x1 + ux * w.range, z1 + uz * w.range, {}, 0, self.T.Half) or 1)
			self.emit("saw", { key = key, x = x1, z = z1, dx = ux, dz = uz, reach = reach, time = w.time, core = p.core })
			for pass = 0, 1 do
				local hit = {}
				for i = 1, 8 do
					self:after(w.time * (pass + i / 8), function()
						local t = if pass == 0 then i / 8 else 1 - i / 8
						local x = if pass == 0 then x1 + ux * reach * t else p.x + (x1 + ux * reach - p.x) * t
						local z = if pass == 0 then z1 + uz * reach * t else p.z + (z1 + uz * reach - p.z) * t
						for _, e in self:enemiesNear(x, z, w.width) do
							if not hit[e.id] then
								hit[e.id] = true
								self:damage(e, power, p, "hit")
								if not e.dead then
									self:applyElement(e, p, 1.5)
								end
							end
						end
					end)
				end
			end
		elseif kind == "Mines" then
			for i = 1, w.count do
				local a = aim + math.pi + (i - 2) * 1.1
				local x, z = self.Geo.resolve(p.x + math.cos(a) * 5, p.z + math.sin(a) * 5, 1, self.boxes, self.T.Half)
				local m = { id = self:id(), x = x, z = z, owner = p, arm = self.time + w.arm, untilT = self.time + w.duration }
				table.insert(self.mines, m)
				self.emit("mine", { id = m.id, x = x, z = z, core = p.core })
			end
		end
	end

	-- Modified Watch: everything that belongs to the enemies happens later. Players, fire and frost carry on.
	local LATER = { "Until$", "At$", "Next$", "End$", "^next", "^at$", "^till$" }
	local KEEP: { [string]: boolean } = { burnUntil = true, frozenUntil = true, ballAt = true, slowUntil = true }
	local function postpone(t: any, now: number, by: number, deep: boolean)
		for key, v in t do
			if type(key) == "string" and type(v) == "number" and v > now - 5 and v < math.huge and not KEEP[key] then
				for _, pattern in LATER do
					if key:find(pattern) then
						t[key] = v + by
						break
					end
				end
			elseif deep and type(v) == "table" and key ~= "def" and key ~= "history" and key ~= "strike" and key ~= "burnOwner" then
				postpone(v, now, by, false)
			end
		end
	end

	function Sim:stopTime(time: number)
		local by = self.time + time - math.max(self.time, self.stopUntil)
		if by <= 0 then
			return
		end
		self.stopUntil = self.time + time
		for _, e in self.enemies do
			postpone(e, self.time, by, true)
		end
		for _, list in { self.bullets, self.strikes } do
			for _, b in list do
				b.at += by
			end
		end
		for _, t in self.timers do
			if t.foe then
				t.at += by
			end
		end
		self.ventAt = (self.ventAt or 0) + by
	end

	------------------------------------------------------------ per-step

	function Sim:stepCombat(dt: number)
		for _, e in self.enemies do
			if e.burn > 0 then
				if self.time >= e.burnUntil then
					e.burn = 0
				elseif self.time >= e.burnTick then
					e.burnTick = self.time + 0.5
					self:damage(e, e.burn * self.T.BurnDps * 0.5, e.burnOwner, "burn")
				end
			end
			if e.chill > 0 then
				e.chill = math.max(0, e.chill - self.T.ChillDecay * dt)
			end
		end
		for _, p in self.players do
			if p.core and not p.down and self.enemyCount > 0 then
				local drone = self:has(p, "Drone")
				if drone > 0 and self.time >= p.droneAt then
					local best, bestD = nil, 38
					for _, e in self.enemies do
						local d = dist(p, e)
						if d < bestD and not self.Geo.cast(p.x, p.z, e.x, e.z, self:cover(), 0, self.T.Half) then
							best, bestD = e, d
						end
					end
					if best then
						p.droneAt = self.time + 0.75 / drone
						self.emit("drone", { key = p.key, x = best.x, z = best.z })
						self:damage(best, 22 * self:flat(), p, "hit")
					end
				end
				local balls = self:has(p, "Ball")
				for i = 1, balls do
					local a = self.time * 2.8 + i / balls * math.pi * 2
					local x, z = p.x + math.cos(a) * 7.5, p.z + math.sin(a) * 7.5
					for _, e in self:enemiesNear(x, z, 1.8) do
						if self.time >= (e.ballAt or 0) then
							e.ballAt = self.time + 0.5
							local dx, dz = e.x - p.x, e.z - p.z
							local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
							if not e.boss then
								e.x, e.z = self.Geo.resolve(e.x + dx / d * 4, e.z + dz / d * 4, e.radius, self.boxes, self.T.Half)
							end
							self.emit("ball", { x = x, z = z })
							self:damage(e, 45 * self:flat(), p, "hit")
						end
					end
				end
				if p.unique == "Tesla" and self.time >= p.teslaAt then
					p.teslaAt = self.time + 0.5
					local near = self:enemiesNear(p.x, p.z, 17)
					table.sort(near, function(a, b)
						return dist(p, a) < dist(p, b)
					end)
					for i = 1, math.min(3, #near) do
						self.emit("arc", { points = { p.x, p.z, near[i].x, near[i].z }, style = "shock" })
						self:damage(near[i], 22 * self:flat(), p, "shock")
					end
				end
			end
		end
		local mw = self.defs.Secondaries.Mines
		for i = #self.mines, 1, -1 do
			local m = self.mines[i]
			local set = self.time >= m.untilT
			if not set and self.time >= m.arm then
				set = #self:enemiesNear(m.x, m.z, mw.trigger) > 0
			end
			if set then
				table.remove(self.mines, i)
				self.emit("unmine", { id = m.id })
				if self.time < m.untilT then
					self:explode(m.x, m.z, mw.radius, mw.damage * self:secondaryPower(m.owner), m.owner, "boom")
					for _, e in self:enemiesNear(m.x, m.z, mw.radius) do
						self:applyElement(e, m.owner, 1.5)
					end
				end
			end
		end
		local tw = self.defs.Secondaries.Turret
		for i = #self.turrets, 1, -1 do
			local t = self.turrets[i]
			if self.time >= t.untilT then
				table.remove(self.turrets, i)
			elseif self.time >= t.nextShot then
				local best, bestD = nil, tw.range
				for _, e in self.enemies do
					local d = dist(t, e)
					if d < bestD and not self.Geo.cast(t.x, t.z, e.x, e.z, self:cover(), 0, self.T.Half) then
						best, bestD = e, d
					end
				end
				if best then
					t.nextShot = self.time + tw.interval
					t.shots += 1
					self.emit("turretShot", { id = t.id, x = best.x, z = best.z })
					self:damage(best, tw.damage * self:secondaryPower(t.owner), t.owner, "hit")
					if not best.dead and t.shots % 3 == 0 then
						self:applyElement(best, t.owner, 1)
					end
				end
			end
		end
		local ww = self.defs.Secondaries.Wall
		for i = #self.walls, 1, -1 do
			local w = self.walls[i]
			if self.time >= w.untilT then
				table.remove(self.walls, i)
			elseif self.time >= w.nextTick then
				w.nextTick = self.time + 0.5
				for _, e in self.enemies do
					if self.Geo.distToSeg(e.x, e.z, w.x1, w.z1, w.x2, w.z2) < e.radius + 1.5 then
						self:damage(e, ww.damage * self:secondaryPower(w.owner), w.owner, "hit")
						if not e.dead then
							self:applyElement(e, w.owner, 1)
						end
					end
				end
			end
		end
	end
end
