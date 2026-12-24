-- In-run HUD: portrait and health, items, the animated gun, minimap, boss bar, messages and crosshair.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local View = require(script.Parent.View)
local World = require(script.Parent.World)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local hex = Draw.hex

local Hud = { dashes = 1, hurtAt = -9 }
local INK, TEXT, DIM = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0")
local GOOD, BAD, GOLD = hex("#4fd06b"), hex("#ff3d55"), hex("#ffc93c")
local message, messageAt, messageUntil, messageColor = "", 0, 0, TEXT
local shownHp = 1

function Hud.say(text: string, seconds: number, color: Color3?)
	message, messageAt, messageUntil, messageColor = text, Clock.now(), Clock.now() + seconds, color or TEXT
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
	l:sprite("face_" .. s.core, x + 19 + shakeX, y + 20, 16, { alpha = alpha })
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
	end
	if s.unique then
		Hud.slot(l, x + 5 * 25 + 4, y - 27, "icon_" .. s.unique, 0, Game.itemColor(s.unique), 10, nil, alpha)
	end
end

---------------------------------------------------------------- bottom right: your gun

-- Where parts sit on each big gun, from its center.
local ANCHOR: { [string]: { [string]: { number } } } = {
	Fire = { core = { -21, -3 }, barrel = { 42, -3 }, mag = { 10, 14 }, grip = { -28, 14 } },
	Storm = { core = { -13, -11 }, barrel = { 41, 0 }, mag = { -9, 15 }, grip = { -30, 14 } },
	Frost = { core = { -13, -3 }, barrel = { 41, -4 }, mag = { 8, 14 }, grip = { -28, 14 } },
	Steel = { core = { -29, -4 }, barrel = { 41, -3 }, mag = { -24, 15 }, grip = { 4, 16 } },
}
Hud.anchor = ANCHOR

-- The big gun with its parts on. Uses z to z + 4.
function Hud.gun(l: any, core: string, parts: { [string]: string }, x: number, y: number, z: number, o: any)
	local rot, alpha, frame, scale = o.rot or 0, o.alpha or 1, o.frame or 1, o.scale or 1
	local now = os.clock()
	if parts.core == "Twin" then
		l:sprite("hud_" .. core, x + 5, y - 7, z, { frame = if frame == 7 then 7 else frame % 3 + (if frame > 3 then 4 else 1), rot = rot, scale = scale, alpha = alpha, tint = hex("#b8b0c8") })
	end
	l:sprite("hud_" .. core, x, y, z + 1, { frame = frame, rot = rot, scale = scale, alpha = alpha })
	l:sprite("core_" .. core, x, y, z + 2, { frame = o.coreFrame or math.floor(now * 9) % 4 + 1, rot = rot, scale = scale, alpha = alpha })
	local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
	for _, slot in { "grip", "mag", "barrel" } do
		if parts[slot] then
			local a = ANCHOR[core][slot]
			l:sprite("part_" .. parts[slot], x + (a[1] * c - a[2] * s) * scale, y + (a[1] * s + a[2] * c) * scale, z + 3, { rot = rot, scale = scale, alpha = alpha })
		end
	end
	if parts.core then
		l:sprite(`u_{parts.core}_hud`, x, y, z + 4, { frame = math.floor(now * 6) % 2 + 1, rot = rot, scale = scale, alpha = alpha })
	end
end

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
	Hud.gun(l, s.core, Game.loadout(s.core), gx, gy, 17, { frame = frame, coreFrame = math.min(7, coreFrame), rot = tilt, alpha = alpha })

	local by = y + h - 17
	if s.stats.heat then
		local hot = now < Gun.overheatUntil
		local frac = if hot then (Gun.overheatUntil - now) / Game.Tuning.OverheatTime else Gun.heat / 100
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
	Hud.slot(l, x + w - 24, sy, "icon_ab_" .. s.core, 0, color, 10, math.clamp(Game.left(s.ability) / s.abilityMax, 0, 1), alpha)
	Hud.slot(l, x + w - 50, sy, s.secondary and "icon_" .. s.secondary, 0, if s.secondary then color else hex("#3a3448"), 10, if s.secondary then math.clamp(Game.left(s.secondaryLeft) / s.secondaryMax, 0, 1) else nil, alpha)
	l:text(Input.label("ability"), x + w - 3, sy - 4, 20, TEXT, { align = "r", alpha = alpha })
	l:text(Input.label("secondary"), x + w - 29, sy - 4, 20, TEXT, { align = "r", alpha = alpha })
end

---------------------------------------------------------------- top right: map

local function drawMap(l: any)
	local info = Game.phase
	local cw, ch = 11, 8
	local x0, y0 = Draw.width - 7 * cw - 8, 8
	l:rect(x0 - 3, y0 - 3, 7 * cw + 6, 5 * ch + 6, INK, 10, 0.35)
	local colors: any = { boss = BAD, item = GOLD, shop = GOOD }
	for _, r in info.map do
		local gx, gy = r.x - info.x + 3, r.y - info.y + 2
		if gx >= 0 and gx < 7 and gy >= 0 and gy < 5 then
			local x, y = x0 + gx * cw, y0 + gy * ch
			local here = r.x == info.x and r.y == info.y
			l:rect(x + 1, y + 1, cw - 2, ch - 2, if here then TEXT elseif r.seen then hex("#8a80a8") else hex("#3f3754"), 15)
			if colors[r.kind] and not here then
				l:rect(x + 1, y + 1, cw - 2, ch - 2, colors[r.kind], 16, if r.seen then 1 else 0.55)
				l:sprite("map_" .. r.kind, x + cw / 2, y + ch / 2, 17)
			end
		end
	end
	if Input.mode ~= "touch" then
		l:text(`[{Input.label("pause")}] PAUSE`, Draw.width - 8, y0 + 5 * ch + 18, 11, DIM, { align = "r", alpha = 0.7 })
	end
	l:text(`FLOOR {info.floor}` .. (if info.endless then "  ENDLESS" else ""), Draw.width - 8, y0 + 5 * ch + 7, 11, if info.endless then GOLD else DIM, { align = "r" })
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

function Hud.draw(l: any)
	local s, info, now = Game.state, Game.phase, Clock.now()
	local px, py = View.screen(Game.pos.X, Game.pos.Z)
	-- Fade corners you are standing under.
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

	local boss = World.boss
	if boss then
		local w = math.min(230, Draw.width - 230)
		local x = (Draw.width - w) / 2
		l:text(boss.def.name, Draw.width / 2, 6, 20, TEXT, { align = "c" })
		bar(l, x, 17, w, 8, boss.hp, BAD, 12, 1)
		for i = 1, 2 do
			l:rect(x + w * i / 3, 17, 1, 8, INK, 18)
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
	end

	-- One prompt at a time, most important first.
	local text, color = "", TEXT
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
		local middle = math.sqrt(Game.pos.X ^ 2 + Game.pos.Z ^ 2) < Game.Tuning.InteractRange
		local key = Input.label("interact")
		if near then
			local weapon = Game.Secondaries[near.kind]
			text = `[{key}] {if s.secondary then "SWAP TO" else "TAKE"} {weapon.name}: {weapon.desc}`
		elseif info.phase == "clear" and info.kind == "item" and middle and not s.looted then
			text = `[{key}] OPEN THE CHEST`
			color = GOLD
		elseif info.phase == "clear" and info.kind == "shop" and middle then
			text = `[{key}] SHOP`
			color = GOOD
		elseif Game.exitUntil then
			text = `NEXT FLOOR IN {math.max(0, math.ceil(Game.exitUntil - now))}`
		elseif info.exit then
			text = "TAKE THE LADDER TO THE NEXT FLOOR"
		end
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
			local frac = if hot then (Gun.overheatUntil - now) / T.OverheatTime else math.clamp(Gun.heat / 100, 0, 1)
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
