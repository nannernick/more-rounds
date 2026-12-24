-- Short-lived effects in the world: explosions, lightning, warnings, particles, damage numbers.
local Draw = require(script.Parent.Draw)
local View = require(script.Parent.View)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local Game = require(script.Parent.Game)
local hex = Draw.hex

local Fx = {}
type Timed = { at: number, time: number, draw: (any, number) -> (), id: number?, extra: boolean?, foe: boolean? }
local active: { Timed } = {}
local bits: { any } = {}
local numbers: { any } = {}
local WHITE = Color3.new(1, 1, 1)
local COLORS: { [string]: string } = {
	Fire = "#ff6a2b", Frost = "#67d8ff", Storm = "#b78bff", Steel = "#ffc93c", ice = "#8fe6ff", shock = "#c79bff", burn = "#ff9a2b",
	boom = "#ffe27a", enemy = "#ff3d55", hit = "#ffffff", crit = "#ffc93c", Blood = "#ff3a5a", Samurai = "#58e08a", Toxic = "#b4ff4a",
}
function Fx.color(name: string): Color3
	return hex(COLORS[name] or "#ffffff")
end

-- Phones get fewer particles. They only thin out when a lot is going on.
local PHONE = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled
local BITS, MARKS = if PHONE then 80 else 260, if PHONE then 20 else 46

-- foe: belongs to an enemy, so it waits while time stands still. Everything with an id does.
function Fx.run(time: number, draw: (any, number) -> (), id: number?, foe: boolean?)
	local theirs = foe or id ~= nil
	table.insert(active, { at = if theirs then Clock.foe() else Clock.now(), time = time, draw = draw, id = id, foe = theirs })
end

-- Decoration only: skipped once enough of it is on screen.
local EXTRAS, extras = if PHONE then 36 else 130, 0
function Fx.extra(time: number, draw: (any, number) -> ())
	if extras < EXTRAS then
		extras += 1
		table.insert(active, { at = Clock.now(), time = time, draw = draw, extra = true })
	end
end

local BOOM: { [string]: string } = { Fire = "Fire", Frost = "Frost", ice = "Frost", shock = "shock", boom = "boom", enemy = "enemy", Storm = "shock", Steel = "boom", Blood = "Blood", Toxic = "Toxic" }
Fx.boomOf = BOOM

-- Soft light. Skipped when "lighting and effects" is off.
function Fx.glow(l: any, x: number, y: number, radius: number, color: Color3, alpha: number, z: number?)
	if Settings.fancy == 1 and alpha > 0.02 then
		l:sprite("glow", x, y, z or 1588, { scale = radius / 32, tint = color, alpha = alpha })
	end
end

---------------------------------------------------------------- marks left on the floor until the room changes

local marks: { any } = {}
function Fx.mark(kind: string, x: number, z: number, color: Color3, scale: number, alpha: number)
	if Settings.fancy == 0 then
		return
	end
	if #marks >= MARKS then
		table.remove(marks, 1)
	end
	table.insert(marks, { kind = kind, x = x, z = z, color = color, scale = scale, alpha = alpha, frame = math.random(1, 4), flip = math.random() < 0.5, at = Clock.now() })
end

function Fx.drawMarks(l: any)
	local now = Clock.now()
	for _, m in marks do
		local x, y = View.screen(m.x, m.z)
		l:sprite(m.kind, math.floor(x), math.floor(y), 6, { frame = m.frame, flip = m.flip, tint = m.color, scale = m.scale * math.min(1, 0.4 + (now - m.at) * 6), alpha = m.alpha })
	end
end

---------------------------------------------------------------- scrap flying to whoever picked it up

function Fx.collect(x: number, z: number, count: number, target: () -> (number, number))
	for i = 1, count do
		local a, d = math.random() * 6.28, 2 + math.random() * 3
		local mx, mz = x + math.cos(a) * d, z + math.sin(a) * d
		Fx.run(0.32 + i * 0.04, function(l, t)
			local tx, tz = target()
			local u = 1 - t
			local px, pz = u * u * x + 2 * u * t * mx + t * t * tx, u * u * z + 2 * u * t * mz + t * t * tz
			local sx, sy = View.screen(px, pz)
			l:sprite(`scrap_{i % 5 + 1}`, sx, sy - math.sin(t * math.pi) * 14, 1600, { rot = t * 540, scale = 1 - t * 0.4 })
		end)
	end
	-- a glint on you as the last piece lands
	local wait = 0.32 + count * 0.04
	Fx.run(wait + 0.16, function(l, t)
		local k = (t * (wait + 0.16) - wait) / 0.16
		if k > 0 then
			local sx, sy = View.screen(target())
			l:sprite("hit_Steel", sx, sy - 3, 1600, { frame = k * 4 + 1 })
		end
	end)
end

---------------------------------------------------------------- abilities

function Fx.cast(d: any)
	local core, r = d.core, d.r
	View.addShake(1)
	if core == "Fire" then
		-- a wall of flame rolls outward
		for ring = 0, 1 do
			for i = 1, 14 do
				local a = i / 14 * 6.283 + ring * 0.22
				Fx.run(0.55 + ring * 0.12, function(l, t)
					local k = 1 - (1 - t) ^ 2
					local x, y = View.screen(d.x + math.cos(a) * r * k * (1 - ring * 0.3), d.z + math.sin(a) * r * k * (1 - ring * 0.3))
					local grow = math.sin(math.min(1, t * 1.15) * math.pi)
					l:sprite("pillar", x, y - 14 * grow, 1000 + math.floor(math.sin(a) * 40) + ring, { frame = math.floor(t * 14 + i) % 4 + 1, sy = math.max(0.1, grow), sx = 0.8 + grow * 0.4, alpha = math.min(1, (1 - t) * 3) })
				end)
			end
		end
		Fx.mark("splat", d.x, d.z, hex("#1a0c0a"), 3.2, 0.45)
	elseif core == "Frost" then
		-- ice bursts out of the floor in rings
		for ring = 1, 3 do
			for i = 1, 5 + ring * 3 do
				local a, dist = i / (5 + ring * 3) * 6.283 + ring, r * ring / 3 * (0.9 + math.random() * 0.12)
				local wait = ring * 0.06
				Fx.run(0.75 + wait, function(l, t)
					local s = t * (0.75 + wait) - wait
					if s > 0 then
						local x, y = View.screen(d.x + math.cos(a) * dist, d.z + math.sin(a) * dist)
						l:sprite("spike", x, y - 14, 20 + math.floor((d.z + math.sin(a) * dist) * 2 + 60) * 5 + 2, { frame = if s < 0.04 then 1 elseif s < 0.08 then 2 elseif s < 0.14 then 3 else 4, flip = i % 2 == 0, alpha = math.min(1, (0.75 - s) * 4) })
					end
				end)
			end
		end
		Fx.mark("splat", d.x, d.z, hex("#bfeeff"), 3.6, 0.22)
	elseif core == "Storm" then
		-- lightning strikes down around you
		for i = 0, 5 do
			local a, dist = i * 1.05 + math.random(), if i == 0 then 0 else 5 + math.random() * 7
			local x, z = d.x + math.cos(a) * dist, d.z + math.sin(a) * dist
			local wait = i * 0.045
			local path = {}
			for k = 0, 7 do
				path[k] = if k == 7 then 0 else (math.random() - 0.5) * 26
			end
			Fx.run(0.28 + wait, function(l, t)
				local s = t * (0.28 + wait) - wait
				if s > 0 then
					local sx, sy = View.screen(x, z)
					for k = 0, 6 do
						local y1, y2 = sy - (7 - k) * 34, sy - (6 - k) * 34
						l:line(sx + path[k], y1, sx + path[k + 1], y2, 7 * (1 - s / 0.28), hex("#a86bff"), 1610)
						l:line(sx + path[k], y1, sx + path[k + 1], y2, 2.5, WHITE, 1611, 1 - s / 0.28)
					end
					Fx.glow(l, sx, sy, 60, hex("#c79bff"), 0.9 * (1 - s / 0.28), 1609)
				end
			end)
			Fx.mark("splat", x, z, hex("#140c22"), 0.8, 0.5)
		end
	elseif core == "Blood" then
		-- everything red runs inward, then a cloud of bats goes up
		for i = 1, 22 do
			local a, wait = i / 22 * 6.283, (i % 4) * 0.03
			Fx.run(0.42 + wait, function(l, t)
				local s = math.max(0, t * (0.42 + wait) - wait) / 0.42
				local k = 1 - s * s
				local x, y = View.screen(d.x + math.cos(a + s * 0.9) * r * k, d.z + math.sin(a + s * 0.9) * r * k)
				local x2, y2 = View.screen(d.x + math.cos(a + s * 0.9 - 0.12) * r * math.min(1, k + 0.16), d.z + math.sin(a + s * 0.9 - 0.12) * r * math.min(1, k + 0.16))
				l:line(x, y, x2, y2, 4 * (1 - s * 0.5), hex(if i % 3 == 0 then "#ff8aa0" else "#d8183c"), 1598, 0.9)
			end)
		end
		for i = 1, 9 do
			local a, v = i / 9 * 6.283 + math.random(), 60 + math.random() * 50
			Fx.run(0.75 + math.random() * 0.3, function(l, t)
				local x, y = View.screen(d.x, d.z)
				l:sprite("bat", x + math.cos(a) * v * t, y - 6 - v * t * (0.5 + 0.4 * math.sin(a)) + math.sin(t * 20 + i) * 3, 1599, { frame = math.floor(t * 14 + i) % 2 + 1, flip = math.cos(a) < 0, alpha = math.min(1, (1 - t) * 3), scale = 0.8 })
			end)
		end
		Fx.mark("splat", d.x, d.z, hex("#4a0614"), 2.6, 0.5)
	else
		-- slam: cracks of dust racing outward
		for i = 1, 16 do
			local a = i / 16 * 6.283
			Fx.run(0.4, function(l, t)
				local k = 1 - (1 - t) ^ 3
				local x, y = View.screen(d.x + math.cos(a) * 9 * k, d.z + math.sin(a) * 6 * k)
				l:sprite("puff", x, y, 1200, { frame = t * 4 + 1, tint = hex("#c9b8a0"), scale = 1.3, alpha = 0.9 })
			end)
		end
		Fx.mark("splat", d.x, d.z, hex("#1c1512"), 2, 0.5)
	end
	Fx.run(0.4, function(l, t)
		local x, y = View.screen(d.x, d.z)
		Fx.glow(l, x, y, 90 + 90 * t, Fx.color(core), 0.8 * (1 - t))
		l:sprite("ring", x, y, 1590, { sx = r * 8 / 64 * (0.3 + t), sy = r * 8 / 64 * (0.3 + t) * 0.8, tint = WHITE, alpha = 1 - t })
	end)
end

-- A drifting puff that stays low, under everything that matters. wait: seconds before it shows.
function Fx.smoke(x: number, z: number, color: Color3, scale: number, time: number, wait: number?)
	if Settings.fancy == 0 then
		return
	end
	local w, flip, drift = wait or 0, math.random() < 0.5, (math.random() - 0.5) * 8
	Fx.extra(time + w, function(l, t)
		local k = (t * (time + w) - w) / time
		if k > 0 then
			local sx, sy = View.screen(x, z)
			l:sprite("smoke", sx + drift * k, sy - 10 * k, 7, { frame = 1 + k * 5, flip = flip, tint = color, scale = scale, alpha = 0.6 })
		end
	end)
end

-- One explosion: burst, fireball, shock ring, then smoke that hangs around.
local SMOKE: { [string]: string } = { Fire = "#6a5550", Frost = "#a8dcf0", shock = "#7a6a98", boom = "#6e666c", enemy = "#7a5560", Blood = "#7a3a4a", Toxic = "#7a9a50" }
function Fx.blast(x: number, z: number, r: number, style: string, wait: number?)
	local name, scale, flip, w = BOOM[style] or "boom", math.max(0.5, r * 8 / 58), math.random() < 0.5, wait or 0
	local time = if r >= 8 then 0.42 else 0.32
	local cold, started = name == "Frost", false
	Fx.run(time + w, function(l, t)
		t = (t * (time + w) - w) / time
		if t < 0 then
			return
		end
		if not started then
			started = true
			View.addShake(if r >= 8 then 0.3 else 0.08)
			for _ = 1, math.ceil(r * 0.8) do
				Fx.bit(x, z, Fx.color(if cold then "ice" else style), 12 + r * 2, 3)
			end
		end
		local sx, sy = View.screen(x, z)
		local frame = if t < 0.12 and Settings.flash == 1 then 1 elseif t < 0.22 then 2 elseif t < 0.4 then 3 elseif t < 0.64 then 4 elseif t < 0.82 then 5 else 6
		l:sprite("boom_" .. name, sx, sy - t * 3, 1601, { frame = frame, scale = scale, flip = flip })
		if r >= 5 and t < 0.6 then
			local k = r * 8 / 64 * (0.5 + 0.75 * (1 - (1 - t / 0.6) ^ 2))
			l:sprite("ring", sx, sy, 1600, { sx = k, sy = k * 0.85, tint = Fx.color(style):Lerp(WHITE, 0.5), alpha = 0.8 * (1 - t / 0.6) })
		end
		Fx.glow(l, sx, sy, r * 10, Fx.color(style), 0.8 * (1 - t), 1587)
	end)
	if r > 4 then
		Fx.mark("splat", x, z, hex(if cold then "#bfeeff" else "#150f10"), r / 7, if cold then 0.16 else 0.4)
		local puffs = math.clamp(math.floor(r * 0.55), 2, if PHONE then 3 else 7)
		for i = 1, puffs do
			local a, d = i / puffs * 6.283 + math.random(), r * (0.35 + math.random() * 0.35)
			Fx.smoke(x + math.cos(a) * d, z + math.sin(a) * d * 0.8, hex(SMOKE[name] or "#6e666c"), 0.7 + r * 0.05 + math.random() * 0.3, 0.7 + math.random() * 0.6, w + 0.14 + math.random() * 0.12)
		end
	end
end

-- Boss death: explosions walk across the body, everything holds its breath, then the big one.
Fx.BossTime = 0.85
function Fx.bossDeath(x: number, z: number, color: Color3, sand: boolean)
	for i = 0, if sand then 1 else 6 do
		Fx.blast(x + (math.random() - 0.5) * 11, z + (math.random() - 0.5) * 9 - 1, 3 + math.random() * 1.6, "boom", 0.06 + i * 0.1)
	end
	if sand then -- no fire in a worm: a wave of dust rolls outward instead
		for i = 1, 16 do
			local a, d = i / 16 * 6.283, 5 + i % 3 * 3.5
			Fx.smoke(x + math.cos(a) * d, z + 3 + math.sin(a) * d * 0.7, hex("#d8aa68"), 1.4 + math.random() * 0.6, 1 + math.random() * 0.5, Fx.BossTime - 0.3 + i % 3 * 0.12)
		end
	end
	for i = 0, if sand then -1 else 6 do
		local a = i * 1.05
		local d = if i == 0 then 0 else 7
		Fx.blast(x + math.cos(a) * d, z + math.sin(a) * d * 0.8, if i == 0 then 16 else 6, if i % 2 == 0 then "boom" else "enemy", Fx.BossTime + (if i == 0 then 0 else 0.05 + i * 0.035))
	end
	local shook = false
	Fx.run(2.1, function(l, t)
		local s = t * 2.1 - Fx.BossTime
		if s > 0 then
			if not shook then
				shook = true
				View.addShake(1.6)
			end
			local sx, sy = View.screen(x, z)
			for i = 1, 10 do
				local a = i * 36 + s * 40
				l:sprite("ray", sx + math.cos(math.rad(a - 90)) * 110 * (0.4 + s), sy + math.sin(math.rad(a - 90)) * 110 * (0.4 + s), 1598, { rot = a, sy = 0.6 + s, sx = 0.8, tint = if i % 2 == 0 then color else WHITE, alpha = 0.55 * math.max(0, 1 - s / 0.8) })
			end
			l:sprite("ring", sx, sy, 1607, { scale = 0.5 + s * 9, tint = WHITE, alpha = math.max(0, 1 - s / 0.6) })
			if s < 0.14 and Settings.flash == 1 then
				l:rect(-10, -10, Draw.width + 20, Draw.height + 20, WHITE, 1650, 0.6 * (1 - s / 0.14))
			end
		end
	end)
end

-- Beam of light when you drop onto a new floor.
function Fx.beam(x: number, z: number, color: Color3)
	Fx.run(0.7, function(l, t)
		local sx, sy = View.screen(x, z)
		local w = 34 * (1 - t) ^ 0.7
		l:line(sx, sy - 300, sx, sy + 8, w, color, 1602, 0.55 * (1 - t))
		l:line(sx, sy - 300, sx, sy + 8, w * 0.45, WHITE, 1603, 0.9 * (1 - t))
		l:sprite("ring", sx, sy + 6, 1601, { sx = 0.4 + t * 1.6, sy = (0.4 + t * 1.6) * 0.45, tint = color, alpha = 1 - t })
	end)
end

function Fx.ring(d: any)
	Fx.blast(d.x, d.z, d.r, d.style)
end

-- Ground telegraph. Red ones hurt; the fill grows until the hit lands.
function Fx.warn(d: any)
	local color = hex(if d.danger then "#ff3d55" else "#ffc93c")
	Fx.run(d.time, function(l, t)
		local up = if d.danger and Game.phase.mod == "Blackout" then 1565 else 0 -- above the darkness
		local x, y = View.screen(d.x, d.z)
		local s = d.r * 8 / 64
		l:sprite("disc", x, y, 8 + up, { scale = s, tint = color, alpha = 0.18 })
		l:sprite("disc", x, y, 9 + up, { scale = s * t, tint = color, alpha = 0.3 })
		l:sprite("ring", x, y, 10 + up, { scale = s, tint = color, alpha = 0.55 + 0.35 * math.sin(t * 30) })
	end, d.id)
end

function Fx.line(d: any)
	local red = hex("#ff3d55")
	Fx.run(d.time, function(l, t)
		local x1, y1 = View.screen(d.x, d.z)
		local x2, y2 = View.screen(d.x + d.dx * d.len, d.z + d.dz * d.len)
		l:line(x1, y1, x2, y2, d.w * 4, red, 8, 0.2)
		l:line(x1, y1, x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, d.w * 4 * (if d.beam then t else 1), red, 9, 0.28)
	end, d.id)
	if d.beam then
		local start = Clock.foe() + d.time
		Fx.run(d.time + 0.22, function(l)
			local t = (Clock.foe() - start) / 0.22
			if t > 0 then
				local x1, y1 = View.screen(d.x, d.z)
				local x2, y2 = View.screen(d.x + d.dx * d.len, d.z + d.dz * d.len)
				l:line(x1, y1, x2, y2, d.w * 4 * (1 - t), hex(d.color or "#4dffb0"), 1602)
				l:line(x1, y1, x2, y2, d.w * 2 * (1 - t), WHITE, 1603)
			end
		end, nil, true)
	end
end

function Fx.unwarn(id: number)
	for i = #active, 1, -1 do
		if active[i].id == id then
			table.remove(active, i)
		end
	end
end

function Fx.arc(points: { number }, style: string)
	local color = Fx.color(style)
	if style == "shock" then
		local x, z = points[#points - 1], points[#points]
		Fx.run(0.16, function(l, t)
			local sx, sy = View.screen(x, z)
			Fx.glow(l, sx, sy, 26, color, 0.8 * (1 - t))
		end)
	end
	local path = {}
	for i = 1, #points - 3, 2 do
		local x1, z1, x2, z2 = points[i], points[i + 1], points[i + 2], points[i + 3]
		local n = if style == "shock" then 5 else 1
		for s = 0, n do
			local j = if s == 0 or s == n then 0 else 2.2
			table.insert(path, { x1 + (x2 - x1) * s / n + (math.random() - 0.5) * j, z1 + (z2 - z1) * s / n + (math.random() - 0.5) * j })
		end
	end
	Fx.run(0.13, function(l, t)
		for i = 1, #path - 1 do
			local x1, y1 = View.screen(path[i][1], path[i][2])
			local x2, y2 = View.screen(path[i + 1][1], path[i + 1][2])
			l:line(x1, y1, x2, y2, 3 - t * 2, color, 1598)
			l:line(x1, y1, x2, y2, 1, WHITE, 1599, 1 - t)
		end
	end)
end

function Fx.lob(d: any)
	Fx.warn({ x = d.x2, z = d.z2, r = d.r, time = d.time })
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x1 + (d.x2 - d.x1) * t, d.z1 + (d.z2 - d.z1) * t)
		l:sprite("shadow", x, y, 10, { scale = 0.4, alpha = 0.4 })
		l:sprite("nade", x, y - 110 * t * (1 - t), 1597, { rot = t * 720 })
	end)
end

-- A floor vent goes off: a column in the zone's color.
function Fx.vent(d: any, color: Color3)
	Fx.run(0.45, function(l, t)
		local x, y = View.screen(d.x, d.z)
		local w = 26 * math.sin(math.min(1, t * 1.6) * math.pi * 0.5) * (1 - t)
		l:line(x, y - 74 * math.min(1, t * 4), x, y + 4, w * 1.5, color, 1598, 0.35)
		l:line(x, y - 66 * math.min(1, t * 4), x, y + 3, w, color, 1599, 0.7)
		l:line(x, y - 52 * math.min(1, t * 4), x, y + 2, w * 0.4, WHITE, 1600, 0.9)
		Fx.glow(l, x, y - 10, 44, color, 0.8 * (1 - t), 1597)
	end)
	Fx.burst(d.x, d.z, color, 10, 18)
end

-- A lump of sewage in a high arc. The red circle on the floor comes from the server's own warning.
function Fx.goo(d: any)
	local popped = false
	Fx.run(d.time + 0.3, function(l, t)
		local s = t * (d.time + 0.3) / d.time
		local x, y = View.screen(d.x1 + (d.x2 - d.x1) * math.min(1, s), d.z1 + (d.z2 - d.z1) * math.min(1, s))
		if s < 1 then
			l:sprite("shadow", x, y, 10, { scale = 0.5, alpha = 0.4 })
			l:sprite(if d.style then "clod" else "goo", x, y - 6 - 170 * s * (1 - s), 1597, { rot = s * 500, sx = 1 + 0.15 * math.sin(s * 30), sy = 1 - 0.15 * math.sin(s * 30) })
		else
			if not popped then
				popped = true
				Fx.mark("splat", d.x2, d.z2, hex(if d.style then "#5a3f24" else "#5c9422"), d.r / 4, 0.6)
				Fx.burst(d.x2, d.z2, hex(if d.style then "#e8c080" else "#b4ff4a"), 8, 16)
			end
			l:sprite(if d.style then "boom_boom" else "boom_Toxic", x, y, 1601, { frame = math.min(6, (s - 1) * d.time / 0.3 * 6 + 1), scale = d.r * 8 / 62 })
		end
	end, nil, true)
end

-- Red drops running from (x, z) to whoever `target` returns.
function Fx.drain(x: number, z: number, target: () -> (number, number))
	for i = 1, 6 do
		local ox, oz = (math.random() - 0.5) * 4, (math.random() - 0.5) * 4
		Fx.run(0.3 + i * 0.05, function(l, t)
			local tx, tz = target()
			local k = t * t
			local sx, sy = View.screen(x + ox * (1 - k) + (tx - x) * k, z + oz * (1 - k) + (tz - z) * k)
			l:rect(math.floor(sx) - 1, math.floor(sy - math.sin(t * math.pi) * 10) - 1, 3, 3, hex(if i % 2 == 0 then "#ff8aa0" else "#ff3a5a"), 1600)
		end)
	end
end

function Fx.meteor(d: any)
	Fx.warn({ x = d.x, z = d.z, r = d.r, time = d.time })
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x, d.z)
		l:sprite("meteor", x + (1 - t) * 90 + 6, y - (1 - t) * 170 - 8, 1600)
	end)
end

function Fx.cone(d: any)
	local color = Fx.color(d.core)
	for i = 0, 12 do
		local a = d.aim + math.rad(d.arc) * (i / 12 - 0.5)
		local reach = d.range * (0.75 + math.random() * 0.25)
		Fx.run(0.18, function(l, t)
			local x1, y1 = View.screen(d.x + math.cos(a) * reach * t, d.z + math.sin(a) * reach * t)
			local x2, y2 = View.screen(d.x + math.cos(a) * reach * (t * 0.7 + 0.3), d.z + math.sin(a) * reach * (t * 0.7 + 0.3))
			l:line(x1, y1, x2, y2, 4 - t * 3, if i % 2 == 0 then color else WHITE, 1598)
		end)
	end
	View.addShake(0.5)
end

function Fx.wall(d: any)
	local color = Fx.color(d.core)
	Fx.run(d.time, function(l, t)
		local x1, y1 = View.screen(d.x1, d.z1)
		local x2, y2 = View.screen(d.x2, d.z2)
		local a = if t > 0.8 then 0.4 + 0.4 * math.sin(t * 160) else 0.8
		l:line(x1, y1, x2, y2, 6, color, 1594, a)
		l:line(x1, y1, x2, y2, 2, WHITE, 1595, a)
	end)
end

local turrets: { [number]: any } = {}
function Fx.turret(d: any)
	turrets[d.id] = { x = d.x, z = d.z, aim = 0, core = d.core }
	Fx.run(d.time, function(l, t)
		local me = turrets[d.id]
		local x, y = View.screen(d.x, d.z)
		local z = 20 + math.floor(d.z * 2 + 60) * 5
		l:sprite("shadow", x, y + 9, 10, { alpha = 0.4 })
		l:sprite("turret", x, y, z, { alpha = if t > 0.85 then 0.5 + 0.5 * math.sin(t * 200) else 1 })
		l:sprite("turret_gun", x + math.cos(me.aim) * 7, y - 2 + math.sin(me.aim) * 7, z + 1, { rot = math.deg(me.aim) })
	end)
end

function Fx.turretShot(d: any)
	local t = turrets[d.id]
	if t then
		t.aim = math.atan2(d.z - t.z, d.x - t.x)
		Fx.arc({ t.x + math.cos(t.aim) * 3, t.z + math.sin(t.aim) * 3, d.x, d.z }, t.core)
	end
end

---------------------------------------------------------------- the newer secondaries and items

-- One chord: a square sound wave made of blocks rolls out with notes riding on it. n: which chord, each louder than the last.
function Fx.chord(d: any)
	local loud = math.min(4, d.n)
	local color, turn = Fx.color(d.core), d.n * 0.3
	local size, count = 2 + loud, 24 + loud * 5
	Fx.run(0.42, function(l, t)
		local x, y = View.screen(d.x, d.z)
		local reach = d.r * 4 * (1 - (1 - t) ^ 2)
		for ring = 0, if loud > 1 then 1 else 0 do
			local out = reach * (1 - ring * 0.24)
			local bold = math.max(1, math.floor((size - ring * 2) * (1 - t * 0.5) + 0.5))
			for i = 1, count do
				local a = i / count * 6.283 + turn
				local far = out + (if i // 2 % 2 == 0 then loud + 1 else -loud - 1) -- square wave
				l:rect(math.floor(x + math.cos(a) * far - bold / 2), math.floor(y + math.sin(a) * far - bold / 2), bold, bold, if ring == 1 then WHITE elseif i % 4 < 2 then color else color:Lerp(WHITE, 0.5), 1598 + ring, math.min(1, (1 - t) * 2.5))
			end
		end
		l:sprite("disc", x, y, 8, { scale = reach / 32, tint = color, alpha = (0.1 + loud * 0.05) * (1 - t) })
		Fx.glow(l, x, y, 40 + loud * 14, color, 0.8 * (1 - t), 1587)
	end)
	for i = 1, 2 + loud * 2 do
		local a, far = i / (2 + loud * 2) * 6.283 + turn + math.random() * 0.5, d.r * (0.7 + math.random() * 0.4)
		Fx.run(0.6 + math.random() * 0.25, function(l, t)
			local k = 1 - (1 - t) ^ 2
			local x, y = View.screen(d.x + math.cos(a) * (3 + (far - 3) * k), d.z + math.sin(a) * (3 + (far - 3) * k))
			l:sprite(`note_{i % 2 + 1}`, x, y - 6 - 10 * k + math.sin(t * 14 + i) * 3, 1604, { rot = math.sin(t * 11 + i) * 18, scale = (0.8 + loud * 0.12) * math.min(1, t * 8), tint = if i % 3 == 0 then WHITE else color:Lerp(WHITE, 0.3), alpha = math.min(1, (1 - t) * 3) })
		end)
	end
	View.addShake(0.2 + loud * 0.17)
end

-- A saw blade: out in d.time, then back to wherever `home` is by then, in the same time. The server moves it the same way.
function Fx.saw(d: any, home: () -> (number, number))
	local color = Fx.color(d.core)
	local trail: { any } = {}
	local ex, ez = d.x + d.dx * d.reach, d.z + d.dz * d.reach
	local turned, bitAt = false, 0
	Fx.run(d.time * 2, function(l, t)
		local x, z
		if t < 0.5 then
			x, z = d.x + (ex - d.x) * t * 2, d.z + (ez - d.z) * t * 2
		else
			local hx, hz = home()
			x, z = ex + (hx - ex) * (t * 2 - 1), ez + (hz - ez) * (t * 2 - 1)
			if not turned then
				turned = true
				Fx.sparks(ex, ez, math.atan2(-d.dz, -d.dx), hex("#ffe27a"), 7)
				View.addShake(0.15)
			end
		end
		local now = Clock.now()
		table.insert(trail, { x = x, z = z, at = now })
		while trail[1] and now - trail[1].at > 0.13 do
			table.remove(trail, 1)
		end
		for i = 2, #trail do
			local x1, y1 = View.screen(trail[i - 1].x, trail[i - 1].z)
			local x2, y2 = View.screen(trail[i].x, trail[i].z)
			local k = i / #trail
			l:line(x1, y1, x2, y2, 14 * k, color, 1594, 0.35 * k)
			l:line(x1, y1, x2, y2, 4 * k, WHITE, 1595, 0.5 * k)
		end
		local sx, sy = View.screen(x, z)
		l:sprite("shadow", sx, sy + 12, 10, { alpha = 0.4 })
		Fx.glow(l, sx, sy, 26, color, 0.5, 1595)
		l:sprite("blade", sx, sy, 1597, { frame = math.floor(now * 30) % 3 + 1 })
		if now > bitAt then
			bitAt = now + 0.03
			Fx.bit(x, z, if math.random() < 0.5 then hex("#ffe27a") else color, 12, 2)
		end
	end)
end

local mines: { [number]: any } = {}
-- arm: seconds until it is live, wake: how close is too close.
function Fx.mine(d: any, arm: number, wake: number, time: number)
	local me = {}
	mines[d.id] = me
	local color, born = Fx.color(d.core), Clock.now()
	Fx.run(time + 1, function(l)
		if mines[d.id] ~= me then
			return
		end
		local age = Clock.now() - born
		local x, y = View.screen(d.x, d.z)
		local hop = math.max(0, math.sin(math.min(1, age / 0.22) * math.pi)) * 12
		local live = age > arm
		local lit = live and age % 0.7 < 0.16 or not live and math.floor(age * 16) % 2 == 0
		if live then
			local pulse = (age - arm) % 1.4 / 1.4
			l:sprite("ring", x, y, 8, { scale = wake * 8 / 64 * (0.3 + 0.7 * pulse), tint = color, alpha = 0.45 * (1 - pulse) })
		end
		l:sprite("shadow", x, y + 4, 9, { scale = 0.7, alpha = 0.45 })
		l:sprite("mine", x, y - hop, 11, { frame = if lit then 2 else 1 })
		if lit then
			Fx.glow(l, x, y - 4 - hop, 18, hex("#ff3d55"), 0.8, 12)
		end
	end)
end

-- Gone: set off, or its time ran out. The blast comes from the server.
function Fx.unmine(id: number)
	mines[id] = nil
end

-- A spike ball ran into somebody.
function Fx.smack(x: number, z: number, from: number)
	Fx.extra(0.16, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("hit_crit", sx, sy, 1599, { frame = t * 4 + 1, scale = 1.25, tint = hex("#dfe6f8") })
	end)
	Fx.sparks(x, z, from, hex("#ffe27a"), 5)
	View.addShake(0.12)
end

-- The clock stops: a white wave runs out from whoever did it. Run backwards it is the snap when everything moves again.
function Fx.tick(x: number, z: number, back: boolean)
	Fx.run(if back then 0.22 else 0.4, function(l, t)
		local k = if back then (1 - t) ^ 2 else 1 - (1 - t) ^ 2
		local sx, sy = View.screen(x, z)
		for i = 0, 2 do
			l:sprite("ring", sx, sy, 1700, { scale = math.max(0.05, k * (7 - i * 0.7)), tint = if i == 1 then hex("#8fe6ff") else WHITE, alpha = 0.9 * (1 - t) })
		end
		if t < 0.2 and Settings.flash == 1 then
			l:rect(-10, -10, Draw.width + 20, Draw.height + 20, WHITE, 1650, 0.35 * (1 - t * 5))
		end
	end)
	View.addShake(0.7)
end

-- A stretch of floor that ice skates went over: two thin lines that melt away.
function Fx.skated(x1: number, z1: number, x2: number, z2: number, fast: boolean)
	local dx, dz = x2 - x1, z2 - z1
	local long = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	local ox, oz = -dz / long * 0.55, dx / long * 0.55
	Fx.extra(1.3, function(l, t)
		for side = -1, 1, 2 do
			local ax, ay = View.screen(x1 + ox * side, z1 + oz * side)
			local bx, by = View.screen(x2 + ox * side, z2 + oz * side)
			l:line(ax, ay + 9, bx, by + 9, if fast then 2 else 1, if side == 1 then WHITE else hex("#8fe6ff"), 7, 0.65 * (1 - t))
		end
	end)
end

-- Ice thrown up by a hard turn or a stop. dx, dz: the way you were going.
function Fx.spray(x: number, z: number, dx: number, dz: number)
	for _ = 1, 3 do
		local a, v = math.atan2(dz, dx) + (math.random() - 0.5) * 1.4, 10 + math.random() * 16
		local big, up = math.random(1, 3), 5 + math.random() * 9
		Fx.extra(0.25 + math.random() * 0.15, function(l, t)
			local sx, sy = View.screen(x + math.cos(a) * v * t * 0.35, z + math.sin(a) * v * t * 0.35)
			l:rect(math.floor(sx), math.floor(sy + 9 - math.sin(t * math.pi) * up), big, big, if big == 2 then hex("#8fe6ff") else WHITE, 1210, 1 - t * t)
		end)
	end
end

-- Small square particle with gravity.
function Fx.bit(x: number, z: number, color: Color3, power: number, size: number, up: number?)
	if #bits > BITS then
		return
	end
	local a, v = math.random() * math.pi * 2, power * (0.3 + math.random() * 0.7)
	table.insert(bits, { x = x, z = z, h = 2, vx = math.cos(a) * v, vz = math.sin(a) * v, vh = (up or 14) * (0.5 + math.random()), color = color, size = math.max(1, math.floor(size * (0.5 + math.random()) + 0.5)), at = Clock.now(), life = 0.35 + math.random() * 0.35 })
end

-- A lump with weight: flies up, drops, and leaves a small stain in its color.
function Fx.gob(x: number, z: number, color: Color3, power: number, up: number)
	local a, v, frame = math.random() * 6.283, power * (0.4 + math.random() * 0.6), math.random(1, 3)
	local vh = up * (0.6 + math.random() * 0.6)
	local time = vh / 210 + 0.05
	local dx, dz = math.cos(a) * v, math.sin(a) * v * 0.7
	local fell = false
	Fx.extra(time, function(l, t)
		local sx, sy = View.screen(x + dx * t, z + dz * t)
		l:sprite("gob", sx, sy - 6 * (1 - t) - vh * 1.1 * t * (1 - t), 1210, { frame = frame, tint = color, sx = 1 - 0.2 * math.sin(t * 9), sy = 1 + 0.2 * math.sin(t * 9) })
		if t > 0.85 and not fell then
			fell = true
			Fx.mark("splat", x + dx, z + dz, color:Lerp(Color3.new(0, 0, 0), 0.35), 0.45 - frame * 0.08, 0.7)
		end
	end)
end

-- A shot lands. Each element has its own mark; angle is the way the shot was going.
function Fx.impact(core: string, x: number, z: number, angle: number, mine: boolean)
	local small = not mine or core == "Steel" or core == "Storm"
	Fx.extra(0.15, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("hit_" .. core, sx, sy, 1589, { frame = t * 4 + 1, scale = if small then 0.7 elseif core == "Blood" or core == "Samurai" then 0.8 else 1, rot = if core == "Blood" or core == "Samurai" then math.deg(angle) else 0, alpha = if mine then 1 else 0.5 })
	end)
	if mine then
		Fx.sparks(x, z, angle + math.pi, Fx.color(core), if core == "Fire" then 1 else 2)
	end
end

-- A shot that ran out of range.
function Fx.fizz(core: string, x: number, z: number)
	Fx.extra(0.08, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("hit_" .. core, sx, sy, 1588, { frame = t * 2 + 3, scale = 0.6, alpha = 0.6 })
	end)
end

-- Dust kicked out behind you and streaks along the way.
function Fx.dash(x: number, z: number, dx: number, dz: number, color: Color3)
	View.kick(math.atan2(dz, dx), 2.5)
	for i = -1, 1 do
		Fx.smoke(x - dx * 1.5 - dz * i * 1.6, z + 2 - dz * 1.5 + dx * i * 1.6, hex("#b8b0b4"), 0.7, 0.32 + math.random() * 0.12)
	end
	for i = -2, 2 do
		local side, from = i * 0.95, math.random() * 3
		Fx.extra(0.2 + math.random() * 0.08, function(l, t)
			local far = 16 * (1 - (1 - t) ^ 2) + from
			local near = far - 7 * (1 - t)
			local x1, y1 = View.screen(x + dx * near - dz * side, z + dz * near + dx * side)
			local x2, y2 = View.screen(x + dx * far - dz * side, z + dz * far + dx * side)
			l:line(x1, y1 + 2, x2, y2 + 2, if i % 2 == 0 then 2 else 1, if i % 2 == 0 then color else WHITE, 19, 0.75 * (1 - t))
		end)
	end
end

-- A column of light with chevrons running up it.
function Fx.levelUp(target: () -> (number, number))
	local gold = hex("#ffc93c")
	Fx.run(1, function(l, t)
		local x, y = View.screen(target())
		local w = 15 * math.min(1, t * 8) * math.min(1, (1 - t) * 3)
		l:rect(x - w, y - 62, w * 2, 72, gold, 18, 0.22)
		l:rect(x - w, y - 62, 2, 72, gold, 18, 0.7)
		l:rect(x + w - 2, y - 62, 2, 72, gold, 18, 0.7)
		for i = 0, 2 do
			local k = (t * 1.6 + i / 3) % 1
			l:sprite("arrow", x, y + 8 - k * 64, 1603, { rot = 180, tint = if i == 0 then WHITE else gold, scale = 1.5, alpha = math.sin(k * math.pi) * math.min(1, (1 - t) * 4) })
		end
		l:sprite("ring", x, y + 8, 18, { sx = 0.3 + t * 1.3, sy = (0.3 + t * 1.3) * 0.45, tint = gold, alpha = 1 - t })
		Fx.glow(l, x, y - 6, 60, gold, 0.6 * (1 - t), 17)
	end)
end

-- Your health just became dangerous.
local function nearDeath(x: number, z: number)
	View.addShake(0.5)
	Fx.run(0.5, function(l, t)
		local sx, sy = View.screen(x, z)
		local k = 1 - (1 - t) ^ 3
		l:sprite("ring", sx, sy, 1599, { scale = 0.3 + k * 2.4, tint = hex("#ff3d55"), alpha = 0.9 * (1 - t) })
		l:sprite("ring", sx, sy, 1599, { scale = 0.2 + k * 1.5, tint = WHITE, alpha = 0.7 * (1 - t) })
	end)
	for _ = 1, 5 do
		Fx.gob(x, z, hex("#d8183c"), 6, 50)
	end
end

local wasLow, dripAt = false, 0
local function watchHealth()
	local s = Game.state
	if not s or not s.hp or not s.maxHp or s.down then
		wasLow = false
		return
	end
	local low = s.hp > 0 and s.hp < s.maxHp * 0.3
	if low and not wasLow and Game.phase.phase == "combat" then
		nearDeath(Game.pos.X, Game.pos.Z)
	end
	wasLow = low
	if low and Clock.now() > dripAt then
		dripAt = Clock.now() + 0.45
		Fx.gob(Game.pos.X, Game.pos.Z, hex("#d8183c"), 2, 18)
	end
end

-- Streaks flying out along a direction, for bullet hits.
function Fx.sparks(x: number, z: number, angle: number, color: Color3, count: number)
	for _ = 1, count do
		local a, v = angle + (math.random() - 0.5) * 1.5, 14 + math.random() * 20
		Fx.extra(0.12 + math.random() * 0.1, function(l, t)
			local sx, sy = View.screen(x + math.cos(a) * v * t * 0.2, z + math.sin(a) * v * t * 0.2)
			l:sprite("spark", sx, sy, 1589, { rot = math.deg(a), sx = 1 - t * 0.6, sy = 1 - t, tint = color })
		end)
	end
end

function Fx.burst(x: number, z: number, color: Color3, count: number, power: number)
	for _ = 1, count do
		Fx.bit(x, z, color, power, 3)
	end
end

function Fx.puff(x: number, z: number, color: Color3?, scale: number?)
	Fx.extra(0.35, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("puff", sx, sy - t * 6, 12, { frame = t * 4 + 1, tint = color or hex("#a9a6b3"), alpha = 0.6, scale = scale or 0.7 })
	end)
end

-- Spent shells hop once and lie there for a moment.
function Fx.casing(x: number, z: number, dir: number)
	local vx, spin, dz = -dir * (3 + math.random() * 4), math.random() * 360, 1.5 + math.random() * 1.5
	Fx.extra(1.3, function(l, t)
		local s = t * 1.3
		local k = math.min(1, s / 0.5)
		local h = if s < 0.32 then 11 * math.sin(s / 0.32 * math.pi) + 5 * (1 - s / 0.32) elseif s < 0.5 then 3 * math.sin((s - 0.32) / 0.18 * math.pi) else 0
		local sx, sy = View.screen(x + vx * k, z + dz * k)
		l:sprite("casing", sx, sy - h, if k < 1 then 1210 else 7, { rot = spin + k * 720, alpha = if t > 0.8 then (1 - t) * 5 else 1 })
	end)
end

-- Pixels from the middle of each enemy to the top of its picture. World keeps this up to date.
Fx.tops = {} :: { [number]: number }

-- One running total per enemy: hits that follow each other quickly add up and the number jumps, instead of a new one on top of it.
local lastByEnemy: { [string]: any } = {}
function Fx.number(id: number, amount: number, x: number, z: number, style: string, mine: boolean)
	local now = Clock.now()
	if style == "crit" and mine then
		Fx.extra(0.17, function(l, t)
			local sx, sy = View.screen(x, z)
			l:sprite("hit_crit", sx, sy - 2, 1590, { frame = t * 4 + 1, scale = 1.5, rot = 45 })
		end)
	end
	if Settings.numbers == 0 then
		return
	end
	local key = `{id}{style}{mine}`
	local n = lastByEnemy[key]
	if n and now - n.at < 0.3 and now - n.born < 1 then
		n.amount += amount
		n.x, n.z = x, z
		if now - n.at > 0.1 then
			n.hopAt = now
		end
		n.at = now
		return
	end
	if #numbers > (if PHONE then 12 else 24) then
		table.remove(numbers, 1)
	end
	n = { at = now, born = now, hopAt = now, amount = amount, x = x, z = z, style = style, mine = mine, key = key, id = id, push = 0, side = if #numbers % 2 == 0 then 1 else -1 }
	lastByEnemy[key] = n
	table.insert(numbers, n)
end

function Fx.float(text: string, x: number, z: number, color: Color3)
	Fx.run(0.9, function(l, t)
		local sx, sy = View.screen(x, z)
		l:text(text, sx, sy - 26 - 14 * t, 1720, color, { align = "c", alpha = 1 - t * t })
	end)
end

function Fx.clear()
	table.clear(active)
	table.clear(marks)
	table.clear(turrets)
	table.clear(mines)
	table.clear(bits)
	table.clear(numbers)
	table.clear(lastByEnemy)
	table.clear(Fx.tops)
	extras = 0
end

-- Newest numbers keep their place; older ones in the way slide up.
local function drawNumbers(l: any, now: number)
	local placed: { any } = {}
	for i = #numbers, 1, -1 do
		local n = numbers[i]
		local t = (now - n.at) / 0.55
		if t >= 1 then
			table.remove(numbers, i)
			if lastByEnemy[n.key] == n then
				lastByEnemy[n.key] = nil
			end
			continue
		end
		local x, y = View.screen(n.x, n.z)
		local text = tostring(n.amount)
		local size = if n.mine and (n.style == "crit" or n.amount >= 100) then 2 else 1
		local w, h = Draw.textWidth(text, size), 9 * size
		x += n.side * (7 + w / 2)
		y -= math.min(26, (Fx.tops[n.id] or 14) * 0.6) + 4 + 12 * (1 - (1 - t) ^ 2)
		local free, tries = y, 0
		local i2 = 1
		while i2 <= #placed and tries < 30 do
			local p = placed[i2]
			if math.abs(p[1] - x) < (p[3] + w) / 2 + 1 and free < p[2] + p[4] and free + h > p[2] then
				free, i2, tries = p[2] - h, 1, tries + 1
			else
				i2 += 1
			end
		end
		n.push += (free - y - n.push) * 0.35
		table.insert(placed, { x, free, w, h })
		local hop = math.max(0, 1 - (now - n.hopAt) / 0.1)
		l:text(text, math.floor(x), math.floor(y + n.push - hop * 3), 1700, if hop > 0.3 then WHITE else Fx.color(n.style), { align = "c", size = size, alpha = (if n.mine then 1 else 0.45) * math.min(1, (1 - t) * 3) })
	end
end

function Fx.draw(l: any)
	local now, foe = Clock.now(), Clock.foe()
	watchHealth()
	for i = #active, 1, -1 do
		local a = active[i]
		if a then
			local t = ((if a.foe then foe else now) - a.at) / a.time
			if t >= 1 then
				table.remove(active, i)
				if a.extra then
					extras -= 1
				end
			else
				a.draw(l, t)
			end
		end
	end
	for i = #bits, 1, -1 do
		local b = bits[i]
		local t = now - b.at
		if t > b.life then
			table.remove(bits, i)
		else
			local x, y = View.screen(b.x + b.vx * t, b.z + b.vz * t)
			local h = math.max(0, b.h + b.vh * t - 45 * t * t)
			l:rect(math.floor(x), math.floor(y - h * 4), b.size, b.size, b.color, 1591)
		end
	end
	drawNumbers(l, now)
end

return Fx
