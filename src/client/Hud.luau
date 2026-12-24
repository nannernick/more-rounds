-- In-run HUD: portrait and health, items, the animated gun, minimap, boss bar, messages and crosshair.
local Players = game:GetService("Players")
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local View = require(script.Parent.View)
local World = require(script.Parent.World)
local Settings = require(script.Parent.Settings)
local Sfx = require(script.Parent.Sfx)
local Clock = require(script.Parent.Clock)
local GunArt = require(script.Parent.GunArt)
local Tip = require(script.Parent.Tip)
local hex = Draw.hex

local Hud = { dashes = 1, hurtAt = -9 }
local INK, TEXT, DIM = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0")
local GOOD, BAD, GOLD = hex("#4fd06b"), hex("#ff3d55"), hex("#ffc93c")
local WHITE, FILL, EMPTY = Color3.new(1, 1, 1), hex("#1d182a"), hex("#3a3448")
local me = Players.LocalPlayer
local superMax = 0 -- the longest the running super has been
local step, steppedAt = 0, 0 -- game seconds since the last frame

---------------------------------------------------------------- small pieces

-- A panel that keeps its edge when it is see-through.
local function frame(l: any, x: number, y: number, w: number, h: number, z: number, edge: Color3, alpha: number)
	if alpha >= 1 then
		l:panel(x, y, w, h, z, edge, FILL)
		return
	end
	l:rect(x, y, w, h, INK, z, alpha * 0.8)
	l:rect(x + 1, y + 1, w - 2, 1, edge, z + 1, alpha)
	l:rect(x + 1, y + h - 2, w - 2, 1, edge, z + 1, alpha)
	l:rect(x + 1, y + 2, 1, h - 4, edge, z + 1, alpha)
	l:rect(x + w - 2, y + 2, 1, h - 4, edge, z + 1, alpha)
end

local function bar(l: any, x: number, y: number, w: number, h: number, frac: number, color: Color3, z: number, alpha: number)
	l:rect(x - 1, y - 1, w + 2, h + 2, INK, z, alpha)
	l:rect(x, y, w, h, hex("#2b2436"), z + 1, alpha)
	if frac > 0 then
		local fill = math.max(1, math.floor(w * frac + 0.5))
		l:rect(x, y, fill, h, color, z + 3, alpha)
		l:rect(x, y, fill, 1, color:Lerp(WHITE, 0.5), z + 4, alpha)
	end
end

-- Health that was just lost stays pale for a moment, then drains away.
local function trail(t: any, frac: number)
	if frac < t.last - 0.001 then
		t.hitAt = Clock.now()
	elseif frac > t.last + 0.02 then
		t.from, t.healAt = t.last, Clock.now()
	end
	t.last = frac
	if frac >= t.shown then
		t.shown = frac
	elseif Clock.now() - t.hitAt > 0.35 then
		t.shown = math.max(frac, t.shown - step * math.max(0.35, (t.shown - frac) * 3))
	end
end

-- Corners turn see-through while you or an enemy stand behind them.
local fades: { [string]: number } = {}
local function fade(key: string, x: number, y: number, w: number, h: number): number
	local function under(o: any, pad: number): boolean
		local sx, sy = View.screen(o.X or o.x, o.Z or o.z)
		return sx > x - pad and sx < x + w + pad and sy > y - pad and sy < y + h + pad
	end
	local covered = under(Game.pos, 12)
	for _, e in World.enemies do
		covered = covered or under(e, if e.def.boss then 22 else 6)
	end
	local now = fades[key] or 1
	now = if covered then math.max(0.4, now - step * 5) else math.min(1, now + step * 3)
	fades[key] = now
	return now
end

-- Things that jump when they change: pop() starts it, popping() is 1 at the start and 0 when it is over.
local pops: { [string]: number } = {}
local function popping(key: string, time: number): number
	return math.max(0, 1 - (Clock.now() - (pops[key] or -9)) / time)
end

-- [KEY] and what it does.
local function prompt(l: any, key: string, text: string, x: number, y: number, z: number, color: Color3, alpha: number?)
	local kw = if key ~= "" then Draw.textWidth(key) + 8 else 0
	local w = kw + (if kw > 0 then 4 else 0) + Draw.textWidth(text) + 10
	local left = math.floor(math.clamp(x - w / 2, 4, Draw.width - w - 4))
	l:rect(left, y, w, 18, INK, z, 0.8 * (alpha or 1))
	l:rect(left, y + 17, w, 1, color, z + 1, alpha)
	if kw > 0 then
		l:rect(left + 3, y + 2, kw, 13, TEXT, z + 1, alpha)
		l:rect(left + 4, y + 3, kw - 2, 10, FILL, z + 2, alpha)
		l:text(key, left + 7, y + 4, z + 3, TEXT, { alpha = alpha })
	end
	l:text(text, left + 5 + (if kw > 0 then kw + 2 else 0), y + 4, z + 3, color, { alpha = alpha })
end

---------------------------------------------------------------- announcements

-- Floor names fill the screen. Everything said during a fight goes on the back wall, where nothing walks.
local shown: any, waiting: any = nil, nil
function Hud.say(text: string, seconds: number, color: Color3?, sub: string?)
	local new = { text = text, time = seconds, color = color or TEXT, sub = sub, at = Clock.now(), big = seconds >= 1.8 and not sub }
	-- Don't let a passing remark cut off the rules of a room.
	if shown and shown.sub and not sub and Clock.now() < shown.at + shown.time - 0.3 then
		waiting = new
	else
		shown, waiting = new, nil
	end
end

local function drawMessage(l: any)
	local now = Clock.now()
	if shown and now > shown.at + shown.time then
		shown, waiting = waiting, nil
		if shown then
			shown.at = now
		end
	end
	local m = shown
	if not m or Game.menuOpen then
		return
	end
	local t, cx = now - m.at, math.floor(Draw.width / 2)
	local alpha = math.min(1, (m.time - t) * 4)
	if m.big then
		local size = if t < 0.05 then 5 elseif t < 0.1 then 4 else 3
		if t < 0.25 then
			l:rect(0, 72 - 12 * (1 - t / 0.25), Draw.width, 24 * (1 - t / 0.25), m.color, 69, 0.35)
		end
		l:text(m.text, cx, 62, 70, m.color, { align = "c", size = size, alpha = alpha })
		if math.abs(Hud.floorAt - m.at) < 0.05 then
			local line = `CHAPTER {Game.phase.chapter or 1}, FLOOR {Game.phase.floor} OF {Game.phase.floors}`
			local w = (Draw.textWidth(line) + 12) * math.clamp((t - 0.1) / 0.15, 0, 1)
			l:rect(cx - w / 2, 91, w, 13, INK, 69, 0.7 * alpha)
			if t > 0.25 then
				l:text(line, cx, 94, 70, TEXT, { align = "c", alpha = alpha })
			end
		end
		return
	end
	local size = if Draw.textWidth(m.text, 2) > Draw.width - 230 then 1 else 2
	local y = if World.boss then 30 else 6
	local w = math.max(Draw.textWidth(m.text, size), m.sub and Draw.textWidth(m.sub) or 0) + 24
	local h = size * 8 + 5 + (if m.sub then 12 else 0)
	if Input.mode == "touch" then
		cx = math.floor(math.max(cx, 160 + w / 2))
	end
	local open = 1 - (1 - math.min(1, t / 0.16)) ^ 3
	l:rect(cx - w * open / 2, y, w * open, h, INK, 68, 0.8 * alpha)
	l:rect(cx - w * open / 2, y, w * open, 1, m.color, 69, alpha)
	l:rect(cx - w * open / 2, y + h - 1, w * open, 1, m.color, 69, alpha)
	if t < 0.14 then
		l:rect(cx - w * open / 2, y, w * open, h, m.color, 71, 0.8 * (1 - t / 0.14))
	end
	if t > 0.06 then
		l:text(m.text, cx, y + 3, 70, m.color, { align = "c", size = size, alpha = alpha })
		if m.sub then
			l:text(m.sub, cx, y + size * 8 + 5, 70, TEXT, { align = "c", alpha = alpha })
		end
	end
end

---------------------------------------------------------------- cards

-- Something new you should read: slides in at the left and stays a while. The clock stops while a menu covers it,
-- and cards that do not fit yet wait their turn. None show during a fight.
local cards: { any } = {}
function Hud.card(card: any)
	table.insert(cards, { card = card, age = 0 })
	if #cards > 5 then
		table.remove(cards, 1)
	end
end

function Hud.clearCards()
	table.clear(cards)
end

local function drawCards(l: any, top: number)
	if Game.menuOpen then
		return
	end
	if Game.phase.phase == "combat" then
		for i = #cards, 1, -1 do
			if cards[i].age > 3 then -- already read
				table.remove(cards, i)
			end
		end
		return
	end
	local touch = Input.mode == "touch"
	local y, limit = top, Draw.height - (if touch then 20 else 78)
	local i = 1
	while cards[i] do
		local c = cards[i]
		local card = c.card
		if touch then
			card = { icon = card.icon, name = card.name, tone = card.tone, desc = card.desc, note = card.note }
		end
		local h = Tip.height(card)
		if y + h > limit and i > 1 then
			break
		end
		c.age += step
		if c.age > 8 then
			table.remove(cards, i)
			continue
		end
		local slide = 1 - (1 - math.min(1, c.age / 0.25)) ^ 3
		-- See-through while you are standing behind it.
		local px, py = View.screen(Game.pos.X, Game.pos.Z)
		local under = px < Tip.Width + 20 and py > y - 14 and py < y + h + 14
		Tip.draw(l, card, 6 - (1 - slide) * (Tip.Width + 12), y, 50, nil, math.min(1, (8 - c.age) * 3) * (if under then 0.35 else 1))
		y += h + 4
		i += 1
	end
end

-- Slots that explain themselves when you point at them, or hold a finger on them.
local spots: { any } = {}
local pointedAt, pointedKey = 0, ""
local function spot(key: string, x: number, y: number, w: number, h: number, card: () -> any)
	table.insert(spots, { key = key, x = x, y = y, w = w, h = h, card = card })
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
	-- A short wait, so sweeping your aim across the corner does not flash cards. Longer in a fight.
	if found and Clock.now() - pointedAt > (if Game.phase.phase == "combat" and Input.mode ~= "touch" then 0.6 else 0.18) then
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
	shown, waiting = nil, nil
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

---------------------------------------------------------------- slots

local wasLeft: { [string]: number } = {}
-- Call once a frame: notices the moment something is ready again.
local function cooling(key: string, left: number): number
	if left <= 0 and (wasLeft[key] or 0) > 0 then
		pops[key] = Clock.now()
	end
	wasLeft[key] = left
	return left
end

-- Item frame with icon and level pips. o: alpha, key (see pops), left and max (cooldown), active (0-1, still running), label (which key)
local function slot(l: any, x: number, y: number, icon: string?, level: number, edge: Color3, z: number, o: any)
	local alpha, left = o.alpha or 1, o.left or 0
	local pop = if o.key then popping(o.key, 0.4) else 0
	local waiting_ = left > 0 and not o.active
	frame(l, x, y, 24, 24, z, if waiting_ then edge:Lerp(INK, 0.55) else edge, alpha * (if icon then 1 else 0.75))
	if icon then
		l:sprite(icon, x + 12, y + 12, z + 5, { alpha = alpha, scale = 1 + math.floor(pop * 4) / 8 })
	end
	for i = 1, level do
		l:rect(x + 3 + (i - 1) * 5, y + 20, 4, 2, GOLD, z + 6, alpha)
	end
	if o.active then
		-- Running right now: the edge blinks and the bar below runs out.
		local bright = if Clock.now() % 0.3 < 0.15 then WHITE else edge
		for _, r in { { 0, 0, 24, 2 }, { 0, 22, 24, 2 }, { 0, 2, 2, 20 }, { 22, 2, 2, 20 } } do
			l:rect(x + r[1], y + r[2], r[3], r[4], bright, z + 7, alpha)
		end
		l:rect(x + 3, y + 18, 18, 3, INK, z + 8, alpha)
		l:rect(x + 3, y + 18, math.ceil(18 * o.active), 3, GOLD, z + 9, alpha)
	elseif waiting_ then
		-- The shade sinks as it recharges, with a bright rim on top.
		local h = math.clamp(math.ceil(20 * left / (o.max or 1)), 1, 20)
		l:rect(x + 2, y + 2, 20, 20, INK, z + 7, 0.35 * alpha)
		l:rect(x + 2, y + 22 - h, 20, h, INK, z + 8, 0.55 * alpha)
		l:rect(x + 2, y + 22 - h, 20, 1, edge, z + 9, alpha)
		l:text(tostring(math.ceil(left)), x + 13, y + 9, z + 10, TEXT, { align = "c", alpha = alpha })
	end
	if pop > 0 then
		l:rect(x + 2, y + 2, 20, 20, WHITE, z + 11, 0.8 * pop * alpha)
		local out = math.floor((1 - pop) * 7) + 1
		for _, r in { { -out, -out, 24 + out * 2, 1 }, { -out, 23 + out, 24 + out * 2, 1 }, { -out, -out, 1, 24 + out * 2 }, { 23 + out, -out, 1, 24 + out * 2 } } do
			l:rect(x + r[1], y + r[2], r[3], r[4], edge, z + 11, pop * alpha)
		end
	end
	if o.label and o.label ~= "" then
		local w = Draw.textWidth(o.label) + 5
		l:rect(x + 24 - w, y - 6, w, 11, INK, z + 12, alpha)
		l:text(o.label, x + 27 - w, y - 5, z + 13, if waiting_ then DIM else TEXT, { alpha = alpha })
	end
end

---------------------------------------------------------------- you

local health = { last = 1, shown = 1, hitAt = -9, healAt = -9, from = 1 }
local wasItems: { [number]: string }, wasCore, wasDashes = {}, nil :: string?, 1
local scrapShown, scrapWas, scrapGain, scrapAt = 0, 0, 0, -9

-- Remember what changed since the last frame, so it can jump.
local function noticeChanges(s: any)
	local now = Clock.now()
	local fresh = wasCore ~= s.core
	for i = 1, Game.Items.Slots do
		local it = s.items[i]
		local is = if it then it.id .. it.level else ""
		if is ~= (wasItems[i] or "") then
			wasItems[i] = is
			if it and not fresh then
				pops["item" .. i] = now
			end
		end
	end
	if fresh then
		wasCore, health = s.core, { last = 1, shown = 1, hitAt = -9, healAt = -9, from = 1 }
		scrapShown, scrapWas = s.scrap, s.scrap
		table.clear(pops)
		table.clear(wasLeft)
	end
	trail(health, math.clamp(s.hp / s.maxHp, 0, 1))
	if math.floor(Hud.dashes) > wasDashes then
		pops["dash" .. math.floor(Hud.dashes)] = now
	end
	wasDashes = math.floor(Hud.dashes)
	if s.scrap ~= scrapWas then
		scrapGain = (if now - scrapAt < 0.9 then scrapGain else 0) + s.scrap - scrapWas
		scrapWas, scrapAt = s.scrap, now
	end
	scrapShown += math.clamp(s.scrap - scrapShown, -step * 40, step * 40)
end

local function drawPlayer(l: any, x: number, y: number, itemsY: number, key: string)
	local s, now = Game.state, Clock.now()
	local color = Game.color(s.core)
	local alpha = fade(key, x, math.min(y, itemsY), 156, 66)
	frame(l, x, y, 38, 38, 10, color, alpha)
	local shakeX = if now - Hud.hurtAt < 0.2 then math.random(-1, 1) else 0
	l:sprite("face_" .. s.core, x + 19 + shakeX, y + 20, 16, { alpha = alpha, skin = Game.skins[me] })
	if now - Hud.hurtAt < 0.1 then
		l:sprite("face_" .. s.core, x + 19 + shakeX, y + 20, 17, { white = true, tint = BAD, alpha = 0.8 })
	end
	-- Your health stays readable even when the corner fades.
	local frac, strong = health.last, math.max(alpha, 0.75)
	local bx, by, bw = x + 43, y + 2, 104
	local low = frac < 0.3 and not s.down
	bar(l, bx, by, bw, 11, health.shown, hex("#ffe0d0"), 10, strong)
	if frac > 0 then
		bar(l, bx, by, bw, 11, frac, if low then (if now % 0.5 < 0.25 then BAD else hex("#ff8090")) elseif frac <= 0.5 then hex("#f0a030") else GOOD, 14, strong)
	end
	for hp = 25, s.maxHp - 1, 25 do
		l:rect(bx + math.floor(bw * hp / s.maxHp), by + 8, 1, 3, INK, 19, 0.5 * strong)
	end
	local healed = 1 - (now - health.healAt) / 0.5
	if healed > 0 and frac > health.from then
		l:rect(bx + bw * health.from, by, bw * (frac - health.from), 11, WHITE, 19, healed)
		l:rect(bx - 1, by - 2, bw + 2, 1, GOOD, 19, healed)
		l:rect(bx - 1, by + 12, bw + 2, 1, GOOD, 19, healed)
	end
	l:text(`{math.ceil(s.hp)}/{s.maxHp}`, bx + 52, by + 2, 20, TEXT, { align = "c", alpha = strong })
	for i = 1, s.stats.dashes or 1 do
		local full = math.clamp(Hud.dashes - i + 1, 0, 1)
		bar(l, bx + 1 + (i - 1) * 21, y + 17, 17, 4, full, (if full >= 1 then color else DIM):Lerp(WHITE, popping("dash" .. i, 0.25)), 10, alpha)
	end
	local bump = math.max(0, 1 - (now - scrapAt) / 0.18)
	l:sprite("scrap", x + 50, y + 31, 11, { alpha = alpha, scale = 1 + math.floor(bump * 4) / 8 })
	local count = tostring(math.floor(scrapShown + 0.5))
	l:text(count, x + 59, y + 27 - math.ceil(bump * 2), 11, GOLD:Lerp(WHITE, bump), { alpha = alpha })
	local gain = 1.1 - (now - scrapAt)
	if gain > 0 and math.floor(math.abs(scrapGain)) > 0 then
		l:text(`{if scrapGain > 0 then "+" else "-"}{math.floor(math.abs(scrapGain))}`, x + 64 + Draw.textWidth(count), y + 27, 11, if scrapGain > 0 then GOOD else BAD, { alpha = math.min(1, gain * 4) * alpha })
	end
	-- items, then your core part
	for i = 1, Game.Items.Slots do
		local it = s.items[i]
		slot(l, x + (i - 1) * 25, itemsY, it and "icon_" .. it.id, it and it.level or 0, if it then Game.itemColor(it.id) else EMPTY, 10, { alpha = alpha, key = "item" .. i })
		if it then
			spot("item" .. i, x + (i - 1) * 25, itemsY, 24, 24, function()
				return Tip.item(it.id, it.level)
			end)
		end
	end
	if s.unique then
		spot("core", x + 5 * 25 + 4, itemsY, 24, 24, function()
			return Tip.part(s.unique, math.max(3, Game.rarity(s.unique)))
		end)
		slot(l, x + 5 * 25 + 4, itemsY, "icon_" .. s.unique, 0, Game.itemColor(s.unique), 10, { alpha = alpha })
	end
end

-- Co-op: who is with you and how they are doing. Returns the next free y.
local function drawParty(l: any, x: number, y: number): number
	for _, plr in Players:GetPlayers() do
		local core = Game.cores[plr]
		if plr == me or not core then
			continue
		end
		local alpha = math.min(0.99, fade("party" .. y, x, y, 80, 20))
		local color, down = Game.color(core), Game.downed[plr]
		local blink = down and Clock.now() % 0.6 < 0.3
		frame(l, x, y, 20, 18, 10, if blink then BAD else color, alpha)
		l:sprite("face_" .. core, x + 10, y + 10, 14, { scale = 0.5, skin = Game.skins[plr], alpha = if down then 0.5 * alpha else alpha })
		local name = plr.DisplayName
		while Draw.textWidth(name) > 56 do
			name = name:sub(1, -2)
		end
		l:text(name, x + 24, y + 1, 14, color, { alpha = alpha })
		if down then
			l:text("DOWN", x + 24, y + 10, 14, if blink then BAD else TEXT, { alpha = alpha })
		else
			local hp = math.clamp(tonumber(plr:GetAttribute("Hp")) or 1, 0, 1)
			bar(l, x + 25, y + 12, 50, 4, hp, if hp < 0.3 then BAD else GOOD, 10, alpha)
		end
		y += 21
	end
	return y
end

---------------------------------------------------------------- your gun

-- How long a super lasts from the start, for its bar.
local function superTime(): number
	local s = Game.state
	local left = Game.left(s.super)
	if s.rage < 100 then -- from before this one
		superMax = 0
	end
	superMax = math.max(superMax, left, Game.Cores[s.core].super.duration)
	return superMax
end

-- Rounds left, the reload window, heat or rage. narrow: no room for words next to the count.
local function drawAmmo(l: any, x: number, by: number, bw: number, alpha: number, narrow: boolean)
	local s, now = Game.state, Clock.now()
	local color, progress = Game.color(s.core), Gun.progress()
	if Gun.fists() then
		-- Time left on top, fury below.
		local w, left, fury = Game.Secondaries.Gloves, Game.left(s.gloves), s.fury / 100
		bar(l, x, by + 5, bw, 4, math.clamp(left / w.duration, 0, 1), if left < 2 and now % 0.3 < 0.15 then WHITE else GOLD, 22, alpha)
		bar(l, x, by + 11, bw, 3, fury, if fury >= 1 and now % 0.2 < 0.1 then WHITE else hex("#ff8a2b"):Lerp(BAD, fury), 22, alpha)
		l:text(if fury >= 1 then "FURIOUS" else "FURY", x, by - 5, 22, if fury >= 1 then hex("#ff8a2b") else TEXT, { alpha = alpha })
		l:text(string.format("%.1fS", left), x + bw, by - 5, 22, GOLD, { align = "r", alpha = alpha })
	elseif s.stats.melee then
		local core, left = Game.Cores[s.core], Game.left(s.super)
		if left > 0 then
			-- The full bar runs out again.
			local flick = math.floor(now * 14) % 2 == 0
			local frac = math.clamp(left / superTime(), 0, 1)
			bar(l, x, by + 5, bw, 9, frac, if flick then color else color:Lerp(WHITE, 0.6), 22, alpha)
			for i = 0, 5 do -- fire along it
				local fx = (i * 0.19 + now * 0.9) % 1
				if fx < frac then
					l:rect(math.floor(x + bw * fx), by + 1 + i % 2, 2, 3, if i % 2 == 0 then WHITE else color, 27, alpha)
				end
			end
			l:text(core.gun, x, by - 6, 22, if flick then WHITE else color, { alpha = alpha })
			if not narrow then
				l:text(string.format("%.1fS", left), x + bw, by - 6, 22, TEXT, { align = "r", alpha = alpha })
			end
			return
		end
		local rage = s.rage / 100
		local near = math.clamp((rage - 0.75) / 0.25, 0, 1) -- it glows before it goes
		local pulse = near * (0.5 + 0.5 * math.sin(now * 16))
		if near > 0 then
			l:rect(x - 3, by + 2, bw + 6, 14, color, 21, 0.35 * pulse * alpha)
		end
		bar(l, x, by + 5, bw, 8, rage, color:Lerp(WHITE, 0.7 * pulse), 22, alpha)
		for i = 1, 3 do
			l:rect(x + math.floor(bw * i / 4), by + 5, 1, if i == 3 then 8 else 4, INK, 30, alpha)
		end
		if rage > 0.01 then
			l:rect(math.floor(x + bw * rage) - 1, by + 4, 2, 10, WHITE, 28, alpha)
		end
		l:text(if near >= 0.6 then "LAST WARNING" elseif s.rage < 1 then "CALM" else "RAGE", x, by - 6, 22, if near > 0 then color:Lerp(WHITE, pulse) else TEXT, { alpha = alpha })
		if not narrow or near < 0.6 then
			l:text(tostring(math.floor(s.rage)), x + bw, by - 6, 22, DIM, { align = "r", alpha = alpha })
		end
	elseif s.stats.heat then
		local hot = now < Gun.overheatUntil
		local frac = if hot then (Gun.overheatUntil - now) / Game.state.stats.overheat else Gun.heat / 100
		local c = if hot then (if math.floor(now * 10) % 2 == 0 then BAD else hex("#ffb0b8")) else GOLD:Lerp(BAD, math.clamp(frac, 0, 1))
		bar(l, x, by + 7, bw, 6, math.clamp(frac, 0, 1), c, 22, alpha)
		for i = 1, 3 do
			l:rect(x + bw * i / 4, by + 7, 1, 6, INK, 30, alpha)
		end
		l:text(if hot then "OVERHEATED!" elseif Game.left(s.lock) > 0 then "LOCKDOWN" else "HEAT", x, by - 4, 22, if hot then BAD else TEXT, { alpha = alpha })
		if not narrow or not hot then
			l:text(`{math.floor(Gun.heat)}%`, x + bw, by - 4, 22, DIM, { align = "r", alpha = alpha })
		end
	elseif progress then
		-- Timed reload: hit R while the marker is inside the bright window.
		local T = Game.Tuning
		bar(l, x, by + 5, bw, 9, 0, TEXT, 22, alpha)
		l:rect(x + bw * T.PerfectFrom, by + 5, bw * (T.PerfectTo - T.PerfectFrom), 9, if Gun.jammed then DIM else GOLD, 25, alpha)
		l:rect(x - 1 + bw * progress, by + 3, 3, 13, if Gun.jammed then BAD else WHITE, 27, alpha)
		l:text(if Gun.jammed then "JAMMED!" else "RELOADING", x, by - 6, 22, if Gun.jammed then BAD else TEXT, { alpha = alpha })
	else
		local mag = s.stats.mag
		if mag <= (if narrow then 12 else 24) then
			local wide = math.min(10, bw / mag)
			for i = 1, mag do
				local bx = x + (i - 1) * wide
				l:rect(bx, by + 6, wide - 2, 8, if i <= Gun.ammo then color else hex("#332b42"), 22, alpha)
				if i <= Gun.ammo then
					l:rect(bx, by + 6, wide - 2, 2, color:Lerp(WHITE, 0.6), 23, alpha)
				end
			end
		else
			bar(l, x, by + 7, bw, 6, Gun.ammo / mag, color, 22, alpha)
		end
		local low = Gun.ammo <= mag * 0.25
		l:text(`{Gun.ammo}/{mag}`, x, by - 5, 22, if low and math.floor(now * 6) % 2 == 0 then BAD elseif Gun.power and narrow then GOLD else TEXT, { alpha = alpha })
		if Gun.power and not narrow then
			l:text("BOOSTED", x + bw, by - 5, 22, GOLD, { align = "r", alpha = alpha })
		end
	end
end

local function drawGunArt(l: any, gx: number, gy: number, alpha: number, scale: number)
	local s, now = Game.state, Clock.now()
	local since = now - Gun.lastShot
	local progress = Gun.progress()
	local pose, tilt = 1, 0
	if Gun.fists() then
		-- Two gloves; the one that punches jumps.
		local punch = math.max(0, 1 - since / 0.14)
		l:sprite("hud_Gloves", gx + (if Gun.combo == 2 then 5 else -5) * punch, gy + (if Gun.combo == 3 then -6 else 0) * punch, 18, { frame = if s.fury >= 66 and (s.fury >= 100 or math.floor(now * 8) % 2 == 0) then 2 else 1, rot = (if Gun.combo == 2 then 8 else -8) * punch, alpha = alpha, scale = scale })
		return
	end
	if s.stats.melee then
		-- The edge heats up with him.
		local flick, super = math.floor(now * 14) % 2, Game.left(s.super) > 0
		local level = if super then 4 elseif s.rage >= 70 then 3 elseif s.rage >= 35 then 2 else 1
		local cut = math.max(0, 1 - since / 0.16) ^ 2
		tilt = (if Gun.combo == 2 then -9 elseif Gun.combo == 3 then 16 else 9) * cut
		gx += 4 * cut
		gy -= 4 * scale
		gy += math.sin(now * 2.4) + (if super then math.random(-1, 1) * 0.5 else 0)
		if level > 1 then
			l:sprite("glow", gx + 16 * scale, gy - 8 * scale, 16, { sx = 1.6 * scale, sy = 0.7 * scale, tint = Game.color(s.core), alpha = alpha * (0.2 + level * 0.12) })
		end
		GunArt.draw(l, s.core, Game.loadout(s.core), gx, gy, 17, { frame = 1, coreFrame = if level == 1 then math.max(1, math.floor(now * 7) % 16 - 11) else level * 2 + 1 + flick, rot = tilt, alpha = alpha, scale = scale })
		return
	end
	if s.stats.heat then
		gy -= 2
		local hot = now < Gun.overheatUntil
		if hot then
			pose = 7
			gx += math.random(-1, 1)
		else
			local spin = math.floor(now * (4 + 26 * Gun.spin)) % 3
			pose = (if Gun.spin > 0.05 then spin else 0) + (if since < 0.06 then 4 else 1)
			if since < 0.06 then
				gx += math.random(-1, 1)
				gy += math.random(-1, 1)
			end
		end
	elseif progress then
		pose = if progress < 0.25 then 3 elseif progress < 0.65 then 4 elseif progress < 0.9 then 5 else 1
		tilt = -10 * math.sin(math.min(1, progress * 1.15) * math.pi)
	else
		pose = if since < 0.05 then 2 else 1
		tilt = -7 * math.max(0, 1 - since / 0.12)
		gx -= 5 * math.max(0, 1 - since / 0.1)
		gy += math.sin(now * 2.4) * 1
	end
	if now - Gun.perfectAt < 0.18 then
		l:sprite("hud_" .. s.core, gx, gy, 23, { frame = pose, rot = tilt, white = true, alpha = alpha, scale = scale })
	end
	-- The energy core burns, sparks or freezes on its own. Tetanus's gauge follows the heat instead.
	local coreFrame = if not s.stats.heat then math.floor(now * (if s.core == "Frost" then 5 else 11)) % 4 + 1
		elseif now < Gun.overheatUntil then 7 else math.floor(math.clamp(Gun.heat / 100, 0, 1) * 6 + (if since < 0.1 then math.random() * 0.8 else 0)) + 1
	GunArt.draw(l, s.core, Game.loadout(s.core), gx, gy, 17, { frame = pose, coreFrame = math.min(7, coreFrame), rot = tilt, alpha = alpha, scale = scale })
end

-- How much of your ability is still running, 0-1, or nil.
local function running(): number?
	local a = World.actor(me)
	local left = (a.buffUntil or 0) - Clock.now()
	return if a.buff and left > 0 then math.clamp(left / math.max(0.1, a.buffUntil - a.buffAt), 0, 1) else nil
end

local function drawGun(l: any)
	local s = Game.state
	local core = Game.Cores[s.core]
	local color = Game.color(s.core)
	local w, h = 112, 78
	local x, y = Draw.width - w - 6, Draw.height - h - 6
	local alpha = fade("gun", x, y - 27, w, h + 27)
	frame(l, x, y, w, h, 10, color, alpha)
	for i = 0, 5 do -- faint grid behind the gun
		if alpha == 1 then
			l:rect(x + 3, y + 14 + i * 6, w - 6, 1, hex("#2a2338"), 14)
		end
	end
	l:text(core.gun, x + 6, y + 4, 24, color, { alpha = alpha })
	drawGunArt(l, x + w / 2, y + 35, alpha, 1)
	drawAmmo(l, x + 7, y + h - 17, w - 14, alpha, false)
	-- ability and secondary, above the gun
	local sy = y - 27
	spot("ability", x + w - 24, sy, 24, 24, function()
		return Tip.ability(s.core)
	end)
	if s.secondary then
		spot("secondary", x + w - 50, sy, 24, 24, function()
			return Tip.secondary(s.secondary)
		end)
	end
	if Input.mode == "keyboard" then
		spot("gun", x, y, w, h, function()
			-- Only what is slotted. The setup page has the details.
			local lines = {}
			for _, sl in Game.Parts.Slots do
				local id = Game.loadout(s.core)[sl.id]
				table.insert(lines, `{core.slotNames and core.slotNames[sl.id] or sl.name}: {if id then Game.Parts.get(id).name else "EMPTY"}`)
			end
			return { icon = "icon_ab_" .. s.core, name = core.gun, tone = color, sub = if s.stats.melee then "YOUR SWORD" else "YOUR GUN", desc = core.gunDesc, stats = lines, note = `[{Input.label("build")}] SEE THE FULL SETUP` }
		end)
	end
	l:text(`[{Input.label("build")}]`, x + w - 5, y + 4, 24, DIM, { align = "r", alpha = alpha * 0.8 })
	slot(l, x + w - 24, sy, "icon_ab_" .. s.core, 0, color, 10, { alpha = alpha, key = "ability", left = Game.left(s.ability), max = s.abilityMax, active = running(), label = Input.label("ability") })
	slot(l, x + w - 50, sy, s.secondary and "icon_" .. s.secondary, 0, if s.secondary then color else EMPTY, 10, {
		alpha = alpha, key = "secondary", active = if Gun.fists() then Game.left(s.gloves) / Game.Secondaries.Gloves.duration else nil, left = if s.secondary then Game.left(s.secondaryLeft) else 0, max = s.secondaryMax, label = if s.secondary then Input.label("secondary") else nil,
	})
end

-- Phones: a small version under the map. The ability and secondary are on their buttons.
local function drawSmallGun(l: any, right: number, y: number)
	local w, h = 80, 46
	local x = right - w
	local alpha = fade("gun", x, y, w, h)
	frame(l, x, y, w, h, 10, Game.color(Game.state.core), alpha)
	drawGunArt(l, x + w / 2, y + 16, alpha, 0.6)
	drawAmmo(l, x + 7, y + h - 17, w - 14, alpha, true)
	table.insert(Input.touchButtons, { name = "build", x = x + w / 2, y = y + h / 2, r = 20 })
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

-- Returns its lower edge and its left edge.
local function drawMap(l: any): (number, number)
	local info = Game.phase
	local touch = Input.mode == "touch"
	local cw, ch = if touch then 13 else 17, if touch then 9 else 12
	-- Only as big as what you have found, up to 5 by 5. Past that it follows you.
	local x1, x2, y1, y2 = info.x, info.x, info.y, info.y
	for _, r in info.map do
		x1, x2, y1, y2 = math.min(x1, r.x), math.max(x2, r.x), math.min(y1, r.y), math.max(y2, r.y)
	end
	local cols, rows = x2 - x1 + 1, y2 - y1 + 1
	local follow = cols > 5 or rows > 5
	if follow then
		cols, rows = 5, 5
	end
	local zone, floor, rooms = Game.zone().short, `{info.floor}/{info.floors}`, `{info.seen or 0}/{info.rooms or 0} ROOMS`
	local w = math.max(cols * cw + 8, Draw.textWidth(zone) + Draw.textWidth(floor) + 16, 66)
	local h = rows * ch + 29
	local x0, y0 = Draw.width - w - 6, 6
	local alpha = fade("map", x0, y0, w, h)
	local color = if info.nightmare then BAD else hex(Game.zone().color)
	l:rect(x0, y0, w, h, INK, 10, 0.75 * alpha)
	l:rect(x0, y0, w, 1, color, 11, alpha)
	l:text(zone, x0 + 4, y0 + 4, 11, color, { alpha = alpha })
	l:text(floor, x0 + w - 4, y0 + 4, 11, TEXT, { align = "r", alpha = alpha })
	local before = l.alpha
	l.alpha = before * alpha
	Hud.map(l, x0 + w / 2, y0 + 14 + rows * ch / 2, cw, ch, cols, rows, 11, follow)
	l.alpha = before
	l:text(if info.nightmare and Clock.now() % 6 < 2 then "NIGHTMARE" else rooms, x0 + w - 4, y0 + h - 11, 11, if info.nightmare and Clock.now() % 6 < 2 then BAD else DIM, { align = "r", alpha = alpha })
	return y0 + h, x0
end

---------------------------------------------------------------- touch buttons

local grab: string? = nil -- what the interact button would do, from the last frame

local function drawTouch(l: any)
	if Input.mode ~= "touch" or Game.menuOpen then
		return
	end
	local s, now = Game.state, Clock.now()
	local W, H = Draw.width, Draw.height
	local color = Game.color(s.core)
	-- A round button. o: icon or text, tint, left and max (cooldown), active, glow
	local function button(name: string, x: number, y: number, r: number, o: any)
		table.insert(Input.touchButtons, { name = name, x = x, y = y, r = r })
		local left = o.left or 0
		local waiting_ = left > 0 and not o.active
		local pop = popping(name, 0.4)
		local tint = if o.glow then (if now % 0.3 < 0.15 then WHITE else GOLD) elseif o.active then (if now % 0.3 < 0.15 then WHITE else o.tint) else o.tint
		l:sprite("disc", x, y, 60, { scale = r * 2 / 64, tint = if o.glow then hex("#6a4a10") else INK, alpha = 0.6 })
		l:sprite("ring", x, y, 61, { scale = r * 2 / 64, tint = tint, alpha = if waiting_ then 0.3 else 0.95 })
		if o.icon then
			l:sprite(o.icon, x, y, 62, { alpha = if waiting_ then 0.35 else 1, scale = 1 + math.floor(pop * 4) / 8 })
		else
			l:text(o.text, x + 1, y - 3, 62, if o.glow then WHITE else TEXT, { align = "c", alpha = if o.dim then 0.4 else 1 })
		end
		if waiting_ or o.active then
			-- Dots around the edge fill up while it recharges, and run out while it is active.
			local full = if o.active then o.active else 1 - math.clamp(left / (o.max or 1), 0, 1)
			for i = 0, 15 do
				if i / 16 < full then
					local a = i / 16 * math.pi * 2 - math.pi / 2
					l:rect(x + math.cos(a) * (r - 1) - 1, y + math.sin(a) * (r - 1) - 1, 3, 3, if o.active then GOLD else o.tint, 63)
				end
			end
			if waiting_ then
				l:text(tostring(math.ceil(left)), x + 1, y - 3, 64, TEXT, { align = "c" })
			end
		end
		if pop > 0 then
			l:sprite("ring", x, y, 65, { scale = r * 2 / 64 * (1 + (1 - pop) * 0.4), tint = WHITE, alpha = pop })
		end
	end
	local locked = Game.left(s.lock) > 0
	button("dash", W - 28, H - 29, 20, { text = "DASH", tint = TEXT, dim = Hud.dashes < 1 or locked })
	local n = s.stats.dashes or 1
	for i = 1, n do
		bar(l, W - 27 - n * 5 + (i - 1) * 10, H - 21, 7, 2, math.clamp(Hud.dashes - i + 1, 0, 1), color, 62, 1)
	end
	button("ability", W - 72, H - 25, 17, { icon = "icon_ab_" .. s.core, tint = color, left = Game.left(s.ability), max = s.abilityMax, active = running() })
	if s.secondary then
		button("secondary", W - 61, H - 63, 17, { icon = "icon_" .. s.secondary, tint = GOLD, left = Game.left(s.secondaryLeft), max = s.secondaryMax, active = if Gun.fists() then Game.left(s.gloves) / Game.Secondaries.Gloves.duration else nil })
	end
	if s.stats.mag and not Gun.fists() then
		local at = Gun.progress()
		local gold = at ~= nil and not Gun.tried and at >= Game.Tuning.PerfectFrom and at <= Game.Tuning.PerfectTo
		button("reload", W - 22, H - 73, 14, { text = "R", tint = if at then GOLD else TEXT, glow = gold, dim = Gun.jammed or not at and Gun.ammo >= s.stats.mag })
	end
	if grab then
		button("interact", W - 102, H - 57, 16, { text = grab, tint = GOLD, glow = true })
	end
	local from = Input.stickFrom
	if from then
		l:sprite("ring", from.X, from.Y, 60, { scale = 0.75, tint = TEXT, alpha = 0.6 })
		local v = Input.stick or Vector2.zero
		l:sprite("disc", from.X + v.X * 20, from.Y + v.Y * 20, 61, { scale = 0.3, tint = TEXT, alpha = 0.8 })
	end
end

local function drawPauseButton(l: any, right: number)
	if Input.mode ~= "touch" or Game.menuOpen then
		return
	end
	local x, y = right - 16, 18
	table.insert(Input.touchButtons, { name = "pause", x = x, y = y, r = 11 })
	l:sprite("disc", x, y, 60, { scale = 22 / 64, tint = INK, alpha = 0.6 })
	l:sprite("ring", x, y, 61, { scale = 22 / 64, tint = TEXT, alpha = 0.8 })
	l:rect(x - 3, y - 4, 2, 8, TEXT, 62)
	l:rect(x + 1, y - 4, 2, 8, TEXT, 62)
end

---------------------------------------------------------------- finding your way

-- Points at something past the edge of the screen. Does nothing when it is in view.
local function edgeArrow(l: any, x: number, y: number, color: Color3, face: string?)
	local W, H = Draw.width, Draw.height
	if x > 4 and x < W - 4 and y > 4 and y < H - 4 then
		return
	end
	local ex, ey = math.clamp(x, 14, W - 14), math.clamp(y, 14, H - 14)
	-- Beside the panels in the corners, not on them.
	if ey > H - 110 and ex > W / 2 then
		ex = math.min(ex, W - 132)
	elseif ey > H - 80 and Input.mode ~= "touch" then
		ex = math.max(ex, 172)
	end
	local rot = math.deg(math.atan2(y - ey, x - ex)) - 90 -- the arrow is drawn pointing down
	local bob = math.sin(Clock.now() * 8) * 1.5
	local a = math.rad(rot + 90)
	l:sprite("arrow", ex + math.cos(a) * bob, ey + math.sin(a) * bob, 40, { rot = rot, tint = color, scale = 1.5 })
	if face then
		l:sprite("face_" .. face, ex - math.cos(a) * 14, ey - math.sin(a) * 14, 40, { scale = 0.5 })
	end
end

local fewSince = 0
local function drawMarkers(l: any)
	local now = Clock.now()
	for _, plr in Players:GetPlayers() do
		if plr ~= me and Game.cores[plr] then
			local a = World.actor(plr)
			local x, y = View.screen(a.x, a.z)
			edgeArrow(l, x, y, if Game.downed[plr] then BAD else Game.color(Game.cores[plr]), Game.cores[plr])
		end
	end
	local count = 0
	for _ in World.enemies do
		count += 1
	end
	if count == 0 or count > 2 or World.boss then
		fewSince = now
	end
	for _, e in World.enemies do
		local x, y = View.screen(e.x, e.z)
		if count <= 3 or World.boss then
			edgeArrow(l, x, y, BAD)
		end
		-- The last ones, when you are taking a while to find them.
		if now - fewSince > 3 and not e.def.boss and (e.x - Game.pos.X) ^ 2 + (e.z - Game.pos.Z) ^ 2 > 20 ^ 2 then
			l:sprite("arrow", x, y - 34 + math.floor(math.sin(now * 8) * 2 + 0.5), 40, { tint = BAD, scale = 1.5 })
		end
	end
end

-- The way to the closest room you have not seen, with the boss kept for last. Rooms next to each other always share a door.
local STEPS = { N = { 0, -1 }, S = { 0, 1 }, E = { 1, 0 }, W = { -1, 0 } }
local function nextDoor(): (string?, boolean)
	local info = Game.phase
	local known = {}
	for _, r in info.map do
		known[r.x * 100 + r.y] = r
	end
	for _, boss in { false, true } do
		local from: { [number]: string } = { [info.x * 100 + info.y] = "" }
		local queue = { { x = info.x, y = info.y, seen = true } }
		local at = 1
		while queue[at] do
			local room = queue[at]
			at += 1
			local id = room.x * 100 + room.y
			if not room.seen then
				return from[id], boss
			end
			for _, dir in { "N", "E", "S", "W" } do
				local key = (room.x + STEPS[dir][1]) * 100 + room.y + STEPS[dir][2]
				local n = known[key]
				if n and not from[key] and (n.seen or (n.kind == "boss") == boss) then
					from[key] = if from[id] == "" then dir else from[id]
					table.insert(queue, n)
				end
			end
		end
	end
	return nil, false
end

local idle, idleRoom, teaching = 0, "", false
local function drawWay(l: any)
	local info, s = Game.phase, Game.state
	local room = `{info.floor}/{info.x}/{info.y}/{info.phase}`
	if room ~= idleRoom or Game.menuOpen or grab or teaching or #cards > 0 then
		idle, idleRoom = 0, room
	end
	idle += step
	if info.phase ~= "clear" or info.exit or s.down or idle < 12 or info.kind == "item" and not s.looted then
		return
	end
	local dir, boss = nextDoor()
	if not dir then
		return
	end
	local d = STEPS[dir]
	local bob = math.floor(math.sin(Clock.now() * 6) * 3 + 0.5)
	local x, y = View.x + d[1] * (166 + bob), View.y + (if d[2] < 0 then -86 - bob elseif d[2] > 0 then 84 + bob else 0)
	local color, a = if boss then BAD else TEXT, math.min(1, (idle - 12) * 2)
	l:sprite("arrow", x, y, 40, { rot = if dir == "N" then 180 elseif dir == "S" then 0 elseif dir == "E" then -90 else 90, scale = 2, tint = color, alpha = a })
	prompt(l, "", if boss then "ONLY THE BOSS IS LEFT" else "UNEXPLORED THIS WAY", x - d[1] * 60, y - 8 - d[2] * 24, 40, color, a)
end

---------------------------------------------------------------- the very first run

-- One thing to do at a time, ticked off by doing it. It sits on the back wall, out of the way.
local lesson, lessonTime, doneAt, walked, lastPos = 1, 0, nil :: number?, 0, nil :: Vector3?
local function drawLessons(l: any)
	local s, data = Game.state, Game.progress
	teaching = false
	if lesson > 5 or not data or Game.menuOpen or Game.phase.floor ~= 1 or Game.phase.chapter ~= 1 or s.down then
		return
	end
	local xp = data.best
	for _, core in Game.Cores.Order do
		xp += data.xp[core]
	end
	if xp > 0 then
		lesson = 6
		return
	end
	local now = Clock.now()
	walked += if lastPos then math.min(2, (Game.pos - lastPos).Magnitude) else 0
	lastPos = Game.pos
	if shown or World.boss then -- one thing to read at a time
		return
	end
	local touch, pad = Input.mode == "touch", Input.mode == "gamepad"
	-- { key, text, done, worth showing now }
	local steps: { any } = {
		{ "", if touch then "MOVE WITH YOUR LEFT THUMB" elseif pad then "MOVE WITH THE LEFT STICK" else "MOVE WITH WASD", walked > 12, true },
		{ if touch then "" else Input.label("dash"), if touch then "TAP DASH. NOTHING CAN HIT YOU DURING IT" else "DASH. NOTHING CAN HIT YOU DURING IT", now - World.actor(me).dashAt < 1, true },
		{ "", if touch then "HOLD THE RIGHT SIDE TO AIM AND SHOOT" elseif pad then "AIM AND SHOOT WITH THE RIGHT STICK" else `HOLD LEFT CLICK TO {if s.stats.melee then "CUT" else "SHOOT"}`, now - Gun.lastShot < 1, true },
		if s.stats.melee then { "", "EVERY HIT MAKES YOU ANGRIER AND FASTER. FILL THE BAR", s.rage > 40 or Game.left(s.super) > 0, next(World.enemies) ~= nil }
			elseif s.stats.heat then { "", "LET GO BEFORE THE GAUGE FILLS, OR YOUR GUN OVERHEATS", Gun.heat > 55, true }
			else { if touch then "" else Input.label("reload"), if touch then "TAP R TO RELOAD, AND AGAIN WHEN IT TURNS GOLD" else "RELOAD, THEN AGAIN IN THE GOLD FOR A BOOST", now - Gun.perfectAt < 1, Gun.ammo < s.stats.mag },
		{ if touch then "" else Input.label("ability"), if touch then "TAP THE ROUND ICON: " .. Game.Cores[s.core].ability.name else "USE YOUR ABILITY: " .. Game.Cores[s.core].ability.name, Game.left(s.ability) > 0, next(World.enemies) ~= nil },
	}
	local now_ = steps[lesson]
	if not doneAt and now_[3] and lessonTime > 0.8 then
		doneAt = now
		Sfx.play("lesson")
	end
	if doneAt and now - doneAt > 0.5 or lessonTime > 25 then
		lesson, lessonTime, doneAt = lesson + 1, 0, nil
		return
	end
	if not now_[4] and not doneAt then
		return
	end
	lessonTime += step
	teaching = true
	prompt(l, now_[1], now_[2], Draw.width / 2, 8, 64, if doneAt then GOOD else TEXT, math.min(1, lessonTime * 5))
	for i = 1, 5 do
		l:rect(math.floor(Draw.width / 2) - 17 + (i - 1) * 7, 27, 5, 2, if i < lesson or doneAt and i == lesson then GOOD elseif i == lesson then GOLD else EMPTY, 65)
	end
end

---------------------------------------------------------------- everything

local bossBar: any = nil
local function drawBoss(l: any)
	local boss = World.boss
	if not boss then
		bossBar = nil
		return
	end
	local now = Clock.now()
	local parts = if boss.small then 2 else 3 -- one per attack phase
	if not bossBar or bossBar.boss ~= boss then
		bossBar = { boss = boss, last = boss.hp, shown = boss.hp, hitAt = -9, healAt = -9, from = 1, phase = 1, phaseAt = -9 }
	end
	trail(bossBar, boss.hp)
	if (Game.bossPhase or 1) ~= bossBar.phase then
		bossBar.phase, bossBar.phaseAt = Game.bossPhase or 1, now
	end
	local w = math.floor(math.min(230, Draw.width - (if Input.mode == "touch" then 330 else 230)))
	local x, y = math.floor((Draw.width - w) / 2), 17
	local color = hex(boss.def.color)
	-- The bar fills up as the entrance ends.
	local open = math.clamp((now - Hud.bossAt - 1.7) / 0.6, 0, 1)
	l:text(boss.def.name, x + 14, 6, 20, TEXT)
	frame(l, x - 6, y - 7, 17, 17, 21, if bossBar.phase >= parts and now % 0.4 < 0.2 then BAD else color, 1)
	l:sprite("map_boss", x + 2.5, y + 1.5, 26)
	bar(l, x, y, w, 8, bossBar.shown * open, hex("#ffd9a0"), 11, 1)
	bar(l, x, y, w, 8, boss.hp * open, BAD, 14, 1)
	l:rect(x, y + 6, w * boss.hp * open, 2, hex("#a81d38"), 18)
	local tip = 1 - (now - bossBar.hitAt) / 0.12
	if tip > 0 then
		l:rect(x + w * boss.hp - 2, y - 1, 3, 10, WHITE, 19, tip)
	end
	for i = 1, parts - 1 do
		local mx = x + math.floor(w * i / parts)
		local passed = boss.hp <= i / parts
		l:rect(mx - 1, y - 2, 3, 12, INK, 19)
		l:rect(mx, y - 1, 1, 10, if passed then DIM else GOLD, 20)
	end
	local flash = 1 - (now - bossBar.phaseAt) / 0.4
	if flash > 0 and bossBar.phase > 1 then
		l:rect(x - 2, y - 2, w + 4, 12, WHITE, 20, flash)
	end
end

-- The bar at your crosshair: rounds left, the reload window, or heat. Without a mouse it is at your feet.
local function drawAimBar(l: any, cx: number, y: number)
	local s, now = Game.state, Clock.now()
	local bw = 34
	local x = math.floor(cx - bw / 2)
	local T, at, tint = Game.Tuning, Gun.progress(), Game.color(s.core)
	local bh = if at then 8 else 4 -- taller while there is something to hit
	l:rect(x - 1, y - 1, bw + 2, bh + 2, Color3.new(0, 0, 0), 86)
	l:rect(x, y, bw, bh, hex("#332b42"), 87)
	if Gun.fists() then
		local left = Game.left(s.gloves) / Game.Secondaries.Gloves.duration
		l:rect(x, y, bw * math.min(1, left), 2, GOLD, 88)
		l:rect(x, y + 2, bw * s.fury / 100, 2, if s.fury >= 100 and now % 0.2 < 0.1 then WHITE else hex("#ff8a2b"), 88)
	elseif s.stats.melee then
		local super = Game.left(s.super)
		local frac = if super > 0 then math.min(1, super / superTime()) else s.rage / 100
		local hot = super > 0 or s.rage >= 80
		local fill = if hot and math.floor(now * 12) % 2 == 0 then tint:Lerp(WHITE, 0.7) else tint
		l:rect(x, y, bw * frac, 4, fill, 88)
		l:rect(x, y, bw * frac, 1, fill:Lerp(WHITE, 0.5), 89)
		for i = 1, 3 do
			l:rect(x + math.floor(bw * i / 4), y, 1, 4, Color3.new(0, 0, 0), 90)
		end
	elseif s.stats.heat then
		local hot = now < Gun.overheatUntil
		local frac = if hot then (Gun.overheatUntil - now) / s.stats.overheat else math.clamp(Gun.heat / 100, 0, 1)
		l:rect(x, y, bw * frac, 4, if hot then (if math.floor(now * 10) % 2 == 0 then BAD else TEXT) else GOLD:Lerp(BAD, frac), 88)
	elseif at then
		l:rect(x + bw * T.PerfectFrom, y, bw * (T.PerfectTo - T.PerfectFrom), bh, if Gun.jammed then DIM else GOLD, 88)
		l:rect(x + bw * at - 2, y - 3, 4, bh + 6, Color3.new(0, 0, 0), 89)
		l:rect(x + bw * at - 1, y - 2, 2, bh + 4, if Gun.jammed then BAD else WHITE, 90)
	else
		local mag = s.stats.mag
		local low = Gun.ammo <= mag * 0.25
		local fill = if low and math.floor(now * 6) % 2 == 0 then BAD elseif Gun.power then GOLD else tint
		l:rect(x, y, math.max(if Gun.ammo > 0 then 1 else 0, bw * Gun.ammo / mag), 4, fill, 88)
		l:rect(x, y, bw * Gun.ammo / mag, 1, fill:Lerp(WHITE, 0.5), 89)
		if mag <= 12 then
			for i = 1, mag - 1 do
				l:rect(x + math.floor(bw * i / mag), y, 1, 4, Color3.new(0, 0, 0), 90)
			end
		end
	end
end

-- What you can do right here, next to the thing itself. Anything else worth knowing goes at the bottom.
local function drawPrompts(l: any)
	local s, info, now = Game.state, Game.phase, Clock.now()
	grab = nil
	local touch = Input.mode == "touch"
	local bottom = Draw.height - (if touch then 26 else 42)
	local mid = Draw.width / 2 + (if touch then 0 else 12)
	if s.down then
		prompt(l, "", if s.revive > 0 then "GETTING BACK UP" elseif #Players:GetPlayers() > 1 then "YOU'RE DOWN. A TEAMMATE CAN STAND NEXT TO YOU" else "YOU'RE DOWN", mid, bottom, 70, BAD)
		if s.revive > 0 then
			bar(l, mid - 50, bottom + 20, 100, 5, math.clamp(s.revive, 0, 1), GOOD, 70, 1)
		end
		return
	elseif Game.menuOpen then
		return
	end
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
	local key = if touch then "" else Input.label("interact")
	if near then
		grab = if s.secondary then "SWAP" else "TAKE"
		-- Its card stands beside it, on the far side from you.
		local card = Tip.secondary(near.kind)
		card.note = if s.secondary == near.kind then "YOU ALREADY HAVE THIS ONE" elseif s.secondary then `REPLACES {Game.Secondaries[s.secondary].name}` else nil
		local w = 186
		local h = Tip.height(card, w)
		local x, y = View.screen(near.x, near.z)
		local px = View.screen(Game.pos.X, Game.pos.Z)
		local right = if px > x then x - w - 24 < 4 else x + w + 24 < Draw.width - 4
		local left = math.clamp(if right then math.max(x, px) + 24 else math.min(x, px) - w - 24, 4, Draw.width - w - 4)
		local top = math.floor(math.clamp(y - h / 2, 38, math.max(38, Draw.height - h - (if touch then 96 else 116))))
		Tip.draw(l, card, left, top, 70, w)
		if touch then
			return -- the button says it
		end
		prompt(l, key, if s.secondary then "SWAP" else "TAKE IT", left + w / 2, top + h + 3, 72, GOLD)
	elseif info.phase == "clear" and middle and (info.kind == "shop" or info.kind == "item" and not s.looted) then
		grab = if info.kind == "shop" then "SHOP" else "OPEN"
		local x, y = View.screen(0, 0)
		prompt(l, key, if info.kind == "shop" then "SHOP" else "OPEN THE CHEST", x, math.floor(y) - 58, 72, if info.kind == "shop" then GOOD else GOLD)
	end
	local helpless
	for plr in Game.downed do
		if plr ~= me and Game.cores[plr] then
			helpless = plr
		end
	end
	if helpless then
		prompt(l, "", `{string.upper(helpless.DisplayName)} IS DOWN. STAND NEXT TO THEM`, mid, bottom, 70, BAD)
	elseif Game.leaving then
		prompt(l, tostring(math.max(0, math.ceil(Game.leaving.at - now))), `{string.upper(Game.leaving.name)} {if Game.leaving.warp then "IS TELEPORTING" else "IS LEAVING"}`, mid, bottom, 70, GOLD)
	elseif Game.exitUntil then
		prompt(l, tostring(math.max(0, math.ceil(Game.exitUntil - now))), "NEXT FLOOR", mid, bottom, 70, TEXT)
	elseif info.exit then
		prompt(l, "", if info.floor == info.floors then "TAKE THE LADDER OUT" else "TAKE THE LADDER TO THE NEXT FLOOR", mid, bottom, 70, TEXT)
	end
end

function Hud.draw(l: any)
	local s, now = Game.state, Clock.now()
	step = math.clamp(now - steppedAt, 0, 0.1)
	steppedAt = now
	table.clear(spots)
	table.clear(Input.touchButtons)
	noticeChanges(s)
	cooling("ability", Game.left(s.ability))
	cooling("secondary", if s.secondary then Game.left(s.secondaryLeft) else 0)
	local touch = Input.mode == "touch"
	-- Phones: thumbs cover the lower corners, so everything moves to the top, below Roblox's own buttons.
	local top = if touch then Draw.top + 4 else math.max(34, Draw.top)
	if touch then
		drawPlayer(l, 6, top, top + 41, "touch")
		top += 70
	else
		drawPlayer(l, 6, Draw.height - 44, Draw.height - 71, "you")
	end
	local below, mapLeft = drawMap(l)
	if touch then
		drawTouch(l)
		drawPauseButton(l, mapLeft)
		if not Game.menuOpen then
			drawSmallGun(l, Draw.width - 6, below + 4)
		end
	else
		drawGun(l)
	end
	Input.spots = if Game.menuOpen then {} else table.clone(spots)
	top = drawParty(l, 6, top)
	drawCards(l, top)
	drawLessons(l)
	if not Game.menuOpen then
		drawMarkers(l)
		drawPointed(l)
	end
	drawWay(l)
	drawBoss(l)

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
	drawMessage(l)
	drawPrompts(l)

	if Game.menuOpen then
		return
	end
	if Input.mode == "keyboard" then
		l:sprite("cross", Input.pointer.X, Input.pointer.Y, 90, { scale = 0.5 + Settings.cross * 0.5 })
		if Settings.ammoBar ~= 0 then
			drawAimBar(l, Input.pointer.X, math.floor(Input.pointer.Y + 8 + Settings.cross * 3))
		end
	elseif Settings.ammoBar ~= 0 and not s.down and (Gun.progress() or now - Gun.lastShot < 1 or now < Gun.overheatUntil or Gun.fists() or s.stats.melee and s.rage > 0) then
		local x, y = View.screen(Game.pos.X, Game.pos.Z)
		drawAimBar(l, x, math.floor(y + 17))
	end
end

return Hud
