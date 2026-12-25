-- Player stats, health, ammo, heat, items, shop and pickups.
return function(Sim: any)
	-- id: something that stays the same when they reconnect
	function Sim:addPlayer(key: any, name: string, id: any?)
		local p: any = { key = key, id = id or key, name = name, x = 0, z = 6, lag = 0, progress = self.defs.Progress.clean(nil, self.defs.Cores.Order) }
		self.players[key] = p
		self:resetPlayer(p)
		self:setPaused(false)
		return p
	end

	function Sim:removePlayer(key: any)
		local p = self.players[key]
		if p and p.core and self.phase == "combat" then
			self.quitters[p.id] = self.room
		end
		self.players[key] = nil
		-- Nobody left in the run, even if someone is still at the arcade: start over.
		if self:playerCount() == 0 and self.phase ~= "lobby" then
			self:toLobby()
		end
	end

	function Sim:resetPlayer(p: any)
		p.items, p.levels, p.stats = {}, {}, {}
		p.unique = p.core and p.progress.loadout[p.core].core or nil -- the core part, which changes how you play
		p.choices, p.looted, p.shop, p.phoenixUsed = {}, false, {}, false
		p.secondary, p.secondaryAt = nil, 0
		p.over, p.slowUntil = { Power = 0, Vigor = 0 }, 0
		p.abilityAt, p.rateUntil, p.rateMul, p.overcharge, p.lockUntil = 0, 0, 1, 0, 0
		p.scrap, p.kills, p.damageDone, p.hitCount = 0, 0, 0, 0
		p.shots, p.fireTokens = {}, 1
		p.ammo, p.reloadAt, p.reloadTried, p.power = 0, nil, false, false
		p.heat, p.lastShot, p.overheatUntil = 0, 0, 0
		p.rage, p.rageAt, p.superUntil, p.combo = 0, 0, 0, 0
		p.fury, p.glovesUntil, p.speed = 0, 0, 0
		p.down, p.reviveTime, p.safeUntil = false, 0, 0
		p.droneAt, p.teslaAt, p.xpGained, p.ticketsGained = 0, 0, 0, 0
		self:recompute(p)
		p.hp = p.maxHp
		p.dashes = p.stats.dashes
		p.ammo = p.stats.mag or 0
		p.dirty = true
	end

	-- Level of an item, 0 if you do not hold it.
	function Sim:has(p: any, id: string): number
		return p.levels[id] or 0
	end

	-- Everything the client needs to predict its own gun lives in p.stats.
	function Sim:recompute(p: any)
		p.levels = {}
		for _, it in p.items do
			p.levels[it.id] = it.level
			self:discover(p, it.id)
		end
		p.partStats = self.defs.Parts.total(p.progress, p.core)
		local s = {} :: any
		s.dashes = 1 + self:has(p, "Energy")
		s.recharge = self.T.DashRecharge / (1 + 0.25 * self:has(p, "Energy") + 0.15 * self:has(p, "Boots") + self:part(p, "dash"))
		p.maxHp = 100
		if p.core then
			local c = self.defs.Cores[p.core]
			p.maxHp = math.floor(c.hp * self:bonus(p, "health") + 0.5) + 35 * self:has(p, "Plate") + 10 * p.over.Vigor
			s.damage, s.interval, s.pellets, s.spread, s.jitter = c.damage, c.interval, c.pellets, c.spread, c.jitter
			s.range, s.speed, s.pierce, s.burn, s.chainEvery = c.range, c.speed, c.pierce, c.burn, c.chainEvery
			s.reload, s.heat, s.melee = c.reload, c.heat, c.melee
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
			-- gun parts
			s.damage *= self:bonus(p, "damage")
			s.interval /= self:bonus(p, "rate")
			s.pierce += self:part(p, "pierce")
			s.range *= self:bonus(p, "range")
			s.speed *= self:bonus(p, "velocity")
			s.bend = ({ 0, 10, 17, 24 })[self:has(p, "Magnet") + 1]
			if s.heat then
				s.cool, s.overheat = self.T.HeatCool * self:bonus(p, "reload"), self.T.OverheatTime / self:bonus(p, "reload")
			elseif s.reload then
				s.reload /= self:bonus(p, "reload")
			end
			local barrel, slugs, drum = self:has(p, "Barrel"), self:has(p, "Slugs"), 1 + 0.4 * self:has(p, "Mag") + self:part(p, "ammo")
			-- Sawn Barrel is worth the same to a shotgun and a rifle: the total goes up 14% per level, split over more bullets.
			s.damage *= (1 + 0.22 * slugs + 0.05 * self:has(p, "Magnet")) * (1 + 0.14 * barrel)
			s.interval *= 1.08 ^ slugs / (1 + 0.16 * self:has(p, "Trigger"))
			if not s.melee then
				s.damage *= s.pellets / (s.pellets + barrel)
				s.pellets += barrel
				s.spread = math.max(s.spread, 6 * barrel)
			end
			s.pierce += self:has(p, "Drill")
			s.through = 0.08 * self:has(p, "Drill") + self:part(p, "through")
			if s.heat then
				s.heat /= drum
			elseif s.melee then
				-- What would be ammo and reloading fills the rage bar faster instead.
				s.rage = drum * self:bonus(p, "reload")
				s.range *= 1 + 0.08 * self:has(p, "Magnet")
			else
				s.mag = math.floor(mag * drum + 0.5)
			end
		end
		p.stats = s
		p.dirty = true
	end

	function Sim:selectCore(key: any, id: any, chapter: any, nightmare: any)
		local p = self.players[key]
		if not p or p.core or self.phase == "results" or type(id) ~= "string" or not table.find(self.defs.Cores.Order, id) then
			return
		end
		if not self.defs.Progress.has(p.progress, id) then
			self.emit("refused", { text = "YOU HAVE NOT MET THEM YET" }, key)
			return
		end
		if self.phase == "combat" and self.quitters[p.id] == self.room then
			-- Leaving a fight and coming straight back would be a free revive.
			self.emit("refused", { text = "WAIT UNTIL YOUR TEAM CLEARS THIS ROOM" }, key)
			return
		end
		if self.phase == "lobby" and self:playerCount() == 0 then
			-- The first coin in decides where the party goes.
			local dark = nightmare == true
			if chapter ~= nil and self.defs.Progress.canStart(p.progress, chapter, dark) then
				self.chapter, self.nightmare = chapter, dark
			else
				self.chapter, self.nightmare = 1, false
			end
		end
		p.core, p.unhurt = id, false
		self:resetPlayer(p)
		if self.phase ~= "lobby" then
			-- Joining mid-run: one item for each floor already done.
			for _ = 2, self.floor do
				self:addChoice(p, "item")
			end
		end
		self.emit("core", { key = key, core = id, skin = p.progress.wearing[id], chapter = self.chapter, nightmare = self.nightmare })
		self.emit("unique", { key = key, id = p.unique })
		for _, e in self.enemies do -- joined in the middle of a fight
			self:discover(p, e.kind)
		end
	end

	------------------------------------------------------------ permanent progress

	-- Adds something to the player's collection for good. Tells them only when it is new.
	function Sim:discover(p: any, id: string)
		local kind = self.defs.Progress.kind(id)
		if self.training or not kind or p.progress.seen[id] then
			return
		end
		p.progress.seen[id] = true
		self.emit("found", { id = id, kind = kind }, p.key)
	end

	-- What you are being shown right now counts too: the cards of an item choice, and a secondary on the floor next to you.
	function Sim:lookAround(p: any)
		local choice = p.choices[1]
		if choice and choice ~= p.shownChoice and self.phase == "clear" then
			p.shownChoice = choice
			for _, id in choice.options do
				self:discover(p, id)
			end
		end
		local best, bestD = nil, self.T.InteractRange ^ 2
		for _, pk in if p.down then {} else self.pickups do
			local d = (pk.x - p.x) ^ 2 + (pk.z - p.z) ^ 2
			if d < bestD then
				best, bestD = pk, d
			end
		end
		if best then
			self:discover(p, best.kind)
		end
	end

	-- What your slotted gun parts add to a stat.
	function Sim:part(p: any, stat: string): number
		return p.partStats[stat] or 0
	end

	function Sim:bonus(p: any, stat: string): number
		return 1 + self:part(p, stat)
	end

	-- Recompute after gear changes, keeping health and ammo in step.
	function Sim:refit(p: any)
		local oldMax, oldMag = p.maxHp, p.stats.mag or 0
		self:recompute(p)
		p.hp = math.min(p.maxHp, p.hp + math.max(0, p.maxHp - oldMax))
		if p.stats.mag then
			p.ammo = math.clamp(p.ammo + p.stats.mag - oldMag, 1, p.stats.mag)
			self:sendAmmo(p)
		end
		p.dashes = math.min(p.stats.dashes, p.dashes)
	end

	-- Parts or loadout changed: tell the owner, and everyone else if it changes how they look.
	function Sim:progressChanged(p: any)
		self.emit("progress", p.progress, p.key)
		if p.core then
			local unique = p.progress.loadout[p.core].core
			if unique ~= p.unique then
				p.unique = unique
				self.emit("unique", { key = p.key, id = unique })
			end
			self:refit(p)
		end
	end

	function Sim:setProgress(key: any, data: any)
		local p = self.players[key]
		if p then
			p.progress = self.defs.Progress.clean(data, self.defs.Cores.Order)
			self:progressChanged(p)
		end
	end

	------------------------------------------------------------ gun parts

	-- The one way to hand out a part: boss drops use it, and game passes or events can too. Never lowers a rarity you already own.
	-- Nothing gets slotted by itself. A part you never had before is offered after `wait` seconds, if its slot is open.
	function Sim:givePart(key: any, id: string, rarity: number, wait: number?): boolean
		local p, part = self.players[key], self.defs.Parts.get(id)
		local old = p and p.progress.parts[id] or 0
		if not p or not part or old >= rarity then
			return false
		end
		p.progress.parts[id] = rarity
		self:progressChanged(p)
		if old == 0 then
			self:offerPart(p, id, wait)
		end
		return true
	end

	-- Asks whether a part should go on the gun they are playing, if its slot is open.
	function Sim:offerPart(p: any, id: string, wait: number?)
		local core = p.core
		if not core or not self.defs.Progress.canEquip(p.progress, core, self.defs.Parts.get(id).slot, id) then
			return
		end
		local offer = { id = self:id(), kind = "part", options = { id } }
		if wait then
			self:after(wait, function()
				if self.players[p.key] == p and p.core == core then
					table.insert(p.choices, offer)
					p.dirty = true
				end
			end)
		else
			table.insert(p.choices, offer)
			p.dirty = true
		end
	end

	-- Every player rolls their own drops, so nobody competes for loot.
	function Sim:dropParts(x: number, z: number, won: boolean)
		local P, Parts = self.defs.Progress, self.defs.Parts
		local function rand()
			return self:rand()
		end
		self.lootUntil = self.time + self.T.LootTime
		for key, p in self.players do
			if not p.core then
				continue
			end
			local n = 0
			local function drop(id: string?, rarity: number)
				if id then
					n += 1
					local old = p.progress.parts[id]
					self:givePart(key, id, rarity, if won then nil else self.T.LootEquip)
					self.emit("part", { id = id, rarity = rarity, old = old, x = x, z = z, n = n }, key)
				else
					self:addXp(p, Parts.DuplicateXp)
				end
			end
			if won or self:rand() < Parts.DropChance then
				drop(Parts.roll(p.progress, self.chapter + (self.floor - 1) / 2 + (if self.nightmare then self.defs.Run.Nightmare.luck else 0), (P.level(p.progress.xp[p.core])), rand))
			end
			if won and self:rand() < Parts.CoreChance * (if self.nightmare then 2 else 1) then
				drop(Parts.rollCore(p.progress, p.core, rand))
			end
		end
	end

	-- Slot a part, or pass no id to take it out. Only on the main screen, between runs.
	function Sim:equip(key: any, core: any, slot: any, id: any)
		local p = self.players[key]
		if not p or p.core or type(core) ~= "string" or not p.progress.loadout[core] or type(slot) ~= "string" or not self.defs.Parts.slot(slot) then
			return
		end
		if id == nil then
			p.progress.loadout[core][slot] = nil
		elseif self.defs.Progress.canEquip(p.progress, core, slot, id) then
			p.progress.loadout[core][slot] = id
		else
			return
		end
		self:progressChanged(p)
	end

	------------------------------------------------------------ tickets, crates, skins, chapters

	function Sim:awardTickets(amount: number)
		for key, p in self.players do
			if p.core then
				p.progress.ticketsEarned += amount
				p.ticketsGained += amount
				self.emit("progress", p.progress, key)
				self.emit("tickets", { amount = amount, total = p.ticketsGained }, key)
			end
		end
	end

	-- They made it through the training floor. Pays once in a lifetime. Returns whether it did.
	function Sim:trained(key: any): boolean
		local p = self.players[key]
		if not p or p.progress.trained > 0 then
			return false
		end
		p.progress.trained = 1
		p.progress.ticketsEarned += self.defs.Progress.TrainingTickets
		self.emit("progress", p.progress, key)
		return true
	end

	function Sim:chapterBeaten()
		for key, p in self.players do
			if p.core then
				local d = p.progress
				local new = self.chapter > d.best
				d.best = math.max(d.best, self.chapter)
				if self.nightmare then
					d.nightmare = math.max(d.nightmare, self.chapter)
					d.cratesEarned += self.defs.Run.Crates
				end
				self.emit("progress", d, key)
				self.emit("beaten", { chapter = self.chapter, new = new, crates = if self.nightmare then self.defs.Run.Crates else 0 }, key)
			end
		end
	end

	-- Only on the main screen, between runs.
	local function shopper(self: any, key: any): any
		local p = self.players[key]
		return if p and not p.core and not p.locked then p else nil
	end

	function Sim:buySkin(key: any, id: any)
		local p, skin = shopper(self, key), self.defs.Skins.get(id)
		if not p or not skin or p.progress.skins[id] or self.defs.Skins.robux[id] then
			return
		end
		local price = self.defs.Skins.Rarities[skin.rarity].tickets
		if self.defs.Progress.tickets(p.progress) < price then
			return
		end
		p.progress.ticketsSpent += price
		self:giveSkin(key, id)
	end

	-- Also what a game pass purchase calls.
	function Sim:giveSkin(key: any, id: string)
		local p = self.players[key]
		if p and self.defs.Skins.get(id) then
			p.progress.skins[id] = true
			self.emit("progress", p.progress, key)
		end
	end

	-- No id goes back to the normal look.
	function Sim:wearSkin(key: any, core: any, id: any)
		local p = shopper(self, key)
		if not p or type(core) ~= "string" or not p.progress.loadout[core] then
			return
		end
		local skin = self.defs.Skins.get(id)
		if id == nil or skin and skin.core == core and p.progress.skins[id] then
			p.progress.wearing[core] = id
			self.emit("progress", p.progress, key)
		end
	end

	function Sim:openCrate(key: any)
		local p = shopper(self, key)
		if not p or self.defs.Progress.crates(p.progress) < 1 then
			return
		end
		local d = p.progress
		d.cratesOpened += 1
		local got = self.defs.Skins.open(d.skins, function()
			return self:rand()
		end, function(core: string)
			return self.defs.Progress.has(d, core)
		end)
		d.ticketsEarned += got.tickets or got.duplicate or 0
		if got.skin then
			d.skins[got.skin] = true
		end
		self.emit("progress", d, key)
		self.emit("crate", got, key)
	end

	------------------------------------------------------------ XP

	function Sim:addXp(p: any, amount: number)
		local P = self.defs.Progress
		local before = P.level(p.progress.xp[p.core])
		p.progress.xp[p.core] += amount
		local after = P.level(p.progress.xp[p.core])
		p.xpGained += amount
		local tickets = P.LevelTickets * (after - before)
		for level = before + 1, after do
			local opened = false
			for _, slot in self.defs.Parts.Slots do
				if slot.level == level then
					opened = true
					self:openSlot(p, slot)
				end
			end
			if not opened and level % P.LevelPartEvery == 0 then
				self:levelPart(p)
			end
		end
		if tickets > 0 then
			p.progress.ticketsEarned += tickets
			p.ticketsGained += tickets
			self.emit("tickets", { amount = tickets, total = p.ticketsGained }, p.key)
		end
		self.emit("progress", p.progress, p.key)
		self.emit("xp", { amount = amount, total = p.xpGained, level = after, up = after > before }, p.key)
	end

	-- A new slot on the gun: the biggest step a character takes. It never opens empty.
	function Sim:openSlot(p: any, slot: any)
		local Parts = self.defs.Parts
		local new = Parts.starter(p.progress, slot.id, p.core, function()
			return self:rand()
		end)
		local id = new
		if new then
			self:givePart(p.key, new, if slot.id == "core" then Parts.CoreRarity else 1)
		else
			-- Something that fits has been waiting for this. Offer the best of it.
			for _, owned in Parts.list(slot.id, p.core) do
				if (p.progress.parts[owned] or 0) > (id and p.progress.parts[id] or 0) then
					id = owned
				end
			end
			if id and not p.progress.loadout[p.core][slot.id] then
				self:offerPart(p, id)
			end
		end
		-- part: what comes with it. new: you did not have it before.
		self.emit("slot", { slot = slot.id, core = p.core, part = id, rarity = p.progress.parts[id], new = new ~= nil }, p.key)
	end

	-- A rare or better part for reaching a level.
	function Sim:levelPart(p: any)
		for _ = 1, 60 do
			local id, rarity = self.defs.Parts.roll(p.progress, 6, self.defs.Progress.MaxLevel, function()
				return self:rand()
			end)
			if id and rarity >= 2 then
				local old = p.progress.parts[id]
				self:givePart(p.key, id, rarity)
				self.emit("part", { id = id, rarity = rarity, old = old, x = p.x, z = p.z, n = 3 }, p.key)
				return
			end
		end
	end

	-- Everyone still in the run gets XP for the character they are playing.
	function Sim:awardXp(amount: number)
		for _, p in self.players do
			if p.core then
				self:addXp(p, amount)
			end
		end
	end

	------------------------------------------------------------ items

	-- kind: "item" (pick 1 of 3) or "upgrade" (pick a held item to level up)
	-- chest: play the chest opening before showing the cards
	function Sim:addChoice(p: any, kind: string, chest: boolean?)
		local items = self.defs.Items
		local options = {}
		if kind == "upgrade" then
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
			local pool, held = {}, {}
			for _, id in items.Order do
				if self:has(p, id) < items.MaxLevel then
					table.insert(pool, id)
					if self:has(p, id) > 0 then
						table.insert(held, id)
					end
				end
			end
			if #p.items >= items.Slots and #held == 0 then
				kind, options = "overclock", table.clone(items.Overclock)
			else
				if #p.items >= items.Slots then
					-- With a full bag, one card always helps something you already carry.
					local id = held[self:randInt(1, #held)]
					table.insert(options, id)
					table.remove(pool, table.find(pool, id))
				end
				for _ = #options + 1, math.min(3, #pool + #options) do
					table.insert(options, table.remove(pool, self:randInt(1, #pool)))
				end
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
		if not choice or (self.phase ~= "clear" and self.phase ~= "combat" and not (self.phase == "results" and choice.kind == "part")) then
			return
		end
		if choice.kind == "part" then
			-- 1 puts it on the gun, 0 leaves things as they are. You own it either way.
			local id = choice.options[1]
			local at = self.defs.Parts.get(id).slot
			if i == 1 and self.defs.Progress.canEquip(p.progress, p.core, at, id) then
				p.progress.loadout[p.core][at] = id
			elseif i ~= 0 then
				return
			end
			table.remove(p.choices, 1)
			self:progressChanged(p)
			p.dirty = true
			return
		end
		local items = self.defs.Items
		if i == 0 then
			p.scrap += self.defs.Run.SkipScrap
			table.remove(p.choices, 1)
			p.dirty = true
			return
		end
		local id = choice.options[i]
		if not id then
			return
		end
		local held = nil
		for _, it in p.items do
			if it.id == id then
				held = it
			end
		end
		if choice.kind == "overclock" then
			p.over[id] += 1
		elseif held then
			held.level = math.min(items.MaxLevel, held.level + 1)
		elseif #p.items < items.Slots then
			table.insert(p.items, { id = id, level = 1 })
		elseif type(slot) == "number" and p.items[slot] then
			-- The new one starts one level below what you gave up, so swapping late is a real choice.
			p.items[slot] = { id = id, level = math.max(1, p.items[slot].level - 1) }
		else
			return
		end
		table.remove(p.choices, 1)
		-- Queued choices may now offer items that were replaced or maxed out, so roll those again.
		self:refit(p)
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
		p.dirty = true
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
		if item.id == "Repair" and p.hp >= p.maxHp then
			return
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
			-- The old one lands on the floor behind you, clear of the counter.
			local away = math.max(0.1, math.sqrt(p.x ^ 2 + p.z ^ 2))
			self:takeSecondary(p, self:randomSecondary(p.secondary), p.x / away * 11, p.z / away * 11)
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

	-- Swaps to a new secondary and leaves the old one on the floor at x, z for anyone who wants it.
	function Sim:takeSecondary(p: any, kind: string, x: number, z: number)
		local old = p.secondary
		p.secondary, p.secondaryAt = kind, 0
		self:discover(p, kind)
		p.dirty = true
		if old then
			x, z = self.Geo.resolve(x, z, 2, self.boxes, self.T.Half)
			self:addPickup(old, x, z)
		end
		self.emit("weapon", { id = kind, old = old }, p.key)
	end

	-- Scrap is shared: whoever walks over a pile, the whole team gets it.
	function Sim:stepScrap(dt: number)
		local range = self.T.ScrapRange
		for id, pile in self.room.scrap do
			-- Piles near someone slide towards them.
			pile.free = pile.free or self.time + 0.5
			local near, best = nil, self.T.ScrapPull ^ 2
			for _, p in self.players do
				local d = (p.x - pile.x) ^ 2 + (p.z - pile.z) ^ 2
				if p.core and not p.down and d < best then
					near, best = p, d
				end
			end
			if near and self.time > pile.free then
				pile.x, pile.z = self.Geo.magnet(pile.x, pile.z, near.x, near.z, self.T, dt)
			end
			for key, p in self.players do
				if p.core and not p.down and (p.x - pile.x) ^ 2 + (p.z - pile.z) ^ 2 < range * range then
					self.room.scrap[id] = nil
					self.emit("unscrap", { id = id, key = key })
					for _, o in self.players do
						if o.core then
							o.scrap += pile.amount * self:bonus(o, "scrap")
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
		if self:meet(p) then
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
			self:takeSecondary(p, best.kind, best.x, best.z)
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
		if p.stats.mag then
			p.ammo, p.reloadAt, p.power = p.stats.mag, nil, false
			self:sendAmmo(p)
		end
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
			amount *= self.defs.Cores.Steel.ability.taken
		end
		if self.time < p.glovesUntil then
			amount *= self.defs.Secondaries.Gloves.taken
		end
		amount *= math.max(0.3, 1 - 0.05 * self:has(p, "Plate") - self:part(p, "guard"))
		p.hp -= amount
		p.unhurt = false -- see Guests.luau
		p.safeUntil = self.time + self.T.HitInvuln
		p.dirty = true
		self.emit("hurt", { key = p.key, amount = math.floor(amount + 0.5) })
		if p.hp <= 0 then
			if p.unique == "Phoenix" and not p.phoenixUsed then
				p.phoenixUsed = true
				p.hp = p.maxHp * 0.5
				p.safeUntil = self.time + 2
				self.emit("say", { text = "PHOENIX HEART" }, p.key)
				self:explode(p.x, p.z, 18, 150 * self:flat(), p, "Fire")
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
		return self.defs.Cores[p.core].walk * (self:bonus(p, "speed") + 0.04 * self:has(p, "Energy") + ({ 0, 0.22, 0.34, 0.46 })[self:has(p, "Skates") + 1]) * (if self.phase == "clear" then self.T.ClearSpeed else 1) * (if self.time < p.slowUntil then 0.65 else 1)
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
		if self.time < p.glovesUntil then
			local w = self.defs.Secondaries.Gloves
			return (1 + p.fury / 100 * w.faster) / w.interval
		end
		local rate = (1 / p.stats.interval) * (if self.time < p.rateUntil then p.rateMul else 1)
		if p.stats.melee then
			local c = self.defs.Cores[p.core]
			rate *= if self.time < p.superUntil then c.super.rate else 1 + p.rage / 100 * c.rage.faster
		end
		return rate
	end

	function Sim:stepPlayers(dt: number)
		local T = self.T
		for _, p in self.players do
			if not p.core then
				continue
			end
			local rate = self:fireRate(p)
			-- How fast they are really going, for Ice Skates.
			local moved = math.sqrt((p.x - (p.lastX or p.x)) ^ 2 + (p.z - (p.lastZ or p.z)) ^ 2) / dt
			p.lastX, p.lastZ = p.x, p.z
			p.speed += (math.min(moved, 60) - p.speed) * math.min(1, dt * 5)
			self:stepRage(p, dt)
			self:lookAround(p)
			p.fireTokens = math.min(math.max(2, 0.35 * rate), p.fireTokens + dt * rate)
			if p.dashes < p.stats.dashes then
				p.dashes = math.min(p.stats.dashes, p.dashes + dt / p.stats.recharge)
			end
			if p.reloadAt and p.stats.mag and self.time - p.reloadAt >= p.stats.reload then
				p.ammo, p.reloadAt, p.power = p.stats.mag, nil, false
			end
			if p.heat > 0 and self.time - p.lastShot > T.HeatCoolDelay then
				p.heat = math.max(0, p.heat - (p.stats.cool or T.HeatCool) * dt)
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
			scrap = p.scrap, items = p.items, unique = p.unique, hit = not p.unhurt, choice = p.choices[1], looted = p.looted, shop = p.shop, stats = p.stats,
			ability = math.max(0, p.abilityAt - self.time), abilityMax = core and core.ability.cooldown / self:bonus(p, "ability") or 1,
			secondary = p.secondary, secondaryLeft = math.max(0, p.secondaryAt - self.time),
			secondaryMax = p.secondary and self:secondaryCooldown(p) or 1,
			rate = math.max(0, p.rateUntil - self.time), rateMul = p.rateMul, rage = p.rage, super = math.max(0, p.superUntil - self.time), gloves = math.max(0, p.glovesUntil - self.time), fury = p.fury, lock = math.max(0, p.lockUntil - self.time),
		}
	end
end
