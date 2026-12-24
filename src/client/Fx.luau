-- Short-lived effects in the world: explosions, lightning, warnings, particles, damage numbers.
local Draw = require(script.Parent.Draw)
local View = require(script.Parent.View)
local hex = Draw.hex

local Fx = {}
type Timed = { at: number, time: number, draw: (any, number) -> (), id: number? }
local active: { Timed } = {}
local bits: { any } = {}
local numbers: { any } = {}
local WHITE = Color3.new(1, 1, 1)
local COLORS: { [string]: string } = {
	Fire = "#ff6a2b", Frost = "#67d8ff", Storm = "#b78bff", Steel = "#ffc93c", ice = "#8fe6ff", shock = "#c79bff", burn = "#ff9a2b",
	boom = "#ffe27a", enemy = "#ff3d55", hit = "#ffffff", crit = "#ffc93c",
}
function Fx.color(name: string): Color3
	return hex(COLORS[name] or "#ffffff")
end

function Fx.run(time: number, draw: (any, number) -> (), id: number?)
	table.insert(active, { at = os.clock(), time = time, draw = draw, id = id })
end

local BOOM: { [string]: string } = { Fire = "Fire", Frost = "Frost", ice = "Frost", shock = "shock", boom = "boom", enemy = "enemy", Storm = "shock", Steel = "boom" }

function Fx.ring(d: any)
	local name = "boom_" .. (BOOM[d.style] or "boom")
	Fx.run(0.36, function(l, t)
		local x, y = View.screen(d.x, d.z)
		l:sprite(name, x, y, 601, { frame = t * 6 + 1, scale = math.max(0.5, d.r * 8 / 58) })
	end)
	for _ = 1, 5 do
		Fx.bit(d.x, d.z, Fx.color(d.style), 14, 3)
	end
end

-- Ground telegraph. Red ones hurt; the fill grows until the hit lands.
function Fx.warn(d: any)
	local color = hex(if d.danger then "#ff3d55" else "#ffc93c")
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x, d.z)
		local s = d.r * 8 / 64
		l:sprite("disc", x, y, 7, { scale = s, tint = color, alpha = 0.18 })
		l:sprite("disc", x, y, 8, { scale = s * t, tint = color, alpha = 0.3 })
		l:sprite("ring", x, y, 9, { scale = s, tint = color, alpha = 0.55 + 0.35 * math.sin(t * 30) })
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
		local start = os.clock() + d.time
		Fx.run(d.time + 0.22, function(l)
			local t = (os.clock() - start) / 0.22
			if t > 0 then
				local x1, y1 = View.screen(d.x, d.z)
				local x2, y2 = View.screen(d.x + d.dx * d.len, d.z + d.dz * d.len)
				l:line(x1, y1, x2, y2, d.w * 4 * (1 - t), hex("#4dffb0"), 602)
				l:line(x1, y1, x2, y2, d.w * 2 * (1 - t), WHITE, 603)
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
			l:line(x1, y1, x2, y2, 3 - t * 2, color, 598)
			l:line(x1, y1, x2, y2, 1, WHITE, 599, 1 - t)
		end
	end)
end

function Fx.lob(d: any)
	Fx.warn({ x = d.x2, z = d.z2, r = d.r, time = d.time })
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x1 + (d.x2 - d.x1) * t, d.z1 + (d.z2 - d.z1) * t)
		l:sprite("shadow", x, y, 10, { scale = 0.4, alpha = 0.4 })
		l:sprite("nade", x, y - 110 * t * (1 - t), 597, { rot = t * 720 })
	end)
end

function Fx.meteor(d: any)
	Fx.warn({ x = d.x, z = d.z, r = d.r, time = d.time })
	Fx.run(d.time, function(l, t)
		local x, y = View.screen(d.x, d.z)
		l:sprite("meteor", x + (1 - t) * 90 + 6, y - (1 - t) * 170 - 8, 600)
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
			l:line(x1, y1, x2, y2, 4 - t * 3, if i % 2 == 0 then color else WHITE, 598)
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
		l:line(x1, y1, x2, y2, 6, color, 594, a)
		l:line(x1, y1, x2, y2, 2, WHITE, 595, a)
	end)
end

local turrets: { [number]: any } = {}
function Fx.turret(d: any)
	turrets[d.id] = { x = d.x, z = d.z, aim = 0, core = d.core }
	Fx.run(d.time, function(l, t)
		local me = turrets[d.id]
		local x, y = View.screen(d.x, d.z)
		local z = 20 + math.floor(d.z * 2 + 60)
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
	if #bits > 220 then
		return
	end
	local a, v = math.random() * math.pi * 2, power * (0.3 + math.random() * 0.7)
	table.insert(bits, { x = x, z = z, h = 2, vx = math.cos(a) * v, vz = math.sin(a) * v, vh = (up or 14) * (0.5 + math.random()), color = color, size = math.max(1, math.floor(size * (0.5 + math.random()) + 0.5)), at = os.clock(), life = 0.35 + math.random() * 0.35 })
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
		l:sprite("casing", sx, sy - 40 * t * (1 - t) + 6 * t, 592, { rot = spin + t * 700, alpha = 1 - t * t })
	end)
end

local lastByEnemy: { [string]: any } = {}
function Fx.number(id: number, amount: number, x: number, z: number, style: string, mine: boolean)
	local key = `{id}{style}`
	local n = lastByEnemy[key]
	-- Pellets landing together add up into one number.
	if n and os.clock() - n.at < 0.12 then
		n.amount += amount
		return
	end
	if #numbers > 40 then
		return
	end
	n = { at = os.clock(), amount = amount, x = x + (math.random() - 0.5) * 2, z = z, style = style, mine = mine, key = key }
	lastByEnemy[key] = n
	table.insert(numbers, n)
end

function Fx.float(text: string, x: number, z: number, color: Color3)
	Fx.run(0.9, function(l, t)
		local sx, sy = View.screen(x, z)
		l:text(text, sx, sy - 26 - 14 * t, 720, color, { align = "c", alpha = 1 - t * t })
	end)
end

function Fx.clear()
	table.clear(active)
	table.clear(turrets)
	table.clear(bits)
end

function Fx.draw(l: any)
	local now = os.clock()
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
			l:rect(math.floor(x), math.floor(y - h * 4), b.size, b.size, b.color, 591)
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
			l:text(tostring(n.amount), math.floor(x), math.floor(y - 18 - 16 * (1 - (1 - t) ^ 2)), 700, if t < 0.12 then WHITE else Fx.color(n.style), { align = "c", size = size, alpha = if n.mine then 1 else 0.5 })
		end
	end
end

return Fx
