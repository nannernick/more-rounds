-- Player stats, health, ammo, heat, items, shop and pickups.
return function(Sim: any)
	function Sim:addPlayer(key: any, name: string)
		local p: any = { key = key, name = name, x = 0, z = 6, lag = 0, progress = self.defs.Progress.clean(nil, self.defs.Cores.Order) }
		self.players[key] = p
		self:resetPlayer(p)
		self:setPaused(false)
		return p
	end

	function Sim:removePlayer(key: any)
		self.players[key] = nil
		if next(self.players) == nil and self.phase ~= "lobby" then
			self:toLobby()
		end
	end

	function Sim:resetPlayer(p: any)
		p.items, p.levels, p.unique, p.stats = {}, {}, nil, {}
		p.choices, p.looted, p.shop, p.phoenixUsed = {}, false, {}, false
		p.secondary, p.secondaryAt = nil, 0
		p.abilityAt, p.rateUntil, p.rateMul, p.overcharge, p.lockUntil = 0, 0, 1, 0, 0
		p.scrap, p.kills, p.damageDone, p.hitCount = 0, 0, 0, 0
		p.shots, p.fireTokens = {}, 1
		p.ammo, p.reloadAt, p.reloadTried, p.power = 0, nil, false, false
		p.heat, p.lastShot, p.overheatUntil = 0, 0, 0
		p.down, p.reviveTime, p.safeUntil = false, 0, 0
		p.droneAt, p.teslaAt, p.xpGained = 0, 0, 0
		self:recompute(p)
		p.hp = p.maxHp
		p.dashes = p.stats.dashes
		p.ammo = p.stats.mag or 0
		p.dirty = true
	end

	-- Level of an item, or 1 for the held unique.
	function Sim:has(p: any, id: string): number
		return p.levels[id] or 0
	end

	-- Everything the client needs to predict its own gun lives in p.stats.
	function Sim:recompute(p: any)
		p.levels = {}
		for _, it in p.items do
			p.levels[it.id] = it.level
		end
		if p.unique then
			p.levels[p.unique] = 1
		end
		local s = {} :: any
		s.dashes = 1 + self:has(p, "Energy")
		p.maxHp = 100
		if p.core then
			local c = self.defs.Cores[p.core]
			p.maxHp = math.floor(c.hp * self:bonus(p, "health") + 0.5) + 30 * self:has(p, "Plate")
			s.damage, s.interval, s.pellets, s.spread, s.jitter = c.damage, c.interval, c.pellets, c.spread, c.jitter
			s.range, s.speed, s.pierce, s.burn, s.chainEvery = c.range, c.speed, c.pierce, c.burn, c.chainEvery
			s.reload, s.heat = c.reload, c.heat
			local mag = c.mag
			if p.unique == "Dragon" then
				s.damage *= 0.36
				s.interval, s.pellets, s.spread, s.range, s.burn = 0.075, 3, 26, 25, 0.12
				s.pierce += 2
				mag = 45
			elseif p.unique == "Railgun" then
				s.damage *= 7.5
				s.interval, s.jitter, s.speed, s.range, s.pierce, s.chainEvery = 0.75, 0, 420, 100, 50, 1
				mag = 6
			elseif p.unique == "Twin" then
				s.pellets, s.spread = 2, 5
				s.heat *= 1.3
			elseif p.unique == "RedHot" then
				s.pierce += 2
			end
			-- permanent upgrades
			s.damage *= self:bonus(p, "damage")
			s.interval /= self:bonus(p, "rate")
			if s.heat then
				s.heat /= self:bonus(p, "handling")
			else
				s.reload /= self:bonus(p, "handling")
			end
			local barrel, slugs, drum = self:has(p, "Barrel"), self:has(p, "Slugs"), 1 + 0.4 * self:has(p, "Mag")
			s.damage *= (1 + 0.3 * slugs) * 0.85 ^ barrel
			s.interval *= 1.08 ^ slugs / (1 + 0.18 * self:has(p, "Trigger"))
			s.pellets += barrel
			if s.spread < 6 * barrel then
				s.spread = 6 * barrel
			end
			s.pierce += self:has(p, "Drill")
			if s.heat then
				s.heat /= drum
			else
				s.mag = math.floor(mag * drum + 0.5)
			end
		end
		p.stats = s
		p.dirty = true
	end

	function Sim:selectCore(key: any, id: any, endless: any)
		local p = self.players[key]
		if not p or p.core or self.phase == "results" or type(id) ~= "string" or not table.find(self.defs.Cores.Order, id) then
			return
		end
		if self.phase == "lobby" and self:playerCount() == 0 then
			self.endless = endless == true -- the first coin in decides the mode
		end
		p.core = id
		self:resetPlayer(p)
		if self.phase ~= "lobby" then
			-- Joining mid-run: one item for each floor already done.
			for _ = 2, self.floor do
				self:addChoice(p, "item")
			end
		end
		self.emit("core", { key = key, core = id, endless = self.endless })
	end

	------------------------------------------------------------ permanent progress

	-- 1 plus the character's permanent bonus for a stat.
	function Sim:bonus(p: any, stat: string): number
		local ranks = p.core and p.progress.ranks[p.core]
		return 1 + (ranks and ranks[stat] or 0) * self.defs.Progress[stat].per
	end

	function Sim:setProgress(key: any, data: any)
		local p = self.players[key]
		if p then
			p.progress = self.defs.Progress.clean(data, self.defs.Cores.Order)
			self:recompute(p)
			p.hp = math.min(p.hp, p.maxHp)
			self.emit("progress", p.progress, key)
		end
	end

	-- Everyone still in the run gets XP for the character they are playing.
	function Sim:awardXp(amount: number)
		local P = self.defs.Progress
		for key, p in self.players do
			if p.core then
				local before = P.level(p.progress.xp[p.core])
				p.progress.xp[p.core] += amount
				local after = P.level(p.progress.xp[p.core])
				p.xpGained += amount
				self.emit("progress", p.progress, key)
				self.emit("xp", { amount = amount, total = p.xpGained, level = after, up = after > before }, key)
			end
		end
	end

	-- Points are spent on the main screen, between runs.
	function Sim:spendPoint(key: any, core: any, stat: any)
		local p, P = self.players[key], self.defs.Progress
		if not p or p.core or type(core) ~= "string" or not p.progress.ranks[core] or type(stat) ~= "string" or not table.find(P.Order, stat) then
			return
		end
		local ranks = p.progress.ranks[core]
		if ranks[stat] < P.MaxRank and P.spent(ranks) < (P.level(p.progress.xp[core])) then
			ranks[stat] += 1
			self.emit("progress", p.progress, key)
		end
	end

	function Sim:refundPoints(key: any, core: any)
		local p = self.players[key]
		if p and not p.core and type(core) == "string" and p.progress.ranks[core] then
			for _, id in self.defs.Progress.Order do
				p.progress.ranks[core][id] = 0
			end
			self.emit("progress", p.progress, key)
		end
	end

	------------------------------------------------------------ items

	-- kind: "item" (pick 1 of 3), "unique" (pick 1 of your 3), "upgrade" (pick a held item to level up)
	-- chest: play the chest opening before showing the cards
	function Sim:addChoice(p: any, kind: string, chest: boolean?)
		local items = self.defs.Items
		local options = {}
		if kind == "unique" then
			options = table.clone(items.Uniques[p.core])
		elseif kind == "upgrade" then
			for _, it in p.items do
				if it.level < items.MaxLevel then
					table.insert(options, it.id)
				end
			end
			if #options == 0 then
				kind = "item"
			end
		end
		if kind == "item" then
			local pool = {}
			for _, id in items.Order do
				if self:has(p, id) < items.MaxLevel then
					table.insert(pool, id)
				end
			end
			for _ = 1, math.min(3, #pool) do
				table.insert(options, table.remove(pool, self:randInt(1, #pool)))
			end
		end
		if #options > 0 then
			table.insert(p.choices, { id = self:id(), kind = kind, options = options, chest = chest or false })
			p.dirty = true
		end
	end

	-- slot: which held item to throw away when all 5 slots are full. i = 0 skips for scrap.
	function Sim:pickItem(key: any, i: any, slot: any)
		local p = self.players[key]
		local choice = p and p.choices[1]
		if not choice or (self.phase ~= "clear" and self.phase ~= "combat") then
			return
		end
		local items = self.defs.Items
		if i == 0 and choice.kind ~= "unique" then
			p.scrap += self.defs.Run.SkipScrap
			table.remove(p.choices, 1)
			p.dirty = true
			return
		end
		local id = choice.options[i]
		if not id then
			return
		end
		local oldMax, oldMag = p.maxHp, p.stats.mag or 0
		if choice.kind == "unique" then
			p.unique = id
			self.emit("unique", { key = key, id = id })
		else
			local held = nil
			for _, it in p.items do
				if it.id == id then
					held = it
				end
			end
			if held then
				held.level = math.min(items.MaxLevel, held.level + 1)
			elseif #p.items < items.Slots then
				table.insert(p.items, { id = id, level = 1 })
			elseif type(slot) == "number" and p.items[slot] then
				p.items[slot] = { id = id, level = 1 }
			else
				return
			end
		end
		table.remove(p.choices, 1)
		-- Queued choices may now offer items that were replaced or maxed out, so roll those again.
		self:recompute(p)
		local queued = p.choices
		p.choices = {}
		for _, c in queued do
			local stale = false
			for _, option in c.options do
				local level = self:has(p, option)
				stale = stale or c.kind == "item" and level >= items.MaxLevel or c.kind == "upgrade" and (level == 0 or level >= items.MaxLevel)
			end
			if stale then
				self:addChoice(p, c.kind, c.chest)
			else
				table.insert(p.choices, c)
			end
		end
		self:recompute(p)
		p.hp = math.min(p.maxHp, p.hp + math.max(0, p.maxHp - oldMax))
		if p.stats.mag then
			p.ammo = math.clamp(p.ammo + p.stats.mag - oldMag, 1, p.stats.mag)
			self:sendAmmo(p)
		end
		p.dashes = math.min(p.stats.dashes, p.dashes)
		self.emit("got", { id = id }, key)
	end

	function Sim:buy(key: any, i: any)
		local p = self.players[key]
		local item = type(i) == "number" and self.defs.Run.Shop[i]
		if not p or not p.core or not item or self.phase ~= "clear" or self.room.kind ~= "shop" or p.shop[item.id] or p.scrap < item.price then
			return
		end
		if item.id == "Upgrade" then
			local can = false
			for _, it in p.items do
				can = can or it.level < self.defs.Items.MaxLevel
			end
			if not can then
				return
			end
		end
		p.scrap -= item.price
		p.shop[item.id] = true
		p.dirty = true
		if item.id == "Repair" then
			self:heal(p, p.maxHp * 0.5)
		elseif item.id == "Upgrade" then
			self:addChoice(p, "upgrade")
		elseif item.id == "Item" then
			self:addChoice(p, "item")
		elseif item.id == "Secondary" then
			p.secondary, p.secondaryAt = self:randomSecondary(p.secondary), 0
		end
	end

	------------------------------------------------------------ pickups and the item chest

	function Sim:randomSecondary(not_: string?): string
		local options = {}
		for _, id in self.defs.Secondaries.Order do
			if id ~= not_ then
				table.insert(options, id)
			end
		end
		return options[self:randInt(1, #options)]
	end

	function Sim:addPickup(kind: string, x: number, z: number)
		local pk = { id = self:id(), kind = kind, x = x, z = z }
		self.pickups[pk.id] = pk
		self.emit("pickup", pk)
	end

	-- Scrap is shared: whoever walks over a pile, the whole team gets it.
	function Sim:stepScrap()
		local range = self.T.ScrapRange
		for id, pile in self.room.scrap do
			for key, p in self.players do
				if p.core and not p.down and (p.x - pile.x) ^ 2 + (p.z - pile.z) ^ 2 < range * range then
					self.room.scrap[id] = nil
					self.emit("unscrap", { id = id, key = key })
					for _, o in self.players do
						if o.core then
							o.scrap += pile.amount
							o.dirty = true
						end
					end
					break
				end
			end
		end
	end

	function Sim:interact(key: any)
		local p = self.players[key]
		if not p or not p.core or p.down then
			return
		end
		local best, bestD = nil, self.T.InteractRange
		for _, pk in self.pickups do
			local d = math.sqrt((pk.x - p.x) ^ 2 + (pk.z - p.z) ^ 2)
			if d < bestD then
				best, bestD = pk, d
			end
		end
		if best then
			self.pickups[best.id] = nil
			self.emit("unpickup", { id = best.id })
			local old = p.secondary
			p.secondary, p.secondaryAt = best.kind, 0
			p.dirty = true
			if old then
				self:addPickup(old, best.x, best.z)
			end
		elseif self.phase == "clear" and self.room.kind == "item" and not p.looted and p.x ^ 2 + p.z ^ 2 < self.T.InteractRange ^ 2 then
			p.looted = true
			self:addChoice(p, "item", true)
			p.dirty = true
		end
	end

	------------------------------------------------------------ reload

	function Sim:sendAmmo(p: any)
		self.emit("ammo", { ammo = p.ammo, power = p.power, reload = p.reloadAt and (self.time - p.reloadAt) or nil }, p.key)
	end

	function Sim:startReload(p: any)
		p.reloadAt, p.reloadTried = self.time, false
	end

	-- First press starts a reload. A second press inside the window finishes it with bonus damage.
	function Sim:reload(key: any)
		local p = self.players[key]
		if not self:canAct(p) or not p.stats.mag then
			return
		end
		if not p.reloadAt then
			if p.ammo < p.stats.mag then
				self:startReload(p)
			end
		elseif not p.reloadTried then
			p.reloadTried = true
			local T = self.T
			local at = (self.time - p.reloadAt) / p.stats.reload
			-- The client already judged this; allow for network jitter.
			if at > T.PerfectFrom - 0.1 and at < T.PerfectTo + 0.1 then
				p.ammo, p.reloadAt, p.power = p.stats.mag, nil, true
			else
				self:sendAmmo(p)
			end
		end
	end

	------------------------------------------------------------ health

	function Sim:heal(p: any, amount: number)
		if not p.down then
			p.hp = math.min(p.maxHp, p.hp + amount)
			p.dirty = true
		end
	end

	function Sim:revive(p: any)
		p.down, p.reviveTime = false, 0
		p.hp = p.maxHp * self.T.ReviveHp
		p.safeUntil = self.time + 1.5
		p.dirty = true
		self.emit("up", { key = p.key })
	end

	function Sim:canHit(p: any): boolean
		return p.core ~= nil and not p.down and self.time >= p.safeUntil
	end

	function Sim:hurt(p: any, amount: number, x: number, z: number)
		if not self:canHit(p) then
			return
		end
		if self.time < p.lockUntil then
			amount *= 0.5
		end
		p.hp -= amount
		p.safeUntil = self.time + self.T.HitInvuln
		p.dirty = true
		self.emit("hurt", { key = p.key, amount = math.floor(amount + 0.5) })
		if p.hp <= 0 then
			if p.unique == "Phoenix" and not p.phoenixUsed then
				p.phoenixUsed = true
				p.hp = p.maxHp * 0.5
				p.safeUntil = self.time + 2
				self.emit("say", { text = "PHOENIX HEART" }, p.key)
				self:explode(p.x, p.z, 18, 150, p, "Fire")
				return
			end
			p.hp, p.down, p.reviveTime = 0, true, 0
			self:endLockdown(p)
			p.reloadAt = nil
			self.emit("down", { key = p.key })
		end
	end

	-- Lockdown stops the moment a fight is over, so nobody is stuck in a cleared room.
	function Sim:endLockdown(p: any)
		if self.time < p.lockUntil then
			p.lockUntil, p.rateUntil = 0, 0
			p.dirty = true
			self.emit("buffend", { key = p.key })
		end
	end

	function Sim:walkSpeed(p: any): number
		if self.paused or p.down or not p.core or self.phase == "lobby" or self.time < p.lockUntil then
			return 0
		end
		return self.defs.Cores[p.core].walk * self:bonus(p, "speed")
	end

	function Sim:nearestPlayer(x: number, z: number): (any, number)
		local best, bestD = nil, math.huge
		for _, p in self.players do
			if p.core and not p.down then
				local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
				if d < bestD then
					best, bestD = p, d
				end
			end
		end
		return best, math.sqrt(bestD)
	end

	function Sim:fireRate(p: any): number
		return (1 / p.stats.interval) * (if self.time < p.rateUntil then p.rateMul else 1)
	end

	function Sim:stepPlayers(dt: number)
		local T = self.T
		for _, p in self.players do
			if not p.core then
				continue
			end
			local rate = self:fireRate(p)
			p.fireTokens = math.min(math.max(2, 0.35 * rate), p.fireTokens + dt * rate)
			if p.dashes < p.stats.dashes then
				p.dashes = math.min(p.stats.dashes, p.dashes + dt / T.DashRecharge)
			end
			if p.reloadAt and self.time - p.reloadAt >= p.stats.reload then
				p.ammo, p.reloadAt, p.power = p.stats.mag, nil, false
			end
			if p.heat > 0 and self.time - p.lastShot > T.HeatCoolDelay then
				p.heat = math.max(0, p.heat - T.HeatCool * dt)
			end
			if p.down then
				local helped = false
				for _, o in self.players do
					if o ~= p and o.core and not o.down and (o.x - p.x) ^ 2 + (o.z - p.z) ^ 2 < T.ReviveRadius ^ 2 then
						helped = true
					end
				end
				p.reviveTime = if helped then p.reviveTime + dt else math.max(0, p.reviveTime - dt)
				if p.reviveTime > 0 then
					p.dirty = true
				end
				if p.reviveTime >= T.ReviveTime then
					self:revive(p)
				end
			end
		end
	end

	-- Snapshot of one player's private state for their HUD.
	function Sim:playerState(p: any): any
		local core = p.core and self.defs.Cores[p.core]
		return {
			core = p.core, hp = p.hp, maxHp = p.maxHp, down = p.down, revive = p.reviveTime / self.T.ReviveTime,
			scrap = p.scrap, items = p.items, unique = p.unique, choice = p.choices[1], looted = p.looted, shop = p.shop, stats = p.stats,
			ability = math.max(0, p.abilityAt - self.time), abilityMax = core and core.ability.cooldown * (2 - self:bonus(p, "ability")) or 1,
			secondary = p.secondary, secondaryLeft = math.max(0, p.secondaryAt - self.time),
			secondaryMax = p.secondary and self:secondaryCooldown(p) or 1,
			rate = math.max(0, p.rateUntil - self.time), rateMul = p.rateMul, lock = math.max(0, p.lockUntil - self.time),
		}
	end
end
