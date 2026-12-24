-- Everything that is swung instead of fired: the sword, its cuts, the super, Last Step and the boxing gloves.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local Clock = require(script.Parent.Clock)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local hex = Draw.hex

local Melee = {}
local WHITE = Color3.new(1, 1, 1)
local ARC, WAVE = 1580, 1581 -- below every enemy bullet
local STAND = 0.35 -- seconds he stays in the last pose of a cut
local START = 0.62 -- when the super's sound bursts

-- His green, or what his skin makes of it.
local tones: { [string]: Color3 } = {}
function Melee.tone(skin: string?): Color3
	local s = Game.Skins.get(skin)
	if not s then
		return Game.color("Samurai")
	end
	if not tones[s.id] then
		local to = if s.all then { s.all[1], s.all[2], 1 } else { s.swap[1][3], math.min(1, 0.61 * s.swap[1][4]), math.min(1, 0.88 * s.swap[1][5]) }
		tones[s.id] = Color3.fromHSV(to[1] / 360, to[2], to[3])
	end
	return tones[s.id]
end

function Melee.super(a: any): boolean
	return Clock.now() < (a.superUntil or 0)
end

function Melee.gloves(a: any): boolean
	return Clock.now() < (a.glovesUntil or 0)
end

---------------------------------------------------------------- cuts and punches

-- d: the `swing` event: aim, n (1-3), reach, arc, super, fist. a: who swings.
function Melee.swing(a: any, d: any, skin: string?, mine: boolean)
	local now = Clock.now()
	local heavy = d.n == 3
	-- The picture has to be done before the next swing starts.
	local since = now - (a.shotAt or -9)
	local time = math.clamp(if since < 0.7 then since * 0.85 else 9, 0.09, if d.fist then 0.17 elseif heavy then 0.27 else 0.2)
	a.aim, a.shotAt = d.aim, now
	a.swing = { at = now, time = time, aim = d.aim, n = d.n, fist = d.fist, super = d.super, side = (if math.cos(d.aim) >= 0 then 1 else -1) * (if d.n == 2 then -1 else 1), arc = math.rad(d.arc) }
	a.heat = math.min(1, (a.heat or 0) + 0.06) -- only a guess, for other players
	local loud = if mine then 1 else 0.4
	if d.fist then
		Sfx.play("slash_" .. d.n, 0.45 * loud, 0.62, a.x, a.z)
		return
	end
	Sfx.play("slash_" .. d.n, (if d.super then 0.75 else 1) * loud, if d.super then 1.18 else 1, a.x, a.z)
	local sw = a.swing
	local flip = sw.side < 0
	local rot = math.deg(d.aim) + (if flip then 180 else 0)
	local name, scale = if heavy then "Samurai_heavy" else "Samurai_slash", d.reach / 10 * 2
	for echo = 0, if d.super then 1 else 0 do
		local wait = echo * 0.05
		Fx.run(time * 1.25 + wait, function(l, t)
			local k = (t * (time * 1.25 + wait) - wait) / (time * 1.25)
			if k > 0 then
				local x, y = View.screen(a.x, a.z)
				l:sprite(name, x, y - 3, ARC - echo, { frame = k * 5 + 1, rot = rot, flip = flip, scale = scale * (1 + echo * 0.12 + k * 0.05), skin = skin, alpha = (if mine then 0.95 else 0.6) * (if echo > 0 then 0.45 else 1) })
			end
		end)
	end
	if mine then
		View.kick(d.aim, if heavy then 4 else 1.5)
		if heavy and not d.super then
			View.addShake(0.25)
		end
	end
	if heavy then -- the ground feels it too
		for i = -1, 1 do
			local s = d.aim + i * sw.arc * 0.32
			Fx.puff(a.x + math.cos(s) * d.reach * 0.8, a.z + math.sin(s) * d.reach * 0.8 + 1, nil, 0.8)
		end
	end
end

-- What your own swing touches, the same way the server works it out. Only for show: the server does the damage.
function Melee.hits(enemies: { [any]: any }, x: number, z: number, d: any): { any }
	local list, least = {}, math.cos(math.rad(d.arc / 2))
	local ax, az = math.cos(d.aim), math.sin(d.aim)
	local cover = Game.Rooms.cover(Game.boxes)
	for _, e in enemies do
		local dx, dz = e.x - x, e.z - z
		local far = math.sqrt(dx * dx + dz * dz)
		if not e.hidden and far < d.reach + e.radius and (far < e.radius + 2.5 or (dx * ax + dz * az) / far > least) and not Game.Geo.cast(x, z, e.x, e.z, cover, 0, Game.Tuning.Half) then
			table.insert(list, e)
		end
	end
	return list
end

function Melee.mark(a: any, e: any, d: any, mine: boolean)
	local dx, dz = e.x - a.x, e.z - a.z
	local far = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	local x, z = e.x - dx / far * e.radius * 0.5, e.z - dz / far * e.radius * 0.5
	if d.fist then
		local big = d.n == 3
		Fx.extra(0.18, function(l, t)
			local sx, sy = View.screen(x, z)
			l:sprite("hit_crit", sx, sy - 3, 1589, { frame = t * 4 + 1, scale = if big then 1.2 else 0.75, rot = d.n * 30 })
		end)
		Fx.sparks(x, z, d.aim, hex("#ffe27a"), if big then 4 else 2)
		return
	end
	local side = if a.swing then a.swing.side else 1
	Fx.impact("Samurai", x, z, d.aim + side * math.pi / 2.6, mine)
	Fx.sparks(x, z, d.aim + side * math.pi / 2, Melee.tone(a.skin), if d.n == 3 then 4 else 2)
	e.slicedAt = Clock.now()
end

-- A cut that leaves the blade.
function Melee.wave(d: any, skin: string?, mine: boolean)
	local dx, dz, rot = math.cos(d.aim), math.sin(d.aim), math.deg(d.aim)
	local time = math.max(0.08, d.len / 24 * 0.2)
	Sfx.play("super_cut", if mine then 0.8 else 0.35, nil, d.x, d.z)
	Fx.run(time + 0.06, function(l, t)
		local s = t * (time + 0.06)
		for i = 0, 2 do
			local k = (s - i * 0.025) / time
			if k > 0 and k <= 1 then
				local far = 4 + (d.len - 4) * k
				local x, y = View.screen(d.x + dx * far, d.z + dz * far)
				l:sprite("Samurai_wave", x, y - 3, WAVE - i, { frame = math.floor(s * 30) % 2 + 1, rot = rot, scale = 1.35 - i * 0.2, skin = skin, alpha = (if mine then 0.9 else 0.55) * (1 - i * 0.32) * math.min(1, (1 - k) * 4 + 0.2) })
			end
		end
	end)
end

---------------------------------------------------------------- Last Step

function Melee.reach(x: number, z: number, dx: number, dz: number): number
	local ability = Game.Cores.Samurai.ability
	return ability.range * (Game.Geo.cast(x, z, x + dx * ability.range, z + dz * ability.range, Game.boxes, Game.Tuning.PlayerRadius, Game.Tuning.Half) or 1)
end

-- d: x, z, dx, dz. Nothing happens for a moment after he has passed. Then the line opens.
function Melee.step(a: any, d: any, enemies: { [any]: any }, skin: string?, mine: boolean)
	local ability, tone, now = Game.Cores.Samurai.ability, Melee.tone(skin), Clock.now()
	local far = Melee.reach(d.x, d.z, d.dx, d.dz)
	local x2, z2 = d.x + d.dx * far, d.z + d.dz * far
	a.castAt, a.stepUntil, a.stepAim, a.swing = now, now + ability.time * far / ability.range, math.atan2(d.dz, d.dx), nil
	a.aim = a.stepAim
	Sfx.play("super_cut", if mine then 1 else 0.5, 0.8, d.x, d.z)
	Fx.dash(d.x, d.z, d.dx, d.dz, tone)
	local land, cut = ability.time + 0.12, false
	Fx.run(land + 0.3, function(l, t)
		local s = t * (land + 0.3)
		local x1, y1 = View.screen(d.x, d.z)
		local sx, sy = View.screen(x2, z2)
		if s < land then
			local k = math.min(1, s / math.max(0.01, a.stepUntil - now))
			l:line(x1, y1 - 3, x1 + (sx - x1) * k, y1 - 3 + (sy - y1) * k, 1, WHITE, ARC, 0.8)
			return
		end
		if not cut then
			cut = true
			local count = 0
			for _, e in enemies do
				if Game.Geo.distToSeg(e.x, e.z, d.x, d.z, x2, z2) < e.radius + ability.width then
					count += 1
					Fx.impact("Samurai", e.x, e.z, a.stepAim + 0.5, true)
					Fx.sparks(e.x, e.z, a.stepAim, tone, 3)
					e.slicedAt = Clock.now()
				end
			end
			if mine then
				View.addShake(if count > 0 then 0.9 else 0.3)
			end
			Sfx.play("slash_3", if mine then 1 else 0.4, 1.1, x2, z2)
			if count > 0 then
				Sfx.play("slash_hit", if mine then 1 else 0.4, 0.8, x2, z2)
			end
		end
		local k = (s - land) / 0.3
		local wide = 8 * (1 - k) ^ 2
		for i = 0, 8 do -- in steps, thickest in the middle
			local from, to, w = i / 9, (i + 1) / 9, wide * math.sin((i + 0.5) / 9 * math.pi)
			local ax, ay, bx, by = x1 + (sx - x1) * from, y1 - 3 + (sy - y1) * from, x1 + (sx - x1) * to, y1 - 3 + (sy - y1) * to
			l:line(ax, ay, bx, by, w + 3, tone, ARC - 1, 0.8 * (1 - k))
			l:line(ax, ay, bx, by, w + 0.5, WHITE, ARC, 1 - k * 0.6)
		end
		for i = 0, 7 do -- the air it cut falls apart into squares
			local at, up = (i + 0.5) / 8, (if i % 2 == 0 then 1 else -1) * k * (6 + i % 3 * 5)
			l:rect(math.floor(x1 + (sx - x1) * at - d.dz * up), math.floor(y1 - 3 + (sy - y1) * at + d.dx * up), 3, 3, if i % 3 == 0 then WHITE else tone, ARC, 1 - k)
		end
	end)
end

---------------------------------------------------------------- the super

function Melee.superStart(a: any, skin: string?, mine: boolean)
	local tone, burst = Melee.tone(skin), false
	a.superAt = Clock.now()
	Sfx.play("rage_full", if mine then 0.8 else 0.3)
	Sfx.play("super_start", if mine then 1 else 0.45, nil, a.x, a.z)
	Fx.run(START + 0.45, function(l, t)
		local s = t * (START + 0.45)
		local x, y = View.screen(a.x, a.z)
		if s < START then
			-- Everything green in the room comes to him.
			local k = s / START
			for i = 1, 14 do
				local q = (k * 1.7 + i * 0.37) % 1
				local r, turn = 62 * (1 - q) ^ 1.4 + 8, i * 2.4 + q * 0.8
				local cx, cy = math.cos(turn), math.sin(turn) * 0.8
				l:line(x + cx * r, y + cy * r, x + cx * (r + 11 * (1 - q)), y + cy * (r + 11 * (1 - q)), 2, if i % 3 == 0 then WHITE else tone, 1579, q * math.min(1, k * 3))
			end
			l:sprite("ring", x, y + 4, 9, { sx = 1.6 - k, sy = (1.6 - k) * 0.55, tint = tone, alpha = k })
			Fx.glow(l, x, y, 30 + 34 * k, tone, 0.75 * k, 9)
			return
		end
		if not burst then
			burst = true
			if mine then
				View.addShake(1.1)
			end
			Fx.mark("splat", a.x, a.z + 1, tone:Lerp(Color3.new(0, 0, 0), 0.72), 2.6, 0.55)
			for _ = 1, 16 do
				Fx.bit(a.x, a.z, if math.random() < 0.4 then WHITE else tone, 24, 3, 20)
			end
			for i = 1, 8 do
				Fx.puff(a.x + math.cos(i * 0.785) * 4, a.z + math.sin(i * 0.785) * 3 + 1, nil, 1)
			end
		end
		-- One flat cut through the whole room, thin enough to see past.
		local k = (s - START) / 0.45
		local long = 150 * (1 - (1 - math.min(1, k * 2.5)) ^ 3)
		l:line(x - long, y - 4, x + long, y - 4, 5 * (1 - k) ^ 2 + 1, tone, 1579, 1 - k)
		l:line(x - long, y - 4, x + long, y - 4, 2 * (1 - k), WHITE, 1580, 1 - k)
		local out = 0.5 + 2.6 * (1 - (1 - k) ^ 3)
		l:sprite("ring", x, y, 1579, { sx = out, sy = out * 0.7, tint = tone, alpha = 1 - k })
		l:sprite("ring", x, y, 1579, { sx = out * 0.7, sy = out * 0.5, tint = WHITE, alpha = 0.8 * (1 - k) })
		Fx.glow(l, x, y, 80, tone, 0.8 * (1 - k), 1578)
	end)
	Fx.float("TEN.", a.x, a.z - 3, tone:Lerp(WHITE, 0.4))
end

function Melee.superEnd(a: any, skin: string?, mine: boolean)
	a.sheatheAt = Clock.now()
	Sfx.play("super_end", if mine then 1 else 0.4, nil, a.x, a.z)
	for i = 1, 5 do
		Fx.smoke(a.x + (i - 3) * 1.1, a.z + 1, Melee.tone(skin):Lerp(hex("#c8d0cc"), 0.6), 0.7, 0.7, i * 0.05)
	end
end

-- Fire around him, longer eyes and a scarf that no longer hangs. x, y: the middle of his picture. hx, hy: how far the head has moved.
function Melee.aura(l: any, a: any, x: number, y: number, z: number, hx: number, hy: number, facing: number, skin: string?, mine: boolean)
	local now = Clock.now()
	local left, age = a.superUntil - now, now - (a.superAt or 0)
	local grow = math.clamp(age / START, 0.2, 1) * (if age > START and age < START + 0.2 then 1.35 else 1)
	if left < 1 then -- it flickers before it goes out
		grow *= if math.floor(now * 14) % 2 == 0 then 0.55 else 0.85
	end
	local tone = Melee.tone(skin)
	l:sprite("Samurai_aura", x, y + 21 - 25 * grow, z - 3, { frame = math.floor(now * 12) % 4 + 1, sx = 1.75, sy = 2 * grow, skin = skin, alpha = if mine then 0.9 else 0.55 })
	Fx.glow(l, x, y, 44 + 4 * math.sin(now * 17), tone, 0.55 * grow, z - 4)
	local ex, ey = x + facing * 4 + hx, y - 6 + hy
	l:line(ex, ey, ex - facing * (9 + 3 * math.sin(now * 21)), ey - 2, 2, tone, z + 2, 0.85)
	l:rect(ex - 1, ey - 1, 3, 2, WHITE, z + 2)
	if math.random() < 0.35 then
		Fx.bit(a.x, a.z, if math.random() < 0.3 then WHITE else tone, 6, 2, 18)
	end
end

---------------------------------------------------------------- in the hands

-- His pose while a cut is running, or nil.
function Melee.pose(a: any, moving: boolean): (string?, number)
	local s = a.swing
	if not s or s.fist then
		return nil, 1
	end
	local t = Clock.now() - s.at
	if t > s.time + (if moving then 0.03 else STAND) then
		return nil, 1
	end
	local k = t / s.time
	if s.n == 3 then
		return "cut3", if k < 0.24 then 1 elseif k < 0.9 then 2 else 3
	end
	return "cut" .. s.n, if k < 0.2 then 1 else 2
end

local function turn(from: number, to: number, k: number): number
	return from + ((to - from + math.pi) % (math.pi * 2) - math.pi) * k
end

-- g: x, y (his middle), z, facing, flip, moving, alpha, skin, rage 0-1, arm (function), dt, quiet (nothing left to fight)
function Melee.sword(l: any, a: any, g: any)
	local now, s = Clock.now(), a.swing
	local super = Melee.super(a)
	local cast, sheathe = now - (a.castAt or -9), now - (a.sheatheAt or -9)
	local cutting = s and not s.fist and now - s.at < s.time + 0.12
	local stepping = cast < 0.42 and a.stepAim
	if cutting then
		a.sheatheAt = nil
	end
	-- Put away: only the hilt shows at his hip.
	local away = not cutting and not super and (stepping and cast < 0.05 or not stepping and (sheathe < 1.2 or g.quiet and now - a.shotAt > 0.9))
	local hipX, hipY = g.x + g.facing * 7, g.y + 5
	a.away = math.clamp((a.away or 0) + (if away then g.dt / 0.28 else -g.dt / 0.07), 0, 1)
	if stepping and cast < 0.05 or a.away >= 1 then
		l:sprite("Samurai_hilt", hipX, hipY, g.z + 3, { rot = g.facing * -26, flip = g.facing > 0, alpha = g.alpha, skin = g.skin })
		a.blade = nil
		if away and not a.clicked then
			a.clicked = true
			Fx.extra(0.2, function(l2, t)
				local x, y = View.screen(a.x, a.z)
				l2:sprite("spark", x + a.facing * 5, y + 1, 1590, { rot = t * 90, scale = 1.3 * (1 - t) })
			end)
		end
		return
	end
	a.clicked = false
	local want, quick, side, out = 0, 20, g.facing, 6
	if cutting then
		local k = math.clamp((now - s.at) / s.time, 0, 1)
		local swept = if s.n == 3 then math.clamp((k - 0.15) / 0.5, 0, 1) else math.min(1, k / 0.55)
		local wide = s.arc / 2 + 0.35
		want, side = s.aim + s.side * wide * (2 * (1 - (1 - swept) ^ 3) - 1), s.side
		quick, out = 1e3, 8
		if s.n == 3 and swept == 0 then
			out = 3 -- drawn all the way back
		end
	elseif stepping then
		-- Straight out along the way, then the blood is flicked off.
		want = if cast < 0.28 then a.stepAim else a.stepAim + g.facing * 1.9 * math.min(1, (cast - 0.28) / 0.08)
		quick, out = 40, 9
	elseif a.away > 0 then
		want, out = math.pi / 2 + g.facing * 1.1, 6
	elseif g.moving and now - a.shotAt > 0.45 then
		want, out = math.pi / 2 + g.facing * 1.25, 4 -- trails behind him as he runs
	else
		want = a.aim - g.facing * 0.55
	end
	a.blade = turn(a.blade or want, want, math.min(1, g.dt * quick))
	local ang = a.blade
	local c, n = math.cos(ang), math.sin(ang)
	local lean = if cutting or stepping then ang else a.aim
	local hx, hy = g.x + math.cos(lean) * out + g.facing * 1.5, g.y + 2 + math.sin(lean) * out * 0.7
	if a.away > 0 then
		hx, hy = hx + (hipX - hx) * a.away, hy + (hipY - hy) * a.away
	end
	local low = c * g.facing < -0.2 and not cutting -- behind his back
	local z = if n < -0.35 and not cutting or low then g.z - 5 else g.z + 3
	local rage = g.rage
	local frame = if super then math.floor(now * 16) % 2 + 4 elseif rage >= 0.7 then 3 elseif rage >= 0.35 then 2 else 1
	local flip = side < 0
	local cx, cy = hx + c * 20, hy + n * 20
	l:sprite("Samurai_blade", cx, cy, z, { frame = frame, rot = math.deg(ang) + (if flip then 180 else 0), flip = flip, alpha = g.alpha, skin = g.skin })
	if rage > 0.05 or super then
		local tone = Melee.tone(g.skin)
		local hot = if super then 1 else rage
		Fx.glow(l, cx + c * 6, cy + n * 6, 16 + 12 * hot, tone, 0.15 + 0.5 * hot, z - 1)
		if math.random() < hot * g.dt * 16 then
			local at = math.random() * 7
			Fx.bit(a.x + (hx - g.x) / 4 + c * at, a.z + (hy - g.y) / 4 + n * at, tone, 3, 2, 8)
		end
	end
	if g.alpha == 1 and a.away == 0 then
		g.arm(hx - c * 1, hy - n * 1, if z < g.z then g.z - 6 else g.z + 2, z + 1)
	end
end

-- Two gloves up in front of the chin. n 1: jab, 2: cross, 3: uppercut.
function Melee.fists(l: any, a: any, g: any)
	local now, s = Clock.now(), a.swing
	local hot = g.fury >= 66 and (g.fury >= 100 or math.floor(now * 10) % 2 == 0)
	local rot = math.deg(a.aim) + (if g.facing < 0 then 180 else 0)
	local ax, ay = math.cos(a.aim), math.sin(a.aim)
	local bounce = math.sin(now * 9) * 1.2
	for hand = 1, 2 do
		local out, side, big, tilt = if hand == 1 then 9 else 5, if hand == 1 then 3 else -4, 1, 0
		local gy = bounce * (if hand == 1 then 1 else -1)
		if s and s.fist and now - s.at < s.time then
			local k = (now - s.at) / s.time
			local reach = math.sin(math.min(1, k * 1.15) * math.pi) ^ 0.6
			if (s.n == 2) == (hand == 2) then
				out += reach * (if s.n == 3 then 11 else 15)
				big = 1 + reach * (if s.n == 3 then 0.45 else 0.2)
				if s.n == 3 then -- up from the floor
					gy += 11 * (1 - k * 2.4)
					tilt = -70 * reach * g.facing
				end
				for i = 1, 2 do -- where it just was
					l:line(g.x + ax * (out - 13) - ay * (side + i * 5 - 7), g.y + ay * (out - 13) * 0.8 + ax * (side + i * 5 - 7) * 0.5 + gy, g.x + ax * (out - 4) - ay * (side + i * 5 - 7), g.y + ay * (out - 4) * 0.8 + ax * (side + i * 5 - 7) * 0.5 + gy, 1, if hot then hex("#ffd76a") else WHITE, g.z + 1, 0.7 * reach)
				end
			else
				out -= reach * 3
			end
		end
		local front = false
		if s and s.fist and now - s.at < s.time and (s.n == 2) == (hand == 2) then
			front = true
		end
		local x, y = g.x + ax * out - ay * side * 0.6, g.y + 1 + ay * out * 0.8 + math.abs(ax) * side * 0.4 + gy
		local z = if ay < -0.35 or hand == 2 and ax * g.facing > 0.9 and out < 8 then g.z - 3 else g.z + 5
		if g.alpha == 1 then
			g.arm(x - ax * 4, y - ay * 3, z - 1, nil)
		end
		if front then
			z = 1590 -- the fist that lands is seen, whoever it lands in
		end
		l:sprite("glove", x, y, z, { frame = if hot then 2 else 1, rot = rot + tilt, flip = g.facing < 0, scale = big * 1.25, alpha = g.alpha })
		if g.fury >= 100 and Settings.fancy == 1 then
			Fx.glow(l, x, y, 14, hex("#ff8a2b"), 0.6, z - 1)
			if math.random() < 0.15 then
				Fx.bit(a.x + (x - g.x) / 4, a.z + (y - g.y) / 4, hex("#ffb03b"), 3, 2, 18)
			end
		end
	end
end

return Melee
