-- Short-lived effects in the world: explosions, lightning, warnings, particles, damage numbers.
local Draw = require(script.Parent.Draw)
local View = require(script.Parent.View)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local Game = require(script.Parent.Game)
local hex = Draw.hex

local Fx = {}
type Timed = { at: number, time: number, draw: (any, number) -> (), id: number? }
local active: { Timed } = {}
local bits: { any } = {}
local numbers: { any } = {}
local WHITE = Color3.new(1, 1, 1)
local COLORS: { [string]: string } = {
	Fire = "#ff6a2b", Frost = "#67d8ff", Storm = "#b78bff", Steel = "#ffc93c", ice = "#8fe6ff", shock = "#c79bff", burn = "#ff9a2b",
	boom = "#ffe27a", enemy = "#ff3d55", hit = "#ffffff", crit = "#ffc93c", Blood = "#ff3a5a", Toxic = "#b4ff4a",
}
function Fx.color(name: string): Color3
	return hex(COLORS[name] or "#ffffff")
end

-- Phones get fewer particles. They only thin out when a lot is going on.
local PHONE = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled
local BITS, MARKS = if PHONE then 80 else 260, if PHONE then 20 else 46

function Fx.run(time: number, draw: (any, number) -> (), id: number?)
	table.insert(active, { at = Clock.now(), time = time, draw = draw, id = id })
end

local BOOM: { [string]: string } = { Fire = "Fire", Frost = "Frost", ice = "Frost", shock = "shock", boom = "boom", enemy = "enemy", Storm = "shock", Steel = "boom", Blood = "Blood", Toxic = "Toxic" }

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

-- Boss death: explosions walk across the body before the big one.
function Fx.bossDeath(x: number, z: number, color: Color3)
	for i = 0, 9 do
		local dx, dz = (math.random() - 0.5) * 11, (math.random() - 0.5) * 9
		local wait = i * 0.11
		local done = false
		Fx.run(wait + 0.02, function() end)
		Fx.run(wait + 0.4, function(l, t)
			local s = t * (wait + 0.4) - wait
			if s > 0 then
				if not done then
					done = true
					View.addShake(0.5)
				end
				local sx, sy = View.screen(x + dx, z + dz)
				l:sprite("boom_boom", sx, sy, 1605, { frame = s / 0.4 * 6 + 1, scale = 0.8 })
				Fx.glow(l, sx, sy, 40, hex("#ffb03b"), 0.7 * (1 - s / 0.4), 1604)
			end
		end)
	end
	Fx.run(2, function(l, t)
		local s = t * 2 - 1.15
		if s > 0 then
			local sx, sy = View.screen(x, z)
			for i = 1, 10 do
				local a = i * 36 + s * 40
				l:sprite("ray", sx + math.cos(math.rad(a - 90)) * 110 * (0.4 + s), sy + math.sin(math.rad(a - 90)) * 110 * (0.4 + s), 1606, { rot = a, sy = 0.6 + s, sx = 0.8, tint = if i % 2 == 0 then color else WHITE, alpha = 0.55 * math.max(0, 1 - s / 0.8) })
			end
			l:sprite("ring", sx, sy, 1607, { scale = 0.5 + s * 9, tint = WHITE, alpha = math.max(0, 1 - s / 0.6) })
			l:sprite("boom_enemy", sx, sy, 1608, { frame = math.min(6, s / 0.6 * 6 + 1), scale = 2.6, alpha = if s < 0.6 then 1 else 0 })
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
	local name = "boom_" .. (BOOM[d.style] or "boom")
	Fx.run(0.36, function(l, t)
		local x, y = View.screen(d.x, d.z)
		l:sprite(name, x, y, 1601, { frame = t * 6 + 1, scale = math.max(0.5, d.r * 8 / 58) })
		Fx.glow(l, x, y, d.r * 9, Fx.color(d.style), 0.75 * (1 - t), 1587)
	end)
	if d.r > 5 then
		Fx.mark("splat", d.x, d.z, hex(if d.style == "Frost" or d.style == "ice" then "#bfeeff" else "#150f10"), d.r / 7, if d.style == "Frost" or d.style == "ice" then 0.16 else 0.4)
	end
	for _ = 1, 5 do
		Fx.bit(d.x, d.z, Fx.color(d.style), 14, 3)
	end
end

-- Ground telegraph. Red ones hurt; the fill grows until the hit lands.
function Fx.warn(d: any)
	local color = hex(if d.danger then "#ff3d55" else "#ffc93c")
	Fx.run(d.time, function(l, t)
		local up = if d.danger and Game.phase.mod == "Blackout" then 1565 else 0 -- above the darkness
		local x, y = View.screen(d.x, d.z)
		local s = d.r * 8 / 64
		l:sprite("disc", x, y, 7 + up, { scale = s, tint = color, alpha = 0.18 })
		l:sprite("disc", x, y, 8 + up, { scale = s * t, tint = color, alpha = 0.3 })
		l:sprite("ring", x, y, 9 + up, { scale = s, tint = color, alpha = 0.55 + 0.35 * math.sin(t * 30) })
	end, d.id)
end

function Fx.line(d: any)
	local red = hex("#ff3d55")
	Fx.run(d.time, function(l, t)
		local x1, y1 = View.screen(d.x, d.z)
		local x2, y2 = View.screen(d.x + d.dx * d.len, d.z + d.dz * d.len)
		l:line(x1, y1, x2, y2, d.w * 4, red, 7, 0.2)
		l:line(x1, y1, x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, d.w * 4 * (if d.beam then t else 1), red, 8, 0.28)
	end, d.id)
	if d.beam then
		local start = Clock.now() + d.time
		Fx.run(d.time + 0.22, function(l)
			local t = (Clock.now() - start) / 0.22
			if t > 0 then
				local x1, y1 = View.screen(d.x, d.z)
				local x2, y2 = View.screen(d.x + d.dx * d.len, d.z + d.dz * d.len)
				l:line(x1, y1, x2, y2, d.w * 4 * (1 - t), hex(d.color or "#4dffb0"), 1602)
				l:line(x1, y1, x2, y2, d.w * 2 * (1 - t), WHITE, 1603)
			end
		end)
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
			l:sprite(if d.style then "boom_enemy" else "boom_Toxic", x, y, 1601, { frame = math.min(6, (s - 1) * d.time / 0.3 * 6 + 1), scale = d.r * 8 / 62 })
		end
	end)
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

-- Small square particle with gravity.
function Fx.bit(x: number, z: number, color: Color3, power: number, size: number, up: number?)
	if #bits > BITS then
		return
	end
	local a, v = math.random() * math.pi * 2, power * (0.3 + math.random() * 0.7)
	table.insert(bits, { x = x, z = z, h = 2, vx = math.cos(a) * v, vz = math.sin(a) * v, vh = (up or 14) * (0.5 + math.random()), color = color, size = math.max(1, math.floor(size * (0.5 + math.random()) + 0.5)), at = Clock.now(), life = 0.35 + math.random() * 0.35 })
end

-- Streaks flying out along a direction, for bullet hits.
function Fx.sparks(x: number, z: number, angle: number, color: Color3, count: number)
	for _ = 1, count do
		local a, v = angle + (math.random() - 0.5) * 1.5, 14 + math.random() * 20
		Fx.run(0.12 + math.random() * 0.1, function(l, t)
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
	Fx.run(0.35, function(l, t)
		local sx, sy = View.screen(x, z)
		l:sprite("puff", sx, sy - t * 6, 12, { frame = t * 4 + 1, tint = color or hex("#a9a6b3"), alpha = 0.6, scale = scale or 0.7 })
	end)
end

function Fx.casing(x: number, z: number, dir: number)
	local vx, spin = -dir * (5 + math.random() * 5), math.random() * 360
	Fx.run(0.6, function(l, t)
		local sx, sy = View.screen(x + vx * t, z)
		l:sprite("casing", sx, sy - 40 * t * (1 - t) + 6 * t, 1592, { rot = spin + t * 700, alpha = 1 - t * t })
	end)
end

local lastByEnemy: { [string]: any } = {}
function Fx.number(id: number, amount: number, x: number, z: number, style: string, mine: boolean)
	if Settings.numbers == 0 then
		return
	end
	local key = `{id}{style}`
	local n = lastByEnemy[key]
	-- Pellets landing together add up into one number.
	if n and Clock.now() - n.at < 0.12 then
		n.amount += amount
		return
	end
	if #numbers > 40 then
		return
	end
	n = { at = Clock.now(), amount = amount, x = x + (math.random() - 0.5) * 2, z = z, style = style, mine = mine, key = key }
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
	table.clear(bits)
end

function Fx.draw(l: any)
	local now = Clock.now()
	for i = #active, 1, -1 do
		local a = active[i]
		if a then
			local t = (now - a.at) / a.time
			if t >= 1 then
				table.remove(active, i)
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
	for i = #numbers, 1, -1 do
		local n = numbers[i]
		local t = (now - n.at) / 0.6
		if t >= 1 then
			table.remove(numbers, i)
			if lastByEnemy[n.key] == n then
				lastByEnemy[n.key] = nil
			end
		else
			local x, y = View.screen(n.x, n.z)
			local size = if n.style == "crit" or n.amount >= 100 then 2 else 1
			l:text(tostring(n.amount), math.floor(x), math.floor(y - 18 - 16 * (1 - (1 - t) ^ 2)), 1700, if t < 0.12 then WHITE else Fx.color(n.style), { align = "c", size = size, alpha = if n.mine then 1 else 0.5 })
		end
	end
end

return Fx
