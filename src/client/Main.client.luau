-- Client entry point: movement, aiming, firing, routing server events and the frame loop.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Game = require(script.Parent.Game)
local Draw = require(script.Parent.Draw)
local Sheet = require(script.Parent.Sheet)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local Music = require(script.Parent.Music)
local World = require(script.Parent.World)
local Bullets = require(script.Parent.Bullets)
local Melee = require(script.Parent.Melee)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local Hud = require(script.Parent.Hud)
local Tip = require(script.Parent.Tip)
local Lessons = require(script.Parent.Lessons)
local Menu = require(script.Parent.Menu)
local Clock = require(script.Parent.Clock)
local Settings = require(script.Parent.Settings)
local Skates = require(script.Parent.Skates)

local net = ReplicatedStorage:WaitForChild("Net") :: RemoteEvent
local snap = ReplicatedStorage:WaitForChild("Snap") :: UnreliableRemoteEvent
local me = Players.LocalPlayer
local T = Game.Tuning
local hex = Draw.hex

local root: BasePart? = nil
local humanoid: Humanoid? = nil
local aimPoint = Vector2.zero -- in studs
local dashUntil, dashDir, lastDash, dashSpeed = 0, Vector3.zero, -9, T.DashSpeed
local beamAt: number? = nil -- when to show the landing beam
local fadeAt = -9 -- black wipe between floors

local function send(name: string, ...)
	net:FireServer(name, ...)
end
Menu.send = send
Gun.send = send

-- The 3D world is never seen: this covers it completely.
local worldLayer = Draw.layer("World", -10)
local hudLayer = Draw.layer("Hud", -5) -- below 0 so the touch thumbstick stays visible

-- The layers stay clear of notches. This black sheet behind them does not, so the 3D world never shows at the edges.
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "Backdrop"
	gui.DisplayOrder = -50
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	local black = Instance.new("Frame")
	black.Size = UDim2.fromScale(1, 1)
	black.BorderSizePixel = 0
	black.BackgroundColor3 = hex("#0d0a12")
	black.Parent = gui
	gui.Parent = me:WaitForChild("PlayerGui")
end

-- Loading screen. The pixel font is part of the art, so its words use a Roblox font.
local loading: TextLabel? = nil
local shownLoad = 0
local function drawLoading(dt: number): boolean
	if Sheet.ready then
		if loading then
			loading:Destroy()
			loading = nil
			fadeAt = Clock.now()
		end
		return false
	end
	local label = loading
	if not label then
		label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 1)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.new(0.8, 0, 0.3, 0)
		label.TextColor3 = hex("#ffc93c")
		label.TextYAlignment = Enum.TextYAlignment.Bottom
		label.Font = Enum.Font.Arcade
		label.TextWrapped = true
		label.ZIndex = 300
		label.Parent = hudLayer.gui
		loading = label
	end
	label.TextSize = math.max(12, 10 * Draw.scale)
	label.Text = Sheet.failed or "LOADING"
	if not Sheet.failed then
		shownLoad += (Sheet.progress - shownLoad) * math.min(1, dt * 12)
		local x, y, blocks = math.floor(Draw.width / 2) - 81, math.floor(Draw.height / 2) + 8, 20
		hudLayer:rect(x - 2, y - 2, 166, 14, hex("#6d6486"), 1)
		hudLayer:rect(x - 1, y - 1, 164, 12, hex("#0d0a12"), 2)
		for i = 1, blocks do
			local on = i <= math.ceil(shownLoad * blocks)
			hudLayer:rect(x + 1 + (i - 1) * 8, y + 1, 7, 8, hex(if on then "#ff6a2b" else "#1d182a"), 3)
			if on then
				hudLayer:rect(x + 1 + (i - 1) * 8, y + 1, 7, 2, hex("#ffc93c"), 4)
			end
		end
	end
	return true
end

---------------------------------------------------------------- character

local function onCharacter(character: Model)
	local r = character:WaitForChild("HumanoidRootPart") :: BasePart
	local h = character:WaitForChild("Humanoid") :: Humanoid
	h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	root, humanoid = r, h
end
me.CharacterAdded:Connect(onCharacter)
if me.Character then
	task.spawn(onCharacter, me.Character)
end
task.spawn(function()
	-- SetCore can fail until the CoreScripts have loaded.
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)

---------------------------------------------------------------- actions

Input.action = function(name: string)
	if name:sub(1, 4) == "pick" then
		Menu.press(tonumber(name:sub(5)) :: number)
		return
	end
	if name == "pause" then
		Menu.togglePause()
		return
	elseif name == "build" then
		Menu.toggleBuild()
		return
	elseif name == "back" then
		local page = Menu.current()
		if page == "shop" then
			Game.shopOpen = false
			Sfx.play("ui")
		elseif page ~= "arcade" and page ~= "choice" and page ~= "offer" and page ~= "milestone" and page ~= "results" then
			Menu.togglePause()
		end
		return
	end
	if Game.menuOpen and Input.mode == "gamepad" and Menu.pad(name) then
		return
	end
	if not Game.canAct() or Game.menuOpen or not root or not humanoid then
		return
	end
	if name == "dash" then
		if Hud.dashes >= 1 and Clock.now() - lastDash > T.DashTime + 0.05 and Clock.now() >= dashUntil and Game.left(Game.state.lock) <= 0 then
			local dir = if World.actor(me).skates and Skates.wish.Magnitude > 0.1 then Skates.wish else humanoid.MoveDirection
			dashDir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(math.cos(Game.aim), 0, math.sin(Game.aim))
			lastDash = Clock.now()
			dashUntil, dashSpeed = lastDash + T.DashTime, T.DashSpeed
			Hud.dashes -= 1
			World.actor(me).dashAt = lastDash
			send("dash", dashDir.X, dashDir.Z)
			Sfx.play("dash")
			Fx.dash(Game.pos.X, Game.pos.Z, dashDir.X, dashDir.Z, Game.color(Game.state.core))
		end
	elseif name == "ability" then
		local dx, dz = math.cos(Game.aim), math.sin(Game.aim)
		if Game.state.core == "Samurai" and Game.left(Game.state.ability) <= 0 then
			-- Last Step moves you like a dash does, so it starts right away. It stops where the server says it stops.
			local a, step = Game.Cores.Samurai.ability, Melee.reach(Game.pos.X, Game.pos.Z, dx, dz)
			dashDir, dashSpeed, dashUntil = Vector3.new(dx, 0, dz), a.range / a.time, Clock.now() + a.time * step / a.range
			Melee.step(World.actor(me), { x = Game.pos.X, z = Game.pos.Z, dx = dx, dz = dz }, World.enemies, Game.skins[me], true)
			Game.state.ability = Game.state.abilityMax + Clock.now() - Game.stateAt
		end
		send("ability", dx, dz)
	elseif name == "secondary" then
		local at = aimPoint
		if Input.mode ~= "keyboard" then
			-- Thumbs aim a direction, not a spot: throw it at whoever is roughly that way.
			local foe = Input.assist(Game.aim, 30, 45, nil)
			at = if foe then Vector2.new(foe.x, foe.z) else at
		end
		send("secondary", at.X, at.Y)
	elseif name == "taunt" then
		if Clock.now() - (World.actor(me).tauntAt or -9) > 1.6 then
			World.taunt(me)
			send("taunt")
		end
	elseif name == "reload" then
		Gun.reload()
	elseif name == "interact" then
		if Game.phase.kind == "shop" and Game.phase.phase == "clear" and Vector2.new(Game.pos.X, Game.pos.Z).Magnitude < T.InteractRange then
			Game.shopOpen = true
			Sfx.play("ui")
		else
			send("interact")
		end
	end
end

-- Esc opens Roblox's own menu, which games cannot replace, so pause behind it.
game:GetService("GuiService").MenuOpened:Connect(function()
	if Menu.current() == "" then
		Menu.togglePause()
	end
end)

RunService.PreSimulation:Connect(function()
	if root and not Clock.paused and Clock.now() < dashUntil then
		root.AssemblyLinearVelocity = Vector3.new(dashDir.X * dashSpeed, root.AssemblyLinearVelocity.Y, dashDir.Z * dashSpeed)
	end
end)

---------------------------------------------------------------- aiming and firing

local assisted: any = nil -- the enemy aim assist is on
-- The enemy closest to a direction, at most `cone` degrees off. Ones behind cover do not count. `held` is easier to stay on
-- than others are to switch to, so aim does not jump around in a crowd.
function Input.assist(aim: number, cone: number, range: number, held: any): any
	local px, pz = Game.pos.X, Game.pos.Z
	local cover = Game.Rooms.cover(Game.boxes)
	local best, bestScore = nil, 1
	for _, e in World.enemies do
		local dx, dz = e.x - px, e.z - pz
		local d = math.sqrt(dx * dx + dz * dz)
		if d > 1 and d < range and not e.hidden then
			local off = math.abs((math.atan2(dz, dx) - aim + math.pi) % (math.pi * 2) - math.pi)
			-- Big and close enemies cover more of your view: what counts is how far you would miss them.
			local miss = math.max(0, off - math.atan2(e.radius, d))
			local score = miss / math.rad(cone) * (if e == held then 0.6 else 1) + d / range * 0.15
			if score < bestScore and not Game.Geo.cast(px, pz, e.x, e.z, cover, 0, T.Half) then
				best, bestScore = e, score
			end
		end
	end
	return best
end

local function updateAim()
	local px, pz = Game.pos.X, Game.pos.Z
	local stick = Input.stick
	if Input.mode == "keyboard" then
		local x, z = View.world(Input.pointer.X, Input.pointer.Y)
		aimPoint = Vector2.new(x, z)
	elseif stick then
		local dir = stick.Unit
		aimPoint = Vector2.new(px, pz) + dir * 28
		-- Aim assist: snap to an enemy that is nearly in line. A thumb on glass is less precise than a stick.
		assisted = Input.assist(math.atan2(dir.Y, dir.X), if Input.mode == "touch" then 16 else 11, 60, assisted)
		if assisted then
			aimPoint = Vector2.new(assisted.x, assisted.z)
		end
	else
		aimPoint = Vector2.new(px + math.cos(Game.aim) * 20, pz + math.sin(Game.aim) * 20)
	end
	local dx, dz = aimPoint.X - px, aimPoint.Y - pz
	if dx * dx + dz * dz > 0.25 then
		Game.aim = math.atan2(dz, dx)
	end
end

-- One swing of a blade or a glove, the same size as Sim:swing makes it.
local function swing()
	local s, a = Game.state, World.actor(me)
	local px, pz = Game.pos.X, Game.pos.Z
	send("fire", Gun.shotId, Game.aim, px, pz)
	local d: any = { aim = Game.aim, n = Gun.combo, fist = Gun.fists() }
	if d.fist then
		d.reach, d.arc = Game.Secondaries.Gloves.reach, Game.Secondaries.Gloves.arc
	else
		local core, heavy = Game.Cores[s.core], Gun.combo == 3
		d.super = Game.left(s.super or 0) > 0
		d.reach = s.stats.range * (if d.super then core.super.reach else 1) * (if heavy then core.melee.heavyReach else 1)
		d.arc = if heavy then core.melee.heavyArc else core.melee.arc
	end
	Melee.swing(a, d, Game.skins[me], true)
	local hits = Melee.hits(World.enemies, px, pz, d)
	local heavy = d.n == 3
	for _, e in hits do
		local dx, dz = e.x - px, e.z - pz
		local far = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		World.flash(e, dx / far, dz / far, if heavy then 7 elseif d.fist then 5 else 4)
		Melee.mark(a, e, d, true)
	end
	if #hits > 0 then
		-- The blade catches for a blink.
		World.hold(if heavy then 0.07 elseif d.super then 0.02 else 0.035)
		if d.fist then
			Sfx.play(if heavy then "slam" else "thud", if heavy then 0.6 else 1.2, if heavy then 1.5 else 1.35, hits[1].x, hits[1].z)
		else
			Sfx.play("slash_hit", if d.super then 0.75 else 1, if heavy then 0.8 else 1, hits[1].x, hits[1].z)
		end
		if heavy then
			View.addShake(if d.super then 0.2 else 0.4)
		end
	end
end

local function updateGun(dt: number)
	local s = Game.state
	local wasPowered = Gun.power
	if not Gun.step(dt, Input.firing and Clock.now() >= (World.actor(me).stepUntil or 0) + 0.06) then
		return
	end
	if Gun.melee() then
		swing()
		return
	end
	local px, pz, a = Game.pos.X, Game.pos.Z, Game.aim
	-- Start at the muzzle, but never inside a wall.
	local x, z = px + math.cos(a) * 2.5, pz + math.sin(a) * 2.5
	if Game.Geo.cast(px, pz, x, z, Game.Rooms.cover(Game.boxes), 0, T.Half) then
		x, z = px, pz
	end
	send("fire", Gun.shotId, a, x, z)
	Bullets.fire({
		id = Gun.shotId, core = s.core, aim = a, x = x, z = z, pellets = s.stats.pellets, spread = s.stats.spread,
		jitter = s.stats.jitter, range = s.stats.range, speed = s.stats.speed, pierce = s.stats.pierce, power = wasPowered, bend = s.stats.bend,
	}, true)
	World.actor(me).shotAt = Clock.now()
	Fx.casing(px, pz, if math.cos(a) >= 0 then 1 else -1)
	Sfx.play(if s.unique == "Dragon" or s.unique == "Railgun" then "shot_" .. s.unique else "shot_" .. s.core)
end

---------------------------------------------------------------- server events

local on: { [string]: (any) -> () } = {}

-- Plays something after `time`, unless the game is paused, the room changes or the warning `id` is called off first.
local function later(time: number, id: number?, play: () -> (), foe: boolean?)
	local done = false
	Fx.run(time + 0.25, function(_, t)
		if not done and t * (time + 0.25) >= time then
			done = true
			play()
		end
	end, id, foe)
end

function on.phase(info: any)
	local old = Game.phase
	local newRoom = info.floor ~= old.floor or info.x ~= old.x or info.y ~= old.y or info.phase == "lobby"
	Game.setPhase(info)
	if newRoom then
		Clock.freeFoes()
		World.clearEnemies()
		Bullets.clear()
		Fx.clear()
		table.clear(Game.pickups)
		table.clear(Game.scrap)
		Game.shopOpen = false
		Game.bossPhase = 1
		if info.floor ~= old.floor then
			fadeAt = Clock.now()
			if info.floor > 0 then
				Sfx.play("ladder")
				local zone = Game.zone()
				if info.training then
					Hud.say("TRAINING", 1.8, hex("#ffc93c"))
				elseif info.floor == 1 then
					Hud.say(zone.name, 2.2, hex(zone.color))
					if info.nightmare then
						Sfx.play("nightmare")
						Music.dip(1.8)
					end
				else
					Hud.say(if info.floor == info.floors then "LAST FLOOR" else `FLOOR {info.floor}`, 1.8, hex("#ffc93c"))
				end
				Hud.floorAt = if info.training then -9 else Clock.now()
				beamAt = Clock.now() + 0.35
			end
		else
			-- Slide in from the side you walked toward.
			View.slideX, View.slideY = (info.x - old.x) * 150, (info.y - old.y) * 110
			Sfx.play("door")
		end
	end
	local mod = info.phase == "combat" and info.mod and Game.Rooms.Mods[info.mod]
	if mod then
		Hud.say(mod.name, 2, hex(mod.color), mod.desc)
		Sfx.play(if info.mod == "Blackout" then "blackout" else "twist")
		Music.dip(0.7, 0.5)
	end
	Game.leaving = nil
	if info.phase == "combat" and info.kind == "boss" then
		Hud.boss(info.boss)
		Sfx.play("boss_in")
		Music.dip(1.2)
	elseif info.phase == "lobby" then
		Sfx.stop()
		Menu.results = nil
		table.clear(Game.cores)
		table.clear(Game.downed)
		table.clear(Game.uniques)
		table.clear(Game.skins)
		Game.xp, Game.beaten, Game.tickets = nil, nil, 0
		table.clear(Game.opened)
		Lessons.clear()
		Menu.resetArcade()
		Hud.clearCards()
	end
end

function on.sync(d: any)
	-- Also what brings you back from the training floor, so nothing of that may stay behind.
	table.clear(Game.cores)
	table.clear(Game.downed)
	table.clear(Game.uniques)
	table.clear(Game.skins)
	Lessons.clear()
	on.phase(d.phase)
	for _, e in d.enemies do
		World.add(e)
	end
	for _, pk in d.pickups do
		Game.pickups[pk.id] = pk
	end
	for _, pile in d.scrap do
		on.scrap(pile)
	end
	for _, c in d.cores do
		Game.cores[c.key] = c.core
		Game.uniques[c.key] = c.unique
		Game.skins[c.key] = c.skin
	end
end

function on.core(d: any)
	Game.cores[d.key] = d.core
	World.actor(d.key).busyAt = Clock.now()
	Game.uniques[d.key] = nil
	Game.skins[d.key] = d.skin
	if d.key == me then
		table.clear(Game.found)
		table.clear(Game.opened)
		Game.xp, Game.beaten, Game.tickets = nil, nil, 0
	end
	Game.downed[d.key] = nil
end

function on.state(s: any)
	local before = Game.state
	Game.state, Game.stateAt = s, Clock.now()
	if before and before.core == s.core and s.hp > before.hp + 7 then
		Sfx.play("heal")
	end
	if s.stats.melee and before and before.core == s.core then
		-- The bar is heard filling up, a step for every tenth.
		local was, is = before.rage or 0, s.rage or 0
		if s.super <= 0 and is > was and is // 10 > was // 10 then
			Sfx.play("rage_up", 0.6 + is / 250, 0.75 + is / 110)
		end
		if s.super > 0 then
			World.actor(me).superUntil = Clock.now() + s.super -- kills can add to it
		end
	end
	if before and (before.gloves or 0) > 0 and s.gloves <= 0 then
		World.actor(me).glovesUntil = 0
		Sfx.play("loaded")
	end
	if not before or before.core ~= s.core then
		Gun.reset()
		Hud.dashes = s.stats.dashes
	elseif s.stats.dashes > (before.stats.dashes or 1) then
		Hud.dashes += s.stats.dashes - before.stats.dashes
	end
	if s.core then
		Gun.stats(s.stats)
	end
	local a = World.actor(me)
	a.drone, a.balls, a.skates = false, 0, nil
	table.clear(Bullets.look)
	for _, it in s.items do
		Bullets.look[it.id] = it.level
		a.drone = a.drone or it.id == "Drone"
		if it.id == "Ball" then
			a.balls = it.level
		elseif it.id == "Skates" then
			a.skates = it.level
		end
	end
end

function on.unique(d: any)
	Game.uniques[d.key] = d.id
	if not d.id then
		return
	end
	local a = World.actor(d.key)
	Fx.ring({ x = a.x, z = a.z, r = 9, style = Game.cores[d.key] or "boom" })
end

function on.progress(d: any)
	Game.progress = d
end

-- Something new for the collection. Items, secondaries and parts are on a card already; the rest gets a notice after the fight.
function on.found(d: any)
	if Game.progress then
		Game.progress.seen[d.id] = true
	end
	Game.unread[d.id] = true
	if d.kind == "enemy" or d.kind == "boss" then
		Hud.found(d.id)
	end
end

function on.xp(d: any)
	Game.xp = d
	Fx.float(`+{d.amount} XP`, Game.pos.X, Game.pos.Z, hex("#7fdcff"))
	if d.up then
		Fx.float(`LEVEL {d.level}!`, Game.pos.X, Game.pos.Z - 4, hex("#ffc93c"))
		Sfx.play("level")
		Fx.levelUp(function()
			return Game.pos.X, Game.pos.Z
		end)
	end
end

function on.tickets(d: any)
	Game.tickets = d.total
	Fx.float(`+{d.amount} TICKETS`, Game.pos.X, Game.pos.Z + 4, hex("#ff8ad0"))
end

function on.beaten(d: any)
	Game.beaten = d
	if d.new then
		Menu.chapterUnlocked(d.chapter + 1)
	end
end

function on.crate(d: any)
	Menu.crateOpened(d)
end

function on.paused(d: any)
	Clock.pause(d.on)
end

function on.settings(d: any)
	for id, value in d do
		Settings[id] = value
	end
end

function on.ammo(d: any)
	Gun.correct(d)
end

function on.spawn(e: any)
	World.add(e)
	Sfx.play("spawn", nil, nil, e.x, e.z)
end

function on.die(d: any)
	local e = World.enemies[d.id]
	World.remove(d.id, d.x, d.z)
	if e and e.def.boss then
		if e.def.ai == "duel" then
			Fx.ring({ x = d.x, z = d.z, r = 12, style = "shock" })
		end
		Sfx.play("boss_die")
		Music.dip(2.4)
	else
		Sfx.play(if e and (e.elite or e.kind == "Charger") then "kill_big" else "kill", nil, nil, d.x, d.z)
		if e and e.trait == "bomb" then
			Sfx.play("bomber", nil, nil, d.x, d.z)
			later(0.8, nil, function()
				Sfx.play("boom", 0.8, nil, d.x, d.z)
			end)
		end
	end
end

function on.warp(d: any)
	local e = World.enemies[d.id]
	if e then
		e.samples = {}
		Sfx.play("teleport", if e.def.boss then 1 else 0.5, nil, e.x, e.z)
	end
end

function on.damage(list: { any })
	for _, d in list do
		local e = World.enemies[d[1]]
		if e then
			local mine = d[4] == me
			Fx.number(e.id, d[2], e.x, e.z, d[3], mine)
			if d[3] ~= "burn" then
				World.flash(e)
				if mine and not (e.slicedAt and Clock.now() - e.slicedAt < 0.3) then -- a blade has its own sound
					Sfx.play(if d[3] == "crit" then "crit" elseif e.flags // 16 % 2 == 1 then "shield" else "hit", nil, nil, e.x, e.z)
				end
			end
		end
	end
end

function on.shot(d: any)
	if d.key ~= me then
		local a = World.actor(d.key)
		a.aim, a.shotAt = d.aim, Clock.now()
		Sfx.play("shot_" .. d.core, 0.35, nil, a.x, a.z)
		Bullets.fire(d, false)
	end
end

-- Your own swings are drawn before the server knows about them.
function on.swing(d: any)
	if d.key ~= me then
		Melee.swing(World.actor(d.key), d, Game.skins[d.key], false)
	end
end

function on.wave_cut(d: any)
	Melee.wave(d, Game.skins[d.key], d.key == me)
end

function on.dash(d: any)
	if d.key ~= me then
		World.actor(d.key).dashAt = Clock.now()
	end
end

function on.taunt(d: any)
	if d.key ~= me then
		World.taunt(d.key)
	end
end

function on.buff(d: any)
	local a = World.actor(d.key)
	if d.kind == "super" or d.kind == "gloves" then
		local mine = d.key == me
		a[d.kind .. "Until"] = Clock.now() + d.time
		if mine and Game.state then
			Game.state[d.kind] = d.time + Clock.now() - Game.stateAt
		end
		if d.kind == "super" then
			Melee.superStart(a, Game.skins[d.key], mine)
			if mine then
				Music.dip(0.6, 0.5)
				later(0.62, nil, function()
					World.hold(0.09)
				end)
			end
		else
			a.swing = nil
			if a.buff == "lockdown" then -- the turret form ends here
				a.buffUntil = 0
			end
			Sfx.play("insert", if mine then 1 else 0.4)
			Fx.burst(a.x, a.z, hex("#d8283a"), 8, 12)
		end
		return
	end
	a.buff, a.buffAt, a.buffUntil = d.kind, Clock.now(), Clock.now() + d.time
	if d.kind == "lockdown" then
		View.addShake(0.8)
		Sfx.play("lockdown", if d.key == me then 1 else 0.6)
		for _ = 1, 6 do
			Fx.puff(a.x + math.random(-3, 3), a.z + 2, nil, 1)
		end
	end
end

function on.buffend(d: any)
	local a = World.actor(d.key)
	if (a.superUntil or 0) > 0 then
		a.superUntil = 0
		Melee.superEnd(a, Game.skins[d.key], d.key == me)
		return
	end
	a.buffUntil = 0
end

function on.drone(d: any)
	local a = World.actor(d.key)
	a.drone = true
	Fx.arc({ a.x, a.z - 5, d.x, d.z }, "Steel")
end

function on.ghost(d: any)
	local x, z = d.x, d.z
	Fx.run(d.time, function(l, t)
		local e = World.enemies[d.id]
		local tx, tz = if e then e.x else x, if e then e.z else z
		local k = t * t
		local sx, sy = View.screen(x + (tx - x) * k, z + (tz - z) * k)
		l:sprite("ghost", sx, sy - math.sin(t * math.pi) * 26, 1594, { frame = math.floor(t * 8) % 2 + 1, alpha = 0.85, flip = tx < x })
	end)
end

function on.bat(d: any)
	local home = World.actor(d.key)
	local x, z, side = d.x, d.z, if math.random() < 0.5 then 1 else -1
	local ex, ez = x, z
	Fx.run(d.time * 1.9, function(l, t)
		local e = World.enemies[d.id]
		if e then
			ex, ez = e.x, e.z
		end
		local s = t * 1.9
		local px, pz
		if s < 1 then
			px, pz = x + (ex - x) * s, z + (ez - z) * s
		else
			px, pz = ex + (home.x - ex) * (s - 1) / 0.9, ez + (home.z - ez) * (s - 1) / 0.9
		end
		local sx, sy = View.screen(px, pz)
		l:sprite("bat", sx + math.sin(s * math.pi) * 9 * side, sy - 8 + math.sin(s * 12) * 4, 1594, { frame = math.floor(s * 9) % 2 + 1, flip = if s < 1 then ex < x else home.x < ex, alpha = math.min(1, (1.9 - s) * 5) })
	end)
end

function on.drain(d: any)
	local a = World.actor(d.key)
	Fx.drain(d.x, d.z, function()
		return a.x, a.z
	end)
end

-- High Noon: one aimed shot.
function on.noon(d: any)
	local a = World.actor(d.key)
	a.aim, a.shotAt = math.atan2(d.z - a.z, d.x - a.x), Clock.now()
	Fx.arc({ a.x, a.z - 1, d.x, d.z }, "Blood")
	Fx.burst(d.x, d.z, hex("#ff3a5a"), 3, 14)
	Sfx.play("shot_Blood", if d.key == me then 0.9 else 0.4)
end

local wet: any = nil -- the last lump thrown: its landing makes its own sound
function on.goo(d: any)
	Fx.goo(d)
	Sfx.play("venom", nil, if d.style then 0.7 else 1, d.x1, d.z1)
	later(d.time, nil, function()
		Sfx.play("splat", nil, if d.style then 0.75 else 1, d.x2, d.z2)
	end, true)
	wet = d
end

-- A boombox dropped the bass: a wave rolls out and everyone it reached dances faster.
function on.hype(d: any)
	for _, id in d.ids do
		local e = World.enemies[id]
		if e then
			e.hypeUntil = Clock.foe() + d.time
		end
	end
	for i = 0, 1 do
		Fx.run(0.45 + i * 0.12, function(l, t)
			local x, y = View.screen(d.x, d.z)
			l:sprite("ring", x, y, 9, { scale = d.r * 8 / 64 * (1 - (1 - t) ^ 2), tint = hex(if i == 0 then "#ff5ab0" else "#4fe0ff"), alpha = 0.9 * (1 - t) })
		end)
	end
	View.addShake(0.3)
	Sfx.play("overcharge", 0.7)
end

-- Lady Luck's reels stop: the number of rings that are coming.
function on.jackpot(d: any)
	local e = World.enemies[d.id]
	if e then
		e.roll, e.rollAt = d.n, Clock.foe()
		-- In step with World.drawReels.
		Sfx.play("reels", nil, nil, e.x, e.z)
		for k = 0, 2 do
			later(0.35 + k * 0.22, nil, function()
				Sfx.play("reel_stop", 0.8 + k * 0.1, 1 + k * 0.12, e.x, e.z)
			end, true)
		end
		later(0.85, nil, function()
			Sfx.play("jackpot", 0.55 + d.n * 0.15, 0.94 + d.n * 0.06)
		end, true)
	end
end

-- Her die tumbles over to you and shows how many spots will hit.
function on.dice(d: any)
	Sfx.play("rattle", 0.7)
	Fx.run(d.time + 0.25, function(l, t)
		local s = math.min(1, t * (d.time + 0.25) / (d.time * 0.7))
		local x, y = View.screen(d.x1 + (d.x2 - d.x1) * s, d.z1 + (d.z2 - d.z1) * s)
		l:sprite("shadow", x, y + 4, 10, { scale = 0.6, alpha = 0.4 })
		l:sprite("die", x, y - 150 * s * (1 - s), 1597, { frame = if s < 1 then math.floor(s * 14) % 4 + 1 else d.n - 2, rot = s * 720, scale = 1.2, alpha = math.min(1, (1 - t) * 6) })
	end, nil, true)
end

-- A boss runs out of steam: stars go around its head while you can hit back.
function on.daze(d: any)
	local e = World.enemies[d.id]
	if not e then
		return
	end
	e.dazedUntil = Clock.foe() + d.time
	Sfx.play("overheat", 0.5)
	Fx.run(d.time, function(l, t)
		if World.enemies[d.id] ~= e then
			return
		end
		local x, y = View.screen(e.x, e.z)
		for i = 0, 3 do
			local a = t * d.time * 5 + i * math.pi / 2
			local back = math.sin(a) < 0
			l:sprite("spark", x + math.cos(a) * 24, y - 42 + math.sin(a) * 6, if back then 1561 else 1600, { rot = a * 90, scale = if back then 0.6 else 0.85, tint = hex(if i % 2 == 0 then "#ffc93c" else "#ffffff"), alpha = math.min(1, (1 - t) * 5) })
		end
	end, nil, true)
end

-- It ran into something, or came down hard.
function on.crash(d: any)
	Fx.ring({ x = d.x, z = d.z, r = d.r or 8, style = "enemy" })
	Fx.burst(d.x, d.z, hex("#ffd9a0"), 18, 30)
	View.addShake(1.4)
	Sfx.play("boom")
end

-- The worm goes under or comes up.
function on.dig(d: any)
	Fx.burst(d.x, d.z, hex("#e8c080"), if d.up then 26 else 12, if d.up then 34 else 18)
	for i = 1, if d.up then 8 else 4 do
		local a = i * 2.4
		Fx.puff(d.x + math.cos(a) * 5, d.z + math.sin(a) * 4, hex("#d8aa68"), 1.8)
	end
	if d.up then
		Fx.mark("splat", d.x, d.z, hex("#5a3f24"), 2.4, 0.5)
		View.addShake(4)
	end
	Sfx.play(if d.up then "worm_rise" else "worm_dig", nil, nil, d.x, d.z)
	if d.up then
		Music.dip(0.35, 0.5)
	end
end

-- Quicksand: everything slides towards (x, z) for a while.
local pull: any = nil
function on.pull(d: any)
	pull = { x = d.x, z = d.z, power = d.power, till = Clock.foe() + d.time }
	Sfx.play("quicksand", nil, nil, d.x, d.z)
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x, d.z)
		for i = 0, 5 do
			local k = 1 - (t * d.time * 0.7 + i / 6) % 1
			l:sprite("ring", x, y, 7, { scale = k * 4, tint = hex("#ffe0a0"), alpha = 0.5 * math.min(1, (1 - k) * 3) * math.min(1, (1 - t) * 5) })
		end
	end, nil, true)
end

local popped: any = nil -- the last barrel lit: the next blast there is its own
function on.ring(d: any)
	Fx.ring(d)
	if popped and popped.x == d.x and popped.z == d.z then
		Sfx.play("barrel_boom", nil, nil, d.x, d.z)
		Music.dip(0.2, 0.55)
	elseif d.style ~= "shock" or d.r > 5 then -- the small ones come with a teleport, which has its own sound
		Sfx.play(if d.style == "Frost" then "ice" else "boom", if d.r and d.r < 7 then 0.5 else 1, nil, d.x, d.z)
	end
	View.addShake(0.35)
end

function on.hurt(d: any)
	local a = World.actor(d.key)
	a.hurtAt = Clock.now()
	Fx.burst(a.x, a.z, hex("#ff3d55"), 6, 14)
	if d.key == me then
		Hud.hurtAt = Clock.now()
		View.addShake(0.8)
		Sfx.play("hurt")
		Fx.float(`-{d.amount}`, a.x, a.z, hex("#ff5a6e"))
	end
end

function on.down(d: any)
	Game.downed[d.key] = true
	Sfx.play("down")
end

function on.up(d: any)
	Game.downed[d.key] = nil
	Sfx.play("revive")
end

function on.clear(d: any)
	pull = nil
	Clock.freeFoes()
	Bullets.clear(true)
	if not Game.phase.training then -- the lesson says it there
		Hud.say(if d.boss then "BOSS DOWN!" else "CLEAR", if d.boss then 2 else 0.9, hex("#4fd06b"))
	end
	Sfx.play("clear")
end

function on.leaving(d: any)
	Game.leaving = if d.wait then { name = d.name, at = Clock.now() + d.wait, warp = d.warp } else nil
end

function on.teleport()
	View.slideX, View.slideY = 0, 0
	fadeAt = Clock.now()
	Sfx.play("warp")
	for i = 1, 3 do
		Fx.ring({ x = Game.pos.X, z = Game.pos.Z, r = 3 + i * 3, style = "Frost" })
	end
end

function on.bounty(d: any)
	Fx.float(`+{d.amount} SCRAP`, Game.pos.X, Game.pos.Z, hex("#ffc93c"))
	later(0.35, nil, function() -- after the room's own fanfare
		Sfx.play("bounty")
	end)
end

function on.wave()
	Sfx.play("wave")
end

function on.exit(d: any)
	Game.exitUntil = if d.wait then Clock.now() + d.wait else nil
end

-- Hold something over your head with a fan of light.
local function showOff(sprite: string, color: Color3, name: string, sub: string?, time: number)
	local a = World.actor(me)
	Fx.run(time, function(l, t)
		local x, y = View.screen(a.x, a.z)
		local up = 1 - (1 - math.min(1, t * time * 3)) ^ 3
		local fade = math.min(1, (1 - t) * time * 4)
		y -= 26 + up * 18
		for i = 1, 8 do
			local r = i * 45 + t * time * 90
			l:sprite("ray", x + math.cos(math.rad(r - 90)) * 22, y + math.sin(math.rad(r - 90)) * 22, 1620, { rot = r, sy = 0.22, sx = 0.45, tint = if i % 2 == 0 then color else Color3.new(1, 1, 1), alpha = 0.5 * fade * up })
		end
		Fx.glow(l, x, y, 40, color, 0.7 * fade, 1619)
		l:sprite(sprite, x, y, 1621, { scale = math.max(0.05, up) * (1 + 0.05 * math.sin(t * time * 15)), alpha = fade })
		local bright = color:Lerp(Color3.new(1, 1, 1), 0.4)
		if sub then
			l:text(name, x, y - 42, 1622, bright, { align = "c", alpha = fade * up })
			l:text(sub, x, y - 31, 1622, color, { align = "c", alpha = fade * up })
		else
			l:text(name, x, y - 32, 1622, bright, { align = "c", alpha = fade * up })
		end
	end)
	Fx.burst(a.x, a.z, color, 16, 16)
end

function on.got(d: any)
	Sfx.play("item")
	showOff("big_" .. d.id, Game.itemColor(d.id), Game.Items[d.id].name, nil, 1.3)
end

-- A new slot on your gun. Menu.luau makes a moment of it as soon as there is room for one.
function on.slot(d: any)
	table.insert(Game.opened, d)
	if d.new then
		table.insert(Game.found, { id = d.part, rarity = d.rarity })
		Game.fresh[d.part] = true
	end
end

-- Somebody who waits in this room did something: server/Guests.luau.
function on.guest(d: any)
	local g = Game.phase.guest
	if not g then
		return
	end
	g.state, g.x, g.z, g.at = d.state, d.x, d.z, Clock.now()
	if d.state == "power" then
		Sfx.play("overcharge", nil, nil, g.x, g.z)
		later(1.1, nil, function()
			Fx.ring({ x = g.x, z = g.z, r = 14, style = "shock" })
			View.addShake(0.6)
			Sfx.play("boom", 0.8, nil, g.x, g.z)
			Sfx.play("taunt_Steel", nil, nil, g.x, g.z)
		end)
	elseif d.state == "duel" then
		Game.bossPhase = 1
		Sfx.play("taunt_Blood", nil, nil, g.x, g.z)
		Sfx.play("boss_in")
		Music.dip(1.2)
		Hud.say("DRAW", 1.4, hex("#ff3a5a"))
	elseif d.state == "bow" then
		Sfx.play("taunt_Samurai", nil, nil, g.x, g.z)
		Hud.say("HE NODS", 1.8, hex("#58e08a"))
	elseif d.state == "gone" then
		Fx.puff(g.x, g.z, hex("#c8d0e0"), 1.4)
		Hud.say("HE HAS SEEN ENOUGH", 1.6, hex("#c8d0e0"), "ONE HIT IS ONE TOO MANY")
	elseif d.state == "beaten" then
		Sfx.play("taunt_Blood", nil, nil, g.x, g.z)
	end
end

-- A character is yours for good. The fanfare waits until they are done with their part.
function on.unlocked(d: any)
	task.delay(d.wait, function() -- not `later`: walking out of the room must not lose it
		if Game.state and Game.state.core then
			table.insert(Game.opened, { core = d.core, who = true })
		end
	end)
end

-- The training floor.
function on.lesson(d: any)
	Lessons.event(d)
end

function on.trained(d: any)
	Menu.trained(d.tickets)
end

-- A gun part from a boss: it bursts out of the wreck, stands in a beam of its rarity color, then flies to you.
-- It is already yours when this event arrives, so nothing is lost if you leave early. Whether it goes on the gun is asked afterwards.
local LAND, FLY, HOLD = 1.5, 3, 1.9
local nextPart = 0 -- several come one after the other
function on.part(d: any)
	local part = Game.Parts.get(d.id)
	local rarity = Game.Parts.Rarities[d.rarity]
	local color = Game.rarityColor(d.rarity)
	table.insert(Game.found, d)
	Game.fresh[d.id] = true
	Game.unread[d.id] = not d.old or nil
	local wait = math.max(0, nextPart - Clock.now())
	nextPart = Clock.now() + wait + HOLD
	Game.lootUntil = math.max(Game.lootUntil, Clock.now() + FLY + wait + HOLD)
	local sprite = if part.core then "big_" .. d.id else "part_" .. d.id
	local side = if d.n == 1 then -1 else 1
	local lx, lz = math.clamp(d.x + side * 7, -28, 28), math.clamp(d.z + 5, -14, 8) -- clear of the HUD
	local landed, caught = false, false
	Fx.run(FLY + wait, function(l, t)
		local s = t * (FLY + wait)
		if s < 0.9 then
			return
		end
		local k = math.clamp((s - 0.9) / (LAND - 0.9), 0, 1)
		local x, y = View.screen(d.x + (lx - d.x) * k, d.z + (lz - d.z) * k)
		local lift, fly = math.sin(k * math.pi) * 60, math.clamp((s - (FLY + wait - 0.35)) / 0.35, 0, 1) ^ 2
		if k >= 1 then
			if not landed then
				landed = true
				View.addShake(0.4 + d.rarity * 0.25)
				Music.dip(0.5 + d.rarity * 0.35, 0.4)
				Sfx.play("drop_" .. ({ "common", "rare", "epic", "legendary", "legendary" })[d.rarity])
				Fx.ring({ x = lx, z = lz, r = 5 + d.rarity * 2, style = "boom" })
				Fx.burst(lx, lz, color, 8 + d.rarity * 6, 16)
			end
			local grow = math.min(1, (s - LAND) / 0.2) * (1 - fly)
			-- the beam: taller and busier the rarer it is
			local w = (5 + d.rarity * 3) * grow * (1 + 0.12 * math.sin(s * 14))
			l:line(x, y - 60 - d.rarity * 45, x, y + 6, w * 2, color, 1600, 0.28 * grow)
			l:line(x, y - 60 - d.rarity * 45, x, y + 6, w, color, 1601, 0.5 * grow)
			l:line(x, y - 60 - d.rarity * 45, x, y + 6, w * 0.35, Color3.new(1, 1, 1), 1602, 0.8 * grow)
			Fx.glow(l, x, y, 30 + d.rarity * 10, color, 0.8 * grow, 1599)
			for i = 1, 2 + d.rarity * 2 do
				local m = (s * (0.5 + i % 3 * 0.2) + i * 0.27) % 1
				l:sprite("spark", x + math.sin(i * 2.3 + s * 2) * (8 + d.rarity * 3), y - m * (40 + d.rarity * 25), 1603, { tint = color:Lerp(Color3.new(1, 1, 1), 0.4), scale = 0.9 * math.sin(m * math.pi), alpha = grow })
			end
			if fly == 0 then
				l:text(rarity.name, x, y - 36, 1606, color, { align = "c", alpha = grow })
			end
			lift = 6 + math.sin(s * 5) * 2
		end
		local me_ = World.actor(me)
		local px, py = View.screen(me_.x, me_.z)
		l:sprite(sprite, x + (px - x) * fly, y - lift + (py - 26 - y + lift) * fly, 1605, { rot = if k < 1 then k * 720 * side else 0, scale = 1 - fly * 0.3 })
		if t > 0.99 and not caught then
			caught = true
			Sfx.play("item")
			local core, slot = Game.state and Game.state.core, Game.Parts.slot(part.slot)
			local worn = Game.loadout(core)[part.slot] == d.id
			showOff(sprite, color, part.name, if d.old then `NOW {rarity.name}` else `NEW {rarity.name} PART`, HOLD)
			if core and not d.old and Game.Progress.canEquip(Game.progress, core, part.slot, d.id) then
				return -- about to be offered, with its card
			end
			local card = Tip.part(d.id, d.rarity)
			card.note = if worn then "BETTER COPY. ALREADY ON YOUR GUN"
				elseif d.old then "BETTER COPY. IT REPLACED YOUR OLD ONE"
				else `YOURS TO KEEP. THE {slot.name} SLOT OPENS AT LEVEL {slot.level}`
			Hud.card(card)
		end
	end)
end

-- The server would not let us join right now.
function on.refused(d: any)
	Menu.resetArcade()
	Menu.notice(d.text)
	Sfx.play("deny")
end

-- Something on the main screen that did not work.
function on.notice(d: any)
	Menu.notice(d.text)
	Sfx.play("deny")
end

function on.say(d: any)
	Hud.say(d.text, 1.4, hex("#ffc93c"))
end

function on.results(d: any)
	Menu.results = d
	Sfx.play(if d.win then "win" else "lose")
	Music.dip(2.2)
end

function on.bossPhase(d: any)
	Fx.ring({ x = d.x, z = d.z, r = 20, style = "enemy" })
	View.addShake(1.2)
	Sfx.play("boss_phase")
	Music.dip(0.9, 0.35)
	Game.bossPhase = d.phase
	pull = nil
	local boss = World.boss
	Hud.say(if boss then boss.def.rage[d.phase - 1] else "IT'S ANGRY!", 1.4, hex(if boss then boss.def.color else "#ff3d55"))
end

function on.pickup(pk: any)
	Game.pickups[pk.id] = pk
end

-- You just got a secondary, from the shop or the floor.
function on.weapon(d: any)
	local w = Game.Secondaries[d.id]
	Sfx.play("weapon")
	if d.old then
		later(0.4, nil, function()
			Sfx.play("weapon_drop")
		end)
	end
	showOff("icon_" .. d.id, hex("#ffc93c"), w.name, if d.old then `DROPPED {Game.Secondaries[d.old].name}` else nil, 1.6)
	local card = Tip.secondary(d.id)
	card.note = if Input.mode == "touch" then "TAP ITS ICON TO USE IT" else `USE IT WITH [{Input.label("secondary")}]`
	Hud.card(card)
end

function on.barrel(d: any)
	local b = Game.barrels[d.id]
	if b then
		popped = b
		Sfx.play("barrel_lit", nil, nil, b.x, b.z)
		b.litAt = b.litAt or Clock.now()
		Fx.run(0.18, function(_, t)
			if t > 0.8 then
				Game.barrels[d.id] = nil
			end
		end)
	end
end

function on.vent(d: any)
	Fx.vent(d, hex(Game.zone().color))
	for _, v in Game.phase.vents or {} do
		if v.x == d.x and v.z == d.z then
			v.at = Clock.foe()
		end
	end
	Sfx.play(if Game.zone().hazard == "frost" then "vent_frost" else "vent", nil, nil, d.x, d.z)
end

function on.unpickup(d: any)
	Game.pickups[d.id] = nil
end

function on.unwarn(d: any)
	Fx.unwarn(d.id)
end

function on.unbullet(d: any)
	local x, z = Bullets.removeEnemy(d.id, d.cut)
	if x then
		Sfx.play("deflect", nil, nil, x, z)
	end
end

function on.scrap(d: any)
	d.at = Clock.now()
	Game.scrap[d.id] = d
end

function on.unscrap(d: any)
	local pile = Game.scrap[d.id]
	if pile then
		Game.scrap[d.id] = nil
		local a = World.actor(d.key)
		Fx.collect(pile.x, pile.z, math.clamp(math.ceil(pile.amount), 2, 6), function()
			return a.x, a.z
		end)
		if d.key == me then
			Fx.float(`+{math.floor(pile.amount)}`, pile.x, pile.z, hex("#ffc93c"))
		end
		Sfx.play("scrap")
	end
end

function on.cast(d: any)
	if d.core == "Samurai" then
		if d.key ~= me then
			Melee.step(World.actor(d.key), d, World.enemies, Game.skins[d.key], false)
		end
		return
	end
	Fx.cast(d)
	Sfx.play(({ Fire = "boom", Frost = "ice", Storm = "overcharge", Blood = "heal" })[d.core] or "lockdown", if d.key == me then 1 else 0.6)
	World.actor(d.key).castAt = Clock.now()
end

function on.arc(d: any)
	Fx.arc(d.points, d.style)
	if d.style == "shock" then
		Sfx.play("zap", nil, nil, d.points[#d.points - 1], d.points[#d.points])
	end
end

-- Enemy bullets: one sound for each volley, by what is flying.
local SHOT: { [string]: string } = { needle = "needles", card = "card", chip = "card" }
function on.bullets(list: { any })
	Bullets.enemy(list)
	local boss = World.boss
	if boss and boss.def.ai == "duel" then -- his guns take turns
		boss.shotAt, boss.hand = Clock.foe(), -(boss.hand or 1)
	end
	local heard: { [string]: boolean } = {}
	for _, b in list do
		local sound = if b[7] > 1.5 then "saw" else SHOT[b[8]] or "enemy_shot"
		if not heard[sound] then
			heard[sound] = true
			Sfx.play(sound, nil, nil, b[2], b[3])
		end
	end
end

function on.warn(d: any)
	Fx.warn(d)
	Sfx.play("warn", nil, nil, d.x, d.z)
	-- Red ones land. The rest (blasts, vents, the worm, thrown lumps) make a sound of their own.
	if d.danger and d.id and (d.r >= 10 or d.r < 5.6) then
		if wet and wet.x2 == d.x and wet.z2 == d.z then
			return
		end
		for _, v in Game.phase.vents or {} do
			if v.x == d.x and v.z == d.z then
				return
			end
		end
		later(d.time, d.id, function()
			Sfx.play(if d.r >= 10 then "slam" else "thud", nil, nil, d.x, d.z)
		end)
	end
end

function on.line(d: any)
	Fx.line(d)
	if d.beam then
		-- The whine is 0.9 seconds long and ends as the beam fires.
		local x = d.x + d.dx * d.len / 2
		Sfx.play("beam_up", nil, 0.9 / d.time, x, d.z)
		later(d.time, d.id, function()
			Sfx.play("beam", nil, nil, x, d.z)
		end)
	end
end

function on.meteor(d: any)
	Fx.meteor(d)
	Sfx.play("rain", nil, nil, d.x, d.z)
end

function on.lob(d: any)
	Fx.lob(d)
	Sfx.play("lob", nil, nil, d.x1, d.z1)
end

function on.cone(d: any)
	Fx.cone(d)
	Sfx.play("blast", nil, nil, d.x, d.z)
end

function on.wall(d: any)
	Fx.wall(d)
	Sfx.play("wall_up", nil, nil, (d.x1 + d.x2) / 2, (d.z1 + d.z2) / 2)
end

function on.turret(d: any)
	Fx.turret(d)
	Sfx.play("turret_up", nil, nil, d.x, d.z)
end

function on.turretShot(d: any)
	Fx.turretShot(d)
	Sfx.play("turret_shot", nil, nil, d.x, d.z)
end

-- Electric Guitar: chords come one by one, each louder and higher.
function on.guitar(d: any)
	World.actor(d.key).guitarUntil = Clock.now() + d.time
	Sfx.play("weapon", 0.6, 1.4)
end

function on.chord(d: any)
	local mine = if d.key == me then 1 else 0.6
	World.actor(d.key).chordAt = Clock.now()
	Fx.chord(d)
	Sfx.play("taunt_Storm", (1.1 + d.n * 0.3) * mine, ({ 0.5, 0.59, 0.67, 0.75 })[d.n] or 0.75, d.x, d.z)
	Sfx.play("kill_big", (0.35 + d.n * 0.15) * mine, 1.3 - d.n * 0.12, d.x, d.z)
end

function on.timestop(d: any)
	World.stopTime(d.key, d.time)
	World.actor(d.key).throwAt = Clock.now()
	Sfx.play("blackout")
	Music.dip(d.time, 0.45)
end

function on.saw(d: any)
	local a = World.actor(d.key)
	a.throwAt = Clock.now()
	Fx.saw(d, function()
		return a.x, a.z
	end)
	Sfx.play("saw", 1.3, 0.8, d.x, d.z)
	later(d.time, nil, function()
		Sfx.play("saw", 1, 1.05, d.x + d.dx * d.reach, d.z + d.dz * d.reach)
	end)
	later(d.time * 2, nil, function()
		a.throwAt = Clock.now()
		Sfx.play("loaded", 1, 0.8, a.x, a.z)
	end)
end

function on.mine(d: any)
	local w = Game.Secondaries.Mines
	Fx.mine(d, w.arm, w.trigger, w.duration)
	Sfx.play("weapon_drop", 0.7, 1.3, d.x, d.z)
	later(w.arm, nil, function()
		Sfx.play("tick", 1.6, 1.4, d.x, d.z)
	end)
end

function on.unmine(d: any)
	Fx.unmine(d.id)
end

function on.ball(d: any)
	local best, from = math.huge, 0
	for _, a in World.actors do -- away from whoever swings it
		local far = (a.x - d.x) ^ 2 + (a.z - d.z) ^ 2
		if far < best then
			best, from = far, math.atan2(d.z - a.z, d.x - a.x)
		end
	end
	Fx.smack(d.x, d.z, from)
	Sfx.play("thud", 1.2, 1.25, d.x, d.z)
end

-- Whoever throws a secondary is seen throwing it.
for _, name in { "lob", "cone", "wall", "turret" } do
	on[name] = World.thrown(on[name])
end

net.OnClientEvent:Connect(function(name: string, data: any)
	local f = on[name]
	if f then
		f(data)
	end
end)
snap.OnClientEvent:Connect(function(b: buffer)
	if not Clock.paused and buffer.len(b) >= 4 then
		World.snapshot(b)
	end
end)

---------------------------------------------------------------- frame loop

-- Which song fits right now, how intense, and how muffled.
local function stepMusic(dt: number)
	local p = Game.phase
	local s = Game.state
	local song, heat, muffled = "menu", 0, if Clock.paused then 1 else 0
	if s and s.core and p.floor > 0 and p.phase ~= "results" and Menu.current() ~= "arcade" then
		local fighting = p.phase == "combat"
		if fighting and (p.kind == "boss" or p.kind == "start" and p.guest) then
			song, heat = "boss", if (Game.bossPhase or 1) >= 2 or p.floor == p.floors then 1 else 0
		else
			song = if p.kind == "shop" then "shop" else Game.zone().song
			heat = if fighting and (not p.training or next(World.enemies) ~= nil and p.x > 1) then 1 else 0
		end
		if s.down then
			muffled = 1
		elseif s.hp < s.maxHp * 0.25 and fighting then
			muffled = math.max(muffled, 0.45)
		end
	end
	Music.step(dt, song, heat, muffled, if p.nightmare and song ~= "menu" then 0.93 else 1)
	Sfx.step(dt, if Clock.paused then 1 elseif s and s.down and song ~= "menu" then 0.6 else 0)
end

local camera = workspace.CurrentCamera
local hitsAt = 0
-- Slow devices draw less decoration instead of dropping frames; it comes back when there is room again.
local LIMIT = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then 650 else 1500
local frameTime = 1 / 60
Draw.limit = LIMIT
local function stepLimit(dt: number)
	frameTime += (math.min(dt, 0.1) - frameTime) * 0.05
	if frameTime > 1 / 42 then
		Draw.limit = math.max(260, Draw.limit - 200 * dt)
	elseif frameTime < 1 / 54 then
		Draw.limit = math.min(LIMIT, Draw.limit + 60 * dt)
	end
end

RunService:BindToRenderStep("MoreRounds", Enum.RenderPriority.Camera.Value + 1, function(realDt: number)
	local dt = if Clock.paused then 0 else realDt
	-- The camera only sets which way "up" is for movement. It looks at nothing, so 3D costs nothing.
	camera = workspace.CurrentCamera or camera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(Vector3.new(0, -3000, 0), Vector3.new(0, -3000, -10))
	UserInputService.MouseIconEnabled = Input.mode ~= "keyboard"
	Draw.resize(worldLayer.gui, camera.ViewportSize)
	if not Sheet.ready then
		hudLayer:clear()
		drawLoading(realDt)
		hudLayer:finish()
		if root then
			Game.pos = root.Position
		end
		Input.step()
		Input.consume()
		return
	end
	drawLoading(realDt)
	stepLimit(realDt)

	if root then
		if pull and Clock.stopped() <= 0 and Clock.foe() < pull.till and Game.phase.phase == "combat" and Game.canAct() then
			local to = Vector3.new(pull.x - root.Position.X, 0, pull.z - root.Position.Z)
			if to.Magnitude > 3 then
				root.CFrame += to.Unit * pull.power * dt
			end
		end
		Game.pos = root.Position
	end
	local self = World.actor(me)
	if self.skates and root and humanoid and dt > 0 then
		if Game.canAct() and not Game.menuOpen then
			Skates.step(humanoid, root.Position, if Clock.now() < dashUntil then dashDir else nil, dt)
		else
			Skates.stop()
		end
		self.coasting = Skates.coasting
	end
	View.step(dt, Game.pos.X, Game.pos.Z)
	stepMusic(realDt)
	Input.step()
	World.stepEnemies()
	World.stepScrap(dt)
	if root and Game.canAct() then
		if not Game.menuOpen then
			updateAim()
		end
		updateGun(dt)
	end
	Bullets.step(dt)
	-- Hits go out together, 30 times a second at most: fast screens would otherwise run into the server's message limit.
	hitsAt += realDt
	if #Bullets.pending > 0 and hitsAt >= 1 / 31 then
		hitsAt = 0
		for from = 1, #Bullets.pending, 40 do
			send("hits", table.move(Bullets.pending, from, math.min(from + 39, #Bullets.pending), 1, {}))
		end
		Bullets.pending = {}
	end
	local max = Game.state and Game.state.stats.dashes or 1
	Hud.dashes = math.min(max, Hud.dashes + dt / (Game.state and Game.state.stats.recharge or T.DashRecharge))

	Draw.drawn = 0
	worldLayer:clear()
	hudLayer:clear()
	worldLayer:rect(-10, -10, Draw.width + 20, Draw.height + 20, hex("#0d0a12"), 0)
	local arcade = Menu.current() == "arcade"
	if not arcade and Game.state and Game.state.core and Game.phase.floor > 0 then
		World.drawRoom(worldLayer)
		World.drawStop(worldLayer)
		worldLayer.lift = if Clock.stopped() > 0 then World.LIFT else 0
		Lessons.world(worldLayer)
		World.drawPlayers(worldLayer, dt)
		worldLayer.lift = 0
		World.drawEnemies(worldLayer)
		if beamAt and Clock.now() >= beamAt then
			beamAt = nil
			for _, plr in Players:GetPlayers() do
				if Game.cores[plr] then
					local a = World.actor(plr)
					Fx.beam(a.x, a.z, Game.color(Game.cores[plr]))
				end
			end
		end
		Bullets.draw(worldLayer)
		Fx.draw(worldLayer)
		if Settings.fancy == 1 then
			worldLayer:sprite("vignette", Draw.width / 2, Draw.height / 2, 1640, { sx = Draw.width / 94, sy = Draw.height / 52, alpha = 0.75 })
		end
		hudLayer.zoom = 1
		if Game.playing() then
			Hud.draw(hudLayer)
		end
	end
	Menu.draw(hudLayer)
	-- Blocky wipe when a floor starts.
	local wipe = (Clock.now() - fadeAt) / 0.55
	if wipe < 1 and not arcade then
		hudLayer.zoom = 1
		local size = 30
		for i = 0, math.ceil(Draw.width / size) do
			for j = 0, math.ceil(Draw.height / size) do
				local k = math.clamp(2 - wipe * 3 + ((i + j) % 5) * 0.2, 0, 1)
				if k > 0 then
					hudLayer:rect(i * size + size * (1 - k) / 2, j * size + size * (1 - k) / 2, size * k + 1, size * k + 1, hex("#0d0a12"), 180)
				end
			end
		end
	end
	worldLayer:finish()
	hudLayer:finish()
	Input.consume()
end)

send("ready")
