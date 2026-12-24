-- How a room looks: floor, walls, doors, cover, pits and everything that only decorates. Nothing in here blocks anyone.
-- What goes where is decided once per room, from its place on the map, so every player sees the same room every time.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local View = require(script.Parent.View)
local Fx = require(script.Parent.Fx)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local hex = Draw.hex

local Decor = {}
local BLACK, SHADE, QUIET = Color3.new(), Color3.fromRGB(205, 205, 205), Color3.fromRGB(150, 150, 150)
local SIGN: { [string]: string } = { start = "combat", combat = "combat", boss = "boss", item = "item", shop = "shop" }
local DOOR: { [string]: string } = { combat = "#ffffff", boss = "#ff3d55", item = "#ffc93c", shop = "#4fd06b" }

-- By art number. plan: what the middle of a normal room can be, picked at random. band: a strip from wall to wall, twin: two of them,
-- center: one big piece, open: neither. a, b: frames per second of the wall props. glow: light from the big one. rim: tops of inner walls, from
-- the outside in. lip: near edge of a pit.
local STYLE: { any } = {
	{ plan = { "band", "center", "twin", "band", "open" }, a = 8, b = 6, glow = "#ff8a2b", rim = { "#747c8e", "#4a505e", "#2a2d38" }, lip = "#524642" },
	{ plan = { "twin", "center", "band", "open" }, a = 4, b = 5, glow = "#5fe6ff", rim = { "#7aaebb", "#2a4656", "#121e28" }, lip = "#456475" },
	{ plan = { "band", "band", "center", "open" }, a = 0, b = 5, glow = "#ff4d9a", rim = { "#45325f", "#2c2140", "#120e1c" }, lip = "#3b3249" },
	{ plan = { "band", "twin", "center", "band", "open" }, a = 8, b = 4, glow = "#86cc34", rim = { "#40525a", "#28343a", "#0e1416" }, lip = "#3b494e" },
	{ plan = { "center", "band", "center", "twin" }, a = 5, b = 5, glow = "#ffb52e", rim = { "#d99a2e", "#521428", "#7a4a14" }, lip = "#7a4a14" },
	{ plan = { "band", "open", "center" }, a = 3, b = 3, glow = "#d8ffc0", rim = { "#7d5034", "#4c2f20", "#12201a" }, lip = "#3d5834" },
	{ plan = { "band", "center", "twin", "center" }, a = 2, b = 3, glow = "#7f92ff", rim = { "#f4f7ff", "#8791ad", "#4b546e" }, lip = "#384162" },
	{ plan = { "center", "open", "band", "open" }, a = 7, b = 7, glow = "#ff9a30", rim = { "#9a673a", "#6b4427", "#291a12" }, lip = "#7a5937" },
}
-- Wall props: big (a) and small (b) ones by distance from the middle. The doorway takes 28 on both sides.
local WALLS = {
	{ { "a", -120 }, { "b", -66 }, { "b", 66 }, { "a", 120 } },
	{ { "b", -136 }, { "a", -80 }, { "a", 80 }, { "b", 136 } },
	{ { "a", -132 }, { "b", -84 }, { "a", 68 }, { "b", 124 } },
	{ { "b", -124 }, { "a", -68 }, { "b", 84 }, { "a", 132 } },
	{ { "a", -72 }, { "b", -128 }, { "b", 72 }, { "b", 128 } },
}

local CORNERS = { { -192, -112 }, { 192, -112 }, { -192, 112 }, { 192, 112 } }

local key, plan = "", nil :: any
local openAt, shutAt, wasOpen = -99, -99, false

local function make(info: any): any
	local t = Game.zone().art
	local style = STYLE[t]
	local state = (info.x * 73 + info.y * 179 + info.floor * 283 + (info.chapter or 1) * 541) % 9973 + 1
	local function pick(n: number): number -- 1 to n
		state = state * 16807 % 2147483647
		return state // 64 % n + 1
	end
	-- items: { sprite, x, y, z, options, frames per second, frame count, offset }
	local out = { items = {}, cover = {}, lights = {}, floor = {} }
	local function put(name: string, x: number, y: number, z: number, o: any?, fps: number?, frames: number?, from: number?)
		table.insert(out.items, { name, x, y, z, o or {}, fps, frames, from or 0 })
	end
	local function quarters(name: string, y: number, z: number, o: any)
		local art = Draw.size(name)
		for i = 0, 3 do
			local right, low = i % 2 == 1, i >= 2
			local opt = table.clone(o)
			-- The drawing is the top left quarter. Upside down is half a turn plus a flip.
			opt.flip, opt.rot = right ~= low, if low then 180 else 0
			put(name, (if right then 1 else -1) * art.X / 2, y + (if low then 1 else -1) * art.Y / 2, z, opt)
		end
	end

	for i = 1, 24 do
		local k = pick(10)
		out.floor[i] = if k <= 4 then 1 elseif k <= 8 then 2 elseif k == 9 then 3 else 4
	end

	---------------- floor
	local middle = if info.kind == "boss" then "center" elseif info.kind == "combat" then style.plan[pick(#style.plan)] else "open"
	local taken: { any } = {} -- { x, y, half width, half height } that patches stay out of
	-- A hole through the middle of a picture looks like a mistake.
	local function holed(x: number, y: number, w: number, h: number): boolean
		for _, b in Game.boxes do
			if b[5] and math.abs(b[1] * 4 - x) < b[3] * 2 + w and math.abs(b[2] * 4 - y) < b[4] * 2 + h then
				return true
			end
		end
		return false
	end
	if middle == "center" and holed(0, 0, 60, 44) then
		middle = "open"
	end
	if middle == "band" or middle == "twin" then
		local wide = pick(3) > 1
		local at = if middle == "twin" then (if wide then { -72, 72 } else { -120, 120 }) elseif wide then { ({ 0, 0, -56, 56 })[pick(4)] } else { ({ 0, 0, -96, 96 })[pick(4)] }
		local frames = Draw.frames("strip" .. t)
		for _, d in at do
			if if wide then holed(0, d, 150, 12) else holed(d, 0, 12, 80) then
				continue
			end
			for i = 0, if wide then 5 else 3 do
				put("strip" .. t, if wide then i * 64 - 160 else d, if wide then d else i * 64 - 80, 2, { rot = if wide then 0 else 90, tint = SHADE }, if frames > 1 then 6 else nil, frames)
			end
			table.insert(taken, if wide then { 0, d, 200, 14 } else { d, 0, 14, 120 })
			if t == 3 then -- a crossing on the road
				local along = (pick(3) - 2) * (if wide then 128 else 72)
				put("patch3", if wide then along else d, if wide then d + 30 else along, 2, { frame = 3, tint = SHADE })
			end
		end
	elseif middle == "center" then
		quarters("big" .. t, 0, 2, { tint = SHADE })
		table.insert(taken, { 0, 0, 66, 50 })
	end
	if info.kind == "boss" then
		quarters("arena", 0, 2, { tint = hex(style.glow), alpha = 0.13 })
	elseif info.kind == "item" then
		quarters("dais", 4, 2, { tint = SHADE })
		table.insert(taken, { 0, 0, 60, 46 })
	elseif info.kind == "shop" then
		quarters("shoprug", 4, 2, { tint = SHADE })
		table.insert(taken, { 0, 0, 80, 48 })
	elseif info.kind == "start" then
		quarters("lift", 0, 2, { tint = SHADE })
		table.insert(taken, { 0, 0, 52, 44 })
	end
	-- Patches keep to the edges, where they frame the fight instead of cluttering it.
	for i = 1, if t == 3 then 6 elseif middle == "open" then 10 else 7 do
		local x, y
		if i % 3 == 0 then
			x, y = (if pick(2) == 1 then -1 else 1) * (150 + pick(18)), pick(180) - 90
		elseif i % 3 == 1 or middle ~= "open" then
			x, y = pick(330) - 165, (if pick(2) == 1 then -1 else 1) * (82 + pick(14))
		else
			x, y = pick(240) - 120, pick(130) - 65
		end
		local free = true
		for _, r in taken do
			if math.abs(x - r[1]) < r[3] + 24 and math.abs(y - r[2]) < r[4] + 16 then
				free = false
			end
		end
		if free then
			table.insert(taken, { x, y, 24, 16 })
			put("patch" .. t, x, y, 2, { frame = if t == 3 then pick(2) else pick(3), flip = pick(2) == 1, tint = SHADE })
		end
	end
	for _ = 1, 7 do
		local x, y = pick(350) - 175, pick(200) - 100
		local free = true
		for _, r in taken do
			if math.abs(x - r[1]) < r[3] + 7 and math.abs(y - r[2]) < r[4] + 5 then
				free = false
			end
		end
		if free then
			put("litter" .. t, x, y, 2, { frame = pick(3), flip = pick(2) == 1, tint = QUIET })
		end
	end

	---------------- back wall
	local function prop(kind: string, x: number)
		put(`prop{kind}{t}`, x, -132, 4, {}, style[kind], 4, pick(4))
		if kind == "a" then
			table.insert(out.lights, { x, pick(100) })
		end
	end
	if info.kind == "shop" then
		for _, side in { -1, 1 } do
			put("shelf", side * 66, -118, 4, { frame = if side == 1 then 2 else 1 })
			put("awning", side * 66, -136, 5)
			prop("b", side * 128)
			table.insert(out.lights, { side * 66, 1 })
		end
	elseif info.kind == "boss" then
		for _, side in { -1, 1 } do
			put("banner", side * 46, -122, 4, { tint = hex(style.glow) })
			put("sign_boss", side * 46, -124, 5)
			prop("a", side * 96)
			prop("b", side * 146)
		end
	else
		for _, w in WALLS[pick(#WALLS)] do
			prop(w[1], w[2])
		end
		if not info.doors.N then
			prop("a", 0)
		end
	end
	put("foot" .. t, -179, -124, 5, { flip = pick(2) == 1 }, 2, 2)
	if pick(2) == 1 then
		put("foot" .. t, 179, -124, 5, { flip = pick(2) == 1 }, 2, 2, 1)
	end

	---------------- cover. Boxes that touch become one shape.
	local cells: { [number]: boolean } = {}
	local boxes = Game.boxes
	local large = 0
	for _, b in boxes do
		if not b[5] then
			large += if b[3] == 8 and b[4] == 8 then 1 else 0
			for ix = 0, b[3] / 4 - 1 do
				for iz = 0, b[4] / 4 - 1 do
					cells[((b[1] - b[3] / 2) / 4 + ix) * 100 + (b[2] - b[4] / 2) / 4 + iz] = true
				end
			end
		end
	end
	local odd = pick(2) == 1
	for _, b in boxes do
		if b[5] then
			continue
		end
		local x0, z0 = (b[1] - b[3] / 2) / 4, (b[2] - b[4] / 2) / 4
		if b[3] == 8 and b[4] == 8 then
			if large < 4 or (b[1] * b[2] > 0) == odd then
				table.insert(out.cover, { "block" .. t, b[1] * 4, z0 * 16 + 10, (z0 + 2) * 4 - 0.5, 1, 3 })
				continue
			end
		end
		for ix = x0, x0 + b[3] / 4 - 1 do
			for iz = z0, z0 + b[4] / 4 - 1 do
				local at = ix * 100 + iz
				local mask = (if cells[at - 1] then 1 else 0) + (if cells[at + 100] then 2 else 0) + (if cells[at + 1] then 4 else 0) + (if cells[at - 100] then 8 else 0)
				if mask == 0 then
					table.insert(out.cover, { "solo" .. t, ix * 16 + 8, iz * 16 - 1, iz * 4 + 3.5, pick(2), 0 })
				else
					table.insert(out.cover, { "cover" .. t, ix * 16 + 8, iz * 16 + 4, iz * 4 + 3.5, mask + 1, 0 })
				end
			end
		end
	end
	return out
end

local function current(): any
	local info = Game.phase
	local open = info.phase == "clear"
	local now = `{info.chapter}.{info.floor}.{info.x}.{info.y}.{info.kind}.{info.layout}`
	if now ~= key then
		key, plan = now, make(info)
		-- Walking in: a fight shuts the doors behind you, anywhere else they stand open.
		openAt, shutAt = -99, if open then -99 else Clock.foe()
	elseif open and not wasOpen then
		openAt = Clock.foe()
	elseif wasOpen and not open then
		shutAt = Clock.foe()
	end
	wasOpen = open
	return plan
end

-- Fire, neon and tubes each have their own way of being unsteady.
local function flicker(t: number, clock: number, offset: number): number
	if t == 1 or t == 8 then
		return 0.42 + 0.05 * math.sin(clock * 9 + offset) + 0.04 * math.sin(clock * 23 + offset * 3)
	elseif t == 3 then
		return if math.sin(clock * 1.7 + offset) > 0.94 and math.floor(clock * 14) % 2 == 0 then 0.12 else 0.44
	end
	return 0.36 + 0.05 * math.sin(clock * 1.6 + offset)
end

function Decor.shell(l: any)
	local info, p = Game.phase, current()
	local t = Game.zone().art
	local style = STYLE[t]
	local cx, cy, clock = View.x, View.y, Clock.foe()
	-- The last row overlaps the one above and goes first, so it ends up underneath.
	for iy = 3, 0, -1 do
		for ix = 0, 5 do
			l:sprite("floor" .. t, cx - 160 + ix * 64, if iy == 3 then cy + 80 else cy - 80 + iy * 64, 1, { frame = p.floor[iy * 6 + ix + 1] })
		end
	end
	for i = 0, 11 do
		l:sprite("wall" .. t, cx - 176 + i * 32, cy - 132, 3, { frame = if p.floor[i + 1] > 2 or p.floor[i + 13] > 3 then 2 else 1 })
	end
	for i, y in { -120, -56, 8, 72, 88 } do
		for _, side in { -1, 1 } do
			l:sprite("side" .. t, cx + side * 200, cy + y, 4)
		end
	end
	for i = 0, 6 do
		l:sprite("edge" .. t, cx + (if i == 6 then 176 else i * 64 - 176), cy + 120, 4)
	end
	for _, d in p.items do
		local o = d[5]
		local fps = d[6]
		if fps then
			-- A sign that is mostly on is the only thing with speed 0.
			o.frame = if fps == 0 then (if math.sin(clock * 1.7 + d[8]) > 0.94 then 2 + math.floor(clock * 14) % 2 else 1 + math.floor(clock * 2) % 2 * 3) else math.floor(clock * fps + d[8]) % d[7] + 1
		end
		l:sprite(d[1], cx + d[2], cy + d[3], d[4], o)
	end
	-- Soft shadow under the back wall and along the left one.
	l:rect(cx - 192, cy - 112, 384, 5, BLACK, 4, 0.3)
	l:rect(cx - 192, cy - 107, 384, 4, BLACK, 4, 0.14)
	l:rect(cx - 192, cy - 107, 4, 219, BLACK, 4, 0.22)
	for _, a in p.lights do
		local warm = hex(if info.nightmare then "#ff2a3a" else style.glow)
		Fx.glow(l, cx + a[1], cy - 112, 70, warm, flicker(t, clock, a[2]), 5)
	end
	-- Dim corners pull the eye to the middle.
	for _, c in CORNERS do
		Fx.glow(l, cx + c[1], cy + c[2], 104, BLACK, 0.5, 3)
	end
	if info.kind == "start" then
		l:text("FLOOR " .. info.floor, cx, cy + 40, 2, hex(style.glow), { align = "c", size = 2, alpha = 0.3 })
		Fx.glow(l, cx, cy, 56, hex(style.glow), 0.28 + 0.05 * math.sin(clock * 2), 9)
	end

	---------------- doors
	local open = info.phase == "clear"
	local frame = if open then math.min(5, 1 + math.floor((clock - openAt) / 0.07)) else math.max(1, 5 - math.floor((clock - shutAt) / 0.05))
	for dir, kind in info.doors do
		local k = SIGN[kind]
		local mod = info.doorMods and info.doorMods[dir]
		local color = hex(if mod then Game.Rooms.Mods[mod].color else DOOR[k])
		local ax, ay, rot = 0, 0, 0
		local bob = math.sin(clock * 6) * 2
		if dir == "N" then
			l:sprite("door_" .. k, cx, cy - 125, 6, { frame = frame })
			l:sprite("arch" .. t, cx, cy - 135, 7)
			l:sprite("sign_" .. k, cx, cy - 131, 8, { tint = if k == "combat" then color else nil })
			ax, ay, rot = 0, -104 - bob, 180
		else
			local x, y = if dir == "E" then 200 elseif dir == "W" then -200 else 0, if dir == "S" then 120 else 0
			local turn = if dir == "E" then -90 elseif dir == "W" then 90 else 0
			l:sprite("gate_" .. k, cx + x, cy + y, 6, { frame = frame, rot = turn })
			l:sprite("posts" .. t, cx + x, cy + y, 7, { rot = turn })
			if k ~= "combat" then
				l:sprite("sign_" .. k, cx + x + (if dir == "S" then -32 else 0), cy + y - (if dir == "S" then 0 else 31), 8)
			end
			if dir == "S" then ax, ay, rot = 0, 104 + bob, 0 elseif dir == "E" then ax, ay, rot = 184 + bob, 0, -90 else ax, ay, rot = -184 - bob, 0, 90 end
		end
		if open then
			Fx.glow(l, cx + math.sign(ax) * 190, cy + math.sign(ay) * 110, 34, color, 0.3 * (frame - 1) / 4, 5)
			if frame == 5 then
				l:sprite("arrow", cx + ax, cy + ay, 9, { rot = rot, tint = color })
			end
		end
	end
end

-- A piece of the building inside the room. Where it meets an outer wall it covers that wall too, so the room really has that shape.
local function innerWall(l: any, t: number, x0: number, y0: number, x1: number, y1: number)
	local cx, cy = View.x, View.y
	local rim = STYLE[t].rim
	local west, east, north, south = x0 > -192, x1 < 192, y0 > -112, y1 < 112
	local left, right = if west then x0 else -208, if east then x1 else 208
	local top, low = if north then y0 else -152, if south then y1 - 16 else 128
	local function layer(inset: number, color: Color3, z: number)
		local a, b = left + (if west then inset else 0), top + (if north then inset else 0)
		l:rect(cx + a, cy + b, right - (if east then inset else 0) - a, low - (if south then inset else 0) - b, color, z)
	end
	layer(0, BLACK, 9)
	layer(1, hex(rim[1]), 10)
	layer(2, hex(rim[2]), 11)
	layer(8, hex(rim[3]), 12)
	layer(9, hex("#0d0a12"), 13)
	if south then
		local n = math.ceil((x1 - x0) / 32)
		for i = 0, n - 1 do
			l:sprite("face" .. t, cx + math.min(x0 + i * 32 + 16, x1 - 16), cy + y1 - 8, 9)
		end
		l:rect(cx + x0, cy + y1, x1 - x0 + (if east then 4 else 0), 5, BLACK, 6, 0.35)
	end
	if east then
		l:rect(cx + x1, cy + math.max(y0, -112), 4, y1 - math.max(y0, -112), BLACK, 6, 0.25)
	end
end

local function pit(l: any, t: number, x0: number, y0: number, w: number, h: number)
	local x, y = View.x + x0, View.y + y0
	local clock = Clock.foe()
	local style = STYLE[t]
	local f = math.floor(clock * 1.6) % 2 * 4
	for ix = 0, w / 16 - 1 do
		for iy = 0, h / 16 - 1 do
			l:sprite("pit" .. t, x + ix * 16 + 8, y + iy * 16 + 8, 3, { frame = f + ix % 2 + iy % 2 * 2 + 1, tint = SHADE })
		end
		l:sprite("pitwall" .. t, x + ix * 16 + 8, y + 5, 5)
	end
	l:rect(x, y + 10, w, 5, BLACK, 4, 0.45)
	l:rect(x, y + 10, 5, h - 10, BLACK, 4, 0.4)
	l:rect(x - 2, y - 2, w + 4, 2, BLACK, 5, 0.6)
	l:rect(x - 2, y, 2, h, BLACK, 6)
	l:rect(x + w, y, 2, h, BLACK, 6)
	l:rect(x - 2, y + h - 1, w + 4, 2, BLACK, 6)
	l:rect(x - 1, y + h + 1, w + 2, 1, hex(style.lip), 6)
	if Settings.fancy == 1 then
		local glow = hex(style.glow)
		for i = 1, math.floor(w * h / 900) + 1 do
			local k = (clock * (0.12 + i % 3 * 0.05) + i * 0.37) % 1
			l:rect(math.floor(x + 6 + (i * 41) % (w - 12)), math.floor(y + h - 6 - k * (h - 14)), 1 + i % 2, 1 + i % 2, glow, 5, 0.7 * math.sin(k * math.pi))
		end
	end
end

function Decor.boxes(l: any, depth: (number) -> number)
	local t = Game.zone().art
	local cx, cy, clock = View.x, View.y, Clock.foe()
	for _, b in Game.boxes do
		local x0, y0, w, h = (b[1] - b[3] / 2) * 4, (b[2] - b[4] / 2) * 4, b[3] * 4, b[4] * 4
		if b[5] == "pit" then
			pit(l, t, x0, y0, w, h)
		elseif b[5] == "wall" then
			innerWall(l, t, x0, y0, x0 + w, y0 + h)
		else
			-- Contact shadow, light from the top left.
			l:rect(cx + x0 - 1, cy + y0 + h, w + 5, 4, BLACK, 6, 0.38)
			l:rect(cx + x0 + w, cy + y0 + 2, 4, h - 2, BLACK, 6, 0.38)
		end
	end
	for _, c in current().cover do
		l:sprite(c[1], cx + c[2], cy + c[3], depth(c[4]), { frame = if c[6] > 0 then math.floor(clock * c[6]) % 2 + 1 else c[5] })
	end
end

return Decor
