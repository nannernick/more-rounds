-- In-run HUD: portrait and health, items, the animated gun, minimap, boss bar, messages and crosshair.
local Players = game:GetService("Players")
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local View = require(script.Parent.View)
local World = require(script.Parent.World)
local Sfx = require(script.Parent.Sfx)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local GunArt = require(script.Parent.GunArt)
local Tip = require(script.Parent.Tip)
local hex = Draw.hex

local Hud = { dashes = 1, hurtAt = -9 }
local INK, TEXT, DIM = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0")
local GOOD, BAD, GOLD = hex("#4fd06b"), hex("#ff3d55"), hex("#ffc93c")
local message, messageAt, messageUntil, messageColor, messageSub = "", 0, 0, TEXT, nil :: string?
local shownHp = 1

function Hud.say(text: string, seconds: number, color: Color3?, sub: string?)
	message, messageAt, messageUntil, messageColor, messageSub = text, Clock.now(), Clock.now() + seconds, color or TEXT, sub
end

-- Something new you should read: slides in at the left and stays a while. The clock stops while a menu covers it.
local cards: { any } = {}
function Hud.card(card: any)
	table.insert(cards, 1, { card = card, age = 0 })
	cards[4] = nil
end

function Hud.clearCards()
	table.clear(cards)
end

local cardsAt = 0
local function drawCards(l: any)
	local now = Clock.now()
	local dt = math.clamp(now - cardsAt, 0, 0.1)
	cardsAt = now
	if Game.menuOpen then
		return
	end
	local y, limit = 34, Draw.height - 78
	for i = #cards, 1, -1 do
		local c = cards[i]
		c.age += dt
		if c.age > 8 then
			table.remove(cards, i)
		end
	end
	for _, c in cards do
		local h = Tip.height(c.card)
		if y + h > limit and y > 34 then
			break
		end
		local slide = 1 - (1 - math.min(1, c.age / 0.25)) ^ 3
		-- See-through while you are standing behind it.
		local px, py = View.screen(Game.pos.X, Game.pos.Z)
		local under = px < Tip.Width + 20 and py > y - 14 and py < y + h + 14
		Tip.draw(l, c.card, 6 - (1 - slide) * (Tip.Width + 12), y, 62, nil, math.min(1, (8 - c.age) * 3) * (if under then 0.35 else 1))
		y += h + 4
	end
end

-- Slots that explain themselves when you point at them, or hold a finger on them.
local spots: { any } = {}
local pointedAt, pointedKey = 0, ""
local function spot(l: any, key: string, x: number, y: number, w: number, h: number, card: () -> any)
	table.insert(spots, { key = key, x = x, y = y + (l.y or 0), w = w, h = h, card = card })
end

local function drawPointed(l: any)
	local at = if Input.mode == "touch" then Input.peek elseif Input.mode == "keyboard" and not Input.firing then Input.pointer else nil
	local found
	for _, s in spots do
		if at and at.X >= s.x and at.X <= s.x + s.w and at.Y >= s.y and at.Y <= s.y + s.h then
			found = s
		end
	end
	local key = if found then found.key else ""
	if key ~= pointedKey then
		pointedKey, pointedAt = key, Clock.now()
	end
	-- A short wait, so sweeping your aim across the corner does not flash cards.
	if found and Clock.now() - pointedAt > 0.18 then
		local card = found.card()
		local h = Tip.height(card)
		local x = math.clamp(found.x + found.w / 2 - Tip.Width / 2, 4, Draw.width - Tip.Width - 4)
		local y = if found.y > Draw.height / 2 then found.y - h - 4 else found.y + found.h + 4
		Tip.draw(l, card, x, math.clamp(y, 4, Draw.height - h - 4), 80)
	end
end

-- Boss entrance: bars slide in and the boss fills the screen for a moment.
local bossAt, bossKind = -9, ""
Hud.floorAt, Hud.bossAt = -9, -9
function Hud.boss(kind: string)
	bossAt, bossKind = Clock.now(), kind
	Hud.bossAt = bossAt
end

local function drawBossIntro(l: any)
	local t = Clock.now() - bossAt
	if t > 2.1 or bossKind == "" then
		return
	end
	local w, h = Draw.width, Draw.height
	local open = math.clamp(math.min(t / 0.22, (2.1 - t) / 0.22), 0, 1)
	local color = hex(Game.Enemies[bossKind].color)
	l:rect(0, 0, w, 34 * open, INK, 92)
	l:rect(0, h - 34 * open, w, 34 * open, INK, 92)
	l:rect(0, 34 * open - 2, w, 2, color, 93)
	l:rect(0, h - 34 * open, w, 2, color, 93)
	local slide = (1 - (1 - math.clamp(t / 0.35, 0, 1)) ^ 3)
	local out = math.clamp((t - 1.75) / 0.35, 0, 1) ^ 2
	local mid = h / 2
	l:rect(0, mid - 30 * open, w, 60 * open, INK, 91, 0.75)
	for i = 0, 9 do -- speed lines
		local x = (i * 131 + t * 900) % (w + 120) - 60
		l:rect(w - x, mid - 26 + i * 6 % 52, 50, 1, color, 92, 0.6 * open)
	end
	l:sprite(bossKind .. "_wind", -80 + slide * (w * 0.27 + 80) - out * 300, mid - 4, 95, { frame = math.floor(t * 10) % 2 + 1, scale = 2 })
	l:text(Game.Enemies[bossKind].name, w + 200 - slide * (w * 0.36 + 200) + out * 400, mid - 14, 96, color, { align = "c", size = 3 })
	l:text("WARNING", w + 200 - slide * (w * 0.36 + 200) + out * 400, mid + 14, 96, TEXT, { align = "c", alpha = if math.floor(t * 8) % 2 == 0 then 1 else 0.3 })
end

local function bar(l: any, x: number, y: number, w: number, h: number, frac: number, color: Color3, z: number, alpha: number)
	l:rect(x - 1, y - 1, w + 2, h + 2, INK, z, alpha)
	l:rect(x, y, w, h, hex("#2b2436"), z + 1, alpha)
	if frac > 0 then
		local fill = math.max(1, math.floor(w * frac + 0.5))
		l:rect(x, y, fill, h, color, z + 3, alpha)
		l:rect(x, y, fill, 1, color:Lerp(Color3.new(1, 1, 1), 0.5), z + 4, alpha)
	end
end

-- Item frame with icon, level pips and an optional cooldown shade.
function Hud.slot(l: any, x: number, y: number, icon: string?, level: number, edge: Color3, z: number, shade: number?, alpha: number?)
	l:panel(x, y, 24, 24, z, edge, hex("#1d182a"), alpha)
	if icon then
		l:sprite(icon, x + 12, y + 12, z + 5, { alpha = alpha })
	end
	for i = 1, level do
		l:rect(x + 3 + (i - 1) * 5, y + 20, 4, 2, GOLD, z + 6, alpha)
	end
	if shade and shade > 0 then
		local h = math.ceil(20 * shade)
		l:rect(x + 2, y + 2 + 20 - h, 20, h, INK, z + 7, 0.72 * (alpha or 1))
	end
end

---------------------------------------------------------------- bottom left: you

local function drawPlayer(l: any, alpha: number)
	local s, now = Game.state, Clock.now()
	local x, y = 6, Draw.height - 44
	local color = Game.color(s.core)
	l:panel(x, y, 38, 38, 10, color, hex("#1d182a"), alpha)
	local shakeX = if now - Hud.hurtAt < 0.2 then math.random(-1, 1) else 0
	l:sprite("face_" .. s.core, x + 19 + shakeX, y + 20, 16, { alpha = alpha, skin = Game.skins[Players.LocalPlayer] })
	if now - Hud.hurtAt < 0.1 then
		l:sprite("face_" .. s.core, x + 19 + shakeX, y + 20, 17, { white = true, tint = BAD, alpha = 0.8 })
	end
	local frac = math.clamp(s.hp / s.maxHp, 0, 1)
	shownHp += (frac - shownHp) * 0.08
	bar(l, x + 43, y + 3, 104, 9, math.max(frac, shownHp), hex("#ffb0b8"), 10, alpha)
	bar(l, x + 43, y + 3, 104, 9, frac, if frac > 0.35 then GOOD else BAD, 14, alpha)
	l:text(`{math.ceil(s.hp)}/{s.maxHp}`, x + 95, y + 4, 20, TEXT, { align = "c", alpha = alpha })
	for i = 1, s.stats.dashes or 1 do
		local full = math.clamp(Hud.dashes - i + 1, 0, 1)
		bar(l, x + 44 + (i - 1) * 21, y + 16, 17, 3, full, if full >= 1 then color else DIM, 10, alpha)
	end
	l:sprite("scrap", x + 48, y + 30, 11, { alpha = alpha })
	l:text(tostring(math.floor(s.scrap)), x + 56, y + 26, 11, GOLD, { alpha = alpha })
	-- items, then your core part
	for i = 1, Game.Items.Slots do
		local it = s.items[i]
		Hud.slot(l, x + (i - 1) * 25, y - 27, it and "icon_" .. it.id, it and it.level or 0, if it then Game.itemColor(it.id) else hex("#3a3448"), 10, nil, alpha)
		if it then
			spot(l, "item" .. i, x + (i - 1) * 25, y - 27, 24, 24, function()
				return Tip.item(it.id, it.level)
			end)
		end
	end
	if s.unique then
		spot(l, "core", x + 5 * 25 + 4, y - 27, 24, 24, function()
			return Tip.part(s.unique, math.max(3, Game.rarity(s.unique)))
		end)
		Hud.slot(l, x + 5 * 25 + 4, y - 27, "icon_" .. s.unique, 0, Game.itemColor(s.unique), 10, nil, alpha)
	end
end

---------------------------------------------------------------- bottom right: your gun

local function drawGun(l: any, alpha: number)
	local s, now = Game.state, Clock.now()
	local core = Game.Cores[s.core]
	local color = Game.color(s.core)
	local w, h = 112, 78
	local x, y = Draw.width - w - 6, Draw.height - h - 6
	l:panel(x, y, w, h, 10, color, hex("#1d182a"), alpha)
	for i = 0, 5 do -- faint grid behind the gun
		if alpha == 1 then
			l:rect(x + 3, y + 14 + i * 6, w - 6, 1, hex("#2a2338"), 14)
		end
	end
	l:text(core.gun, x + 6, y + 4, 24, color, { alpha = alpha })
	local since = now - Gun.lastShot
	local gx, gy = x + w / 2, y + 35
	local progress = Gun.progress()
	local frame, tilt = 1, 0
	if s.stats.heat then
		gy -= 2
		local hot = now < Gun.overheatUntil
		if hot then
			frame = 7
			gx += math.random(-1, 1)
		else
			local spin = math.floor(now * (4 + 26 * Gun.spin)) % 3
			frame = (if Gun.spin > 0.05 then spin else 0) + (if since < 0.06 then 4 else 1)
			if since < 0.06 then
				gx += math.random(-1, 1)
				gy += math.random(-1, 1)
			end
		end
	elseif progress then
		frame = if progress < 0.25 then 3 elseif progress < 0.65 then 4 elseif progress < 0.9 then 5 else 1
		tilt = -10 * math.sin(math.min(1, progress * 1.15) * math.pi)
	else
		frame = if since < 0.05 then 2 else 1
		tilt = -7 * math.max(0, 1 - since / 0.12)
		gx -= 5 * math.max(0, 1 - since / 0.1)
		gy += math.sin(now * 2.4) * 1
	end
	if now - Gun.perfectAt < 0.18 then
		l:sprite("hud_" .. s.core, gx, gy, 23, { frame = frame, rot = tilt, white = true, alpha = alpha })
	end
	-- The energy core burns, sparks or freezes on its own. Tetanus's gauge follows the heat instead.
	local coreFrame = if not s.stats.heat then math.floor(now * (if s.core == "Frost" then 5 else 11)) % 4 + 1
		elseif now < Gun.overheatUntil then 7 else math.floor(math.clamp(Gun.heat / 100, 0, 1) * 6 + (if since < 0.1 then math.random() * 0.8 else 0)) + 1
	GunArt.draw(l, s.core, Game.loadout(s.core), gx, gy, 17, { frame = frame, coreFrame = math.min(7, coreFrame), rot = tilt, alpha = alpha })

	local by = y + h - 17
	if s.stats.heat then
		local hot = now < Gun.overheatUntil
		local frac = if hot then (Gun.overheatUntil - now) / Game.state.stats.overheat else Gun.heat / 100
		local c = if hot then (if math.floor(now * 10) % 2 == 0 then BAD else hex("#ffb0b8")) else GOLD:Lerp(BAD, math.clamp(frac, 0, 1))
		bar(l, x + 7, by + 7, w - 14, 6, math.clamp(frac, 0, 1), c, 22, alpha)
		for i = 1, 3 do
			l:rect(x + 7 + (w - 14) * i / 4, by + 7, 1, 6, INK, 30, alpha)
		end
		l:text(if hot then "OVERHEATED!" elseif Game.left(s.lock) > 0 then "LOCKDOWN" else "HEAT", x + 7, by - 4, 22, if hot then BAD else TEXT, { alpha = alpha })
		l:text(`{math.floor(Gun.heat)}%`, x + w - 7, by - 4, 22, DIM, { align = "r", alpha = alpha })
	elseif progress then
		-- Timed reload: hit R while the marker is inside the bright window.
		local T, bw = Game.Tuning, w - 14
		bar(l, x + 7, by + 5, bw, 9, 0, TEXT, 22, alpha)
		l:rect(x + 7 + bw * T.PerfectFrom, by + 5, bw * (T.PerfectTo - T.PerfectFrom), 9, if Gun.jammed then DIM else GOLD, 25, alpha)
		l:rect(x + 6 + bw * progress, by + 3, 3, 13, if Gun.jammed then BAD else Color3.new(1, 1, 1), 27, alpha)
		l:text(if Gun.jammed then "JAMMED!" else "RELOADING", x + 7, by - 6, 22, if Gun.jammed then BAD else TEXT, { alpha = alpha })
	else
		local mag = s.stats.mag
		local bw = w - 14
		if mag <= 24 then
			local step = math.min(10, bw / mag)
			for i = 1, mag do
				local bx = x + 7 + (i - 1) * step
				l:rect(bx, by + 6, step - 2, 8, if i <= Gun.ammo then color else hex("#332b42"), 22, alpha)
				if i <= Gun.ammo then
					l:rect(bx, by + 6, step - 2, 2, color:Lerp(Color3.new(1, 1, 1), 0.6), 23, alpha)
				end
			end
		else
			bar(l, x + 7, by + 7, bw, 6, Gun.ammo / mag, color, 22, alpha)
		end
		local low = Gun.ammo <= mag * 0.25
		l:text(`{Gun.ammo}/{mag}`, x + 7, by - 5, 22, if low and math.floor(now * 6) % 2 == 0 then BAD else TEXT, { alpha = alpha })
		if Gun.power then
			l:text("BOOSTED", x + w - 7, by - 5, 22, GOLD, { align = "r", alpha = alpha })
		end
	end
	-- ability and secondary, above the gun
	local sy = y - 27
	spot(l, "ability", x + w - 24, sy, 24, 24, function()
		return Tip.ability(s.core)
	end)
	if s.secondary then
		spot(l, "secondary", x + w - 50, sy, 24, 24, function()
			return Tip.secondary(s.secondary)
		end)
	end
	if Input.mode == "keyboard" then
		spot(l, "gun", x, y, w, h, function()
			-- Only what is slotted. The setup page has the details.
			local lines = {}
			for _, slot in Game.Parts.Slots do
				local id = Game.loadout(s.core)[slot.id]
				table.insert(lines, `{slot.name}: {if id then Game.Parts.get(id).name else "EMPTY"}`)
			end
			return { icon = "icon_ab_" .. s.core, name = core.gun, tone = color, sub = "YOUR GUN", desc = core.gunDesc, stats = lines, note = `[{Input.label("build")}] SEE THE FULL SETUP` }
		end)
		l:text(`[{Input.label("build")}]`, x + w - 5, y + 4, 24, DIM, { align = "r", alpha = alpha * 0.8 })
	end
	Hud.slot(l, x + w - 24, sy, "icon_ab_" .. s.core, 0, color, 10, math.clamp(Game.left(s.ability) / s.abilityMax, 0, 1), alpha)
	Hud.slot(l, x + w - 50, sy, s.secondary and "icon_" .. s.secondary, 0, if s.secondary then color else hex("#3a3448"), 10, if s.secondary then math.clamp(Game.left(s.secondaryLeft) / s.secondaryMax, 0, 1) else nil, alpha)
	l:text(Input.label("ability"), x + w - 3, sy - 4, 20, TEXT, { align = "r", alpha = alpha })
	l:text(Input.label("secondary"), x + w - 29, sy - 4, 20, TEXT, { align = "r", alpha = alpha })
end

---------------------------------------------------------------- top right: map

-- The floor so far. Rooms you know about but have not entered show a question mark; a dot means you left something behind.
-- cw, ch: size of one room. Returns nothing; the room you are in blinks.
function Hud.map(l: any, cxm: number, cym: number, cw: number, ch: number, cols: number, rows: number, z: number, follow: boolean, pick: ((any, number, number) -> boolean)?)
	local info = Game.phase
	local colors: any = { boss = BAD, item = GOLD, shop = GOOD, start = hex("#7fdcff") }
	local midX, midY = info.x, info.y
	if not follow then
		local x1, x2, y1, y2 = 99, -99, 99, -99
		for _, r in info.map do
			x1, x2, y1, y2 = math.min(x1, r.x), math.max(x2, r.x), math.min(y1, r.y), math.max(y2, r.y)
		end
		midX, midY = (x1 + x2) / 2, (y1 + y2) / 2
	end
	local known = {}
	for _, r in info.map do
		known[r.x * 100 + r.y] = r
	end
	for _, r in info.map do
		local gx, gy = r.x - midX, r.y - midY
		if math.abs(gx) <= (cols - 1) / 2 and math.abs(gy) <= (rows - 1) / 2 then
			local x, y = math.floor(cxm + gx * cw - cw / 2), math.floor(cym + gy * ch - ch / 2)
			local here = r.x == info.x and r.y == info.y
			local tone = colors[r.kind]
			-- corridors to the right and below; rooms next to each other always share a door, so neighbors are always connected
			for _, d in { { 1, 0 }, { 0, 1 } } do
				local n = known[(r.x + d[1]) * 100 + r.y + d[2]]
				if n and (r.seen or n.seen) and math.abs(gx + d[1]) <= (cols - 1) / 2 and math.abs(gy + d[2]) <= (rows - 1) / 2 then
					if d[1] == 1 then
						l:rect(x + cw - 2, y + math.floor(ch / 2) - 1, 4, 3, hex("#8a80a8"), z)
					else
						l:rect(x + math.floor(cw / 2) - 1, y + ch - 2, 3, 4, hex("#8a80a8"), z)
					end
				end
			end
			local fill = if r.seen then hex("#8a80a8") else hex("#332b46")
			if tone then
				fill = tone:Lerp(INK, if r.seen then 0.35 else 0.62)
			end
			if here then
				l:rect(x, y, cw, ch, if Clock.now() % 0.8 < 0.55 then Color3.new(1, 1, 1) else GOLD, z + 1)
			end
			if pick and not here and r.seen and pick(r, x, y) then
				l:rect(x - 1, y - 1, cw + 2, ch + 2, GOOD, z + 1)
				fill = fill:Lerp(Color3.new(1, 1, 1), 0.4)
			end
			l:rect(x + 1, y + 1, cw - 2, ch - 2, INK, z + 2)
			l:rect(x + 2, y + 2, cw - 4, ch - 4, fill, z + 3)
			if tone then
				l:sprite("map_" .. r.kind, x + cw / 2, y + ch / 2, z + 4)
			elseif r.mod then
				l:rect(x + 2, y + 2, cw - 4, ch - 4, hex(Game.Rooms.Mods[r.mod].color):Lerp(INK, 0.4), z + 4)
				l:sprite("map_mod", x + cw / 2, y + ch / 2, z + 5)
			elseif not r.seen then
				l:sprite("map_unknown", x + cw / 2, y + ch / 2, z + 4)
			end
			if r.left or r.kind == "item" and r.seen and not here and not Game.state.looted then
				l:rect(x + cw - 5, y + 2, 3, 3, GOLD, z + 5)
			end
		end
	end
end

local function drawMap(l: any)
	local info = Game.phase
	local touch = Input.mode == "touch"
	local cw, ch = if touch then 13 else 17, if touch then 9 else 12
	local w, h = 5 * cw + 8, 5 * ch + 8
	local x0, y0 = Draw.width - w - 6, 6
	-- See-through while you stand under it.
	local px, py = View.screen(Game.pos.X, Game.pos.Z)
	local alpha = if px > x0 - 10 and py < y0 + h + 10 then 0.25 else 0.6
	l:rect(x0, y0, w, h, INK, 10, alpha)
	Hud.map(l, x0 + w / 2, y0 + h / 2, cw, ch, 5, 5, 11, true)
	local y = y0 + h + 4
	l:text(`{Game.zone().short} {info.floor}/{info.floors}`, Draw.width - 8, y, 11, hex(Game.zone().color), { align = "r" })
	y += 10
	l:text(`ROOMS {info.seen or 0}/{info.rooms or 0}`, Draw.width - 8, y, 11, DIM, { align = "r" })
	if info.nightmare then
		y += 10
		l:text("NIGHTMARE", Draw.width - 8, y, 11, BAD, { align = "r", alpha = 0.7 + 0.3 * math.sin(Clock.now() * 4) })
	end
	if not touch then
		l:text(`[{Input.label("pause")}] PAUSE`, Draw.width - 8, y + 10, 11, DIM, { align = "r", alpha = 0.7 })
	end
end

---------------------------------------------------------------- everything

local TOUCH = { { "dash", 84, 24, 15, "DASH" }, { "ability", 122, 46, 13, "Q" }, { "secondary", 122, 78, 13, "E" }, { "reload", 24, 100, 12, "R" }, { "interact", 58, 104, 12, "GRAB" }, { "pause", 104, 0, 11, "II" } }

local function drawTouch(l: any)
	table.clear(Input.touchButtons)
	if Input.mode ~= "touch" or Game.menuOpen then
		return
	end
	for _, b in TOUCH do
		local name, x, y, r = b[1], Draw.width - b[2], if b[1] == "pause" then 18 else Draw.height - b[3], b[4]
		if (name == "secondary" and not Game.state.secondary) or (name == "reload" and not Game.state.stats.mag) then
			continue
		end
		table.insert(Input.touchButtons, { name = name, x = x, y = y, r = r })
		l:sprite("disc", x, y, 60, { scale = r * 2 / 64, tint = INK, alpha = 0.55 })
		l:sprite("ring", x, y, 61, { scale = r * 2 / 64, tint = TEXT, alpha = 0.8 })
		l:text(b[5], x, y - 3, 62, TEXT, { align = "c" })
	end
	local from = Input.stickFrom
	if from then
		l:sprite("ring", from.X, from.Y, 60, { scale = 0.75, tint = TEXT, alpha = 0.6 })
		local v = Input.stick or Vector2.zero
		l:sprite("disc", from.X + v.X * 20, from.Y + v.Y * 20, 61, { scale = 0.3, tint = TEXT, alpha = 0.8 })
	end
end

-- The very first run: one thing to do at a time, ticked off by doing it.
local lesson, lessonAt, walked, lastPos = 1, 0, 0, nil :: Vector3?
local function drawLessons(l: any)
	local s, data = Game.state, Game.progress
	if lesson > 4 or not data or Game.menuOpen or Game.phase.floor ~= 1 or Game.phase.chapter ~= 1 then
		return
	end
	local xp = data.best
	for _, core in Game.Cores.Order do
		xp += data.xp[core]
	end
	if xp > 0 then
		lesson = 5
		return
	end
	local now = Clock.now()
	walked += if lastPos then math.min(2, (Game.pos - lastPos).Magnitude) else 0
	lastPos = Game.pos
	local touch, pad = Input.mode == "touch", Input.mode == "gamepad"
	local reload = Input.label("reload")
	local steps = {
		{ if touch then "MOVE WITH YOUR LEFT THUMB" elseif pad then "MOVE WITH THE LEFT STICK" else "MOVE WITH WASD", walked > 12 },
		{ if touch then "TAP DASH. NOTHING CAN HIT YOU DURING IT" else `[{Input.label("dash")}] TO DASH. NOTHING CAN HIT YOU DURING IT`, now - World.actor(Players.LocalPlayer).dashAt < 1 },
		{ if touch then "HOLD THE RIGHT SIDE TO AIM AND SHOOT" elseif pad then "AIM AND SHOOT WITH THE RIGHT STICK" else "HOLD LEFT CLICK TO SHOOT", now - Gun.lastShot < 1 },
		if s.stats.heat then { "LET GO BEFORE THE GAUGE FILLS, OR YOUR GUN OVERHEATS", Gun.heat > 55 }
			else { if touch then "TAP R TO RELOAD, THEN AGAIN IN THE GOLD FOR A BOOST" else `[{reload}] TO RELOAD, THEN AGAIN IN THE GOLD FOR A BOOST`, now - Gun.perfectAt < 1 },
	}
	local step = steps[lesson]
	if lessonAt == 0 then
		lessonAt = now
	end
	if step[2] and now - lessonAt > 0.8 or now - lessonAt > 25 then
		lesson, lessonAt = lesson + 1, now
		if step[2] then
			Sfx.play("lesson")
		end
		return
	end
	local w = Draw.textWidth(step[1]) + 20
	local x = math.floor(Draw.width / 2 - w / 2)
	l:rect(x, 34, w, 17, INK, 64, 0.75)
	l:rect(x, 34, w, 1, GOLD, 65)
	l:text(step[1], Draw.width / 2, 39, 66, TEXT, { align = "c" })
	for i = 1, 4 do
		l:rect(math.floor(Draw.width / 2) - 14 + (i - 1) * 7, 53, 5, 2, if i <= lesson then GOLD else hex("#3a3448"), 65)
	end
end

function Hud.draw(l: any)
	local s, info, now = Game.state, Game.phase, Clock.now()
	local px, py = View.screen(Game.pos.X, Game.pos.Z)
	-- Fade corners you are standing under.
	table.clear(spots)
	local leftAlpha = if px < 168 and py > Draw.height - 84 then 0.35 else 1
	local rightAlpha = if px > Draw.width - 128 and py > Draw.height - 114 then 0.35 else 1
	drawPlayer(l, leftAlpha)
	if Input.mode ~= "touch" then
		drawGun(l, rightAlpha)
	else
		-- Phones: thumbs cover the corner, so the gun moves up under the map.
		local before = l.y
		l.y = -(Draw.height - 72 - 6) + 92
		drawGun(l, 0.9)
		l.y = before
	end
	drawMap(l)
	drawTouch(l)
	Input.spots = if Game.menuOpen then {} else table.clone(spots)
	drawCards(l)
	drawLessons(l)
	if not Game.menuOpen then
		drawPointed(l)
	end

	local boss = World.boss
	if boss then
		local w = math.min(230, Draw.width - 230)
		local x = (Draw.width - w) / 2
		l:text(boss.def.name, Draw.width / 2, 6, 20, TEXT, { align = "c" })
		bar(l, x, 17, w, 8, boss.hp, BAD, 12, 1)
		local parts = if boss.small then 2 else 3 -- one per attack phase
		for i = 1, parts - 1 do
			l:rect(x + w * i / parts, 17, 1, 8, INK, 18)
		end
	end

	local hurt = (now - Hud.hurtAt) / 0.35
	local danger = s.hp / s.maxHp < 0.3 and not s.down
	if hurt < 1 or danger then
		local a = math.max(if hurt < 1 then 0.5 * (1 - hurt) else 0, if danger then 0.12 + 0.1 * math.sin(now * 5) else 0)
		for i = 0, 3 do
			local t = 4 + i * 5
			l:rect(0, 0, Draw.width, t, BAD, 5, a / 3)
			l:rect(0, Draw.height - t, Draw.width, t, BAD, 5, a / 3)
			l:rect(0, 0, t, Draw.height, BAD, 5, a / 3)
			l:rect(Draw.width - t, 0, t, Draw.height, BAD, 5, a / 3)
		end
	end

	drawBossIntro(l)
	if now < messageUntil and not Game.menuOpen then
		local t = now - messageAt
		local size = if t < 0.05 then 5 elseif t < 0.1 then 4 else 3
		if t < 0.25 then
			l:rect(0, 72 - 12 * (1 - t / 0.25), Draw.width, 24 * (1 - t / 0.25), messageColor, 69, 0.35)
		end
		l:text(message, Draw.width / 2, 62, 70, messageColor, { align = "c", size = size, alpha = math.min(1, (messageUntil - now) * 4) })
		if messageSub then
			l:text(messageSub, Draw.width / 2, 90, 70, TEXT, { align = "c", alpha = math.min(1, (messageUntil - now) * 4) })
		end
	end

	-- One prompt at a time, most important first.
	local text, color = "", TEXT
	local offer = nil
	if s.down then
		text = if s.revive > 0 then `REVIVING {math.floor(s.revive * 100)}%` else "YOU'RE DOWN. A TEAMMATE CAN STAND NEXT TO YOU"
		color = BAD
	elseif not Game.menuOpen then
		local near, nearD = nil, Game.Tuning.InteractRange
		for _, pk in Game.pickups do
			local d = math.sqrt((pk.x - Game.pos.X) ^ 2 + (pk.z - Game.pos.Z) ^ 2)
			if d < nearD then
				near, nearD = pk, d
			end
		end
		local center = math.sqrt(Game.pos.X ^ 2 + Game.pos.Z ^ 2)
		local middle = center < Game.Tuning.InteractRange
		if middle and center < nearD and (info.kind == "shop" or info.kind == "item" and not s.looted) then
			near = nil -- the chest or counter is closer
		end
		local key = Input.label("interact")
		if near then
			offer = near
			text = `[{key}] {if s.secondary then "SWAP" else "TAKE IT"}`
			color = GOLD
		elseif info.phase == "clear" and info.kind == "item" and middle and not s.looted then
			text = `[{key}] OPEN THE CHEST`
			color = GOLD
		elseif info.phase == "clear" and info.kind == "shop" and middle then
			text = `[{key}] SHOP`
			color = GOOD
		elseif Game.leaving then
			text = `{string.upper(Game.leaving.name)} {if Game.leaving.warp then "IS TELEPORTING" else "IS LEAVING"}: {math.max(0, math.ceil(Game.leaving.at - now))}`
			color = GOLD
		elseif Game.exitUntil then
			text = `NEXT FLOOR IN {math.max(0, math.ceil(Game.exitUntil - now))}`
		elseif info.exit then
			text = "TAKE THE LADDER TO THE NEXT FLOOR"
		end
	end
	if offer then
		-- The full card floats over the gun on the floor.
		local card = Tip.secondary(offer.kind)
		card.note = if s.secondary == offer.kind then "YOU ALREADY HAVE THIS ONE" elseif s.secondary then `REPLACES {Game.Secondaries[s.secondary].name}, WHICH DROPS HERE` else `USE IT WITH {if Input.mode == "touch" then "THE E BUTTON" else `[{Input.label("secondary")}]`}`
		local h = Tip.height(card)
		local x, y = View.screen(offer.x, offer.z)
		local top = if y - h - 26 > 4 then y - h - 26 else y + 20
		Tip.draw(l, card, math.clamp(x - Tip.Width / 2, 4, Draw.width - Tip.Width - 100), math.clamp(top, 4, Draw.height - h - 60), 70)
	end
	if text ~= "" then
		local lines = Draw.wrap(text, 180)
		local y = Draw.height - 52 - #lines * 10
		if Input.mode == "touch" then
			y = Draw.height - 24 - #lines * 10
		end
		for i, line in lines do
			l:text(line, Draw.width / 2 + 12, y + i * 10, 70, color, { align = "c" })
		end
	end

	if Input.mode == "keyboard" and not Game.menuOpen then
		l:sprite("cross", Input.pointer.X, Input.pointer.Y, 90, { scale = 0.5 + Settings.cross * 0.5 })
		if Settings.ammoBar == 0 then
			return
		end
		-- Ammo right where you are looking: rounds left, the reload window, or heat.
		local bw = 34
		local x, y = math.floor(Input.pointer.X - bw / 2), math.floor(Input.pointer.Y + 8 + Settings.cross * 3)
		local T, at, tint = Game.Tuning, Gun.progress(), Game.color(s.core)
		local bh = if at then 8 else 4 -- taller while there is something to hit
		l:rect(x - 1, y - 1, bw + 2, bh + 2, Color3.new(0, 0, 0), 86)
		l:rect(x, y, bw, bh, hex("#332b42"), 87)
		if s.stats.heat then
			local hot = now < Gun.overheatUntil
			local frac = if hot then (Gun.overheatUntil - now) / Game.state.stats.overheat else math.clamp(Gun.heat / 100, 0, 1)
			l:rect(x, y, bw * frac, 4, if hot then (if math.floor(now * 10) % 2 == 0 then BAD else TEXT) else GOLD:Lerp(BAD, frac), 88)
		elseif at then
			l:rect(x + bw * T.PerfectFrom, y, bw * (T.PerfectTo - T.PerfectFrom), bh, if Gun.jammed then DIM else GOLD, 88)
			l:rect(x + bw * at - 2, y - 3, 4, bh + 6, Color3.new(0, 0, 0), 89)
			l:rect(x + bw * at - 1, y - 2, 2, bh + 4, if Gun.jammed then BAD else Color3.new(1, 1, 1), 90)
		else
			local mag = s.stats.mag
			local low = Gun.ammo <= mag * 0.25
			local fill = if low and math.floor(now * 6) % 2 == 0 then BAD elseif Gun.power then GOLD else tint
			l:rect(x, y, math.max(if Gun.ammo > 0 then 1 else 0, bw * Gun.ammo / mag), 4, fill, 88)
			l:rect(x, y, bw * Gun.ammo / mag, 1, fill:Lerp(Color3.new(1, 1, 1), 0.5), 89)
			if mag <= 12 then
				for i = 1, mag - 1 do
					l:rect(x + math.floor(bw * i / mag), y, 1, 4, Color3.new(0, 0, 0), 90)
				end
			end
		end
	end
end

return Hud
