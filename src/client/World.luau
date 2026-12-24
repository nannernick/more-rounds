-- Draws the room, players and enemies. Enemies are shown slightly in the past, smoothed between snapshots.
local Players = game:GetService("Players")
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local hex = Draw.hex

local World = { enemies = {} :: { [number]: any }, boss = nil :: any, actors = {} :: { [any]: any } }
local WHITE = Color3.new(1, 1, 1)

-- Things standing lower on the screen draw in front.
local function depth(z: number): number
	return 20 + math.floor(z * 2 + 60)
end

---------------------------------------------------------------- room

local PI_KINDS: { [string]: string } = { start = "combat", combat = "combat", boss = "boss", item = "item", shop = "shop" }

function World.theme(): number
	return math.max(0, Game.phase.floor - 1) % 3 + 1
end

function World.drawRoom(l: any)
	local info = Game.phase
	local t = World.theme()
	local cx, cy = View.x, View.y
	local seed = math.abs(info.x * 7 + info.y * 13 + info.floor * 5)
	for ix = 0, 5 do
		for iy = 0, 3 do
			l:sprite("floor" .. t, cx - 160 + ix * 64, if iy == 3 then cy + 80 else cy - 80 + iy * 64, if iy == 3 then 1 else 2, { frame = (seed + ix * 3 + iy * 5 + ix * iy) % 4 + 1 })
		end
	end
	for i = 0, 11 do
		local pick = (seed + i * 5) % 7
		l:sprite("wall" .. t, cx - 176 + i * 32, cy - 132, 3, { frame = if pick == 1 then 2 elseif pick == 4 then 3 else 1 })
	end
	-- The front wall covers the bottom of the last floor row.
	for i = -13, 12 do
		l:sprite("edge" .. t, cx + 8 + i * 16, cy + 120, 4)
	end
	for i = -10, 7 do
		for _, side in { -1, 1 } do
			l:sprite("edge" .. t, cx + side * 200, cy + i * 16, 4)
		end
	end
	-- Soft shadow under the back wall.
	l:rect(cx - 192, cy - 112, 384, 5, Color3.new(0, 0, 0), 4, 0.3)
	local open = info.phase == "clear"
	for dir, kind in info.doors do
		local k = PI_KINDS[kind]
		local frame = if open then 2 else 1
		if dir == "N" then
			l:sprite("door_" .. k, cx, cy - 132, 5, { frame = frame })
		elseif dir == "S" then
			l:sprite("gate_" .. k, cx, cy + 120, 5, { frame = frame, rot = 180 })
		else
			l:sprite("gate_" .. k, cx + (if dir == "E" then 200 else -200), cy, 5, { frame = frame, rot = if dir == "E" then 90 else -90 })
		end
		if open then
			local bob = math.sin(os.clock() * 6) * 2
			local color = hex(if kind == "boss" then "#ff3d55" elseif kind == "item" then "#ffc93c" elseif kind == "shop" then "#4fd06b" else "#ffffff")
			local ax, ay, rot = 0, 0, 0
			if dir == "N" then ax, ay, rot = 0, -104 - bob, 180 elseif dir == "S" then ax, ay, rot = 0, 104 + bob, 0 elseif dir == "E" then ax, ay, rot = 184 + bob, 0, -90 else ax, ay, rot = -184 - bob, 0, 90 end
			l:sprite("arrow", cx + ax, cy + ay, 6, { rot = rot, tint = color })
		end
	end
	for _, b in Game.boxes do
		local x0, z0 = b[1] - b[3] / 2, b[2] - b[4] / 2
		l:rect(cx + x0 * 4 - 2, cy + (z0 + b[4]) * 4, b[3] * 4 + 4, 4, Color3.new(0, 0, 0), 6, 0.3)
		for ix = 0, b[3] / 4 - 1 do
			for iz = 0, b[4] / 4 - 1 do
				-- Blocks stand 8 pixels tall.
				l:sprite("cover" .. t, cx + (x0 + ix * 4) * 4 + 8, cy + (z0 + iz * 4) * 4 + 4, depth(z0 + iz * 4 + 3.5), { frame = (ix + iz + seed) % 2 + 1 })
			end
		end
	end
	local clock = os.clock()
	if info.kind == "item" then
		local looted = Game.state and Game.state.looted
		if not looted then
			l:sprite("disc", cx, cy + 4, 6, { sx = 0.9, sy = 0.5, tint = hex("#ffc93c"), alpha = 0.16 + 0.08 * math.sin(clock * 3) })
		end
		l:sprite("shadow", cx, cy + 14, 10, { sx = 1.3, alpha = 0.4 })
		l:sprite("chest", cx, cy, depth(1), { frame = if looted then 2 else 1 })
	elseif info.kind == "shop" then
		l:sprite("shadow", cx, cy - 8, 10, { sx = 1.8, alpha = 0.4 })
		l:sprite("keeper", cx, cy - 32 + (if clock % 1 < 0.5 then 0 else 1), depth(-3), { frame = if clock % 3 < 0.2 then 2 else 1 })
	elseif info.kind == "boss" and info.exit then
		local e = Game.Tuning.Exit
		l:sprite("hatch", cx + e.x * 4, cy + e.z * 4, 7, { frame = clock * 3 % 2 + 1 })
	end
	for _, pk in Game.pickups do
		local x, y = View.screen(pk.x, pk.z)
		l:sprite("shadow", x, y + 8, 10, { scale = 0.8, alpha = 0.4 })
		l:sprite("icon_" .. pk.kind, x, y - 4 + math.sin(clock * 3 + pk.id) * 2, depth(pk.z), { scale = 1 })
	end
end

---------------------------------------------------------------- players

local function actor(plr: any): any
	local a = World.actors[plr]
	if not a then
		a = { x = 0, z = 0, aim = 0, facing = 1, dashAt = -9, shotAt = -9, hurtAt = -9, trail = {}, puffAt = 0, moving = false, stepAt = 0 }
		World.actors[plr] = a
	end
	return a
end
World.actor = actor

-- out: how far the gun sits from the body, size: sprite height, reach: muzzle distance past the gun
local GUN: any = {
	Fire = { feet = 10, hand = 3, out = 9, kick = 4, size = 32, reach = 18 }, Storm = { feet = 10, hand = 3, out = 10, kick = 2, size = 32, reach = 21 },
	Frost = { feet = 10, hand = 2, out = 9, kick = 5, size = 36, reach = 22 }, Steel = { feet = 10, hand = 0, out = 11, kick = 2, size = 36, reach = 17 },
}

function World.drawPlayers(l: any, dt: number)
	local now = os.clock()
	for _, plr in Players:GetPlayers() do
		local core = Game.cores[plr]
		local character = plr.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not core or not root then
			continue
		end
		local a = actor(plr)
		local mine = plr == Players.LocalPlayer
		local nx, nz = root.Position.X, root.Position.Z
		local speed = math.sqrt((nx - a.x) ^ 2 + (nz - a.z) ^ 2) / math.max(dt, 1e-3)
		a.speed = (a.speed or 0) * 0.7 + speed * 0.3
		a.x, a.z = nx, nz
		if mine then
			a.aim = Game.aim
		end
		a.facing = if math.cos(a.aim) >= 0 then 1 else -1
		local x, y = View.screen(nx, nz)
		local g = GUN[core]
		local size = g.size
		local cy = y + g.feet - size / 2
		local z = depth(nz)
		local down = Game.downed[plr]
		local dashing = now - a.dashAt < Game.Tuning.DashTime
		if dashing then
			table.insert(a.trail, { x = nx, z = nz, at = now, facing = a.facing })
		end
		for i = #a.trail, 1, -1 do
			local tr = a.trail[i]
			local t = (now - tr.at) / 0.25
			if t >= 1 then
				table.remove(a.trail, i)
			elseif i % 2 == 0 then
				local tx, ty = View.screen(tr.x, tr.z)
				l:sprite(core .. "_run", tx, ty + g.feet - size / 2, z - 1, { frame = 2, flip = tr.facing < 0, white = true, tint = Game.color(core), alpha = 0.55 * (1 - t) })
			end
		end
		l:sprite("shadow", x, y + g.feet - 1, 10, { sx = if core == "Steel" then 1 else 0.8, alpha = 0.4 })
		if down then
			l:sprite(core .. "_down", x, cy, z)
			if math.floor(now * 3) % 2 == 0 then
				l:text("HELP!", x, cy - size / 2 - 4, 720, hex("#ff5a6e"), { align = "c" })
			end
			continue
		end
		local moving = a.speed > 3 and not dashing
		local name = if moving or dashing then core .. "_run" else core .. "_idle"
		-- Run backwards when moving away from where you aim.
		local back = (nx - (a.lastX or nx)) * a.facing < -0.01
		a.lastX = nx
		local frame = if dashing then 1 elseif moving then (if back then 5 - math.floor(now * 12) % 6 else math.floor(now * 12) % 6) + 1 else math.floor(now * 5) % 4 + 1
		if moving and now - a.puffAt > 0.24 then
			a.puffAt = now
			Fx.puff(nx - a.facing * 0.5, nz + 2.3, nil, 0.45)
		end
		local hurt = now - a.hurtAt < 0.1
		local blink = now - a.hurtAt < Game.Tuning.HitInvuln and math.floor(now * 20) % 2 == 0
		local kick = math.max(0, 1 - (now - a.shotAt) / 0.09) * g.kick
		-- Lockdown: Tetanus folds into a gun emplacement and the minigun moves on top.
		local turret = core == "Steel" and a.buff == "lockdown" and now < (a.buffUntil or 0)
		if turret then
			local age, left = now - a.buffAt, a.buffUntil - now
			name = "Steel_turret"
			frame = if age < 0.08 or left < 0.08 then 4 elseif age < 0.16 or left < 0.16 then 3 else math.floor(now * 6) % 2 + 1
		end
		local gx, gy = x + math.cos(a.aim) * (g.out - kick), y + g.hand + math.sin(a.aim) * (g.out - kick) * 0.8 - (if turret then 9 else 0)
		-- Aiming up tucks the gun behind the body.
		local gunZ = if math.sin(a.aim) < -0.35 and not turret then z - 1 else z + 1
		if not blink then
			l:sprite(name, x, cy, z, { frame = frame, flip = a.facing < 0 })
			local spin = if core ~= "Steel" then math.floor(now * 9) % 4 + 1 elseif now - a.shotAt < 0.25 then math.floor(now * 24) % 3 + 1 else 1
			-- Mirror instead of turning upside down: flipping horizontally plus 180 degrees keeps the grip below.
			l:sprite("gun_" .. core, gx, gy, gunZ, { frame = spin, scale = if turret then 1.25 else 1, flip = a.facing < 0, rot = math.deg(a.aim) + (if a.facing < 0 then 180 else 0) })
		end
		if hurt then
			l:sprite(name, x, cy, z + 2, { frame = frame, flip = a.facing < 0, white = true })
		end
		if a.buff and now < a.buffUntil and not turret then
			l:sprite("ring", x, y + 4, 9, { sx = 0.6 + 0.05 * math.sin(now * 20), sy = 0.35, tint = Game.color(core), alpha = 0.9 })
			if math.random() < 0.3 then
				Fx.bit(nx, nz, Game.color(core), 6, 2, 16)
			end
		end
		if now - a.shotAt < 0.05 then
			local reach = g.out + g.reach
			l:sprite("muzzle", x + math.cos(a.aim) * reach, gy + math.sin(a.aim) * (reach - g.out), 596, { frame = (now - a.shotAt) / 0.017 + 1, tint = Game.color(core):Lerp(WHITE, 0.4) })
		end
		if a.drone then
			local da = now * 2
			local dx, dy = x + math.cos(da) * 20, y - 22 + math.sin(da) * 6
			l:sprite("drone", dx, dy, 593, { frame = math.floor(now * 16) % 2 + 1 })
		end
		if mine and Game.state and Game.state.unique == "Tesla" and math.random() < 0.15 then
			Fx.bit(nx, nz, hex("#e2c8ff"), 12, 2)
		end
		if #Players:GetPlayers() > 1 and not mine then
			l:text(plr.DisplayName, x, cy - size / 2 - 8, 710, Game.color(core), { align = "c", alpha = 0.8 })
		end
	end
end

---------------------------------------------------------------- enemies

function World.add(info: any)
	local def = Game.Enemies[info.kind]
	local e: any = {
		id = info.id, kind = info.kind, def = def, elite = info.elite, radius = def.radius * (if info.elite then Game.Enemies.Elite.scale else 1),
		x = info.x, z = info.z, face = 0, facing = 1, hp = 1, flags = 0, samples = {}, flashUntil = 0, born = os.clock(), seed = math.random() * 10, moved = 0,
	}
	World.enemies[info.id] = e
	if def.boss then
		World.boss = e
	end
	Fx.puff(info.x, info.z, hex(def.color), if def.boss then 4 else 1.6)
end

function World.remove(id: number, x: number?, z: number?)
	local e = World.enemies[id]
	if not e then
		return
	end
	World.enemies[id] = nil
	if World.boss == e then
		World.boss = nil
	end
	if x and z then
		local boss = e.def.boss
		Fx.ring({ x = x, z = z, r = if boss then 14 else e.radius * 1.9, style = "boom" })
		Fx.burst(x, z, hex(e.def.color), if boss then 60 else 7, if boss then 40 else 16)
		Fx.burst(x, z, hex("#8a92a5"), if boss then 40 else 4, if boss then 30 else 14)
		View.addShake(if boss then 1.6 elseif e.elite then 0.4 else 0.14)
	end
end

function World.clearEnemies()
	table.clear(World.enemies)
	World.boss = nil
end

-- Matches the layout written in server/Main.server.luau.
function World.snapshot(b: buffer)
	local now = os.clock()
	for at = 0, buffer.len(b) - 10, 10 do
		local e = World.enemies[buffer.readu16(b, at)]
		if e then
			table.insert(e.samples, { t = now, x = buffer.readi16(b, at + 2) / 100, z = buffer.readi16(b, at + 4) / 100 })
			if #e.samples > 5 then
				table.remove(e.samples, 1)
			end
			e.face = buffer.readu8(b, at + 6) / 255 * math.pi * 2
			e.hp = buffer.readu8(b, at + 7) / 255
			e.flags = buffer.readu8(b, at + 8)
		end
	end
end

function World.flash(e: any)
	-- Fast guns would otherwise keep big targets solid white.
	if os.clock() > e.flashUntil + (if e.def.boss then 0.16 else 0.05) then
		e.flashUntil = os.clock() + 0.05
	end
end

-- Where each enemy's feet sit below its center, in pixels.
local FEET: { [string]: number } = { Chaser = 8, Shooter = 10, Charger = 11, Exploder = 10, Warden = 24, Grinder = 24, Motherboard = 26 }

function World.stepEnemies()
	local at = os.clock() - Game.Tuning.ViewDelay
	for _, e in World.enemies do
		local s = e.samples
		if #s > 0 then
			local a, b = s[1], s[1]
			for i = 1, #s do
				if s[i].t <= at then
					a, b = s[i], s[i + 1] or s[i]
				end
			end
			local t = if b.t > a.t then math.clamp((at - a.t) / (b.t - a.t), 0, 1) else 0
			-- Teleports should not smear across the room.
			if math.abs(b.x - a.x) + math.abs(b.z - a.z) > 12 then
				t = 1
			end
			local x, z = a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
			e.moved += math.abs(x - e.x) + math.abs(z - e.z)
			e.x, e.z = x, z
		end
	end
end

function World.drawEnemies(l: any)
	local now = os.clock()
	for _, e in World.enemies do
		local x, y = View.screen(e.x, e.z)
		local flags = e.flags
		local burning, frozen, chilled, wind, shield, charging = flags % 2 >= 1, flags // 2 % 2 == 1, flags // 4 % 2 == 1, flags // 8 % 2 == 1, flags // 16 % 2 == 1, flags // 32 % 2 == 1
		if not frozen and math.abs(math.cos(e.face)) > 0.12 then
			e.facing = if math.cos(e.face) >= 0 then 1 else -1
		end
		local scale = if e.elite then 1.5 else 1
		local boss = e.def.boss
		local name = e.kind .. (if wind or charging then "_wind" else "_move")
		local art = if boss then 80 elseif e.kind == "Charger" then 34 elseif e.kind == "Chaser" then 28 else 30
		local frame = if frozen then 1 elseif wind or charging then math.floor(now * 14) % 2 + 1 elseif boss then math.floor(now * 7) % 4 + 1 else math.floor(e.moved * 1.1 + now * 2 + e.seed) % 4 + 1
		local float = if e.kind == "Motherboard" then math.sin(now * 2) * 3 - 5 else 0
		local cy = y + FEET[e.kind] * scale - art * scale / 2 + float
		local cx = x + (if wind and not frozen then math.floor(math.sin(now * 60) + 0.5) else 0)
		local z = depth(e.z)
		-- Pop up out of the floor on spawn.
		local grow = math.min(1, (now - e.born) / 0.14)
		local flip = e.facing < 0 and e.kind ~= "Motherboard"
		l:sprite("shadow", x, y + FEET[e.kind] * scale, 10, { scale = e.radius / 1.9 * (if boss then 1 else 0.95), alpha = 0.4 })
		local o = { frame = frame, flip = flip, sx = scale, sy = scale * grow }
		if e.elite then
			-- Gold outline: the silhouette drawn one pixel out on each side.
			for _, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
				l:sprite(name, cx + d[1], cy + d[2], z - 1, { frame = frame, flip = flip, sx = scale, sy = scale * grow, white = true, tint = hex("#ffc93c") })
			end
		end
		l:sprite(name, cx, cy, z, o)
		if now < e.flashUntil then
			l:sprite(name, cx, cy, z + 1, { frame = frame, flip = flip, sx = scale, sy = scale * grow, white = true, alpha = if boss then 0.6 else 1 })
		elseif frozen or chilled or shield then
			l:sprite(name, cx, cy, z + 1, { frame = frame, flip = flip, sx = scale, sy = scale * grow, white = true, tint = hex(if shield then "#ffffff" else "#7fdcff"), alpha = if frozen then 0.65 elseif shield then 0.5 else 0.3 })
		end
		if burning then
			local n = if boss then 3 else 1
			for i = 1, n do
				l:sprite("flame", cx + (i - (n + 1) / 2) * 18, cy + 2 - (i % 2) * 8, z + 2, { frame = math.floor(now * 10 + i + e.seed) % 2 + 1 })
			end
		end
		if e.elite or (not boss and e.hp < 1) then
			local w = if e.elite then 24 else 14
			local top = math.floor(cy - art * scale / 2 - 3)
			l:rect(math.floor(x - w / 2) - 1, top - 1, w + 2, 4, hex("#0d0a12"), 560)
			l:rect(math.floor(x - w / 2), top, math.max(1, math.floor(w * e.hp)), 2, hex(if e.elite then "#ffc93c" else "#ff5a6e"), 561)
		end
	end
end

return World
