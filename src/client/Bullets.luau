-- Player shots (hits reported to the server) and enemy bullets (visual only; the server decides those hits).
local Game = require(script.Parent.Game)
local Fx = require(script.Parent.Fx)
local View = require(script.Parent.View)
local World = require(script.Parent.World)
local Geo, T = Game.Geo, Game.Tuning

local Bullets = { pending = {} :: { any } }
local shots: { any } = {}
local enemyShots: { [number]: any } = {}

function Bullets.fire(shot: any, mine: boolean)
	for i = 1, shot.pellets do
		local a = Geo.pelletAngle(shot.aim, i, shot.pellets, shot.spread, shot.jitter, shot.id)
		table.insert(shots, {
			core = shot.core, x = shot.x, z = shot.z, a = a, dx = math.cos(a), dz = math.sin(a), d = 0, range = shot.range, speed = shot.speed,
			mine = mine, id = shot.id, pellet = i, left = (shot.pierce or 0) + 1, hit = {}, beam = shot.speed > 300, power = shot.power,
		})
	end
end

function Bullets.enemy(list: { any })
	for _, b in list do
		enemyShots[b[1]] = { x = b[2], z = b[3], vx = b[4], vz = b[5], life = b[6], r = b[7], at = os.clock() }
	end
end

function Bullets.removeEnemy(id: number)
	local b = enemyShots[id]
	if b then
		local age = os.clock() - b.at
		Fx.burst(b.x + b.vx * age, b.z + b.vz * age, Fx.color("enemy"), 3, 10)
		enemyShots[id] = nil
	end
end

function Bullets.clear(onlyEnemy: boolean?)
	table.clear(enemyShots)
	if not onlyEnemy then
		table.clear(shots)
	end
end

function Bullets.step(dt: number)
	for i = #shots, 1, -1 do
		local s = shots[i]
		local d2 = math.min(s.range, s.d + s.speed * dt)
		local x1, z1 = s.x + s.dx * s.d, s.z + s.dz * s.d
		local x2, z2 = s.x + s.dx * d2, s.z + s.dz * d2
		local wall = Geo.cast(x1, z1, x2, z2, Game.boxes, 0, T.Half)
		if wall then
			d2 = s.d + (d2 - s.d) * wall
			x2, z2 = s.x + s.dx * d2, s.z + s.dz * d2
		end
		-- Closest enemies first so piercing shots hit in order.
		local touched = {}
		for _, e in World.enemies do
			if not s.hit[e.id] and Geo.distToSeg(e.x, e.z, x1, z1, x2, z2) < e.radius + 0.4 then
				table.insert(touched, { e = e, d = (e.x - x1) * s.dx + (e.z - z1) * s.dz })
			end
		end
		table.sort(touched, function(a, b)
			return a.d < b.d
		end)
		local color = Fx.color(s.core)
		for _, hit in touched do
			if s.left <= 0 then
				break
			end
			local e = hit.e
			s.hit[e.id] = true
			s.left -= 1
			Fx.burst(e.x - s.dx * e.radius, e.z - s.dz * e.radius, color, 2, 12)
			if s.mine then
				World.flash(e)
				table.insert(Bullets.pending, { s.id, s.pellet, e.id })
			end
		end
		if s.beam then
			local ax, az, bx, bz = x1, z1, x2, z2
			Fx.run(0.16, function(l, t)
				local sx, sy = View.screen(ax, az)
				local ex, ey = View.screen(bx, bz)
				l:line(sx, sy, ex, ey, 6 * (1 - t), color, 596)
				l:line(sx, sy, ex, ey, 2, Color3.new(1, 1, 1), 597, 1 - t)
			end)
		end
		s.d = d2
		if wall or s.left <= 0 or d2 >= s.range then
			if wall then
				Fx.burst(x2, z2, color, 3, 9)
			end
			table.remove(shots, i)
		end
	end
end

function Bullets.draw(l: any)
	local now = os.clock()
	for _, s in shots do
		if not s.beam then
			local x, y = View.screen(s.x + s.dx * s.d, s.z + s.dz * s.d)
			l:sprite("shot_" .. s.core, x, y, 580, { frame = math.floor(now * 20) % 2 + 1, rot = math.deg(s.a), alpha = if s.mine then 1 else 0.55, scale = if s.power then 1.35 else 1 })
		end
	end
	for id, b in enemyShots do
		local age = now - b.at
		if age > b.life then
			enemyShots[id] = nil
		else
			local x, y = View.screen(b.x + b.vx * age, b.z + b.vz * age)
			if b.r > 1.5 then
				l:sprite("saw", x, y, 585, { frame = math.floor(now * 18) % 3 + 1 })
			else
				l:sprite("orb", x, y, 585, { frame = math.floor(now * 10) % 2 + 1 })
			end
		end
	end
end

return Bullets
