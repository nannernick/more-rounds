-- The collection: everything you have met or found so far. What you have not is a black shape and "???", nothing more.
-- Menu.luau opens it from the main screen and from the pause menu, and lends it its buttons.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Tip = require(script.Parent.Tip)
local World = require(script.Parent.World)
local hex = Draw.hex

local Book = {}
local INK, TEXT, DIM, GOLD, GOOD, BAD = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0"), hex("#ffc93c"), hex("#6fe08a"), hex("#ff6a78")
local LINE, EMPTY, WHITE, BLACK = hex("#4a3f6b"), hex("#3a3448"), Color3.new(1, 1, 1), Color3.new(0, 0, 0)

---------------------------------------------------------------- what is in it

-- where[enemy] = the chapters it turns up in, in order
local where: { [string]: { number } } = {}
local enemies, bosses, parts = {}, {}, {}
for chapter, zone in Game.Zones do
	for _, s in zone.spawns do
		if not where[s[1]] then
			where[s[1]] = {}
			table.insert(enemies, s[1])
		end
		table.insert(where[s[1]], chapter)
	end
	where[zone.boss] = { chapter }
	table.insert(bosses, zone.boss)
end
for _, slot in { "barrel", "mag", "grip" } do
	for _, id in Game.Parts.list(slot, "") do
		table.insert(parts, id)
	end
end
for _, core in Game.Cores.Order do
	for _, id in Game.Parts.Cores[core] do
		table.insert(parts, id)
	end
end

local TABS: { any } = {
	{ id = "enemies", name = "ENEMIES", list = enemies, cols = 5 },
	{ id = "bosses", name = "BOSSES", list = bosses, cols = 4 },
	{ id = "items", name = "ITEMS", list = Game.Items.Order, cols = 5 },
	{ id = "secondaries", name = "SECONDARIES", list = Game.Secondaries.Order, cols = 3 },
	{ id = "parts", name = "GUN PARTS", list = parts, cols = 8 },
}

local function count(list: { string }): number
	local n = 0
	for _, id in list do
		n += if Game.known(id) then 1 else 0
	end
	return n
end

-- Found and total, everything together.
function Book.total(): (number, number)
	local found, all = 0, 0
	for _, tab in TABS do
		found, all = found + count(tab.list), all + #tab.list
	end
	return found, all
end

---------------------------------------------------------------- pictures

-- An enemy with its feet at `floor`. scale 1 is its size in the game. act: walk, then rear back and strike, over and over.
local function creature(l: any, id: string, x: number, floor: number, z: number, scale: number, since: number, act: boolean, known: boolean)
	local boss = Game.Enemies[id].boss
	local pose, frame, t = "_move", 1, since % 3.5
	if act and t > 3.2 then
		pose, frame = "_hit", if t < 3.35 then 1 else 2
	elseif act and t > 2 then
		pose, frame = "_wind", if t < 2.09 then 1 elseif t < 2.2 then 2 else math.floor(t * 12) % 2 + 2
	elseif known then
		frame = math.floor(since * 7) % 6 + 1
	end
	-- Pictures are centered on the same spot in every pose.
	local y = floor - (if boss then 35 else 13) * scale
	x += if pose == "_wind" and known then math.floor(math.sin(since * 60) + 0.5) else 0
	l:sprite(id .. pose, x, y, z, { frame = frame, scale = scale, tint = if known then WHITE else BLACK })
	if id == "LadyLuck" and known then
		World.drawReels(l, {}, x, y, z, scale / 2, scale / 2, false)
	end
end

-- Picture of anything else, as large as it fits in `room` pixels.
local function thing(l: any, id: string, x: number, y: number, z: number, room: number, known: boolean)
	local part = Game.Parts.get(id)
	local name = if room >= 40 and (part and part.core or table.find(Game.Items.Order, id)) then "big_" .. id else Tip.icon(id)
	local size = Draw.size(name)
	l:sprite(name, x, y, z, { scale = math.max(1, math.floor(room / math.max(size.X, size.Y))), tint = if known then WHITE else BLACK })
end

local function toneOf(id: string): Color3
	if Game.Enemies[id] and Game.Enemies[id].color then
		return hex(Game.Enemies[id].color)
	elseif Game.Parts.get(id) then
		return Game.rarityColor(Game.rarity(id))
	end
	return if table.find(Game.Secondaries.Order, id) then GOLD else Game.itemColor(id)
end

---------------------------------------------------------------- the right side

local PANE = 200

-- Lines of text under each other. Returns the next free y.
local function write(l: any, text: string, x: number, y: number, width: number, color: Color3): number
	for _, line in Draw.wrap(text, width) do
		l:text(line, x, y, 170, color)
		y += 9
	end
	return y
end

local function enemyPane(l: any, id: string, x: number, y: number, since: number, known: boolean)
	local e, chapters = Game.Enemies[id], where[id]
	-- It stands in its own zone, or in the dark.
	local art = Game.Zones[chapters[1]].art
	for i = 0, if known then 5 else -1 do
		l:sprite("wall" .. art, x + 20 + i * 32, y + 24, 164)
		if i < 3 then
			l:sprite("floor" .. art, x + 36 + i * 64, y + 60, 165)
		end
	end
	if known then
		l:rect(x + 4, y + 28, 192, 3, INK, 166, 0.5)
		l:rect(x + 4, y + 4, 192, 88, INK, 166, 0.25)
		l:sprite("disc", x + 100, y + 82, 166, { sx = if e.boss then 1.2 else 0.8, sy = 0.2, tint = BLACK, alpha = 0.6 })
	else
		l:rect(x + 4, y + 4, 192, 88, EMPTY, 164)
	end
	creature(l, id, x + 100, y + (if e.boss then 85 else 84), 168, if e.boss then 1 else 2, since, known, known)
	local tx, ty, w = x + 7, y + 97, PANE - 14
	if not known then
		l:text("???", tx, ty, 170, DIM)
		l:text(`SOMEWHERE IN CHAPTER {chapters[1]}`, tx, ty + 12, 170, DIM)
		return
	end
	l:text(e.name, tx, ty, 170, toneOf(id):Lerp(WHITE, 0.35))
	l:text(if #chapters > 1 then `CHAPTERS {table.concat(chapters, ", ")}` else Game.Zones[chapters[1]].short, x + PANE - 7, ty, 170, DIM, { align = "r" })
	ty = write(l, e.desc, tx, ty + 11, w, TEXT) + 2
	for _, fact in { { e.attack, BAD }, { e.tip, GOOD } } do
		local from = ty
		ty = write(l, fact[1], tx + 6, ty, w - 6, fact[2])
		l:rect(tx, from, 2, ty - from - 2, fact[2], 170)
		ty += 2
	end
end

local function gearPane(l: any, id: string, x: number, y: number, since: number, known: boolean)
	local tone, part = if known then toneOf(id) else LINE, Game.Parts.get(id)
	l:rect(x + 4, y + 4, 48, 48, if known then tone:Lerp(INK, 0.72) else EMPTY, 164)
	if known then
		for i = 1, 8 do
			local a = i * 45 + since * 20
			l:sprite("ray", x + 28 + math.cos(math.rad(a - 90)) * 11, y + 28 + math.sin(math.rad(a - 90)) * 11, 165, { rot = a, sy = 0.11, sx = 0.4, tint = tone, alpha = 0.6 })
		end
	end
	thing(l, id, x + 28, y + 28 + (if known then math.floor(math.sin(since * 3) * 1.5 + 0.5) else 0), 168, 44, known)
	local tx, ty, w = x + 58, y + 7, PANE - 64
	if not known then
		l:text("???", tx, ty, 170, DIM)
		return
	end
	local item, second = if part then nil else Game.Items[id], Game.Secondaries[id]
	local it = part or second or item
	ty = write(l, it.name, tx, ty, w, tone:Lerp(WHITE, 0.45)) + 1
	ty = write(l, it.desc, tx, ty, w, TEXT)
	ty = math.max(ty + 2, y + 58)
	l:rect(x + 7, ty, PANE - 14, 1, LINE, 170)
	ty += 5
	if part then
		local rarity = Game.rarity(id)
		l:text(`{Game.Parts.Rarities[rarity].name} {Game.Parts.slot(part.slot).name} PART`, x + 7, ty, 170, tone)
		for k = 1, 4 do -- how far this part has come
			l:rect(x + PANE - 35 + (k - 1) * 7, ty + 2, 5, 4, if k <= rarity then tone else EMPTY, 170)
		end
		ty = Tip.stats(l, Game.Parts.lines(id, rarity), x + 7, ty + 12, PANE - 14, 170, "l")
		write(l, if part.core then `ONLY FITS {Game.Cores[part.core].name}` else "FITS ANY CHARACTER", x + 7, ty + 3, PANE - 14, DIM)
	elseif second then
		l:text(`READY EVERY {second.cooldown}S`, x + 7, ty, 170, GOLD)
		ty = Tip.stats(l, second.stats, x + 7, ty + 12, PANE - 14, 170, "l")
		write(l, "STRONGER EVERY FLOOR. EVERY CHARACTER ADDS A LITTLE EXTRA", x + 7, ty + 3, PANE - 14, DIM)
	else
		for level, stats in item.stats do
			for k = 1, Game.Items.MaxLevel do
				l:rect(x + 7 + (k - 1) * 7, ty + 2, 5, 3, if k <= level then GOLD else EMPTY, 170)
			end
			ty = Tip.stats(l, stats, x + 34, ty, PANE - 40, 170, "l") + 3
		end
	end
end

---------------------------------------------------------------- the page

local open, picked, pickedAt = 1, {} :: { [string]: number }, 0

-- ui: what Menu lends: button, press, backdrop, turned (bumpers). Returns true when it is time to go back.
function Book.page(l: any, ui: any): boolean
	ui.backdrop(l, "COLLECTION")
	local cx, now = Draw.width / 2, os.clock()
	if ui.press(l, "back", "BACK", cx - 65, 239, 130, 24, GOOD, 160) then
		return true
	end
	if not Game.progress then
		l:text("LOADING...", cx, 120, 168, DIM, { align = "c" })
		return false
	end
	local left = math.floor(cx) - 228
	local go = if ui.turned ~= 0 then (open - 1 + ui.turned) % #TABS + 1 else open
	for i, tab in TABS do
		local x, w = left + math.floor((i - 1) * 91.6), 89
		local over, click = ui.button("tab" .. i, x, 31, w, 26)
		local n, on = count(tab.list), i == open
		local tone = if n == #tab.list then GOLD else TEXT
		l:panel(x, 31, w, 26, 160, if on then GOLD elseif over then WHITE else LINE, if on then hex("#3a2f18") elseif over then hex("#2c2440") else nil)
		l:text(tab.name, x + 44, 36, 168, if on or over then WHITE else DIM, { align = "c" })
		l:text(`{n} / {#tab.list}`, x + 44, 46, 168, if on then tone else DIM, { align = "c" })
		for _, id in tab.list do
			if Game.unread[id] then
				l:rect(x + w - 7, 34, 4, 4, GOLD, 169)
				break
			end
		end
		if click then
			go = i
		end
	end
	if go ~= open then
		open, pickedAt = go, now
	end

	local tab = TABS[open]
	local top, tall, wide = 61, 174, 250
	-- Opens on the first thing you know something about.
	local at = picked[tab.id]
	if not at then
		at = 1
		for i = #tab.list, 1, -1 do
			at = if Game.known(tab.list[i]) then i else at
		end
		picked[tab.id] = at
	end
	local rows = math.ceil(#tab.list / tab.cols)
	local cw, ch = wide / tab.cols, tall / rows
	for i, id in tab.list do
		local x, y = math.floor(left + (i - 1) % tab.cols * cw), math.floor(top + (i - 1) // tab.cols * ch)
		local w, h = math.floor(cw) - 1, math.floor(ch) - 1
		local over, click = ui.button("entry" .. i, x, y, w, h)
		if (over or click) and at ~= i then
			at, pickedAt = i, now
			picked[tab.id] = i
		end
		local on, known = at == i, Game.known(id)
		local tone = if known then toneOf(id) else LINE
		l:panel(x, y, w, h, 160, if on then WHITE else tone, if known then tone:Lerp(INK, if on then 0.6 else 0.8) else EMPTY)
		local mx = x + math.floor(w / 2)
		if tab.id == "enemies" or tab.id == "bosses" then
			creature(l, id, mx, y + h - (if tab.id == "bosses" then 16 else 7), 168, if tab.id == "bosses" then 0.6 else 1, now + i * 0.3, false, known)
		else
			thing(l, id, mx, y + math.floor(h / 2), 168, math.min(w, h) - 2, known)
		end
		if Game.unread[id] then
			l:rect(x + w - 7, y + 3, 4, 4, INK, 169)
			l:rect(x + w - 6, y + 4, 3, 3, GOLD, 170)
			if on then
				Game.unread[id] = nil
			end
		end
	end

	local id, px = tab.list[at], left + 256
	local known = Game.known(id)
	l:panel(px, top, PANE, tall - 1, 160, if known then toneOf(id) else LINE, hex("#151021"))
	local pane = if tab.id == "enemies" or tab.id == "bosses" then enemyPane else gearPane
	pane(l, id, px, top, now - pickedAt, known)

	-- all of it together. 100 only when nothing is missing.
	local found, all = Book.total()
	l:text(if found == all then "ALL OF IT. WELL DONE" else `{math.floor(found / all * 100)}% COMPLETE`, left + 1, 243, 168, if found == all then GOLD else TEXT)
	l:rect(left - 1, 253, 142, 7, BLACK, 160)
	l:rect(left, 254, 140, 5, EMPTY, 161)
	l:rect(left, 254, math.floor(140 * found / all), 5, GOLD, 162)
	if Input.mode == "gamepad" then
		l:text(`{Input.label("ability")} AND {Input.label("secondary")} TURN THE PAGE`, left + 455, 248, 168, DIM, { align = "r" })
	end
	return false
end

return Book
