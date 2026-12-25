-- Characters you have to find first. They wait somewhere in the chapter their `unlock` in Cores.luau names, for as long as somebody
-- in the run does not have them yet:
--   TETANUS sits in the first room with a flat battery. A charged one lies in another room of the floor, once that is cleared.
--   RONIN watches one fight per floor. Whoever gets through it without a scratch has his respect.
--   NOCTURNE stands in the first room and takes on anybody who asks.
-- room.guest = { id, x, z, state }. The client draws it, see World.drawGuest.
return function(Sim: any)
	-- Who could join on this floor.
	function Sim:guestHere(): string?
		if self.training or self.floor >= self.defs.Run.Stages then
			return nil
		end
		for _, id in self.defs.Cores.Order do
			local u = self.defs.Cores[id].unlock
			if u and u.zone == self:zone().id and self.floor >= u.from then
				for _, p in self.players do
					if p.core and not self.defs.Progress.has(p.progress, id) then
						return id
					end
				end
			end
		end
		return nil
	end

	-- Called once a floor is built.
	function Sim:placeGuest()
		local id = self:guestHere()
		if not id then
			return
		end
		local start, fights = nil, {}
		for _, r in self.rooms do
			if r.kind == "start" then
				start = r
			elseif r.kind == "combat" and not r.mod then
				table.insert(fights, r)
			end
		end
		-- `rooms` has no order of its own, and the same seed has to give the same floor.
		table.sort(fights, function(a, b)
			return if a.dist ~= b.dist then a.dist > b.dist elseif a.x ~= b.x then a.x < b.x else a.y < b.y
		end)
		if id == "Samurai" then
			local room = fights[self:randInt(1, #fights)]
			room.guest = { id = id, x = -26, z = -self.T.Half.z + 1, state = "waiting" } -- on a beam along the back wall, out of the way
			return
		end
		start.guest = { id = id, x = if id == "Steel" then 20 else 0, z = -13, state = "waiting" }
		if id == "Steel" then
			local carried = false
			for _, p in self.players do
				carried = carried or p.secondary == "Battery"
			end
			if not carried then
				fights[1].battery = true -- the furthest one
			end
		end
	end

	function Sim:guestState(state: string)
		local g = self.room.guest
		g.state = state
		self.emit("guest", { state = state, x = g.x, z = g.z })
	end

	-- Everyone in the run gets them, or only those `who` says yes to. Returns whether anybody did.
	function Sim:unlock(id: string, wait: number, who: ((any) -> boolean)?): boolean
		local got = {}
		for _, p in self.players do
			if p.core and not self.defs.Progress.has(p.progress, id) and (not who or who(p)) then
				table.insert(got, p)
				p.progress.cores[id] = true -- saved right away; only the fanfare waits
				self.emit("progress", p.progress, p.key)
				self.emit("unlocked", { core = id, wait = wait }, p.key)
			end
		end
		return #got > 0
	end

	------------------------------------------------------------ Tetanus

	local function near(p: any, g: any, d: number): boolean
		return (p.x - g.x) ^ 2 + (p.z - g.z) ^ 2 < d ^ 2
	end

	-- Uses up the battery if they are standing next to him with it. Both the secondary key and the interact key do this.
	function Sim:powerUp(p: any): boolean
		local g = self.room and self.room.guest
		if not g or g.id ~= "Steel" or g.state ~= "waiting" or p.secondary ~= "Battery" or self.phase ~= "clear" or not near(p, g, self.T.GuestRange) then
			return false
		end
		p.secondary, p.secondaryAt = nil, 0
		p.dirty = true
		self:guestState("power")
		self:unlock("Steel", 3)
		return true
	end

	------------------------------------------------------------ Nocturne

	-- F next to a guest. Returns whether it did something.
	function Sim:meet(p: any): boolean
		local g = self.room and self.room.guest
		if not g or self.phase ~= "clear" or g.state ~= "waiting" or not near(p, g, self.T.GuestRange) then
			return false
		end
		if g.id == "Steel" then
			return self:powerUp(p)
		elseif g.id == "Blood" then
			self:guestState("duel")
			self.reserve, self.leaving = {}, nil
			self:setPhase("combat")
			self.spawned = true
			self:queueSpawn("Duelist", false, g.x, g.z, 1.4)
			return true
		end
		return false
	end

	-- After every cleared room, once its rewards are out.
	function Sim:guestAfterFight()
		local room = self.room
		if room.battery then
			room.battery = nil
			local x, z = self.Geo.resolve(0, 0, 3, self.boxes, self.T.Half)
			self:addPickup("Battery", x, z)
			self.emit("say", { text = "SOMETHING HUMS" })
		end
		local g = room.guest
		if not g then
			return
		end
		if g.id == "Samurai" and g.state == "waiting" then
			local respect = self:unlock(g.id, 2.6, function(p)
				return p.unhurt and not p.down
			end)
			self:guestState(if respect then "bow" else "gone")
		elseif g.id == "Blood" and g.state == "duel" then
			g.x, g.z = self.bossX or g.x, self.bossZ or g.z
			self:guestState("beaten")
			self:unlock(g.id, 2.6)
		end
	end
end
