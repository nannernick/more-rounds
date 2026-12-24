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
local World = require(script.Parent.World)
local Bullets = require(script.Parent.Bullets)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local Hud = require(script.Parent.Hud)
local Menu = require(script.Parent.Menu)

local net = ReplicatedStorage:WaitForChild("Net") :: RemoteEvent
local snap = ReplicatedStorage:WaitForChild("Snap") :: UnreliableRemoteEvent
local me = Players.LocalPlayer
local T = Game.Tuning
local hex = Draw.hex

local root: BasePart? = nil
local humanoid: Humanoid? = nil
local aimPoint = Vector2.zero -- in studs
local dashUntil, dashDir, lastDash = 0, Vector3.zero, -9
local fadeAt = -9 -- black wipe between floors

local function send(name: string, ...)
	net:FireServer(name, ...)
end
Menu.send = send
Gun.send = send

-- The 3D world is never seen: this covers it completely.
local worldLayer = Draw.layer("World", -10)
local hudLayer = Draw.layer("Hud", -5) -- below 0 so the touch thumbstick stays visible

if Sheet.failed then
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = hex("#0d0a12")
	label.TextColor3 = hex("#ffc93c")
	label.Font = Enum.Font.Arcade
	label.TextSize = 24
	label.TextWrapped = true
	label.ZIndex = 300
	label.Text = "The art could not load. The game owner needs to turn on Allow Mesh / Image APIs in the game settings."
	label.Parent = hudLayer.gui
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
	if not Game.canAct() or Game.menuOpen or not root or not humanoid then
		return
	end
	if name == "dash" then
		if Hud.dashes >= 1 and os.clock() - lastDash > T.DashTime + 0.05 and Game.left(Game.state.lock) <= 0 then
			local dir = humanoid.MoveDirection
			dashDir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.new(math.cos(Game.aim), 0, math.sin(Game.aim))
			lastDash = os.clock()
			dashUntil = lastDash + T.DashTime
			Hud.dashes -= 1
			World.actor(me).dashAt = lastDash
			send("dash", dashDir.X, dashDir.Z)
			Sfx.play("dash")
			for _ = 1, 3 do
				Fx.puff(Game.pos.X + math.random() - 0.5, Game.pos.Z + 2, nil, 0.8)
			end
		end
	elseif name == "ability" then
		send("ability")
	elseif name == "secondary" then
		send("secondary", aimPoint.X, aimPoint.Y)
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

RunService.PreSimulation:Connect(function()
	if root and os.clock() < dashUntil then
		root.AssemblyLinearVelocity = Vector3.new(dashDir.X * T.DashSpeed, root.AssemblyLinearVelocity.Y, dashDir.Z * T.DashSpeed)
	end
end)

---------------------------------------------------------------- aiming and firing

local function updateAim()
	local px, pz = Game.pos.X, Game.pos.Z
	local stick = Input.stick
	if Input.mode == "keyboard" then
		local x, z = View.world(Input.pointer.X, Input.pointer.Y)
		aimPoint = Vector2.new(x, z)
	elseif stick then
		local dir = stick.Unit
		aimPoint = Vector2.new(px, pz) + dir * 28
		-- Light aim assist for sticks: snap to an enemy that is nearly in line.
		local best, bestDot = nil, math.cos(math.rad(9))
		for _, e in World.enemies do
			local to = Vector2.new(e.x - px, e.z - pz)
			if to.Magnitude > 1 and to.Magnitude < 60 and to.Unit:Dot(dir) > bestDot then
				best, bestDot = e, to.Unit:Dot(dir)
			end
		end
		if best then
			aimPoint = Vector2.new(best.x, best.z)
		end
	else
		aimPoint = Vector2.new(px + math.cos(Game.aim) * 20, pz + math.sin(Game.aim) * 20)
	end
	local dx, dz = aimPoint.X - px, aimPoint.Y - pz
	if dx * dx + dz * dz > 0.25 then
		Game.aim = math.atan2(dz, dx)
	end
end

local function updateGun(dt: number)
	local s = Game.state
	local wasPowered = Gun.power
	if not Gun.step(dt, Input.firing) then
		return
	end
	local px, pz, a = Game.pos.X, Game.pos.Z, Game.aim
	-- Start at the muzzle, but never inside a wall.
	local x, z = px + math.cos(a) * 2.5, pz + math.sin(a) * 2.5
	if Game.Geo.cast(px, pz, x, z, Game.boxes, 0, T.Half) then
		x, z = px, pz
	end
	send("fire", Gun.shotId, a, x, z)
	Bullets.fire({
		id = Gun.shotId, core = s.core, aim = a, x = x, z = z, pellets = s.stats.pellets, spread = s.stats.spread,
		jitter = s.stats.jitter, range = s.stats.range, speed = s.stats.speed, pierce = s.stats.pierce, power = wasPowered,
	}, true)
	World.actor(me).shotAt = os.clock()
	Fx.casing(px, pz, if math.cos(a) >= 0 then 1 else -1)
	Sfx.play(s.core)
	View.addShake(if s.stats.interval < 0.2 then 0.12 else 0.42)
	if View.shake > 0.55 and s.stats.interval < 0.2 then
		View.shake = 0.55
	end
end

---------------------------------------------------------------- server events

local on: { [string]: (any) -> () } = {}

function on.phase(info: any)
	local old = Game.phase
	local newRoom = info.floor ~= old.floor or info.x ~= old.x or info.y ~= old.y or info.phase == "lobby"
	Game.setPhase(info)
	if newRoom then
		World.clearEnemies()
		Bullets.clear()
		Fx.clear()
		table.clear(Game.pickups)
		Game.shopOpen = false
		if info.floor ~= old.floor then
			fadeAt = os.clock()
			if info.floor > 0 then
				Hud.say(`FLOOR {info.floor}`, 1.8, hex("#ffc93c"))
			end
		else
			-- Slide in from the side you walked toward.
			View.slideX, View.slideY = (info.x - old.x) * 150, (info.y - old.y) * 110
			Sfx.play("door")
		end
	end
	if info.phase == "combat" and info.kind == "boss" then
		Hud.say(Game.Enemies[info.boss].name, 2, hex("#ff3d55"))
	elseif info.phase == "lobby" then
		Menu.results = nil
		table.clear(Game.cores)
		table.clear(Game.downed)
		Menu.resetArcade()
	end
end

function on.sync(d: any)
	on.phase(d.phase)
	for _, e in d.enemies do
		World.add(e)
	end
	for _, pk in d.pickups do
		Game.pickups[pk.id] = pk
	end
	for _, c in d.cores do
		Game.cores[c.key] = c.core
	end
end

function on.core(d: any)
	Game.cores[d.key] = d.core
	Game.downed[d.key] = nil
end

function on.state(s: any)
	local before = Game.state
	Game.state, Game.stateAt = s, os.clock()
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
	a.drone = false
	for _, it in s.items do
		a.drone = a.drone or it.id == "Drone"
	end
end

function on.ammo(d: any)
	Gun.correct(d)
end

function on.spawn(e: any)
	World.add(e)
end

function on.die(d: any)
	World.remove(d.id, d.x, d.z)
	Sfx.play("kill")
end

function on.warp(d: any)
	local e = World.enemies[d.id]
	if e then
		e.samples = {}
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
				if mine then
					Sfx.play("hit")
				end
			end
		end
	end
end

function on.shot(d: any)
	if d.key ~= me then
		local a = World.actor(d.key)
		a.aim, a.shotAt = d.aim, os.clock()
		Bullets.fire(d, false)
	end
end

function on.dash(d: any)
	if d.key ~= me then
		World.actor(d.key).dashAt = os.clock()
	end
end

function on.buff(d: any)
	local a = World.actor(d.key)
	a.buff, a.buffAt, a.buffUntil = d.kind, os.clock(), os.clock() + d.time
	if d.kind == "lockdown" then
		View.addShake(0.8)
		for _ = 1, 6 do
			Fx.puff(a.x + math.random(-3, 3), a.z + 2, nil, 1)
		end
	end
	if d.key == me then
		Hud.say(string.upper(d.kind), 0.9, Game.color(Game.state.core))
	end
end

function on.buffend(d: any)
	World.actor(d.key).buffUntil = 0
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
		l:sprite("ghost", sx, sy - math.sin(t * math.pi) * 26, 594, { frame = math.floor(t * 8) % 2 + 1, alpha = 0.85, flip = tx < x })
	end)
end

function on.ring(d: any)
	Fx.ring(d)
	Sfx.play("boom")
	View.addShake(0.35)
end

function on.hurt(d: any)
	local a = World.actor(d.key)
	a.hurtAt = os.clock()
	Fx.burst(a.x, a.z, hex("#ff3d55"), 6, 14)
	if d.key == me then
		Hud.hurtAt = os.clock()
		View.addShake(0.8)
		Sfx.play("hurt")
		Fx.float(`-{d.amount}`, a.x, a.z, hex("#ff5a6e"))
	end
end

function on.down(d: any)
	Game.downed[d.key] = true
end

function on.up(d: any)
	Game.downed[d.key] = nil
end

function on.clear(d: any)
	Bullets.clear(true)
	Hud.say(if d.boss then "BOSS DOWN!" else "CLEAR", if d.boss then 2 else 0.9, hex("#4fd06b"))
	Sfx.play("clear")
end

function on.exit(d: any)
	Game.exitUntil = if d.wait then os.clock() + d.wait else nil
end

function on.got(d: any)
	Sfx.play("item")
	Fx.float(Game.Items[d.id].name, Game.pos.X, Game.pos.Z, hex("#ffc93c"))
	Fx.burst(Game.pos.X, Game.pos.Z, hex("#ffc93c"), 12, 14)
end

function on.say(d: any)
	Hud.say(d.text, 1.4, hex("#ffc93c"))
end

function on.results(d: any)
	Menu.results = d
end

function on.bossPhase(d: any)
	Fx.ring({ x = d.x, z = d.z, r = 20, style = "enemy" })
	View.addShake(1.2)
	Hud.say(if d.phase == 3 then "MELTDOWN!" else "IT'S ANGRY!", 1.4, hex("#ff3d55"))
end

function on.pickup(pk: any)
	Game.pickups[pk.id] = pk
end

function on.unpickup(d: any)
	Game.pickups[d.id] = nil
end

function on.unwarn(d: any)
	Fx.unwarn(d.id)
end

function on.unbullet(d: any)
	Bullets.removeEnemy(d.id)
end

function on.arc(d: any)
	Fx.arc(d.points, d.style)
end

on.bullets = Bullets.enemy
on.warn = Fx.warn
on.line = Fx.line
on.lob = Fx.lob
on.cone = Fx.cone
on.wall = Fx.wall
on.meteor = Fx.meteor
on.turret = Fx.turret
on.turretShot = Fx.turretShot

net.OnClientEvent:Connect(function(name: string, data: any)
	local f = on[name]
	if f then
		f(data)
	end
end)
snap.OnClientEvent:Connect(World.snapshot)

---------------------------------------------------------------- frame loop

local camera = workspace.CurrentCamera
RunService:BindToRenderStep("MoreRounds", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	-- The camera only sets which way "up" is for movement. It looks at nothing, so 3D costs nothing.
	camera = workspace.CurrentCamera or camera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(Vector3.new(0, -3000, 0), Vector3.new(0, -3000, -10))
	UserInputService.MouseIconEnabled = Input.mode ~= "keyboard"
	Draw.resize(camera.ViewportSize)

	if root then
		Game.pos = root.Position
	end
	View.step(dt, Game.pos.X, Game.pos.Z)
	Input.step()
	World.stepEnemies()
	if root and Game.canAct() then
		if not Game.menuOpen then
			updateAim()
		end
		updateGun(dt)
	end
	Bullets.step(dt)
	if #Bullets.pending > 0 then
		send("hits", Bullets.pending)
		Bullets.pending = {}
	end
	local max = Game.state and Game.state.stats.dashes or 1
	Hud.dashes = math.min(max, Hud.dashes + dt / T.DashRecharge)

	worldLayer:clear()
	hudLayer:clear()
	worldLayer:rect(-10, -10, Draw.width + 20, Draw.height + 20, hex("#0d0a12"), 0)
	local arcade = Menu.current() == "arcade"
	if not arcade and Game.state and Game.state.core and Game.phase.floor > 0 then
		World.drawRoom(worldLayer)
		World.drawPlayers(worldLayer, dt)
		World.drawEnemies(worldLayer)
		Bullets.draw(worldLayer)
		Fx.draw(worldLayer)
		hudLayer.zoom = 1
		if Game.playing() then
			Hud.draw(hudLayer)
		end
	end
	Menu.draw(hudLayer)
	-- Blocky wipe when a floor starts.
	local wipe = (os.clock() - fadeAt) / 0.55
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
