-- Draws the room, players and enemies. Enemies are shown slightly in the past, smoothed between snapshots.
local Players = game:GetService("Players")
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local Gun = require(script.Parent.Gun)
local GunArt = require(script.Parent.GunArt)
local Art = require(script.Parent.Art)
local Sfx = require(script.Parent.Sfx)
local hex = Draw.hex

local World = { enemies = {} :: { [number]: any }, boss = nil :: any, actors = {} :: { [any]: any } }
local WHITE = Color3.new(1, 1, 1)

-- Things standing lower on the screen draw in front.
local function depth(z: number): number
	return 20 + math.floor(z * 2 + 60) * 5
end

---------------------------------------------------------------- room

local PI_KINDS: { [string]: string } = { start = "combat", combat = "combat", boss = "boss", item = "item", shop = "shop" }

function World.theme(): number
	return Game.zone().art
end

function World.drawRoom(l: any)
	local info = Game.phase
	local t = World.theme()
	local cx, cy = View.x, View.y
	local zone = Game.zone()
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
			local bob = math.sin(Clock.now() * 6) * 2
			local color = hex(if info.doorMods and info.doorMods[dir] then Game.Rooms.Mods[info.doorMods[dir]].color elseif kind == "boss" then "#ff3d55" elseif kind == "item" then "#ffc93c" elseif kind == "shop" then "#4fd06b" else "#ffffff")
			local ax, ay, rot = 0, 0, 0
			if dir == "N" then ax, ay, rot = 0, -104 - bob, 180 elseif dir == "S" then ax, ay, rot = 0, 104 + bob, 0 elseif dir == "E" then ax, ay, rot = 184 + bob, 0, -90 else ax, ay, rot = -184 - bob, 0, 90 end
			l:sprite("arrow", cx + ax, cy + ay, 6, { rot = rot, tint = color })
		end
	end
	for _, b in Game.boxes do
		local x0, z0 = b[1] - b[3] / 2, b[2] - b[4] / 2
		local px, py, pw, ph = cx + x0 * 4, cy + z0 * 4, b[3] * 4, b[4] * 4
		if b[5] == "pit" then
			-- A hole in the floor: lit far edge, something glowing at the bottom.
			local glow = hex(zone.color)
			l:rect(px, py, pw, ph, hex("#06040c"), 3)
			l:rect(px, py, pw, 7, glow:Lerp(hex("#0d0a12"), 0.72), 4)
			l:rect(px, py + 7, pw, 4, glow:Lerp(hex("#0d0a12"), 0.86), 4)
			l:rect(px, py, pw, 1, glow:Lerp(hex("#0d0a12"), 0.3), 5)
			l:rect(px, py + ph - 2, pw, 2, hex("#17121f"), 5)
			l:rect(px, py, 2, ph, hex("#17121f"), 5)
			l:rect(px + pw - 2, py, 2, ph, hex("#17121f"), 5)
			if Settings.fancy == 1 then
				for i = 1, math.floor(pw * ph / 700) + 2 do
					local k = (Clock.now() * (0.12 + i % 3 * 0.05) + i * 0.37) % 1
					l:rect(px + 5 + (i * 41) % (pw - 10), py + ph - 5 - k * (ph - 12), 1 + i % 2, 1 + i % 2, glow, 5, 0.7 * math.sin(k * math.pi))
				end
			end
			continue
		elseif b[5] == "wall" then
			-- Part of the building.
			l:rect(px - 2, py + ph, pw + 4, 5, Color3.new(0, 0, 0), 6, 0.35)
			l:rect(px, py, pw, ph, hex("#0a0712"), 7)
			for ix = 0, b[3] / 4 - 1 do
				for iz = 0, b[4] / 4 - 1 do
					if ix == 0 or iz == 0 or ix == b[3] / 4 - 1 or iz == b[4] / 4 - 1 then
						l:sprite("edge" .. t, px + ix * 16 + 8, py + iz * 16 + 8, 8)
					end
				end
			end
			continue
		end
		l:rect(cx + x0 * 4 - 2, cy + (z0 + b[4]) * 4, b[3] * 4 + 4, 4, Color3.new(0, 0, 0), 6, 0.3)
		for ix = 0, b[3] / 4 - 1 do
			for iz = 0, b[4] / 4 - 1 do
				-- Blocks stand 8 pixels tall.
				l:sprite("cover" .. t, cx + (x0 + ix * 4) * 4 + 8, cy + (z0 + iz * 4) * 4 + 4, depth(z0 + iz * 4 + 3.5), { frame = (ix + iz + seed) % 2 + 1 })
			end
		end
	end
	local clock = Clock.now()
	for _, v in info.vents or {} do
		local x, y = View.screen(v.x, v.z)
		local hot = clock - (v.at or -9)
		if zone.hazard == "sand" then
			-- Quicksand: rings sinking towards the middle.
			local r = Game.Rooms.Vents.radius * 8 / 64
			l:sprite("disc", x, y, 5, { scale = r * 1.06, tint = hex("#5a3f24"), alpha = 1 })
			for i = 0, 3 do
				local k = 1 - (clock * 0.35 + i / 4) % 1
				l:sprite("disc", x, y + (1 - k) * 2, 9 - math.floor(k * 4), { scale = r * k, tint = hex(if i % 2 == 0 then "#c99a5c" else "#9a7040"), alpha = 1 })
			end
			l:sprite("disc", x, y + 2, 10, { scale = r * 0.16, tint = hex("#3a2616"), alpha = 1 })
			continue
		elseif zone.hazard == "slime" then
			local r = Game.Rooms.Vents.radius * 8 / 64
			l:sprite("disc", x, y + 1, 5, { scale = r * 1.04, tint = hex("#24380f"), alpha = 1 })
			l:sprite("disc", x, y, 6, { scale = r, tint = hex("#5c9422"), alpha = 1 })
			l:sprite("disc", x - 4, y - 4, 7, { scale = r * 0.55, tint = hex("#83c234"), alpha = 1 })
			for i = 1, 3 do
				local k = (clock * 0.6 + i * 0.33 + v.x) % 1
				l:sprite("disc", x + math.sin(i * 2.4 + v.x) * 11, y + math.cos(i * 2.4 + v.z) * 11, 8, { scale = 0.07 * math.sin(k * math.pi), tint = hex("#d8f5a0"), alpha = 1 })
			end
			continue
		elseif zone.hazard == "laser" then
			-- Emitters on both side walls mark the row.
			for _, side in { -1, 1 } do
				local ex = cx + side * 192
				l:rect(ex - 4, y - 5, 8, 11, hex("#0d0a12"), 9)
				l:rect(ex - 3, y - 4, 6, 9, hex("#8c94a8"), 10)
				l:rect(ex - 2, y - 2, 4, 5, hex(if math.floor(clock * 3) % 2 == 0 then zone.color else "#3a3448"), 11)
			end
			continue
		end
		l:sprite("vent", x, y, 5, { frame = if hot < 0.35 then 2 else 1 })
		if info.phase == "combat" then
			Fx.glow(l, x, y, 24, hex(zone.color), 0.25 + 0.1 * math.sin(clock * 3 + v.x), 6)
		end
	end
	for _, b in Game.barrels do
		local x, y = View.screen(b.x, b.z)
		local lit = b.litAt ~= nil and math.floor(clock * 20) % 2 == 0
		l:sprite("shadow", x, y + 6, 10, { scale = 0.8, alpha = 0.4 })
		l:sprite("barrel", x, y - 4, depth(b.z), { frame = if lit then 2 else 1, sx = if lit then 1.1 else 1 })
	end
	-- Drifting embers, snow or sparks, and lamps along the back wall.
	if Settings.fancy == 1 then
		local mote = hex(if info.nightmare then "#ff3d4d" else zone.mote)
		for i = 1, 16 do
			local speed = 5 + i % 4 * 3
			local mx = (i * 97 + clock * speed * (if i % 2 == 0 then 1 else -0.6)) % 384 - 192
			local my = if zone.drift == "side" then (i * 53 + math.sin(clock + i) * 6) % 224 - 112 elseif zone.drift == "down" then (i * 53 + clock * (speed + 4)) % 224 - 112 else 112 - (i * 53 + clock * (speed + 4)) % 224
			l:rect(math.floor(cx + mx + math.sin(clock + i) * 6), math.floor(cy + my), if i % 3 == 0 then 2 else 1, if i % 3 == 0 then 2 else 1, mote, 1570, 0.35 + 0.35 * math.sin(clock * 2 + i))
		end
		for i, lx in { -128, 128 } do
			local flicker = 0.42 + 0.05 * math.sin(clock * 9 + i * 2) + (if math.sin(clock * 1.7 + i * 5) > 0.96 then -0.25 else 0)
			local warm = hex(if info.nightmare then "#ff2a3a" else zone.lamp)
			l:rect(cx + lx - 5, cy - 138, 10, 4, hex("#17121f"), 5)
			l:rect(cx + lx - 4, cy - 137, 8, 3, warm:Lerp(WHITE, 0.6), 6, 0.6 + flicker)
			Fx.glow(l, cx + lx, cy - 122, 74, warm, flicker, 5)
		end
	end
	if info.mod == "Blackout" and info.phase == "combat" then
		-- Darkness with a hole around you. Warnings on the floor are lifted above it.
		local x, y = View.screen(Game.pos.X, Game.pos.Z)
		local r, z = 118, 1571
		l:sprite("dark", x, y, z, { scale = r * 2 / 120, alpha = 0.86 })
		l:rect(cx - 230, cy - 170, 460, y - r - cy + 170, hex("#05030c"), z, 0.86)
		l:rect(cx - 230, y + r, 460, cy + 170 - y - r, hex("#05030c"), z, 0.86)
		l:rect(cx - 230, y - r, x - r - cx + 230, r * 2, hex("#05030c"), z, 0.86)
		l:rect(x + r, y - r, cx + 230 - x - r, r * 2, hex("#05030c"), z, 0.86)
	end
	if info.nightmare then -- everything sits in red light
		l:rect(cx - 210, cy - 150, 420, 280, hex("#7a0016"), 1572, 0.2 + 0.05 * math.sin(clock * 1.5))
	end
	Fx.drawMarks(l)
	-- Scrap piles: walk over them.
	for _, pile in Game.scrap do
		local x, y = View.screen(pile.x, pile.z)
		local age = clock - pile.at
		local hop = if age < 0.4 then math.abs(math.sin(age / 0.4 * math.pi * 1.5)) * 10 * (1 - age / 0.4) else 0
		local big = pile.amount >= 4 -- a bounty
		l:sprite("shadow", x, y + 5, 10, { scale = if big then 0.9 else 0.6, alpha = 0.45 })
		Fx.glow(l, x, y, 15, hex("#ffc93c"), 0.35 + 0.15 * math.sin(clock * 4 + pile.id), 9)
		-- A little heap of different junk that tumbles apart as it lands and bobs until you take it.
		local bits = if big then 7 elseif pile.amount >= 3 then 4 elseif pile.amount >= 2 then 3 else 2
		local out = math.min(1, age / 0.3)
		for i = 1, bits do
			local a = i * 2.4 + pile.id
			local d = (if i == 1 then 0 else (if big then 9 else 5.5)) * out
			local lift = hop * (0.6 + i % 3 * 0.3) + (if age > 0.4 and i == 1 then 1 + math.sin(clock * 4 + pile.id) else 0)
			l:sprite(`scrap_{(pile.id + i * 2) % 5 + 1}`, x + math.cos(a) * d, y + math.sin(a) * d * 0.55 - lift, depth(pile.z) + (if i == 1 then bits else i % bits), {
				rot = (i * 83 + pile.id * 31) % 60 - 30 + (1 - out) * 300,
			})
		end
		if (clock * 0.8 + pile.id * 0.37) % 1 < 0.12 then
			l:sprite("spark", x - 2, y - 6 - hop, 1571, { tint = hex("#fff6c8") })
		end
	end
	if info.kind == "item" then
		local looted = Game.state and Game.state.looted
		if not looted then
			for i = 1, 8 do -- slow fan of light behind the chest
				local a = i * 45 + clock * 14
				l:sprite("ray", cx + math.cos(math.rad(a - 90)) * 34, cy + math.sin(math.rad(a - 90)) * 34, 8, { rot = a, sy = 0.34, sx = 0.5, tint = hex("#ffc93c"), alpha = 0.34 })
			end
			Fx.glow(l, cx, cy, 60, hex("#ffc93c"), 0.5 + 0.1 * math.sin(clock * 3), 9)
		end
		l:sprite("shadow", cx, cy + 14, 10, { sx = 1.3, alpha = 0.4 })
		l:sprite("chest", cx, cy, depth(1), { frame = if looted then 2 else 1 })
	elseif info.kind == "shop" then
		l:sprite("shadow", cx, cy - 8, 10, { sx = 1.8, alpha = 0.4 })
		l:sprite("keeper", cx, cy - 32 + (if clock % 1 < 0.5 then 0 else 1), depth(-3), { frame = if clock % 3 < 0.2 then 2 else 1 })
	elseif info.kind == "boss" and info.exit then
		local e = Game.Tuning.Exit
		l:sprite("hatch", cx + e.x * 4, cy + e.z * 4, 7, { frame = clock * 3 % 2 + 1 })
		Fx.glow(l, cx + e.x * 4, cy + e.z * 4, 50, hex("#66ffb3"), 0.45 + 0.12 * math.sin(clock * 3), 9)
	end
	for _, pk in Game.pickups do
		local x, y = View.screen(pk.x, pk.z)
		l:sprite("shadow", x, y + 8, 10, { scale = 0.8, alpha = 0.4 })
		Fx.glow(l, x, y - 2, 26, hex("#ffc93c"), 0.5, 11)
		l:sprite("icon_" .. pk.kind, x, y - 4 + math.sin(clock * 3 + pk.id) * 2, depth(pk.z), { scale = 1 })
	end
end

---------------------------------------------------------------- players

local function actor(plr: any): any
	local a = World.actors[plr]
	if not a then
		a = { x = 0, z = 0, aim = 0, facing = 1, dashAt = -9, shotAt = -9, hurtAt = -9, trail = {}, speed = 0, step = 0 }
		World.actors[plr] = a
	end
	return a
end
World.actor = actor

-- out: how far the gun sits from the body, size: sprite height. When firing the gun jumps back by kick, its muzzle climbs
-- by climb degrees and it takes settle seconds to come back. fore: where the front hand holds the gun, from the gun's center.
-- mag, pull: the Cold Slab's magazine sits on top and comes out upwards. spins: a minigun, no magazine. smokes: smokes instead of
-- bleeding when almost dead. shadow: how wide.
local GUN: any = {
	Fire = { feet = 10, hand = 3, out = 9, size = 32, kick = 6, climb = 16, settle = 0.28, fore = { 16, 9 }, shadow = 0.8 },
	Storm = { feet = 10, hand = 3, out = 10, size = 32, kick = 2.5, climb = 3, settle = 0.1, fore = { 12, 10 }, shadow = 0.8, smokes = true },
	Frost = { feet = 10, hand = 2, out = 9, size = 36, kick = 8, climb = 11, settle = 0.38, fore = { 16, 7 }, mag = { -21, -14 }, pull = -0.7, shadow = 0.8 },
	Steel = { feet = 10, hand = 0, out = 11, size = 36, kick = 2, climb = 2, settle = 0.09, fore = { -20, -18 }, shadow = 1, spins = true, smokes = true },
	Blood = { feet = 10, hand = 3, out = 9, size = 36, kick = 3.5, climb = 20, settle = 0.17, fore = { 10, 8 }, shadow = 0.8 },
}
local GUN_SCALE = 0.42
-- The front hand during a reload: progress, then the offset from the magazine. It pulls the old one out and shoves a new one in.
local RELOAD = { { 0.1, 0, 0 }, { 0.25, 0, 16 }, { 0.45, -20, 14 }, { 0.65, 0, 16 }, { 0.85, 0, 2 } }
local CAST, THROW, HURT, FALL, HOP = 0.42, 0.26, 0.16, 0.24, 0.42

local HAS_BACK: { [string]: boolean } = { Dragon = true, Phoenix = true, Railgun = true, Blink = true, Casket = true, Winter = true, Vein = true, Colony = true, Noon = true }

-- One character frame with their core part's outfit. o: skin, scale, sx, sy, alpha, flip, white, tint, flash (0-1, in their color)
function World.body(l: any, core: string, anim: string, frame: number, unique: string?, x: number, y: number, z: number, o: any)
	local name = `{core}_{anim}`
	local scale, alpha, flip = o.scale or 1, o.alpha or 1, o.flip or false
	local sx, sy = o.sx, o.sy
	local bob = Art.Bob[name]
	local f = math.floor(os.clock() * 6) % 2 + 1
	local bx, by = 0, 0
	if bob then
		bx, by = bob[frame * 2 - 1] * scale * (if flip then -1 else 1), bob[frame * 2] * scale
	end
	if unique and HAS_BACK[unique] then
		l:sprite(`u_{unique}_back`, x + bx, y + by, z - 1, { frame = f, scale = scale, sx = sx, sy = sy, alpha = alpha, flip = flip })
	end
	l:sprite(name, x, y, z, { frame = frame, scale = scale, sx = sx, sy = sy, alpha = alpha, flip = flip, skin = o.skin })
	if unique then
		l:sprite(`u_{unique}_body`, x + bx, y + by, z + 1, { frame = f, scale = scale, sx = sx, sy = sy, alpha = alpha, flip = flip })
	end
	local skin = Game.Skins.get(o.skin)
	if skin and skin.aura and Settings.fancy == 1 and alpha > 0.5 then
		local color, now = hex(skin.aura), os.clock()
		Fx.glow(l, x, y, 26 * scale, color, 0.4 + 0.1 * math.sin(now * 4), z - 2)
		for i = 1, 5 do
			local k = (now * 0.7 + i * 0.21) % 1
			l:sprite("spark", x + math.sin(i * 2.4 + now * 1.3) * 13 * scale, y + (14 - k * 34) * scale, z + 3, { tint = color, scale = 0.8 * scale * math.sin(k * math.pi) })
		end
	end
	if o.flash and o.flash > 0 then
		l:sprite(name, x, y, z + 4, { frame = frame, scale = scale, sx = sx, sy = sy, flip = flip, white = true, tint = o.tint or Game.color(core), alpha = o.flash })
	end
end

function World.taunt(key: any)
	local a = actor(key)
	a.tauntAt = Clock.now()
	Sfx.play("taunt_" .. (Game.cores[key] or "Fire"), if key == Players.LocalPlayer then 1 else 0.6, nil, a.x, a.z)
end

-- Secondaries don't say who used them, so the player standing closest makes the throw.
function World.thrown(draw: (any) -> ()): (any) -> ()
	return function(d: any)
		draw(d)
		local x, z = d.x1 or d.x, d.z1 or d.z
		if d.x2 and draw == Fx.wall then
			x, z = (d.x1 + d.x2) / 2, (d.z1 + d.z2) / 2
		end
		local best, bestD = nil, 14
		for plr, a in World.actors do
			local far = math.sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2)
			if far < bestD and Game.cores[plr] and not Game.downed[plr] then
				best, bestD = a, far
			end
		end
		if best then
			best.throwAt = Clock.now()
		end
	end
end

-- Notices what happened to a player since the last frame: arrivals, a cleared room, going down and getting up.
local function watch(a: any, plr: any, jumped: boolean, now: number)
	local info = Game.phase
	if a.floor ~= info.floor then
		-- Lands together with the beam of light, once the screen has opened up.
		a.floor, a.dropAt = info.floor, now + 0.3
	elseif jumped and math.abs(a.x) < 12 and math.abs(a.z) < 10 then
		a.dropAt = now -- teleported; doors put you at the edge of the room
	elseif jumped then
		a.enterAt = now
	end
	if info.phase ~= a.phase then
		if info.phase == "clear" and a.phase == "combat" and not Game.downed[plr] then
			a.winAt = now
			a.cheerAt = if info.kind == "boss" then now + 0.8 else nil
		end
		a.phase = info.phase
	end
	local down = Game.downed[plr] == true
	if down ~= (a.down or false) then
		a.down = down
		if down then
			a.downAt = now
		else
			a.upAt = now
		end
	end
end

-- Draws the arm that supports the gun, from the shoulder (x, y) to the hand (hx, hy).
local function drawArm(l: any, core: string, skin: string?, x: number, y: number, hx: number, hy: number, armZ: number, handZ: number)
	local dx, dy = hx - x, hy - y
	local long = math.sqrt(dx * dx + dy * dy)
	local flip = dx < 0
	local k = math.max(0.35, 1 - 3.5 / math.max(long, 1)) -- the sleeve ends where the fist starts
	l:sprite(core .. "_arm", x + dx * k * 0.5, y + dy * k * 0.5, armZ, { sx = math.clamp(long * k / 11, 0.4, 2.2), rot = math.deg(math.atan2(dy, dx)) + (if flip then 180 else 0), flip = flip, skin = skin })
	l:sprite(core .. "_hand", hx, hy, handZ, { flip = flip, skin = skin })
end

function World.drawPlayers(l: any, dt: number)
	local now = Clock.now()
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
		local far = math.sqrt((nx - a.x) ^ 2 + (nz - a.z) ^ 2)
		local jumped = far > 9
		local moveX = if jumped then 0 else nx - a.x
		if not jumped then
			a.speed = a.speed * 0.7 + far / math.max(dt, 1e-3) * 0.3
		end
		a.x, a.z = nx, nz
		watch(a, plr, jumped, now)
		if mine then
			a.aim = Game.aim
		end
		-- Aiming almost straight up or down keeps the side you were on, so the sprite does not flicker.
		if math.abs(math.cos(a.aim)) > 0.06 then
			a.facing = if math.cos(a.aim) >= 0 then 1 else -1
		end
		local x, y = View.screen(nx, nz)
		local g = GUN[core]
		local size = g.size
		local cy = y + g.feet - size / 2
		local z = depth(nz)
		local skin = Game.skins[plr]
		local dashing = now - a.dashAt < Game.Tuning.DashTime
		if dashing then
			-- Lean into the dash, wherever you aim.
			if math.abs(moveX) > 0.05 then
				a.dashSide = if moveX > 0 then 1 else -1
			end
			table.insert(a.trail, { x = nx, z = nz, at = now, facing = a.dashSide or a.facing })
		else
			a.dashSide = nil
		end
		for i = #a.trail, 1, -1 do
			local tr = a.trail[i]
			local t = (now - tr.at) / 0.25
			if t >= 1 then
				table.remove(a.trail, i)
			elseif i % 2 == 0 then
				local tx, ty = View.screen(tr.x, tr.z)
				l:sprite(core .. "_dash", tx, ty + g.feet - size / 2, z - 7, { flip = tr.facing < 0, white = true, tint = Game.color(core), alpha = 0.55 * (1 - t) })
			end
		end
		-- lift: how far off the floor. sx, sy: squash and stretch, with the feet staying put.
		local lift, sx, sy = 0, 1, 1
		local drop, won = now - (a.dropAt or -9), now - (a.winAt or -9)
		if drop < FALL then
			local k = math.clamp(1 - drop / FALL, 0, 1)
			lift, sx, sy = k * 130, 0.86, 1.2
			a.landed = false
		elseif not a.landed and drop < 1 then
			a.landed = true
			for side = -1, 1 do
				Fx.puff(nx + side * 2.5, nz + 2, nil, 0.9)
			end
		end
		if drop >= FALL and drop < FALL + 0.12 then
			sx, sy = 1.18, 0.82
		elseif won < HOP and not a.down then
			lift = math.sin(won / HOP * math.pi) * 9
		end
		cy += (1 - sy) * size / 2 - lift
		Fx.glow(l, x, y + 2, 46, Game.color(core), if mine then 0.3 else 0.2, 9)
		l:sprite("shadow", x, y + g.feet - 1, 10, { sx = g.shadow * math.max(0.4, 1 - lift / 60), sy = math.max(0.4, 1 - lift / 60), alpha = 0.4 })
		if a.down then
			local since = now - a.downAt
			local bounce = if since < 0.3 then math.abs(math.cos(since / 0.3 * math.pi)) * (1 - since / 0.3) * 8 else 0
			if since < 0.1 then
				l:sprite(core .. "_hurt", x, cy, z, { flip = a.facing < 0, skin = skin })
			else
				l:sprite(core .. "_down", x, cy - bounce, z, { frame = if since > 0.6 and since % 1.4 < 0.7 then 2 else 1, flip = a.facing < 0, skin = skin })
			end
			if #Players:GetPlayers() > 1 and math.floor(now * 3) % 2 == 0 then
				l:text("HELP!", x, cy - size / 2 - 4, 1720, hex("#ff5a6e"), { align = "c" })
			end
			continue
		end
		-- Walking through a door carries the run over into the next room.
		local moving = (a.speed > 3 or now - (a.enterAt or -9) < 0.2) and not dashing
		-- Run backwards when moving away from where you aim. Remembered, so running straight up or down does not flicker.
		if math.abs(moveX) > 0.01 then
			a.back = moveX * a.facing < 0
		end
		local reloading = mine and Gun.reloadAt ~= nil
		if moving or dashing or now - a.shotAt < 1 or now - a.hurtAt < 1 or reloading or drop < 1 then
			a.busyAt = now
			a.tauntAt = -9
		end
		local cast, throw, hurt = now - (a.castAt or -9), now - (a.throwAt or -9), now - a.hurtAt
		if cast < CAST or throw < THROW then
			a.busyAt = now
			a.tauntAt = -9
		end
		local rest = now - (a.busyAt or now)
		if a.cheerAt and now >= a.cheerAt then
			-- Boss down: show off, unless they are already running for the loot.
			if rest > 0.4 then
				a.tauntAt = now
			end
			a.cheerAt = nil
		end
		-- Lockdown: Tetanus folds into a gun emplacement and the minigun moves on top.
		local turret = core == "Steel" and a.buff == "lockdown" and now < (a.buffUntil or 0)
		local taunting = now - (a.tauntAt or -9) < 1.6
		local weak = mine and Game.state and Game.state.hp and Game.state.hp > 0 and Game.state.hp < Game.state.maxHp * 0.25
		local step = math.floor(a.step)
		if moving then
			a.step += dt * 14 * math.clamp(a.speed / 20, 0.6, 1.5)
			-- Dust where a foot comes down: twice per cycle.
			if math.floor(a.step / 4) ~= math.floor(step / 4) then
				Fx.puff(nx - math.sign(moveX) * 0.5, nz + 2.3, nil, 0.45)
			end
			step = math.floor(a.step)
		end
		local anim, frame = "idle", math.floor(now * 6) % 6 + 1
		if dashing then
			anim, frame = "dash", math.floor(now * 14) % 2 + 1
		elseif drop < FALL or ((drop < FALL + 0.3 or now - (a.upAt or -9) < 0.35) and not moving) then
			anim, frame = if drop < FALL then "hurt" else "up", 1
		elseif cast < CAST and Art.Frames[core .. "_cast"] then
			anim, frame = "cast", if cast < 0.06 then 1 elseif cast < 0.14 then 2 elseif cast < 0.3 then 3 else 4
		elseif throw < THROW then
			anim, frame = "throw", if throw < 0.08 then 1 else 2
		elseif hurt < HURT then
			anim, frame = "hurt", 1
		elseif moving then
			anim, frame = if a.back then "back" else "run", step % (if a.back then 6 else 8) + 1
		elseif taunting then
			anim, frame = "taunt", math.floor((now - a.tauntAt) * 10) % 8 + 1
		elseif weak then
			anim, frame = "tired", math.floor(now * 2.6) % 2 + 1
		elseif rest > 4 and (rest - 4) % 6 < 1.6 and not Game.menuOpen then -- bored
			anim, frame = "quirk", math.floor((rest - 4) % 6 * 8) % 8 + 1
		end
		if weak and math.random() < dt * 5 then
			if g.smokes then
				Fx.puff(nx - a.facing, nz - 3, hex("#3a3440"), 0.7)
			else
				Fx.bit(nx, nz + 1, hex("#d8233f"), 3, 2, 4)
			end
		end
		-- Hands full, so the gun is put away. Shooting always brings it back.
		local empty = anim == "taunt" or anim == "quirk" or (anim == "cast" and a.shotAt < a.castAt)
		local blink = hurt > HURT and hurt < Game.Tuning.HitInvuln and math.floor(now * 20) % 2 == 0
		local alpha = if blink then 0.35 else 1 -- see-through rather than gone, so you never lose yourself
		local shot = now - a.shotAt
		local recoil = math.max(0, 1 - shot / g.settle) ^ 2
		if turret then
			local age, left = now - a.buffAt, a.buffUntil - now
			frame = if age < 0.08 or left < 0.08 then 4 elseif age < 0.16 or left < 0.16 then 3 else math.floor(now * 6) % 2 + 1
		end
		local flipped = a.facing < 0
		local bodyFlip = if a.dashSide then a.dashSide < 0 else flipped
		local ax, ay = math.cos(a.aim), math.sin(a.aim)
		-- Aiming up holds the gun over the shoulder, behind the body. Aiming down pushes it out so the face stays clear.
		local up = ay < -0.35 and not turret
		local behind = up or anim == "throw"
		local steep = math.abs(ay) ^ 2
		local out = g.out + steep * (if ay > 0 then 6 else 5) - recoil * g.kick
		local bob = Art.Bob[`{core}_{anim}`]
		local bx, by = 0, 0
		if bob and not turret then
			bx, by = bob[frame * 2 - 1] * (if bodyFlip then -1 else 1), bob[frame * 2]
		end
		local gx = x + ax * out + bx * 0.5 + (if up then a.facing * steep * 7 else 0)
		local gy = y + g.hand + ay * out * (0.8 + steep * 0.2) + by * 0.8 - lift - (if turret then 9 elseif up then 4 else 0)
		local gunZ = if behind and not turret then z - 6 else z + 3
		-- Casting puts them in front of their own fireworks.
		local bodyZ = if anim == "cast" and empty then 1610 else z
		local unique = Game.uniques[plr]
		local muzzleX, muzzleY = gx, gy
		if turret then
			l:sprite("Steel_turret", x, cy, z, { frame = frame, flip = flipped, skin = skin, alpha = alpha })
		else
			-- The whole body gives a little with every shot.
			World.body(l, core, anim, frame, unique, x - ax * recoil * math.min(2, g.kick / 4), cy, bodyZ, { flip = bodyFlip, flash = if hurt < 0.08 then 1 else 0, tint = WHITE, skin = skin, sx = sx, sy = sy, alpha = alpha })
		end
		if not empty or turret then
			-- Mirror instead of turning upside down: flipping horizontally plus 180 degrees keeps the grip below.
			local pose, progress = 1, if mine then Gun.progress() else nil
			local hot = mine and now < Gun.overheatUntil
			if g.spins then
				local spinning = if mine then Gun.spin > 0.05 else shot < 0.25
				pose = if hot then 7 else (if spinning then math.floor(now * 24) % 3 else 0) + (if shot < 0.05 then 4 else 1)
			elseif progress then
				pose = if progress < 0.25 then 3 elseif progress < 0.65 then 4 elseif progress < 0.9 then 5 else 1
			elseif shot < 0.05 then
				pose = 2
			end
			local tip = if progress and progress < 0.95 then math.sin(progress * math.pi) * 14 else 0
			tip += g.climb * recoil * math.min(1, shot / 0.04)
			if hot then
				tip -= 12
				gx += math.random() - 0.5
				if math.random() < dt * 14 then
					Fx.puff(nx + ax * 4, nz + ay * 3 - 1, hex("#d8d4dc"), 0.7)
				end
			elseif progress and Gun.jammed then
				gx += math.sin(now * 60) * 0.8
			end
			-- A perfect reload spins the gun on one finger; so does clearing a room.
			local perfect = if mine then now - Gun.perfectAt else 9
			local spin = math.min(perfect / 0.28, if shot > won then won / HOP else 1)
			local spinning = spin < 1 and not turret
			if spinning then
				tip += 360 * (1 - (1 - spin) ^ 2)
			end
			local rot = math.deg(a.aim) + (if flipped then 180 + tip else -tip)
			local scale = if turret then 0.52 else GUN_SCALE
			local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
			local function on(px: number, py: number): (number, number)
				return gx + (px * a.facing * c - py * s) * scale, gy + (px * a.facing * s + py * c) * scale
			end
			GunArt.draw(l, core, if mine then Game.loadout(core) else { core = unique }, gx, gy, gunZ, {
				frame = pose, flip = flipped, scale = scale, rot = rot, alpha = alpha,
				coreFrame = if g.spins then math.min(7, (if mine then math.floor(Gun.heat / 100 * 6) else 0) + 1) else nil,
			})
			if perfect < 0.4 then
				l:sprite("hud_" .. core, gx, gy, gunZ + 4, { frame = pose, flip = flipped, scale = scale, rot = rot, white = true, tint = hex("#fff0a0"), alpha = 0.8 * (1 - perfect / 0.4) })
			end
			muzzleX, muzzleY = on(GunArt.anchor[core].barrel[1] + 10, GunArt.anchor[core].barrel[2])
			if not blink and not turret and not spinning and anim ~= "throw" and anim ~= "cast" and not hot then
				local px, py = g.fore[1], g.fore[2]
				if progress and not g.spins then
					local m, pull = g.mag or GunArt.anchor[core].mag, g.pull or 1
					local at, fx, fy = 0, px, py
					local to, tx, ty = 1, px, py
					for _, key in RELOAD do
						if progress < key[1] then
							to, tx, ty = key[1], m[1] + key[2], m[2] + key[3] * pull
							break
						end
						at, fx, fy = key[1], m[1] + key[2], m[2] + key[3] * pull
					end
					local k = (progress - at) / (to - at)
					px, py = fx + (tx - fx) * k, fy + (ty - fy) * k
				end
				local hx, hy = on(px, py)
				drawArm(l, core, skin, x + bx * 0.6 + a.facing * 2, y - 3 + by - lift, hx, hy, if behind then z - 7 else z + 2, gunZ + 5)
			end
		end
		if a.buff and now < a.buffUntil and not turret then
			l:sprite("ring", x, y + 4, 9, { sx = 0.6 + 0.05 * math.sin(now * 20), sy = 0.35, tint = Game.color(core), alpha = 0.9 })
			if math.random() < 0.3 then
				Fx.bit(nx, nz, Game.color(core), 6, 2, 16)
			end
		end
		if shot < 0.07 then
			Fx.glow(l, muzzleX, muzzleY, 40, Game.color(core), 0.75 * (1 - shot / 0.07), 1586)
		end
		if shot < 0.05 then
			l:sprite("muzzle", muzzleX, muzzleY, 1596, { frame = shot / 0.017 + 1, tint = Game.color(core):Lerp(WHITE, 0.4) })
		end
		if a.drone then
			local da = now * 2
			local dx, dy = x + math.cos(da) * 20, y - 22 + math.sin(da) * 6
			l:sprite("drone", dx, dy, 1593, { frame = math.floor(now * 16) % 2 + 1 })
		end
		if mine and Game.state and Game.state.unique == "Tesla" and math.random() < 0.15 then
			Fx.bit(nx, nz, hex("#e2c8ff"), 12, 2)
		end
		if #Players:GetPlayers() > 1 and not mine then
			l:text(plr.DisplayName, x, cy - size / 2 - 8, 1710, Game.color(core), { align = "c", alpha = 0.8 })
		end
	end
end

---------------------------------------------------------------- enemies

function World.add(info: any)
	local def = Game.Enemies[info.kind]
	local e: any = {
		id = info.id, kind = info.kind, def = def, elite = info.elite, radius = def.radius * (if info.elite then Game.Enemies.Elite.scale else 1) * (if info.mini then 0.7 else 1),
		small = info.small, mini = info.mini, trait = info.trait, bounty = info.bounty, x = info.x, z = info.z, face = 0, facing = 1, hp = 1, flags = 0, status = 0, samples = {}, flashUntil = 0, born = Clock.now(), seed = math.random() * 10, moved = 0,
	}
	World.enemies[info.id] = e
	if def.boss then
		World.boss = e
	end
	-- A hatch of light opens and they climb out of it.
	local color = hex(def.color)
	Fx.run(0.45, function(l, t)
		local x, y = View.screen(info.x, info.z)
		local open = math.sin(math.min(1, t * 1.4) * math.pi)
		local w = (if def.boss then 40 else 13) * open
		l:sprite("disc", x, y + 8, 8, { sx = w / 16, sy = w / 40, tint = color, alpha = 0.8 * open })
		l:line(x, y + 8, x, y + 8 - (if def.boss then 90 else 34) * open, w * 1.1, color, 9, 0.35 * (1 - t))
		Fx.glow(l, x, y + 4, w * 2.2, color, 0.7 * open, 9)
	end)
	Fx.puff(info.x, info.z, color, if def.boss then 4 else 1.2)
end

-- How large an enemy is drawn.
local function bulk(e: any): number
	return (if e.bounty then 2 elseif e.elite then 1.5 else 1) * (if e.mini then 0.68 else 1)
end

-- Knocked off their feet: they tumble away from you, flash white and burst.
function World.corpse(e: any, x: number, z: number)
	local dx, dz = x - Game.pos.X, z - Game.pos.Z
	local d = math.max(1, math.sqrt(dx * dx + dz * dz))
	local throw, spin = 7 + math.random() * 5, (if dx >= 0 then 1 else -1) * (220 + math.random() * 260)
	local vx, vz = dx / d * throw, dz / d * throw
	local scale, flip = bulk(e), e.facing < 0
	Fx.run(0.38, function(l, t)
		local k = 1 - (1 - t) ^ 2
		local sx, sy = View.screen(x + vx * k, z + vz * k)
		local lift = math.sin(math.min(1, t * 1.1) * math.pi) * 15
		local s = scale * (if t > 0.75 then 1 + (t - 0.75) * 1.6 else 1)
		l:sprite("shadow", sx, sy + 8, 10, { scale = 0.8 * (1 - t * 0.5), alpha = 0.35 })
		l:sprite(e.kind .. "_wind", sx, sy - 4 - lift, 1210, { frame = 1, rot = spin * k, scale = s, flip = flip, white = t < 0.12 or t > 0.8, alpha = if t > 0.8 then (1 - t) * 5 else 1 })
	end)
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
		if not boss then
			World.corpse(e, x, z)
		end
		if boss then
			Fx.bossDeath(x, z, hex(e.def.color))
		end
		Fx.mark("splat", x, z, hex("#16121c"), if boss then 2.6 else e.radius / 2, 0.55)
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
	local now = Clock.now()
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
			e.status = buffer.readu8(b, at + 9)
		end
	end
end

function World.flash(e: any)
	e.squashAt = Clock.now()
	-- Fast guns would otherwise keep big targets solid white.
	if Clock.now() > e.flashUntil + (if e.def.boss then 0.16 else 0.05) then
		e.flashUntil = Clock.now() + 0.05
	end
end

-- Where feet sit below the center on the ground, and how far below the middle of the sprite they are drawn.
local FEET, BOSS_FEET, DROP, BOSS_DROP = 10, 25, 13, 35

-- Scrap slides towards whoever is closest, exactly like on the server.
function World.stepScrap(dt: number)
	local now = Clock.now()
	for _, pile in Game.scrap do
		if now - pile.at > 0.5 then
			local near, best = nil, Game.Tuning.ScrapPull ^ 2
			for key in Game.cores do
				local a = World.actor(key)
				local d = (a.x - pile.x) ^ 2 + (a.z - pile.z) ^ 2
				if d < best and not Game.downed[key] then
					near, best = a, d
				end
			end
			if near then
				if not pile.slid then
					pile.slid = true
					Sfx.play("scrap_slide", nil, nil, pile.x, pile.z)
				end
				pile.x, pile.z = Game.Geo.magnet(pile.x, pile.z, near.x, near.z, Game.Tuning, dt)
			end
		end
	end
end

function World.stepEnemies()
	local at = Clock.now() - Game.Tuning.ViewDelay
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

-- Lady Luck's three reels. When she plays, they spin and stop one after the other on the number of rings that are coming. After the
-- last ring the outer two spin back to being eyes; the middle one keeps what she rolled.
local REEL = { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [7] = 5 }
function World.drawReels(l: any, e: any, cx: number, cy: number, z: number, sx: number, sy: number, frozen: boolean)
	local now = Clock.now()
	local t = now - (e.rollAt or -99)
	local back = 0.5 + (e.roll or 0) * 0.55 + 0.7 -- when the last ring has left
	for k = 0, 2 do
		local stop = 0.35 + k * 0.22
		local sprite, frame, dy = "reel_eye", 1, 0
		if e.roll and (t < stop or k ~= 1 and t > back and t < back + 0.3 + k * 0.1) then
			sprite, frame = "reel_spin", math.floor(now * 26 + k) % 3 + 1
		elseif e.roll and (k == 1 or t <= back) then
			sprite, frame = "reel_num", REEL[e.roll] or 5
			dy = if t < stop + 0.12 then -3 * math.sin((t - stop) / 0.12 * math.pi) else 0 -- clunk
		elseif k == 1 then
			sprite, frame = "reel_num", REEL[7]
		else
			local blink = (now + 0.4) % 3.4
			frame = if frozen then 3 elseif blink < 0.12 then 3 elseif now % 5 > 3.6 then 2 else 1
		end
		local x, y = cx + (-31 + 24.5 * k) * sx, cy + (1 + dy) * sy
		l:sprite(sprite, x, y, z + 1, { frame = frame, sx = sx * 2, sy = sy * 2 })
	end
	if e.roll and t > 0.79 and t < back and math.floor(t * 8) % 2 == 0 then
		Fx.glow(l, cx - 6 * sx, cy, 34, hex("#ffc93c"), 0.7, 1574)
	end
end

-- How deep each boss sounds.
local BOSS_VOICE: { [string]: number } = { Warden = 1, Grinder = 0.85, RatKing = 1.15, LadyLuck = 1.3, Motherboard = 1.45, MotherThorn = 0.95, Stowaway = 1.2, SandWorm = 0.72 }

function World.drawEnemies(l: any)
	local now, info = Clock.now(), Game.phase
	for _, e in World.enemies do
		local x, y = View.screen(e.x, e.z)
		local flags = e.flags
		local burning, frozen, chilled, wind, shield, charging = flags % 2 >= 1, flags // 2 % 2 == 1, flags // 4 % 2 == 1, flags // 8 % 2 == 1, flags // 16 % 2 == 1, flags // 32 % 2 == 1
		if not frozen and math.abs(math.cos(e.face)) > 0.12 then
			e.facing = if math.cos(e.face) >= 0 then 1 else -1
		end
		local scale = bulk(e)
		local boss = e.def.boss
		local under = flags // 128 % 2 == 1
		wind = wind or flags // 64 % 2 == 1
		if wind and not e.wasWind then
			e.windAt = now
		elseif e.wasWind and not wind and not charging and not under then
			e.lungeAt = now
		end
		-- Which drawing: rearing back, striking (or rushing), or just moving.
		local strike = (now - (e.lungeAt or -9)) / (if boss then 0.36 else 0.2)
		local pose, frame = "_move", 1
		if wind then
			local t = now - (e.windAt or now)
			pose, frame = "_wind", if t < 0.09 then 1 elseif t < 0.2 then 2 else math.floor(now * 12) % 2 + 2
		elseif charging then
			pose, frame = "_hit", math.floor(now * 14) % (if e.kind == "Roller" then 4 else 2) + 1
		elseif strike < 1 then
			pose, frame = "_hit", math.min(if boss then 3 else 2, math.floor(strike * (if boss then 3 else 2)) + 1)
		elseif not frozen then
			frame = if boss then math.floor(now * 8) % 6 + 1 else math.floor(e.moved * 1.5 + now * 2.5 + e.seed) % 6 + 1
		end
		if under or charging and e.kind == "SandWorm" then
			-- A hump of sand on the move, or the whole beast arching through the air.
			local mx, my = View.screen(e.x, e.z)
			local side = e.facing < 0
			if under then
				l:sprite("SandWorm_mound", mx, my + 6, depth(e.z), { frame = math.floor(now * 10) % 4 + 1, flip = side, rot = math.sin(now * 30) * 1.5 })
				e.hidden = true
			else
				l:sprite("shadow", mx, my + 26, 10, { scale = 3, alpha = 0.4 })
				l:sprite("SandWorm_dive", mx, my + 25 - 35, depth(e.z), { frame = math.floor(now * 12) % 4 + 1, flip = side })
				if now < e.flashUntil then
					l:sprite("SandWorm_dive", mx, my + 25 - 35, depth(e.z) + 1, { frame = math.floor(now * 12) % 4 + 1, flip = side, white = true, alpha = 0.5 })
				end
				e.hidden = false
			end
			if Settings.fancy == 1 and math.random() < 0.5 then
				Fx.puff(e.x + math.random(-3, 3), e.z + math.random(0, 3), hex("#d8aa68"), 1.2)
			end
			if charging and not e.wasCharging then
				Sfx.play("worm_leap", nil, nil, e.x, e.z)
			end
			e.wasWind, e.wasCharging = wind, charging
			continue
		elseif e.hidden then
			e.hidden, e.roseAt = false, now
		end
		local name = e.kind .. pose
		local feet = if boss then BOSS_FEET else FEET
		local art = if boss then BOSS_DROP * 2 else DROP * 2
		local hover = e.def.float or e.kind == "Motherboard"
		local float = if not hover then 0 elseif boss then math.sin(now * 2) * 3 - 5 else math.sin(now * 3 + e.seed) * 2 - 6
		local cy = y + feet * scale - art * scale / 2 + float
		local cx = x + (if wind and not frozen then math.floor(math.sin(now * 60) + 0.5) else 0)
		local z = depth(e.z)
		-- Pop up out of the floor on spawn.
		local grow = math.min(1, (now - e.born) / 0.14)
		local flip = e.facing < 0 and e.kind ~= "Motherboard" and e.kind ~= "LadyLuck"
		-- squash when hit, stretch while winding up
		local sq = math.max(0, 1 - (now - (e.squashAt or -9)) / 0.12) * (if boss then 0.05 else 0.16) + (if wind and not frozen then math.sin(now * 40) * 0.04 else 0)
		local wide, tall = scale * (1 + sq), scale * grow * (1 - sq)
		if e.roseAt and now - e.roseAt < 0.35 then -- bursting out of the sand
			local t = (now - e.roseAt) / 0.35
			tall *= math.min(1, t * 1.7) * (1 + 0.25 * math.sin(t * math.pi))
			cy += art * scale * (1 - math.min(1, t * 1.7)) * 0.42
		end
		local lean = 0
		if frozen then
			lean = 0
		elseif boss then
			-- Bosses breathe, and lean into what they are doing. They shudder more as they fall apart.
			local breath = math.sin(now * (if e.hp < 0.34 then 6 elseif e.hp < 0.67 then 4 else 2.4)) * 0.018
			wide, tall = wide * (1 - breath), tall * (1 + breath)
			lean = if e.kind == "LadyLuck" then 0 elseif wind then -2 * e.facing elseif charging then 6 * e.facing else math.sin(now * 1.7) * 1.2
			if now < (e.dazedUntil or 0) then -- slumped
				tall *= 0.93
				cy += art * scale * 0.035
				lean = if e.kind == "LadyLuck" then 0 else math.sin(now * 3) * 4
			end
			if e.hp < 0.67 and not wind then
				cx += math.floor(math.sin(now * 43) * (if e.hp < 0.34 then 1.4 else 0.6) + 0.5)
			end
		else
			-- A bouncing waddle on the move, a pull back before an attack, a lunge after it.
			local lunge = math.max(0, 1 - (now - (e.lungeAt or -9)) / 0.18)
			lean = if e.def.ai == "root" then 0 else math.sin(e.moved * 1.1 + e.seed) * 4
			cy -= if hover then 0 else math.abs(math.sin(e.moved * 1.1 + e.seed)) * 2
			if wind then
				lean = -4 * e.facing
				cx -= 2 * e.facing
			elseif lunge > 0 then
				lean = 6 * e.facing * lunge
				cx += math.cos(e.face) * 7 * math.sin(lunge * math.pi)
				cy += math.sin(e.face) * 5 * math.sin(lunge * math.pi)
				wide, tall = wide * (1 + 0.14 * lunge), tall * (1 - 0.1 * lunge)
			elseif charging then
				lean = if e.kind == "Roller" then 0 else 10 * e.facing
			end
		end
		if wind and not e.wasWind and not frozen then
			if e.kind == "Exploder" then
				Sfx.play("fuse", nil, nil, e.x, e.z)
			elseif e.kind == "Scarab" then
				Sfx.play("skitter", nil, nil, e.x, e.z)
			elseif e.def.ai == "charge" then
				Sfx.play("charge", if e.def.orbit then 0.4 else 0.9, if e.def.orbit then 1.7 else 1, e.x, e.z)
			elseif boss then
				Sfx.play("boss_wind", nil, BOSS_VOICE[e.kind], e.x, e.z)
			end
		elseif boss and (charging and not e.wasCharging or e.lungeAt == now) then
			Sfx.play("boss_strike", nil, BOSS_VOICE[e.kind], e.x, e.z)
		end
		-- Untouchable: on and off again.
		if (e.trait == "shield" or boss) and shield ~= (e.wasShield or false) then
			e.wasShield = shield
			Sfx.play(if shield then "shield_up" else "shield_down", if boss then 0.7 else 1, nil, e.x, e.z)
		end
		if burning and not e.wasBurning then
			Sfx.play("burn", 0.7, nil, e.x, e.z)
		end
		e.wasWind, e.wasCharging, e.wasBurning = wind, charging, burning
		cy += art * scale * sq * 0.4
		l:sprite("shadow", x, y + feet * scale, 10, { scale = e.radius / 1.9 * (if boss then 1 else 0.95), alpha = 0.4 })
		local o = { frame = frame, flip = flip, sx = wide, sy = tall, rot = lean }
		if e.elite then
			local edge = "#ffc93c"
			for _, trait in Game.Enemies.Traits do
				if trait.id == e.trait then
					edge = trait.color
				end
			end
			-- An outline in the color of its trait, gold without one: the silhouette drawn one pixel out on each side.
			for _, d in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
				l:sprite(name, cx + d[1], cy + d[2], z - 1, { frame = frame, flip = flip, sx = wide, sy = tall, rot = lean, white = true, tint = hex(edge) })
			end
		end
		l:sprite(name, cx, cy, z, o)
		if e.kind == "LadyLuck" then
			World.drawReels(l, e, cx, cy, z, wide / 2, tall / 2, frozen)
		end
		if now < e.flashUntil then
			l:sprite(name, cx, cy, z + 2, { frame = frame, flip = flip, sx = wide, sy = tall, rot = lean, white = true, alpha = (if boss then 0.6 else 1) * (if Settings.flash == 1 then 1 else 0.3) })
		elseif frozen or chilled or shield then
			l:sprite(name, cx, cy, z + 2, { frame = frame, flip = flip, sx = wide, sy = tall, rot = lean, white = true, tint = hex(if shield then "#ffffff" else "#7fdcff"), alpha = if frozen then 0.65 elseif shield then 0.5 else 0.3 })
		end
		if boss and Settings.fancy == 1 and not frozen then
			-- Damage shows: smoke past the first third, fire and sparks near the end, a red glow when it is about to swing.
			if e.hp < 0.67 and math.random() < 0.12 then
				Fx.puff(e.x + math.random(-4, 4), e.z - 3, hex("#4a4452"), 0.9)
			end
			if e.hp < 0.34 then
				l:sprite("flame", cx - 13, cy - 16, z + 2, { frame = math.floor(now * 10) % 2 + 1 })
				l:sprite("flame", cx + 15, cy - 2, z + 2, { frame = math.floor(now * 10 + 1) % 2 + 1 })
				if math.random() < 0.18 then
					Fx.sparks(e.x + math.random(-3, 3), e.z - 2, math.random() * 6.28, hex("#ffd76a"), 2)
				end
			end
			local angry = (if wind then 0.55 + 0.25 * math.sin(now * 30) else 0) + (if e.hp < 0.34 then 0.25 elseif e.hp < 0.67 then 0.12 else 0)
			Fx.glow(l, cx, cy, 62, hex("#ff3d3d"), angry, 1574)
		end
		if wind and not boss and not frozen then
			Fx.glow(l, cx, cy, e.radius * 9, hex("#ff5a4a"), 0.4 + 0.2 * math.sin(now * 40), 1574)
		end
		if now < (e.hypeUntil or 0) then -- a boombox is playing for them
			Fx.glow(l, x, y + feet * scale - 4, e.radius * 9, hex("#ff5ab0"), 0.45 + 0.25 * math.sin(now * 16), 9)
			for i = 0, 1 do
				local k = (now * 1.6 + i * 0.5 + e.seed) % 1
				local nx, ny = math.floor(cx + (i * 2 - 1) * e.radius * 4 + math.sin(k * 6) * 2), math.floor(cy - art * scale * 0.3 - k * 12)
				local pink = hex(if i == 0 then "#ff5ab0" else "#4fe0ff")
				l:rect(nx, ny, 3, 2, pink, 1561, 1 - k)
				l:rect(nx + 2, ny - 5, 1, 5, pink, 1561, 1 - k)
			end
		end
		if info.mod == "Blackout" and not frozen and (e.x - Game.pos.X) ^ 2 + (e.z - Game.pos.Z) ^ 2 > 24 ^ 2 and (now + e.seed) % 3 > 0.12 then
			-- Eyes in the dark.
			local ex, ey = math.floor(cx + e.facing * 2 * scale), math.floor(cy - 6 * scale)
			local c = hex(if wind then "#ff3d55" else e.def.color):Lerp(WHITE, 0.35)
			l:rect(ex - 3, ey, 2, 2, c, 1573)
			l:rect(ex + 2, ey, 2, 2, c, 1573)
		end
		if burning then
			local n = if boss then 3 else 1
			for i = 1, n do
				l:sprite("flame", cx + (i - (n + 1) / 2) * 18, cy + 2 - (i % 2) * 8, z + 2, { frame = math.floor(now * 10 + i + e.seed) % 2 + 1 })
			end
		end
		if burning then
			Fx.glow(l, cx, cy, e.radius * 12, hex("#ff7a2b"), 0.4 + 0.1 * math.sin(now * 14 + e.seed), 1575)
		end
		if frozen then -- a shell of ice shards around the feet
			for i = -1, 1 do
				l:sprite("spike", x + i * e.radius * 3.4, y + feet * scale - 11 * (if boss then 1.6 else 1), z + 3 + math.abs(i), { frame = if i == 0 then 1 else 2, flip = i < 0, scale = if boss then 1.6 else 0.9 })
			end
			Fx.glow(l, cx, cy, e.radius * 11, hex("#8fe6ff"), 0.35, 1575)
		end
		-- Status icons with numbers: burn stacks, freeze build-up in percent, or seconds left frozen.
		local burnStacks, cold = e.status % 16, e.status // 16
		local list = {}
		if burnStacks > 0 then
			table.insert(list, { "st_burn", `{burnStacks}`, "#ffb03b" })
		end
		if frozen then
			table.insert(list, { "st_ice", string.format("%.1fS", cold / 5), "#ffffff" })
		elseif cold > 1 then
			table.insert(list, { "st_ice", `{math.floor(cold / 15 * 100 + 0.5)}%`, "#8fe6ff" })
		end
		if #list > 0 then
			local width = -3
			for _, s in list do
				width += 13 + Draw.textWidth(s[2]) + 3
			end
			local sx, sy = math.floor(x - width / 2), math.floor(cy - art * scale / 2 - (if boss then 2 else 13))
			for _, s in list do
				local pop = if s[1] == "st_burn" and burnStacks ~= e.lastBurn then 1.35 else 1
				l:sprite(s[1], sx + 6, sy, 1562, { scale = pop })
				l:text(s[2], sx + 13, sy - 4, 1563, hex(s[3]))
				sx += 13 + Draw.textWidth(s[2]) + 3
			end
			e.lastBurn = burnStacks
		end
		if e.elite or (not boss and e.hp < 1) then
			local w = if e.elite then 24 else 14
			local top = math.floor(cy - art * scale / 2 - 3)
			l:rect(math.floor(x - w / 2) - 1, top - 1, w + 2, 4, hex("#0d0a12"), 1560)
			l:rect(math.floor(x - w / 2), top, math.max(1, math.floor(w * e.hp)), 2, hex(if e.elite then "#ffc93c" else "#ff5a6e"), 1561)
		end
	end
end

return World
