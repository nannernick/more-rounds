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
local Decor = require(script.Parent.Decor)
local Melee = require(script.Parent.Melee)
local hex = Draw.hex

local World = { enemies = {} :: { [number]: any }, boss = nil :: any, lead = nil :: number?, actors = {} :: { [any]: any } }
local WHITE = Color3.new(1, 1, 1)

-- Things standing lower on the screen draw in front.
local function depth(z: number): number
	return 20 + math.floor(z * 2 + 60) * 5
end

---------------------------------------------------------------- room

function World.theme(): number
	return Game.zone().art
end

function World.drawRoom(l: any)
	local info = Game.phase
	local cx, cy = View.x, View.y
	local zone = Game.zone()
	Decor.shell(l)
	Decor.boxes(l, depth)
	local clock = Clock.foe()
	for _, v in info.vents or {} do
		local x, y = View.screen(v.x, v.z)
		local hot = clock - (v.at or -9)
		if zone.hazard == "sand" then -- quicksand, turning inwards
			l:sprite("sink", x, y, 5, { frame = 4 - math.floor(clock * 6) % 4 })
			continue
		elseif zone.hazard == "slime" then
			l:sprite("slime", x, y, 5, { frame = math.floor(clock * 4 + v.x) % 4 + 1 })
			continue
		elseif zone.hazard == "laser" then
			-- Emitters on both side walls mark the row.
			for _, side in { -1, 1 } do
				l:sprite("emitter", cx + side * 192, y, 9, { frame = math.floor(clock * 3) % 2 + 1 })
			end
			continue
		end
		l:sprite("vent", x, y, 5, { frame = if hot < 0.35 then 2 else 1 })
		if info.phase == "combat" then
			Fx.glow(l, x, y, 24, hex(zone.color), 0.25 + 0.1 * math.sin(clock * 3 + v.x), 6)
		end
	end
	local mote = clock -- for what hangs in the air
	clock = Clock.now()
	for _, b in Game.barrels do
		local x, y = View.screen(b.x, b.z)
		local lit = b.litAt ~= nil and math.floor(clock * 20) % 2 == 0
		l:sprite("shadow", x, y + 6, 10, { scale = 0.8, alpha = 0.4 })
		l:sprite("barrel", x, y - 4, depth(b.z), { frame = if lit then 2 else 1, sx = if lit then 1.1 else 1 })
	end
	-- Drifting embers, snow or sparks.
	if Settings.fancy == 1 then
		local tint = hex(if info.nightmare then "#ff3d4d" else zone.mote)
		for i = 1, 16 do
			local speed = 5 + i % 4 * 3
			local mx = (i * 97 + mote * speed * (if i % 2 == 0 then 1 else -0.6)) % 384 - 192
			local my = if zone.drift == "side" then (i * 53 + math.sin(mote + i) * 6) % 224 - 112 elseif zone.drift == "down" then (i * 53 + mote * (speed + 4)) % 224 - 112 else 112 - (i * 53 + mote * (speed + 4)) % 224
			l:rect(math.floor(cx + mx + math.sin(mote + i) * 6), math.floor(cy + my), if i % 3 == 0 then 2 else 1, if i % 3 == 0 then 2 else 1, tint, 1570, 0.35 + 0.35 * math.sin(mote * 2 + i))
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
	World.drawGuest(l)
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
	Samurai = { feet = 10, hand = 3, out = 6, size = 36, kick = 0, climb = 0, settle = 0.1, fore = { 0, 0 }, shadow = 0.85, blade = true }, -- see Melee.sword
}
local GUN_SCALE = 0.42
-- The front hand during a reload: progress, then the offset from the magazine. It pulls the old one out and shoves a new one in.
local RELOAD = { { 0.1, 0, 0 }, { 0.25, 0, 16 }, { 0.45, -20, 14 }, { 0.65, 0, 16 }, { 0.85, 0, 2 } }
local CAST, THROW, HURT, FALL, HOP = 0.42, 0.26, 0.16, 0.24, 0.42

local HAS_BACK: { [string]: boolean } = { Dragon = true, Phoenix = true, Railgun = true, Blink = true, Casket = true, Winter = true, Vein = true, Colony = true, Noon = true, Moon = true, Oni = true, Mirror = true }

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

---------------------------------------------------------------- characters you have to find first

-- Whoever waits in this room: see server/Guests.luau. `at` is when their state last changed.
function World.drawGuest(l: any)
	local g = Game.phase.guest
	if not g then
		return
	end
	local now = Clock.now()
	local id, t = g.id, now - (g.at or -99)
	local x, y = View.screen(g.x, g.z)
	local art, size, z = GUN[id], GUN[id].size, depth(g.z)
	local cy = y + art.feet - size / 2
	local color = Game.color(id)
	local face = if Game.pos.X < g.x then -1 else 1
	local function body(anim: string, frame: number, o: any?)
		local more = o or {} :: any
		more.flip = face < 0
		World.body(l, id, anim, frame, nil, x + (more.dx or 0), cy + (more.dy or 0), z, more)
	end
	if id == "Steel" then
		l:sprite("shadow", x, y + art.feet - 1, 10, { sx = 1.1, alpha = 0.4 })
		if g.state == "waiting" or t < 1.1 then
			-- Slumped, dark, and shaking harder and harder once the current is on.
			local on = if g.state == "waiting" then 0 else t / 1.1
			body("up", 1, { dx = if on > 0 then math.random(-1, 1) * (1 + on) else 0, alpha = 1 })
			l:sprite("Steel_up", x, cy, z + 5, { flip = face < 0, white = true, tint = hex("#15131c"), alpha = 0.62 * (1 - on) })
			if on > 0 then
				Fx.glow(l, x, cy, 30 + 50 * on, hex("#8af0ff"), on, 1574)
				if math.random() < 0.4 then
					Fx.sparks(g.x + math.random(-3, 3), g.z - 1, math.random() * 6.28, hex("#8af0ff"), 3)
				end
			else
				if math.random() < 0.012 then
					Fx.sparks(g.x + 1, g.z - 2, math.random() * 6.28, hex("#ffc93c"), 3)
				end
				-- an empty battery, blinking
				local bx, by = math.floor(x), math.floor(cy - size / 2 - 13 + math.sin(now * 2) * 1.5)
				local red = if now % 1 < 0.55 then hex("#ff5a6e") else hex("#5a2430")
				l:rect(bx - 10, by - 5, 19, 11, hex("#0d0a12"), 1560)
				l:rect(bx - 9, by - 4, 17, 9, red, 1561)
				l:rect(bx - 7, by - 2, 13, 5, hex("#0d0a12"), 1562)
				l:rect(bx + 9, by - 2, 2, 5, red, 1561)
				l:rect(bx - 6, by - 1, 2, 3, red, 1563)
			end
		else
			Fx.glow(l, x, y, 46, color, 0.4, 9)
			if t < 1.25 then
				body("up", 1, { flash = 1, tint = WHITE })
			else
				body("taunt", math.floor((t - 1.25) * 10) % 8 + 1)
			end
		end
	elseif id == "Samurai" then
		if g.state == "gone" and t > 0.9 then
			return
		end
		-- He sits on a beam that sticks out of the wall.
		l:rect(math.floor(x) - 20, math.floor(y) + 9, 40, 5, hex("#0d0a12"), 13)
		l:rect(math.floor(x) - 19, math.floor(y) + 10, 38, 3, hex("#7a4a2c"), 14)
		l:rect(math.floor(x) - 19, math.floor(y) + 10, 38, 1, hex("#b07a48"), 15)
		z = 30
		Fx.glow(l, x, cy, 40, color, 0.35 + 0.1 * math.sin(now * 2), 12)
		if g.state == "bow" then
			-- A nod, then he shows what the sword is for.
			body(if t < 0.9 then "tired" else "taunt", if t < 0.9 then (if t > 0.2 and t < 0.75 then 2 else 1) else math.floor((t - 0.9) * 10) % 8 + 1)
		elseif g.state == "gone" then
			body("idle", 1, { alpha = 1 - t / 0.9, dy = -t * 12 })
		else
			body(if now % 8 > 5 then "quirk" else "idle", if now % 8 > 5 then math.floor(now % 8 * 8) % 8 + 1 else math.floor(now * 6) % 6 + 1)
		end
	elseif g.state ~= "duel" or t < 1.3 then
		l:sprite("shadow", x, y + art.feet - 1, 10, { sx = 0.9, alpha = 0.4 })
		Fx.glow(l, x, y, 46, color, 0.35 + 0.1 * math.sin(now * 2), 9)
		if g.state == "beaten" then
			body(if t < 1.6 then "tired" else "taunt", if t < 1.6 then math.floor(now * 2.6) % 2 + 1 else math.floor((t - 1.6) * 10) % 8 + 1)
		elseif g.state == "duel" then
			body("taunt", math.floor(t * 10) % 8 + 1)
		else
			body(if now % 7 > 4.5 then "idle" else "quirk", if now % 7 > 4.5 then math.floor(now * 6) % 6 + 1 else math.floor(now * 5) % 8 + 1)
		end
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
local function drawArm(l: any, core: string, skin: string?, x: number, y: number, hx: number, hy: number, armZ: number, handZ: number?)
	local dx, dy = hx - x, hy - y
	local long = math.sqrt(dx * dx + dy * dy)
	local flip = dx < 0
	local k = math.max(0.35, 1 - 3.5 / math.max(long, 1)) -- the sleeve ends where the fist starts
	l:sprite(core .. "_arm", x + dx * k * 0.5, y + dy * k * 0.5, armZ, { sx = math.clamp(long * k / 11, 0.4, 2.2), rot = math.deg(math.atan2(dy, dx)) + (if flip then 180 else 0), flip = flip, skin = skin })
	if handZ then
		l:sprite(core .. "_hand", hx, hy, handZ, { flip = flip, skin = skin })
	end
end

-- Spike Balls circle at the same angle as on the server, whose clock comes with every snapshot.
local ORBIT, SPIN = 7.5, 2.8
local function drawBalls(l: any, count: number, x: number, z: number)
	local now = Clock.now()
	local turn = (now - (World.lead or 0)) * SPIN
	for i = 1, count do
		local at = turn + i / count * math.pi * 2
		local bx, bz = x + math.cos(at) * ORBIT, z + math.sin(at) * ORBIT
		local sx, sy = View.screen(bx, bz)
		for k = 1, 3 do -- a smear behind it
			local tx, ty = View.screen(x + math.cos(at - k * 0.13) * ORBIT, z + math.sin(at - k * 0.13) * ORBIT)
			l:sprite("mace", tx, ty, depth(bz) - 2, { white = true, tint = hex("#aab6d4"), alpha = 0.26 - k * 0.06, scale = 1 - k * 0.08 })
		end
		local px, py = View.screen(x, z)
		for k = 2, 6 do -- the chain sags a little and trails behind the swing
			local f = k / 7
			local lag = at - (1 - f) * 0.25
			l:sprite("link", px + math.cos(lag) * ORBIT * 4 * f, py + math.sin(lag) * ORBIT * 4 * f + 3 * math.sin(f * math.pi), depth(z + math.sin(lag) * ORBIT * f) - 1, { rot = math.deg(lag) + (if k % 2 == 0 then 0 else 90) })
		end
		l:sprite("shadow", sx, sy + 9, 10, { scale = 0.7, alpha = 0.4 })
		l:sprite("mace", sx, sy, depth(bz) + 1, { frame = math.floor(now * 12) % 2 + 1 })
	end
end

-- Marks and flying ice under someone on Ice Skates.
local function skate(a: any, x: number, z: number, speed: number)
	if not a.skateX then
		a.skateX, a.skateZ = x, z
	end
	local lx, lz = a.skateX, a.skateZ
	local dx, dz = x - lx, z - lz
	local far = math.sqrt(dx * dx + dz * dz)
	if far > 9 then
		a.skateX, a.skateZ = x, z
	elseif far > 1.2 then
		dx, dz = dx / far, dz / far
		Fx.skated(lx, lz, x, z, speed > 20)
		if a.glideX and dx * a.glideX + dz * a.glideZ < 0.88 then
			Fx.spray(x, z, a.glideX, a.glideZ)
			if Clock.now() - (a.scrapedAt or -9) > 0.35 then
				a.scrapedAt = Clock.now()
				Sfx.play("scrap_slide", 0.9, 1.5, x, z)
			end
		end
		a.skateX, a.skateZ, a.glideX, a.glideZ = x, z, dx, dz
	end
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
		if not mine then -- your own come with your state
			a.balls, a.skates = plr:GetAttribute("Balls") or 0, plr:GetAttribute("Skates") or 0
		end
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
		local stepping = now < (a.stepUntil or 0) -- Last Step
		if stepping then
			table.insert(a.trail, { x = nx, z = nz, at = now, facing = a.facing })
		end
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
			local slides = (a.skates or 0) > 0
			if slides then -- long strides, and none at all while coasting
				skate(a, nx, nz, a.speed)
			end
			a.step += dt * 14 * math.clamp(a.speed / 20, 0.6, 1.5) * (if not slides then 1 elseif a.coasting then 0 else 0.45)
			-- Dust where a foot comes down: twice per cycle.
			if not slides and math.floor(a.step / 4) ~= math.floor(step / 4) then
				Fx.puff(nx - math.sign(moveX) * 0.5, nz + 2.3, nil, 0.45)
			end
			step = math.floor(a.step)
		end
		local anim, frame = "idle", math.floor(now * 6) % 6 + 1
		local fists = Melee.gloves(a)
		local cutPose, cutFrame = Melee.pose(a, moving)
		if dashing then
			anim, frame = "dash", math.floor(now * 14) % 2 + 1
		elseif drop < FALL or ((drop < FALL + 0.3 or now - (a.upAt or -9) < 0.35) and not moving) then
			anim, frame = if drop < FALL then "hurt" else "up", 1
		elseif cast < CAST and Art.Frames[core .. "_cast"] then
			anim, frame = "cast", if cast < 0.06 then 1 elseif cast < 0.14 then 2 elseif cast < 0.3 then 3 else 4
		elseif throw < THROW then
			anim, frame = "throw", if throw < 0.08 then 1 else 2
		elseif cutPose and not fists then
			anim, frame = cutPose, cutFrame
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
		local empty = anim == "taunt" or anim == "quirk" or (anim == "cast" and a.shotAt < a.castAt and not g.blade)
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
		if (a.balls or 0) > 0 then
			drawBalls(l, a.balls, nx, nz)
		end
		local rocking = now < (a.guitarUntil or 0) and not turret
		if rocking then
			-- The guitar hangs in front of the body. It jumps with every chord and the right hand never stops.
			local hit = math.max(0, 1 - (now - (a.chordAt or -9)) / 0.18)
			local lean = -16 - 14 * hit + math.sin(now * 9) * 3
			local rot, scale = lean * a.facing, 0.68
			local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
			local cx, gy2 = x + a.facing * 3 + bx * 0.5, y + 3 + by - lift - hit * 3
			local function on(px: number, py: number): (number, number)
				return cx + (px * a.facing * c - py * s) * scale, gy2 + (px * a.facing * s + py * c) * scale
			end
			l:sprite("guitar", cx, gy2, bodyZ + 5, { flip = flipped, rot = rot, scale = scale, alpha = alpha })
			local strum = math.sin(now * 34) * 5
			local fx, fy = on(9 + math.floor(now * 5) % 3 * 4, 0)
			drawArm(l, core, skin, x + a.facing * 4, y - 3 + by - lift, fx, fy, bodyZ + 4, bodyZ + 6)
			local hx, hy = on(-10, -1 + strum)
			drawArm(l, core, skin, x - a.facing * 4, y - 3 + by - lift, hx, hy, bodyZ + 6, bodyZ + 7)
			muzzleX, muzzleY = on(24, -1)
			if math.random() < dt * 12 then
				local side, kind = math.random() - 0.5, math.random(1, 2)
				Fx.extra(0.6, function(l2, t)
					local sx, sy = View.screen(nx, nz)
					l2:sprite(`note_{kind}`, sx + side * 40 * (0.4 + t), sy - 18 - t * 22, 1604, { rot = side * 60 * t, scale = 0.7, tint = Game.color(core), alpha = 1 - t })
				end)
			end
			a.busyAt = now
		end
		a.skin = skin
		if g.blade and Melee.super(a) then
			Melee.aura(l, a, x, cy, z, bx, by, if bodyFlip then -1 else 1, skin, mine)
		end
		if (g.blade or fists) and not turret and not rocking then
			-- A sword or gloves instead of a gun: see Melee.
			if not empty then
				local state = if mine then Game.state else nil
				local hands = {
					x = x + bx * 0.6, y = y - 3 + by - lift, z = z, facing = a.facing, moving = moving or dashing, alpha = alpha, skin = skin, dt = dt, quiet = Game.phase.phase ~= "combat",
					rage = if state then (state.rage or 0) / 100 else a.heat or 0, fury = if state then state.fury or 0 else 0,
				} :: any
				function hands.arm(hx: number, hy: number, armZ: number, handZ: number?)
					drawArm(l, core, skin, x + bx * 0.6 + a.facing * 2, y - 3 + by - lift, hx, hy, armZ, handZ)
				end
				(if fists then Melee.fists else Melee.sword)(l, a, hands)
			end
			a.heat = math.max(0, (a.heat or 0) - dt * 0.12)
		elseif (not empty or turret) and not rocking then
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
		local gunShot = not g.blade and not fists
		if shot < 0.07 and gunShot then
			Fx.glow(l, muzzleX, muzzleY, 40, Game.color(core), 0.75 * (1 - shot / 0.07), 1586)
		end
		if shot < 0.06 and gunShot then
			local big = if core == "Steel" then 0.75 else 1
			l:sprite("muz_" .. core, muzzleX + math.cos(a.aim) * 4, muzzleY + math.sin(a.aim) * 4, 1596, { frame = shot / 0.02 + 1, rot = math.deg(a.aim), sx = big, sy = big })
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

---------------------------------------------------------------- stopped time

World.LIFT = 700 -- above enemies and cover, below shots: players are drawn up there, in color, while the rest stands still
local stopAt, stopTime, stopKey, wasStopped, thawAt, ticked = -9, 1, nil :: any, false, -9, 0
function World.stopTime(key: any, time: number)
	local a = actor(key)
	if Clock.stopped() <= 0 then
		stopAt = Clock.now()
	end
	Clock.stopFoes(time)
	stopTime, stopKey, ticked = Clock.now() + Clock.stopped() - stopAt, key, 0
	Fx.tick(a.x, a.z, false)
end

-- The room goes grey under a big clock whose hand runs around once.
function World.drawStop(l: any)
	local now, left = Clock.now(), Clock.stopped()
	if left <= 0 then
		if wasStopped then
			wasStopped, thawAt = false, now
			local a = actor(stopKey)
			Fx.tick(a.x, a.z, true)
			Sfx.play("teleport", 1.2, 1.3)
		end
	else
		wasStopped = true
	end
	local k = if left > 0 then math.min(1, (now - stopAt) / 0.14) else math.max(0, 1 - (now - thawAt) / 0.16)
	if k <= 0 then
		return
	end
	k = math.floor(k * 5 + 0.5) / 5
	l:rect(-10, -10, Draw.width + 20, Draw.height + 20, hex("#6f7890"), World.LIFT - 10, 0.5 * k)
	l:rect(-10, -10, Draw.width + 20, Draw.height + 20, hex("#0c1024"), World.LIFT - 9, 0.34 * k)
	local x, y, z = View.x, View.y, World.LIFT - 8
	local size = 0.7 + 0.3 * k
	l:sprite("dial", x, y, z, { scale = size * 1.3, tint = hex("#dff4ff"), alpha = 0.4 * k })
	if left <= 0 then
		return
	end
	local part = math.clamp((now - stopAt) / stopTime, 0, 1)
	-- Steps like a real second hand, with a little overshoot.
	local steps = 24
	local whole = math.floor(part * steps)
	local turn = (whole + math.min(1, (part * steps - whole) * 5)) / steps * math.pi * 2 - math.pi / 2
	local c, s = math.cos(turn), math.sin(turn)
	for i = 0, whole do -- what has run out so far
		local a = i / steps * math.pi * 2 - math.pi / 2
		l:rect(math.floor(x + math.cos(a) * 66) - 2, math.floor(y + math.sin(a) * 66) - 2, 5, 5, hex("#5ff0ff"), z + 1, 0.75)
	end
	l:line(x - c * 14, y - s * 14, x + c * 82, y + s * 82, 7, hex("#0d0a12"), z + 1, 0.7)
	l:line(x - c * 13, y - s * 13, x + c * 80, y + s * 80, 4, WHITE, z + 2, 0.9)
	l:rect(x - 5, y - 5, 10, 10, hex("#0d0a12"), z + 3)
	l:rect(x - 3, y - 3, 6, 6, hex("#5ff0ff"), z + 4)
	-- the countdown, and a tick each second that hurries at the end
	local beat = if left > 1 then math.ceil(left) else 1 - math.ceil(left * 4) / 10
	if beat ~= ticked then
		ticked = beat
		Sfx.play("tick", 2, if left > 1 then 0.8 else 1.2)
	end
	local pop = 1 - math.min(1, (math.ceil(left) - left) / 0.12)
	l:text(string.format("%.1f", left), x, y - 58 - pop * 3, 1720, if left > 1 then WHITE else hex("#ff8a96"), { align = "c", size = 3 })
end

---------------------------------------------------------------- enemies

function World.add(info: any)
	local def = Game.Enemies[info.kind]
	local e: any = {
		id = info.id, kind = info.kind, def = def, elite = info.elite, radius = def.radius * (if info.elite then Game.Enemies.Elite.scale else 1) * (if info.mini then 0.7 else 1),
		small = info.small, mini = info.mini, trait = info.trait, bounty = info.bounty, x = info.x, z = info.z, face = 0, facing = 1, hp = 1, flags = 0, status = 0, samples = {}, flashUntil = 0, born = Clock.now(), seed = math.random() * 10, moved = 0, trail = {},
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

local FEET, BOSS_FEET = 10, 25 -- where feet sit below the center on the ground
local LOW = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled -- phones get fewer pieces

-- How large an enemy is drawn.
local function bulk(e: any): number
	return (if e.bounty then 2 elseif e.elite then 1.5 else 1) * (if e.mini then 0.68 else 1)
end

-- Big hits hold every enemy still for a blink. Only the picture: bullets, warnings and the game itself keep running.
local heldAt, heldUntil = -9, -9
function World.hold(time: number)
	local now = Clock.now()
	if now > heldUntil + 0.3 then
		heldAt, heldUntil = Clock.foe(), now + time
	end
end

-- How each one falls apart. cut: columns and rows its picture breaks into. flutter: the pieces drift down. wet: color of the lumps.
local DEATHS: { [string]: any } = {
	Chaser = { cut = { 3, 2 }, wet = "#d8455f" }, Spitter = { cut = { 2, 2 }, wet = "#b4ff4a" },
	Shooter = { cut = { 3, 3 }, metal = 3 }, Charger = { cut = { 4, 2 }, metal = 5 }, Orbiter = { cut = { 3, 2 }, metal = 3 }, Exploder = { cut = { 3, 2 }, metal = 1, boom = 5 },
	Sludge = { wet = "#7fc93a", melt = true }, Drifter = { cut = { 2, 2 }, metal = 1, wet = "#c05af0" },
	Scarab = { cut = { 2, 2 }, wet = "#5fe0c8" }, Stinger = { cut = { 4, 2 }, wet = "#b4ff4a" }, Buzzer = { cut = { 2, 2 }, wet = "#ffc62e" },
	Prickler = { cut = { 1, 4 }, leaves = 5 }, Thorn = { cut = { 2, 3 }, leaves = 9 },
	Dummy = { cut = { 2, 3 }, chips = "#f0d070" },
	Dealer = { cut = { 3, 3 }, flutter = true }, Roller = { cut = { 2, 2 }, chips = "#fff6e6" },
}
local GRAVITY = 420 -- art pixels

-- Breaks a picture into flying pieces that bounce once, lie still and blink out.
local function shatter(name: string, frame: number, flip: boolean, wide: number, tall: number, x: number, z: number, lift: number, cut: { number }, dx: number, dz: number, o: any)
	local art = Art.Frames[name]
	local cols, rows = cut[1], cut[2]
	local w, h = art[2] / 2 * wide, art[3] / 2 * tall
	local pieces = {}
	for i = 0, cols * rows - 1 do
		local ox, oy = ((i % cols + 0.5) / cols - 0.5) * w * (if flip then -1 else 1), ((i // cols + 0.5) / rows - 0.5) * h
		local up = (o.up or 95) * (0.55 + math.random() * 0.75) - oy * 1.5
		local high = math.max(0, h / 2 - oy - h / rows * 0.3) + lift
		if o.flutter then
			table.insert(pieces, { i = i, ox = ox, oy = oy, vx = ox * 2.4 + dx * 40 + (math.random() - 0.5) * 60, high = high + up * 0.16, t1 = 0.55 + math.random() * 0.35, t2 = 0, h2 = 0, vz = dz * 25 + (math.random() - 0.5) * 30, spin = (math.random() - 0.5) * 300, flutter = math.random() * 6 + 1 })
		else
			up = math.max(30, up)
			local land = (up + math.sqrt(up * up + 2 * GRAVITY * high)) / GRAVITY
			local hop = math.min(60, (GRAVITY * land - up) * 0.3)
			table.insert(pieces, { i = i, ox = ox, oy = oy, vx = ox * (3 + math.random() * 2) + dx * 75 * (0.5 + math.random()), vz = dz * 60 + (math.random() - 0.5) * 45, up = up, high = high, t1 = land, t2 = 2 * hop / GRAVITY, hop = hop, spin = (if ox + dx * 20 >= 0 then 1 else -1) * (200 + math.random() * 420) })
		end
	end
	local time, wait = o.time or 1.2, o.wait or 0
	local foot = h / 2 + lift -- from the middle of the picture down to the floor
	Fx.run(time + wait, function(l, t)
		local s = t * (time + wait) - wait
		if s < 0 then
			return
		end
		local sx, sy = View.screen(x, z)
		for _, p in pieces do
			local moving = math.min(s, p.t1 + p.t2)
			local high
			if p.flutter then
				local k = moving / p.t1
				high = p.high * (1 - k * k) + (if k < 0.35 then math.sin(k / 0.35 * math.pi) * 10 else 0)
			elseif s < p.t1 then
				high = p.high + p.up * s - GRAVITY / 2 * s * s
			else
				local b = math.min(s - p.t1, p.t2)
				high = p.hop * b - GRAVITY / 2 * b * b
			end
			local rest = s >= p.t1 + p.t2
			if rest and s > time - 0.25 and math.floor(s * 24) % 2 == 0 then
				continue
			end
			local slow = 1 - (1 - math.min(1, moving / 0.9)) ^ 2
			local sway = if p.flutter then math.sin(moving * 9 + p.flutter) * 5 else 0
			l:sprite(name, sx + p.ox + p.vx * slow * 0.45 + sway, sy + foot + p.vz * slow * 0.45 - math.max(0, high) - 2, if rest then 7 elseif o.z then o.z else 1210, {
				frame = frame, flip = flip, sx = wide, sy = tall, rot = p.spin * moving + (if p.flutter then sway * 8 else 0), cut = { cols, rows, p.i }, tint = o.tint, white = o.flash and s < 0.05 or false,
			})
		end
	end)
end

local function bossCorpse(e: any, x: number, z: number, dx: number, dz: number)
	local worm = e.kind == "SandWorm"
	local name, flip = e.kind .. "_wind", e.facing < 0 and e.kind ~= "Motherboard" and e.kind ~= "LadyLuck"
	local art = Art.Frames[name]
	local w, h, color = art[2] / 2, art[3] / 2, hex(e.def.color)
	local time = Fx.BossTime
	Fx.bossDeath(x, z, color, worm)
	Fx.run(time, function(l, t)
		local sx, sy = View.screen(x, z)
		local s, shake = t * time, 1 + t * 2.5
		local cx, cy = sx + math.floor(math.sin(s * 70) * shake + 0.5), sy + BOSS_FEET - h / 2
		l:sprite("shadow", sx, sy + BOSS_FEET, 10, { scale = 2.6, alpha = 0.4 })
		if worm then
			-- Crumbles from the head down, every slice running out as sand.
			for row = 0, 7 do
				local left = 1 - math.clamp((t * 9.5 - row * 1.05) / 1.6, 0, 1)
				if left > 0 then
					local y = cy + ((row + 0.5) / 8 - 0.5) * h + t * 8
					l:sprite(name, cx + math.sin(s * 50 + row) * shake * 0.6, y + (1 - left) * h / 16, depth(z), { flip = flip, cut = { 1, 8, row }, sx = 1 + (1 - left) * 0.5, sy = left, tint = WHITE:Lerp(hex("#d8aa68"), math.min(1, t * 1.6)) })
					if left < 1 then
						for _ = 1, 2 do
							Fx.bit(x + (math.random() - 0.5) * w * 0.2, z + (y - sy) / 4, hex(if math.random() < 0.5 then "#d8aa68" else "#a87840"), 9, 4, 6)
						end
					end
				end
			end
			return
		end
		local lean = math.sin(s * 23) * 3 * t
		l:sprite(name, cx, cy, depth(z), { frame = math.floor(s * 12) % 2 + 1, flip = flip, rot = lean })
		if e.kind == "LadyLuck" then
			World.drawReels(l, e, cx, cy, depth(z), 0.5, 0.5, false)
		end
		-- white flicker that turns solid right before it goes
		if t > 0.86 or Settings.flash == 1 and math.floor(s * 16) % 3 == 0 then
			l:sprite(name, cx, cy, depth(z) + 3, { frame = math.floor(s * 12) % 2 + 1, flip = flip, rot = lean, white = true, alpha = if t > 0.86 then 1 else 0.55 })
		end
		Fx.glow(l, cx, cy, 80, color, 0.3 + t * 0.6, 1574)
	end)
	if not worm then
		shatter(name, 1, flip, 1, 1, x, z, 0, { 5, 4 }, dx * 0.4, dz * 0.4, { wait = time, time = 2, up = 190, flash = true, z = 1598 })
	end
	Fx.mark("splat", x, z, hex(if worm then "#a87840" else "#16121c"), 2.8, 0.6)
end

function World.corpse(e: any, x: number, z: number)
	local dx, dz = x - Game.pos.X, z - Game.pos.Z
	local d = math.max(1, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / d, dz / d
	if e.def.ai == "duel" then
		World.hold(0.12) -- he is not dead, just out of breath: see drawGuest
		return
	end
	if e.def.boss then
		World.hold(0.12)
		bossCorpse(e, x, z, dx, dz)
		return
	end
	local how = DEATHS[e.kind] or { cut = { 3, 2 }, metal = 2 }
	local scale, flip, color = bulk(e), e.facing < 0, hex(e.def.color)
	local name, tall = e.kind .. "_wind", Art.Frames[e.kind .. "_wind"][3] / 2 * bulk(e)
	local lift = if e.def.float then 6 else 0
	local frozen, burning = e.flags // 2 % 2 == 1, e.flags % 2 == 1
	local big = e.elite or e.bounty
	-- The blow: a white, stretched still of the body. Then it goes to pieces.
	local still = if big then 0.11 else 0.045
	Fx.run(still, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("shadow", sx, sy + FEET * scale, 10, { scale = e.radius / 1.9, alpha = 0.4 })
		l:sprite(name, sx + dx * 4 * t, sy + FEET * scale - tall / 2 - lift + dz * 3 * t, depth(z), { frame = 2, flip = flip, sx = scale * 1.12, sy = scale * 0.92, white = Settings.flash == 1 })
	end)
	local wx, wz = x + dx * 0.8, z + (FEET * scale - tall / 2) / 4 + dz * 0.6 -- middle of the picture
	if big then
		World.hold(0.08)
		View.addShake(0.45)
		View.kick(math.atan2(dz, dx), 5)
		local edge = hex("#ffc93c")
		for _, trait in Game.Enemies.Traits do
			if trait.id == e.trait then
				edge = hex(trait.color)
			end
		end
		Fx.run(0.45 + still, function(l, t)
			local k = (t * (0.45 + still) - still) / 0.45
			if k > 0 then
				local sx, sy = View.screen(x, z)
				l:sprite("ring", sx, sy, 1599, { scale = 0.4 + 2 * (1 - (1 - k) ^ 3), tint = edge, alpha = 1 - k })
				l:sprite("ring", sx, sy, 1599, { scale = 0.3 + 1.2 * (1 - (1 - k) ^ 3), tint = WHITE, alpha = 0.8 * (1 - k) })
			end
		end)
		Fx.blast(x, z, e.radius * 2.2, "boom", still)
		for _ = 1, 10 do
			Fx.bit(x, z, edge, 26, 4, 20)
		end
	else
		View.addShake(0.1)
		View.kick(math.atan2(dz, dx), 1.2)
	end
	local cut = how.cut or { 3, 2 }
	if e.slicedAt and Clock.now() - e.slicedAt < 0.4 and not how.flutter then
		cut = { 1, 2 } -- a blade did this
	end
	if #cut == 2 and cut[1] * cut[2] > 6 and LOW then
		cut = { 2, 2 }
	end
	if frozen then
		-- Frozen solid: it breaks like glass.
		shatter(name, 2, flip, scale, scale, wx, wz, lift, if LOW then { 2, 2 } else { 4, 3 }, dx * 0.5, dz * 0.5, { wait = still, time = 0.9, up = 80, tint = hex("#9fe8ff") })
		Fx.impact("Frost", x, z, 0, true)
		for _ = 1, 8 do
			Fx.bit(x, z, hex(if math.random() < 0.5 then "#e9fbff" else "#5fc4f0"), 20, 3)
		end
		Fx.mark("splat", x, z, hex("#bfeeff"), e.radius / 2.6, 0.35)
		return
	end
	if how.melt then
		-- Bursts and drops flat into a puddle.
		local dark = color:Lerp(Color3.new(0, 0, 0), 0.6)
		Fx.run(still + 0.3, function(l, t)
			local k = (t * (still + 0.3) - still) / 0.3
			if k > 0 then
				local sx, sy = View.screen(x, z)
				local flat = 1 - (1 - k) ^ 3
				local high = scale * (1 - 0.88 * flat)
				l:sprite(name, sx, sy + FEET * scale - tall / scale * high / 2, depth(z), { frame = 2, flip = flip, sx = scale * (1 + 1.1 * flat), sy = high, alpha = if k > 0.75 then (1 - k) * 4 else 1 })
			end
		end)
		Fx.mark("splat", x, z + 1.5, dark, e.radius / 2, 0.55) -- darker than a slime pool, which slows you
	else
		shatter(name, 2, flip, scale, scale, wx, wz, lift, cut, dx, dz, { wait = still, time = if how.flutter then 1.5 else 1.15, up = if how.metal then 105 else 85, flutter = how.flutter, tint = if burning then hex("#6a5048") else nil })
		Fx.mark("splat", x, z, if how.wet then hex(how.wet):Lerp(Color3.new(0, 0, 0), 0.5) else hex("#16121c"), e.radius / 2.4, 0.55)
	end
	if how.wet then
		for _ = 1, if how.melt then 9 else 4 do
			Fx.gob(x, z, hex(how.wet), if how.melt then 9 else 7, 70)
		end
	end
	if how.metal then
		if not big then
			Fx.blast(x, z, how.boom or e.radius * 1.5, "boom", still)
		end
		for i = 1, how.metal do
			local a, v, spin = i / how.metal * 6.283 + math.random(), 5 + math.random() * 5, math.random() * 700
			Fx.extra(0.5, function(l, t)
				local sx, sy = View.screen(x + (math.cos(a) * v + dx * 3) * t, z + (math.sin(a) * v * 0.7 + dz * 2) * t)
				l:sprite(`scrap_{i % 3 + 1}`, sx, sy - 74 * t * (1 - t) - 4 * (1 - t), 1210, { rot = spin * t, scale = 0.8, alpha = if t > 0.8 then (1 - t) * 5 else 1 })
			end)
		end
		Fx.smoke(x, z, hex("#5a5560"), 1, 0.9, 0.1)
	end
	for _ = 1, how.leaves or 0 do
		local a, v, fall, turn = math.random() * 6.283, 2 + math.random() * 6, 0.7 + math.random() * 0.6, math.random() * 6
		Fx.extra(fall, function(l, t)
			local k = 1 - (1 - t) ^ 2
			local sx, sy = View.screen(x + math.cos(a) * v * k, z + math.sin(a) * v * 0.6 * k)
			l:sprite("leaf", sx + math.sin(t * 9 + turn) * 5, sy - 26 * math.sin(math.min(1, t * 1.15 + 0.12) * math.pi) - 2, 1210, { frame = math.floor(t * 9 + turn) % 2 + 1, rot = math.sin(t * 9 + turn) * 50, alpha = if t > 0.85 then (1 - t) * 6 else 1 })
		end)
	end
	if how.chips then
		for _ = 1, 9 do
			Fx.bit(x, z, hex(how.chips), 18, 4)
		end
	end
	for _ = 1, 5 do
		Fx.bit(x, z, color, 16, 3)
	end
	if burning then
		for _ = 1, 6 do
			Fx.bit(x, z, hex(if math.random() < 0.5 then "#ffc14d" else "#ff6a2b"), 6, 3, 24)
		end
		Fx.smoke(x, z, hex("#4a4042"), 1.1, 1)
	end
end

function World.remove(id: number, x: number?, z: number?)
	local e = World.enemies[id]
	if not e then
		return
	end
	World.enemies[id] = nil
	Fx.tops[id] = nil
	if World.boss == e then
		World.boss = nil
	end
	if x and z then
		-- Fall where it was last seen, not where the server already has it.
		local near = e.shownX and math.abs(e.shownX - x) + math.abs(e.shownZ - z) < 8
		World.corpse(e, if near then e.shownX else x, if near then e.shownZ else z)
	end
end

function World.clearEnemies()
	table.clear(World.enemies)
	World.boss = nil
end

-- Matches the layout written in server/Main.server.luau.
function World.snapshot(b: buffer)
	-- Stamped with the server's clock, so packets that arrive unevenly still play back evenly. `lead` turns its time into ours:
	-- it follows the fastest packets, and slowly gives in when the connection really got slower.
	local sentAt = buffer.readu32(b, 0) / 1000
	local lead = Clock.now() - sentAt
	if not World.lead or math.abs(lead - World.lead) > 1 or lead < World.lead then
		World.lead = lead
	else
		World.lead += (lead - World.lead) * 0.05
	end
	local now = sentAt + World.lead
	for at = 4, buffer.len(b) - 10, 10 do
		local e = World.enemies[buffer.readu16(b, at)]
		local newest = if e then e.samples[#e.samples] else nil
		if e and not (newest and newest.sent >= sentAt and newest.sent < sentAt + 1) then -- packets can overtake each other
			table.insert(e.samples, { sent = sentAt, t = if newest then math.max(newest.t + 0.001, now) else now, x = buffer.readi16(b, at + 2) / 100, z = buffer.readi16(b, at + 4) / 100 })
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

-- (dx, dz) is the way the shot was going and push how far it shoves the picture, in art pixels.
function World.flash(e: any, dx: number?, dz: number?, push: number?)
	local now = Clock.now()
	-- The same hit reports twice: when your shot lands and when the server agrees. Fast guns would keep targets solid white.
	if now - (e.squashAt or -9) > 0.09 then
		e.squashAt = now
		if now > e.flashUntil + (if e.def.boss then 0.16 else 0.07) then
			e.flashUntil = now + 0.05
		end
	end
	if dx and dz and push then
		local most = if e.def.boss then 1.5 elseif e.def.ai == "root" then 2 elseif e.elite then 4 else 7
		local x, z = (e.pushX or 0) + dx * push, (e.pushZ or 0) + dz * push
		local size = math.sqrt(x * x + z * z)
		local fit = if size > most then most / size else 1
		e.pushX, e.pushZ = x * fit, z * fit
	end
end

-- How far below the middle of the sprite the feet are drawn.
local DROP, BOSS_DROP = 13, 35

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
			if Clock.stopped() <= 0 then
				e.moved += math.abs(x - e.x) + math.abs(z - e.z)
			end
			e.x, e.z = x, z
		end
	end
end

-- Lady Luck's three reels. When she plays, they spin and stop one after the other on the number of rings that are coming. After the
-- last ring the outer two spin back to being eyes; the middle one keeps what she rolled.
local REEL = { [1] = 1, [2] = 2, [3] = 3, [4] = 4, [7] = 5 }
function World.drawReels(l: any, e: any, cx: number, cy: number, z: number, sx: number, sy: number, frozen: boolean)
	local now = Clock.foe()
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
	local clock = Clock.now()
	local held = clock < heldUntil
	local now = if held then heldAt else Clock.foe() -- how far along they are in what they do. `clock` is for what happens to them
	local info = Game.phase
	for _, e in World.enemies do
		-- Where it is shown: shoved by hits, and catching up after a hold.
		local dt = clock - (e.drawnAt or clock)
		local fade = math.exp(-dt * 16)
		e.drawnAt = clock
		e.pushX, e.pushZ = (e.pushX or 0) * fade, (e.pushZ or 0) * fade
		if held and e.shownX then
			e.lagX, e.lagZ = e.shownX - e.x, e.shownZ - e.z
		else
			e.lagX, e.lagZ = (e.lagX or 0) * fade, (e.lagZ or 0) * fade
		end
		if math.abs(e.lagX) + math.abs(e.lagZ) > 5 then -- it teleported
			e.lagX, e.lagZ = 0, 0
		end
		e.shownX, e.shownZ = e.x + e.lagX, e.z + e.lagZ
		local x, y = View.screen(e.shownX, e.shownZ)
		x += e.pushX
		y += e.pushZ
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
				if clock < e.flashUntil then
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
		local duel = e.def.ai == "duel" -- drawn like the player he turns into
		if duel then
			boss = false
			feet, art, scale = GUN.Blood.feet, GUN.Blood.size, 1.12
			local going = e.moved ~= e.wasMoved
			e.wasMoved = e.moved
			name = if charging then "Blood_dash" elseif going then "Blood_run" else "Blood_idle"
			frame = if charging then math.floor(now * 14) % 2 + 1 elseif going then math.floor(now * 13) % 8 + 1 else math.floor(now * 6) % 6 + 1
			if charging then
				table.insert(e.trail, { x = e.shownX, z = e.shownZ, at = clock, flip = e.facing < 0 })
			end
			for i = #e.trail, 1, -1 do
				local tr = e.trail[i]
				local t = (clock - tr.at) / 0.3
				if t >= 1 then
					table.remove(e.trail, i)
				else
					local tx, ty = View.screen(tr.x, tr.z)
					l:sprite("Blood_dash", tx, ty + feet * scale - art * scale / 2, depth(tr.z) - 3, { flip = tr.flip, white = true, tint = hex("#ff3a5a"), alpha = 0.5 * (1 - t), scale = scale })
				end
			end
		end
		local hover = e.def.float or e.kind == "Motherboard"
		local float = if not hover then 0 elseif boss then math.sin(now * 2) * 3 - 5 else math.sin(now * 3 + e.seed) * 2 - 6
		local cy = y + feet * scale - art * scale / 2 + float
		local cx = x + (if wind and not frozen then math.floor(math.sin(now * 60) + 0.5) else 0)
		local z = depth(e.z)
		-- Pop up out of the floor on spawn.
		local grow = math.clamp((clock - e.born) / 0.24, 0, 1)
		grow = if grow < 0.5 then grow * 2.5 else 1.25 - 0.25 * math.sin((grow - 0.5) * math.pi)
		local flip = e.facing < 0 and e.kind ~= "Motherboard" and e.kind ~= "LadyLuck"
		-- squash when hit, stretch while winding up
		local sq = math.max(0, 1 - (clock - (e.squashAt or -9)) / 0.12) * (if boss then 0.05 else 0.16) + (if wind and not frozen then math.sin(now * 40) * 0.04 else 0)
		local wide, tall = scale * (1 + sq), scale * grow * (1 - sq)
		if e.roseAt and now - e.roseAt < 0.35 then -- bursting out of the sand
			local t = (now - e.roseAt) / 0.35
			tall *= math.min(1, t * 1.7) * (1 + 0.25 * math.sin(t * math.pi))
			cy += art * scale * (1 - math.min(1, t * 1.7)) * 0.42
		end
		local lean = 0
		if frozen then
			lean = 0
		elseif duel then
			lean = if wind then -3 * e.facing else 0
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
		if duel then -- a revolver in each hand
			Fx.glow(l, x, y, 50, hex("#ff3a5a"), if e.hp < 0.5 then 0.6 else 0.4, 9)
			local ax, ay = math.cos(e.face), math.sin(e.face)
			local kick = math.max(0, 1 - (now - (e.shotAt or -9)) / 0.12)
			for hand = -1, 1, 2 do
				local back = if hand == (e.hand or 1) then kick * 4 else 0
				local gx, gy = cx + ax * (11 - back) - ay * hand * 5, cy + 7 + ay * (8 - back) + ax * hand * 3
				local rot = math.deg(e.face) + (if e.facing < 0 then 180 + kick * 14 else -kick * 14)
				l:sprite("hud_Blood", gx, gy, if hand < 0 then z - 2 else z + 3, { flip = e.facing < 0, rot = rot, scale = GUN_SCALE * 0.9 })
				if kick > 0.5 and back > 0 then
					l:sprite("muz_Blood", gx + ax * 15, gy + ay * 15, 1596, { frame = 1, rot = math.deg(e.face) })
				end
			end
		end
		Fx.tops[e.id] = y - cy + art * scale / 2
		if e.kind == "LadyLuck" then
			World.drawReels(l, e, cx, cy, z, wide / 2, tall / 2, frozen)
		end
		if clock < e.flashUntil then
			l:sprite(name, cx, cy, z + 2, { frame = frame, flip = flip, sx = wide, sy = tall, rot = lean, white = true, alpha = (if boss then 0.45 else 0.85) * (if Settings.flash == 1 then 1 else 0.3) })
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
		if e.elite or (not boss and not duel and e.hp < 1) then
			local w = if e.elite then 24 else 14
			local top = math.floor(cy - art * scale / 2 - 3)
			l:rect(math.floor(x - w / 2) - 1, top - 1, w + 2, 4, hex("#0d0a12"), 1560)
			l:rect(math.floor(x - w / 2), top, math.max(1, math.floor(w * e.hp)), 2, hex(if e.elite then "#ffc93c" else "#ff5a6e"), 1561)
		end
	end
end

return World
