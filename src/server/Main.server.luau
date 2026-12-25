-- Connects the simulation to Roblox: characters, remotes, arena parts and movement checks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(script.Parent.Sim) :: any
local Arena = require(script.Parent.Arena)
local Save = require(script.Parent.Save)
local defs = {
	Tuning = require(Shared.Tuning), Cores = require(Shared.Cores), Secondaries = require(Shared.Secondaries),
	Items = require(Shared.Items), Enemies = require(Shared.Enemies), Run = require(Shared.Run),
	Rooms = require(Shared.Rooms), Geo = require(Shared.Geo), Parts = require(Shared.Parts), Progress = require(Shared.Progress).use(require(Shared.Parts), require(Shared.Skins), { Enemies = require(Shared.Enemies), Items = require(Shared.Items), Secondaries = require(Shared.Secondaries), Cores = require(Shared.Cores) }),
	Zones = require(Shared.Zones), Skins = require(Shared.Skins),
}
local T = defs.Tuning

local net = Instance.new("RemoteEvent")
net.Name = "Net"
net.Parent = ReplicatedStorage
local snap = Instance.new("UnreliableRemoteEvent")
snap.Name = "Snap"
snap.Parent = ReplicatedStorage

PhysicsService:RegisterCollisionGroup("Characters")
PhysicsService:CollisionGroupSetCollidable("Characters", "Characters", false)

-- placed: when the server last moved them, settle: how long to give their client to follow. pull: studs per second of quicksand.
type Session = { tokens: number, slack: number, ready: boolean, stateAt: number, placed: number, settle: number, saving: boolean, pull: number, pullUntil: number }
local sessions: { [Player]: Session } = {}

---------------------------------------------------------------- events out

local MarketplaceService = game:GetService("MarketplaceService")
local TEST = defs.Tuning.TestParts and game:GetService("RunService"):IsStudio()

local place: () -> ()
local saveSoon: (Player, Session) -> ()
local sim: any
-- Players on the training floor each have a Sim of their own, and stand on a floor high above everyone else's.
local training: { [Player]: any } = {}
local UP = 64

-- The Sim a player is in right now.
local function at(plr: Player): any
	return training[plr] or sim
end

sim = Sim.new(defs, os.time() + math.floor(os.clock() * 1000), function(name: string, data: any, only: any)
	if name == "place" then
		place()
	elseif name == "phase" then
		Arena.build(sim)
	elseif (name == "progress" or name == "found") and only then
		if not TEST then
			Save.progress(only, sim.players[only].progress)
			if sessions[only] then
				saveSoon(only, sessions[only]) -- so a crash costs seconds, not the run
			end
		end
	elseif name == "results" then
		-- A finished run is a good moment to save. Everything is saved again when players leave.
		for plr in sessions do
			task.spawn(Save.write, plr)
		end
	end
	if name == "pull" then
		for _, s in sessions do
			s.pull, s.pullUntil = data.power, os.clock() + data.time + 0.6 -- it starts later on their screen
		end
	elseif name == "timestop" then
		for _, s in sessions do
			s.pullUntil += data.time -- quicksand waits too
		end
	end
	if only then
		net:FireClient(only, name, data)
		return
	end
	for plr, s in sessions do
		if s.ready and not training[plr] then
			net:FireClient(plr, name, data)
		end
	end
end)

---------------------------------------------------------------- characters

local function root(plr: Player): BasePart?
	local c = plr.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function putAt(plr: Player, x: number, z: number)
	local character, r = plr.Character, root(plr)
	if character and r then
		character:PivotTo(CFrame.new(x, 3.2 + (if training[plr] then UP else 0), z))
		r.AssemblyLinearVelocity = Vector3.zero
	end
	local s = sessions[plr]
	if s then
		-- Old positions keep arriving until their client has heard about this. More so on a slow connection.
		s.placed, s.settle = os.clock(), math.clamp(0.25 + plr:GetNetworkPing() * 3, 0.35, 1.2)
	end
end

place = function()
	for plr, p in sim.players do
		if not training[plr] then
			putAt(plr, p.x, p.z)
		end
	end
end

local function onCharacter(plr: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local r = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not r or not sim.players[plr] then
		return
	end
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.NameDisplayDistance = 60
	-- Health lives in the simulation; the Humanoid only animates and moves.
	humanoid.BreakJointsOnDeath = false
	local function group(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Characters"
		end
	end
	for _, d in character:GetDescendants() do
		group(d)
	end
	character.DescendantAdded:Connect(group)
	task.wait()
	local p = at(plr).players[plr]
	if p then
		putAt(plr, p.x, p.z)
	end
end

local function onPlayer(plr: Player)
	if sessions[plr] then
		return
	end
	sessions[plr] = { tokens = 60, slack = 10, ready = false, stateAt = 0, placed = os.clock(), settle = 1, saving = false, pull = 0, pullUntil = 0 }
	sim:addPlayer(plr, plr.DisplayName, plr.UserId)
	sim.players[plr].locked = true -- no spending until the save has loaded
	plr.CharacterAdded:Connect(function(c)
		onCharacter(plr, c)
	end)
	if plr.Character then
		task.spawn(onCharacter, plr, plr.Character)
	end
end

---------------------------------------------------------------- requests in

local function num(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e6
end

-- At most one save every 15 seconds per player; the last change always gets saved.
saveSoon = function(plr: Player, s: Session)
	if s.saving then
		return
	end
	s.saving = true
	task.delay(15, function()
		s.saving = false
		Save.write(plr)
	end)
end

-- Tickets and crates can only be spent on the server that holds your save, so nobody spends them twice by hopping servers.
local function shop(plr: Player): boolean
	if TEST or Save.ready(plr) then
		return true
	end
	net:FireClient(plr, "notice", { text = "YOUR SAVE IS NOT READY YET. TRY AGAIN IN A MOMENT" })
	return false
end

-- Everything a client needs to see the run it has just walked in on.
local function sync(plr: Player)
	local enemies, pickups, cores = {}, {}, {}
	for _, e in sim.enemies do
		table.insert(enemies, sim:enemyInfo(e))
	end
	for _, pk in sim.pickups do
		table.insert(pickups, pk)
	end
	local scrap = {}
	for _, pile in sim.room and sim.room.scrap or {} do
		table.insert(scrap, pile)
	end
	for key, p in sim.players do
		if p.core then
			table.insert(cores, { key = key, core = p.core, unique = p.unique, skin = p.progress.wearing[p.core] })
		end
	end
	net:FireClient(plr, "sync", { phase = sim:phaseInfo(), enemies = enemies, pickups = pickups, scrap = scrap, cores = cores })
	sim.players[plr].dirty = true
	if sim.phase == "results" and sim.lastResults then
		net:FireClient(plr, "results", sim.lastResults)
	end
end

-- Back from the training floor. won: all the way through, so it counts.
local function endTraining(plr: Player, won: boolean)
	local p = sim.players[plr]
	training[plr]:setPaused(false)
	training[plr] = nil
	if not p then
		return
	end
	p.away = nil
	sim:setPaused(false) -- whoever was playing alone is not any more
	net:FireClient(plr, "state", sim:playerState(p))
	sync(plr)
	putAt(plr, p.x, p.z)
	if won then
		-- Paid only where the save is, so it cannot be paid twice.
		local paid = (TEST or Save.ready(plr)) and sim:trained(plr)
		net:FireClient(plr, "trained", { tickets = if paid then defs.Progress.TrainingTickets else 0 })
	end
end

local function startTraining(plr: Player, core: any)
	local p = sim.players[plr]
	if training[plr] or not p or p.core or not sessions[plr].ready then
		return
	end
	local own = Sim.new(defs, os.time() + math.floor(os.clock() * 1000), function(name: string, data: any)
		if name == "place" then
			putAt(plr, training[plr].players[plr].x, training[plr].players[plr].z)
		elseif name == "trained" then
			endTraining(plr, true)
		elseif name ~= "progress" then
			net:FireClient(plr, name, data)
		end
	end)
	own.training = {}
	training[plr], p.away = own, true
	-- A copy: what happens in here stays in here.
	own:addPlayer(plr, p.name, p.id).progress = defs.Progress.clean(p.progress, defs.Cores.Order)
	if sim.phase ~= "lobby" then
		net:FireClient(plr, "phase", own:phaseInfo()) -- clears away the run they were watching
	end
	own:selectCore(plr, core)
	if not own.players[plr].core then
		endTraining(plr, false)
	end
end

local handlers: { [string]: (Player, Session, ...any) -> () } = {
	ready = function(plr, s)
		if s.ready then
			return
		end
		s.ready = true
		sync(plr)
		task.spawn(function()
			local record = Save.load(plr, function()
				net:FireClient(plr, "say", { text = "YOUR SAVE IS SLOW TO LOAD" })
			end)
			if record and sim.players[plr] then
				sim.players[plr].locked = false -- see `shop`
				net:FireClient(plr, "settings", record.settings or {})
				local progress = record.progress
				if TEST then
					progress = { xp = {}, parts = {}, loadout = progress.loadout, cores = {} }
					for _, core in defs.Cores.Order do
						progress.cores[core] = true
						progress.xp[core] = 1e5
						for _, slot in defs.Parts.Slots do
							for _, id in defs.Parts.list(slot.id, core) do
								progress.parts[id] = 4
							end
						end
					end
				end
				sim:setProgress(plr, progress)
				if not TEST then
					task.spawn(Save.hold, plr, function(newer: any)
						-- The server they came from only finished saving now.
						if sim.players[plr] then
							sim:setProgress(plr, newer)
						end
					end)
				end
				-- Skins sold as game passes.
				for id, pass in defs.Skins.robux do
					local ok, owns = pcall(function()
						return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, pass)
					end)
					if ok and owns then
						sim:giveSkin(plr, id)
					end
				end
			end
		end)
	end,
	core = function(plr, _, id, chapter, nightmare)
		if not training[plr] then
			sim:selectCore(plr, id, chapter, nightmare)
		end
	end,
	train = function(plr, _, core)
		startTraining(plr, core)
	end,
	reload = function(plr)
		at(plr):reload(plr)
	end,
	overheat = function(plr)
		at(plr):reportOverheat(plr)
	end,
	fire = function(plr, _, id, aim, x, z)
		if num(id) and num(aim) and num(x) and num(z) then
			at(plr):fire(plr, id, aim, x, z)
		end
	end,
	hits = function(plr, _, list)
		if type(list) == "table" then
			for i = 1, math.min(#list, 40) do
				local h = list[i]
				if type(h) == "table" and num(h[1]) and num(h[2]) and num(h[3]) then
					at(plr):claimHit(plr, h[1], h[2], h[3])
				end
			end
		end
	end,
	dash = function(plr, s, dx, dz)
		if num(dx) and num(dz) and at(plr):dash(plr, dx, dz) then
			s.slack = math.min(90, s.slack + T.DashSpeed * T.DashTime + 6)
		end
	end,
	ability = function(plr, s, dx, dz)
		-- Last Step crosses the room: give it the distance, like a dash.
		local game_ = at(plr)
		if num(dx) and num(dz) and game_:ability(plr, dx, dz) then
			s.slack = math.min(90, s.slack + defs.Cores[game_.players[plr].core].ability.range + 6)
		end
	end,
	secondary = function(plr, _, x, z)
		if num(x) and num(z) then
			at(plr):useSecondary(plr, x, z)
		end
	end,
	taunt = function(plr)
		if at(plr):canAct(at(plr).players[plr]) then
			at(plr).emit("taunt", { key = plr })
		end
	end,
	interact = function(plr)
		at(plr):interact(plr)
	end,
	pick = function(plr, _, i, slot)
		if num(i) then
			at(plr):pickItem(plr, i, slot)
		end
	end,
	buy = function(plr, _, i)
		if num(i) then
			at(plr):buy(plr, i)
		end
	end,
	pause = function(plr, _, on)
		at(plr):setPaused(on == true)
	end,
	warp = function(plr, _, x, y)
		if num(x) and num(y) then
			at(plr):warp(plr, x, y)
		end
	end,
	leave = function(plr)
		if training[plr] then
			endTraining(plr, false)
		else
			sim:leaveRun(plr)
		end
	end,
	settings = function(plr, s, data)
		Save.settings(plr, data)
		saveSoon(plr, s)
	end,
	buySkin = function(plr, s, id)
		if shop(plr) then
			sim:buySkin(plr, id)
			saveSoon(plr, s)
		end
	end,
	wearSkin = function(plr, s, core, id)
		sim:wearSkin(plr, core, id)
		saveSoon(plr, s)
	end,
	openCrate = function(plr, s)
		if shop(plr) then
			sim:openCrate(plr)
			saveSoon(plr, s)
		end
	end,
	equip = function(plr, s, core, slot, id)
		sim:equip(plr, core, slot, id)
		saveSoon(plr, s)
	end,
	restart = function(plr)
		sim:restart(plr)
	end,
}

net.OnServerEvent:Connect(function(plr: Player, name: any, ...)
	local s = sessions[plr]
	local handler = type(name) == "string" and handlers[name]
	if not s or not handler or s.tokens < 1 then
		return
	end
	s.tokens -= 1
	handler(plr, s, ...)
end)

---------------------------------------------------------------- main loop

-- Clients own their character's movement, so check it: players get a distance budget that refills at
-- walk speed. Dashes add to it. Going over the budget snaps them back.
local function readPosition(plr: Player, p: any, s: Session, dt: number)
	local r = root(plr)
	if not r then
		return
	end
	local walk = at(plr):walkSpeed(p)
	local humanoid = (plr.Character :: Model):FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.WalkSpeed ~= walk then
		humanoid.WalkSpeed = walk
	end
	if s.slack < 60 then -- enough to catch up after 3 seconds of silence
		local speed = math.max(walk, 10) * 1.25 + (if os.clock() < s.pullUntil then s.pull else 0)
		s.slack = math.min(60, s.slack + speed * dt)
	end
	local x, z = r.Position.X, r.Position.Z
	local since = os.clock() - s.placed
	if since < 0.1 or since < s.settle and (x - p.x) ^ 2 + (z - p.z) ^ 2 > 8 ^ 2 then
		return -- still on the way to where we put them
	end
	if x ~= x or z ~= z or r.Position.Y ~= r.Position.Y then -- not a number: every check below would let it through
		putAt(plr, p.x, p.z)
		return
	end
	local moved = math.sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)
	if moved > s.slack or math.abs(x) > T.Half.x + 1 or math.abs(z) > T.Half.z + 1 or r.Position.Y < -10 then
		putAt(plr, p.x, p.z)
		return
	end
	s.slack -= moved
	p.x, p.z = x, z
end

local function sendSnapshot(sim: any, only: Player?)
	-- 10 bytes per enemy after a time stamp. Unreliable remotes drop anything over 900 bytes, so big crowds travel in parts.
	local left = sim.enemyCount
	local b, at, size
	local function finish()
		for plr, s in sessions do
			if plr == only or not only and s.ready and not training[plr] then
				snap:FireClient(plr, b)
			end
		end
	end
	for _, e in sim.enemies do
		if left <= 0 then
			break
		end
		if not b then
			size = 4 + math.min(left, 80) * 10
			b, at = buffer.create(size), 4
			buffer.writeu32(b, 0, math.floor(sim.time * 1000) % 4294967296)
		end
		left -= 1
		buffer.writeu16(b, at, e.id)
		buffer.writei16(b, at + 2, math.round(e.x * 100))
		buffer.writei16(b, at + 4, math.round(e.z * 100))
		buffer.writeu8(b, at + 6, math.round((e.face % (math.pi * 2)) / (math.pi * 2) * 255))
		buffer.writeu8(b, at + 7, math.clamp(math.ceil(e.hp / e.maxHp * 255), 0, 255))
		local flags = (if e.burn > 0 then 1 else 0) + (if sim:isFrozen(e) then 2 else 0) + (if e.chill > 25 then 4 else 0)
			+ (if e.state == "windup" then 8 else 0) + (if sim.time < e.shieldUntil then 16 else 0) + (if e.state == "charge" then 32 else 0)
			+ (if sim.time < (e.castUntil or 0) then 64 else 0) + (if e.state == "under" or e.state == "rise" or (e.def.digSpeed and e.state == "windup" and not e.pending) then 128 else 0)
		buffer.writeu8(b, at + 8, flags)
		-- Status numbers: burn stacks in the low half, chill (or freeze time left) in the high half.
		local burn = math.clamp(math.ceil(e.burn), 0, 15)
		local cold = if sim:isFrozen(e) then math.ceil((e.frozenUntil - sim.time) * 5) else math.ceil(e.chill / 100 * 15)
		buffer.writeu8(b, at + 9, burn + math.clamp(cold, 0, 15) * 16)
		at += 10
		if at >= size then
			finish()
			b = nil
		end
	end
	if b then
		finish() -- fewer than counted; the rest is zeros, which is nobody
	end
end

for _, plr in Players:GetPlayers() do
	task.spawn(onPlayer, plr)
end
Players.PlayerAdded:Connect(onPlayer)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr: Player, pass: number, bought: boolean)
	for id, p in defs.Skins.robux do
		if bought and p == pass then
			sim:giveSkin(plr, id)
		end
	end
end)
Players.PlayerRemoving:Connect(function(plr)
	sessions[plr], training[plr] = nil, nil
	sim:removePlayer(plr)
	Save.forget(plr)
end)
Arena.build(sim)
Arena.training(UP)
game:BindToClose(Save.close)

local STEP = 1 / 30
local bank, snapBank = 0, 0
RunService.Heartbeat:Connect(function(dt)
	for plr, s in sessions do
		s.tokens = math.min(120, s.tokens + dt * 90)
		local own = at(plr)
		local p = own.players[plr]
		if p then
			-- Round trip plus how far behind other objects are drawn on the client.
			p.lag = math.clamp(plr:GetNetworkPing() + 0.05, 0, 0.3)
			readPosition(plr, p, s, dt)
			if p.dirty and s.ready and os.clock() - s.stateAt > 0.06 then
				p.dirty = false
				s.stateAt = os.clock()
				net:FireClient(plr, "state", own:playerState(p))
				plr:SetAttribute("Hp", p.hp / p.maxHp) -- for teammates' HUDs
				plr:SetAttribute("Balls", sim:has(p, "Ball")) -- and what they see around you
				plr:SetAttribute("Skates", sim:has(p, "Skates"))
			end
		end
	end
	bank = math.min(bank + dt, STEP * 4)
	while bank >= STEP do
		bank -= STEP
		sim:step(STEP)
		for _, own in training do
			own:step(STEP)
		end
	end
	snapBank += dt
	if snapBank >= 1 / T.SnapshotRate then
		snapBank = 0
		sendSnapshot(sim)
		for plr, own in training do
			sendSnapshot(own, plr)
		end
	end
end)
