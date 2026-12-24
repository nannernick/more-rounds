-- Player shots (hits reported to the server) and enemy bullets (visual only; the server decides those hits).
local Game = require(script.Parent.Game)
local Fx = require(script.Parent.Fx)
local View = require(script.Parent.View)
local Draw = require(script.Parent.Draw)
local World = require(script.Parent.World)
local Clock = require(script.Parent.Clock)
local Geo, T = Game.Geo, Game.Tuning

local Bullets = { pending = {} :: { any } }
local shots: { any } = {}
local enemyShots: { [number]: any } = {}

-- Item id -> level, for items that change how your bullets look. Set by Main.
Bullets.look = {} :: { [string]: number }
local NONE: { [string]: number } = {}

-- How hard each gun pushes the camera, and an enemy it hits (per pellet), in art pixels.
local KICK: { [string]: number } = { Fire = 3.6, Storm = 0.9, Frost = 4.6, Steel = 0.8, Blood = 3 }
local PUSH: { [string]: number } = { Fire = 1.1, Storm = 1.3, Frost = 5, Steel = 0.8, Blood = 3.6 }

function Bullets.fire(shot: any, mine: boolean)
	if mine then
		View.kick(shot.aim + math.pi + (if shot.core == "Steel" then math.random() - 0.5 else 0), (KICK[shot.core] or 2) * (if shot.power then 1.3 else 1))
	end
	for i = 1, shot.pellets do
		local a = Geo.pelletAngle(shot.aim, i, shot.pellets, shot.spread, shot.jitter, shot.id)
		table.insert(shots, {
			core = shot.core, x = shot.x, z = shot.z, a = a, a0 = a, dx = math.cos(a), dz = math.sin(a), d = 0, range = shot.range, speed = shot.speed,
			mine = mine, id = shot.id, pellet = i, left = (shot.pierce or 0) + 1, hit = {}, beam = shot.speed > 300, power = shot.power,
			px = shot.x, pz = shot.z, bend = math.rad(shot.bend or 0), path = if (shot.bend or 0) > 0 then {} else nil,
		})
	end
end

function Bullets.enemy(list: { any })
	for _, b in list do
		enemyShots[b[1]] = { x = b[2], z = b[3], vx = b[4], vz = b[5], life = b[6], r = b[7], look = b[8], at = Clock.foe() }
	end
end

-- cut: by a blade. It falls apart in two halves.
function Bullets.removeEnemy(id: number, cut: boolean?): (number?, number?)
	local b = enemyShots[id]
	if b then
		local age = Clock.foe() - b.at
		if cut then
			local x, z, a = b.x + b.vx * age, b.z + b.vz * age, math.atan2(b.vz, b.vx)
			local dx, dz = math.cos(a), math.sin(a)
			Fx.extra(0.3, function(l, t)
				local sx, sy = View.screen(x + b.vx * 0.05 * t, z + b.vz * 0.05 * t)
				for half = 0, 1 do
					local side = half * 2 - 1
					local away = 2 + 11 * (1 - (1 - t) ^ 2)
					l:sprite("orb", sx - dz * side * away, sy + dx * side * away + 14 * t * t, 1582, { cut = { 1, 2, half }, rot = math.deg(a) + side * t * 200, alpha = if t > 0.6 then (1 - t) * 2.5 else 1 })
				end
				if t < 0.4 then
					l:line(sx - dx * 9, sy - dz * 9, sx + dx * 9, sy + dz * 9, 2 * (1 - t * 2.5) + 0.5, Color3.new(1, 1, 1), 1582, 1 - t * 2)
				end
			end)
			enemyShots[id] = nil
			return x, z
		end
		Fx.burst(b.x + b.vx * age, b.z + b.vz * age, Fx.color("enemy"), 3, 10)
		enemyShots[id] = nil
	end
	return nil, nil
end

function Bullets.clear(onlyEnemy: boolean?)
	table.clear(enemyShots)
	if not onlyEnemy then
		table.clear(shots)
	end
end

-- Magnetized Rounds. Who this pellet is pulled to: someone in front of it, inside the cone around its first direction, in plain sight
-- from where it was fired. The server judges the hit from that same point.
local function attract(s: any): any
	local best, bestScore = nil, math.huge
	for _, e in World.enemies do
		local dx, dz = e.x - s.x, e.z - s.z
		local far = math.sqrt(dx * dx + dz * dz)
		if not s.hit[e.id] and not e.hidden and far < s.range and (e.x - s.px) * s.dx + (e.z - s.pz) * s.dz > 0 then
			local off = math.abs((math.atan2(dz, dx) - s.a0 + math.pi) % (math.pi * 2) - math.pi)
			local score = off + far * 0.004
			if off < s.bend and score < bestScore and not Geo.cast(s.x, s.z, e.x, e.z, Game.Rooms.cover(Game.boxes), 0, T.Half) then
				best, bestScore = e, score
			end
		end
	end
	return best
end

local BEND = math.rad(5) -- how sharply it can turn, per stud
-- Moves the pellet `far` studs and bends its path. It never leaves the cone.
local function bend(s: any, far: number)
	local target = s.target
	if not target or s.hit[target.id] or World.enemies[target.id] ~= target or (target.x - s.px) * s.dx + (target.z - s.pz) * s.dz <= 0 then
		target = if s.d >= (s.lookAt or 0) then attract(s) else nil
		s.lookAt = s.d + 3
		s.target = target
	end
	if target then
		local turn = (math.atan2(target.z - s.pz, target.x - s.px) - s.a + math.pi) % (math.pi * 2) - math.pi
		s.a += math.clamp(turn, -BEND * far, BEND * far)
	end
	local x, z = s.px + math.cos(s.a) * far, s.pz + math.sin(s.a) * far
	local off = (math.atan2(z - s.z, x - s.x) - s.a0 + math.pi) % (math.pi * 2) - math.pi
	if math.abs(off) > s.bend then -- slide along the edge of the cone
		s.a = s.a0 + s.bend * math.sign(off)
		local out = math.sqrt((x - s.x) ^ 2 + (z - s.z) ^ 2)
		x, z = s.x + math.cos(s.a) * out, s.z + math.sin(s.a) * out
	end
	s.dx, s.dz = math.cos(s.a), math.sin(s.a)
	table.insert(s.path, { s.px, s.pz })
	if #s.path > 12 then
		table.remove(s.path, 1)
	end
	return x, z
end

-- Moves a pellet `far` studs. Returns true when it is done.
local function advance(s: any, far: number): boolean
	local x1, z1, a1 = s.px, s.pz, s.a
	far = math.min(far, s.range - s.d)
	local x2, z2
	if s.path then
		x2, z2 = bend(s, far)
	else
		x2, z2 = x1 + s.dx * far, z1 + s.dz * far
	end
	local wall = Geo.cast(x1, z1, x2, z2, Game.Rooms.cover(Game.boxes), 0, T.Half)
	if wall then
		far *= wall
		x2, z2 = x1 + (x2 - x1) * wall, z1 + (z2 - z1) * wall
	end
	-- Closest enemies first so piercing shots hit in order.
	local touched = {}
	for _, e in World.enemies do
		if not s.hit[e.id] and Geo.distToSeg(e.x, e.z, x1, z1, x2, z2) < e.radius + 0.4 then
			table.insert(touched, { e = e, d = (e.x - x1) * s.dx + (e.z - z1) * s.dz })
		end
	end
	for _, b in Game.barrels do
		if not s.hit[b.id] and Geo.distToSeg(b.x, b.z, x1, z1, x2, z2) < Game.Rooms.Barrels.radius + 0.4
			-- Barrels only count close to the straight line, bent path or not.
			and (not s.path or Geo.distToSeg(b.x, b.z, s.x, s.z, s.x + math.cos(s.a0) * s.range, s.z + math.sin(s.a0) * s.range) < Game.Rooms.Barrels.radius + 2.4) then
			table.insert(touched, { e = { id = b.id, x = b.x, z = b.z, radius = Game.Rooms.Barrels.radius, barrel = b }, d = (b.x - x1) * s.dx + (b.z - z1) * s.dz })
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
		Fx.impact(s.core, e.x - s.dx * e.radius * 0.7, e.z - s.dz * e.radius * 0.7, s.a, s.mine)
		if s.mine then
			if e.barrel then
				e.barrel.litAt = e.barrel.litAt or Clock.now()
			else
				World.flash(e, s.dx, s.dz, PUSH[s.core])
			end
			table.insert(Bullets.pending, { s.id, s.pellet, e.id })
		end
	end
	if s.beam then
		local ax, az, bx, bz = x1, z1, x2, z2
		Fx.run(0.16, function(l, t)
			local sx, sy = View.screen(ax, az)
			local ex, ey = View.screen(bx, bz)
			l:line(sx, sy, ex, ey, 6 * (1 - t), color, 1596)
			l:line(sx, sy, ex, ey, 2, Color3.new(1, 1, 1), 1597, 1 - t)
		end)
	end
	s.d += far
	s.px, s.pz = x2, z2
	if wall or s.left <= 0 or s.d >= s.range - 0.001 then
		if wall then
			Fx.impact(s.core, x2, z2, a1, s.mine)
			Fx.bit(x2, z2, Draw.hex("#a9a6b3"), 10, 2)
		elseif s.left > 0 and not s.beam then
			Fx.fizz(s.core, x2, z2)
		end
		return true
	end
	return false
end

function Bullets.step(dt: number)
	if dt <= 0 then
		return
	end
	for i = #shots, 1, -1 do
		local s = shots[i]
		local left = s.speed * dt
		repeat
			-- Bending ones go in short steps, so the curve is the same on slow and fast screens.
			local far = if s.path then math.min(left, if s.beam then 4 else 1.5) else left
			left -= far
			if advance(s, far) then
				table.remove(shots, i)
				break
			end
		until left <= 0.001
	end
end

-- Enemy bullets sit above every explosion and spark.
local ENEMY = 1614
function Bullets.draw(l: any)
	local now = Clock.now()
	for _, s in shots do
		if not s.beam then
			local x, y = View.screen(s.px, s.pz)
			-- trail, then the look your items give your bullets
			local back = math.min(s.d, if s.core == "Storm" then 6.5 elseif s.core == "Frost" then 8 elseif s.core == "Blood" then 5.5 else 3.4)
			local tx, ty = View.screen(s.px - s.dx * back, s.pz - s.dz * back)
			if s.path then -- the trail shows the curve
				local bx, by, left = x, y, back * 4
				for k = #s.path, 1, -1 do
					local ax, ay = View.screen(s.path[k][1], s.path[k][2])
					l:line(ax, ay, bx, by, if s.power then 3 else 2, Fx.color(s.core), 1577, if s.mine then 0.4 else 0.15)
					left -= math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
					bx, by = ax, ay
					if left <= 0 then
						break
					end
				end
				tx, ty = x + (tx - x) * 0.5, y + (ty - y) * 0.5
			end
			l:line(tx, ty, x, y, if s.power then 3 else 2, Fx.color(s.core), 1577, if s.mine then 0.32 else 0.15)
			if s.mine then -- hotter near the bullet
				l:line(x + (tx - x) * 0.45, y + (ty - y) * 0.45, x, y, if s.power then 4 else 3, Fx.color(s.core):Lerp(Color3.new(1, 1, 1), 0.35), 1578, 0.5)
			end
			Fx.glow(l, x, y, 13, Fx.color(s.core), if s.mine then 0.4 else 0.2, 1577)
			local look = if s.mine then Bullets.look else NONE
			if look.Drill then
				l:sprite("spark", x + s.dx * 4, y + s.dz * 4, 1581, { rot = math.deg(s.a) + now * 1400, scale = 0.7, tint = Draw.hex("#8ff2ff") })
			end
			if look.Magnet then -- a red and a blue pole
				local side = math.sin(now * 26 + s.id) * 3.5
				l:rect(math.floor(x - s.dz * side) - 1, math.floor(y + s.dx * side) - 1, 2, 2, Draw.hex("#ff4d5e"), if side > 0 then 1582 else 1579)
				l:rect(math.floor(x + s.dz * side) - 1, math.floor(y - s.dx * side) - 1, 2, 2, Draw.hex("#5a8cff"), if side > 0 then 1579 else 1582)
			end
			if look.Coin and (s.id + s.pellet) % 3 == 0 then
				l:rect(math.floor(x - s.dx * 6 + math.sin(now * 40 + s.id) * 3), math.floor(y - s.dz * 6 + math.cos(now * 33 + s.id) * 3), 2, 2, Draw.hex("#ffe27a"), 1579)
			end
			if look.Fork then
				l:line(x - 3, y + math.sin(now * 60 + s.id) * 3, x + 3, y - math.sin(now * 60 + s.id) * 3, 1, Draw.hex("#9fdcff"), 1582, 0.8)
			end
			l:sprite("shot_" .. s.core, x, y, 1580, { frame = math.floor(now * 20) % 2 + 1, rot = math.deg(s.a), alpha = if s.mine then 1 else 0.55, scale = (if s.power then 1.35 else 1) * (1 + 0.18 * (look.Slugs or 0)) })
		end
	end
	now = Clock.foe()
	if Clock.stopped() > 0 then
		l.lift = World.LIFT - 20 - ENEMY -- under the grey, with everyone else who stands still
	end
	for id, b in enemyShots do
		local age = now - b.at
		if age > b.life then
			enemyShots[id] = nil
		else
			local x, y = View.screen(b.x + b.vx * age, b.z + b.vz * age)
			if b.r > 1.5 then
				l:sprite("saw", x, y, ENEMY, { frame = math.floor(now * 18) % 3 + 1 })
			else
				Fx.glow(l, x, y, 15, Fx.color("enemy"), 0.45, 1583)
				l:sprite("orb", x, y, ENEMY, { frame = math.floor(now * 10) % 2 + 1 })
				if b.look == "bar" then
					l:sprite("bar", x, y, ENEMY + 1, { frame = math.floor(now * 8) % 2 + 1 })
				elseif b.look == "needle" or b.look == "rat" then
					l:sprite(b.look, x, y, ENEMY + 1, { frame = math.floor(now * 8 + id) % 2 + 1, rot = math.deg(math.atan2(b.vz, b.vx)) })
				elseif b.look then
					-- Drawn over the orb, so it always reads as a bullet first.
					l:sprite(b.look, x, y, ENEMY + 1, { frame = math.floor(now * 8 + id) % 2 + 1, rot = now * 400 + id * 40 })
				end
			end
		end
	end
	l.lift = 0
end

return Bullets
