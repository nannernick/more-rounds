-- Arcade main menu, item and upgrade cards, shop, results, gun parts, pause and settings. Everything is drawn, nothing is a real button.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Sfx = require(script.Parent.Sfx)
local Settings = require(script.Parent.Settings)
local Clock = require(script.Parent.Clock)
local GunArt = require(script.Parent.GunArt)
local World = require(script.Parent.World)
local Tip = require(script.Parent.Tip)
local Hud = require(script.Parent.Hud)
local Book = require(script.Parent.Book)
local Lessons = require(script.Parent.Lessons)
local Options = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Options"))
local hex = Draw.hex

local Menu = { send = function(_name: string, ...: any) end, results = nil :: any, resultsAt = 0 }
local INK, TEXT, DIM, GOLD, BAD, GOOD = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0"), hex("#ffc93c"), hex("#ff3d55"), hex("#4fd06b")
local WHITE = Color3.new(1, 1, 1)
local chapter, nightmare = 1, false -- where the next coin takes you
local hovered = ""
local focus = "" -- the button a gamepad is on
local focusAt = { x = 0, y = 0 } -- where it was, in case that button goes away
local tapped: string? = nil -- the button a finger is on
local buttons: { any } = {}
local lastButtons: { any } = {}
local screen, screenAt = "", 0
local quietUntil = 0 -- no clicks before this: a screen came up under somebody's finger
local turned = 0 -- bumper press: previous or next character, for one frame
local wipeAt = -9 -- blocky wipe between two pages
local introAt, INTRO = -9, 1.55 -- chest opening: when it started and how long until the cards land
local sentId: number? = nil -- the choice we already answered

---------------------------------------------------------------- buttons

-- Registers a clickable area. Returns (hovering, clicked).
local function button(id: string, x: number, y: number, w: number, h: number): (boolean, boolean)
	table.insert(buttons, { id = id, x = x + w / 2, y = y + h / 2, w = w, h = h, slider = id:sub(1, 6) == "slider" or id == "coin" })
	local p = Input.pointer
	local over = p.X >= x and p.X <= x + w and p.Y >= y and p.Y <= y + h
	if Input.mode == "gamepad" then
		over = focus == id
	elseif Input.mode == "touch" then
		over = tapped == id
	end
	if over and hovered ~= id then
		hovered = id
		Sfx.play("hover")
	end
	local clicked = false
	-- Short lock so a held trigger doesn't choose something the instant a screen appears.
	if os.clock() - screenAt > 0.3 and os.clock() > quietUntil then
		clicked = if Input.mode == "gamepad" then over and Input.accept else over and Input.click ~= nil
	end
	if clicked then
		Sfx.play("ui")
	end
	return over, clicked
end

local function find(id: string): any
	for _, b in lastButtons do
		if b.id == id then
			return b
		end
	end
	return nil
end

-- Which button the d-pad or the finger is on this frame.
local function navigate()
	if Input.mode == "touch" then
		-- Fingers are wide: a tap just beside a button counts for the closest one.
		local best, bestD = nil, 10
		for _, b in lastButtons do
			local p = Input.pointer
			local d = math.max(math.abs(p.X - b.x) - b.w / 2, math.abs(p.Y - b.y) - b.h / 2, 0)
			if d < bestD then
				best, bestD = b.id, d
			end
		end
		tapped = best
	elseif Input.mode == "gamepad" and #lastButtons > 0 and screenAt < os.clock() then
		local from = find(focus)
		if not from then
			local bestD = math.huge
			for _, b in lastButtons do
				local d = (b.x - focusAt.x) ^ 2 + (b.y - focusAt.y) ^ 2
				if d < bestD then
					from, bestD = b, d
				end
			end
		end
		local nav = Input.nav
		if nav and not (from.slider and nav.X ~= 0) then
			local best, bestD = nil, math.huge
			for _, b in lastButtons do
				local dx, dy = b.x - from.x, b.y - from.y
				local ahead = dx * nav.X + dy * nav.Y
				if b.id ~= from.id and ahead > 2 then
					local aside = math.abs(dx * nav.Y + dy * nav.X)
					local d = ahead + 2.5 * aside + (if aside > ahead then 1000 else 0) -- more sideways than ahead: only if there is nothing else
					if d < bestD then
						best, bestD = b, d
					end
				end
			end
			from = best or from
		end
		focus, focusAt = from.id, from
	end
end

---------------------------------------------------------------- shared look

local LINE, SLATE = hex("#4a3f6b"), hex("#6d6486")
local PLUM, LIT = hex("#1d182a"), hex("#2c2440")

-- 0 to 1 after a screen opens, in a few visible steps so things click into place instead of gliding.
local function enter(delay: number, length: number?): number
	return math.floor(math.clamp((os.clock() - screenAt - delay) / (length or 0.14), 0, 1) * 5 + 0.5) / 5
end

-- "CLICK", "TAP" or "SELECT"
local function verb(): string
	return if Input.mode == "touch" then "TAP" elseif Input.mode == "gamepad" then "SELECT" else "CLICK"
end

-- Marquee bulbs that chase along a line.
local function bulbs(l: any, x1: number, x2: number, y: number, z: number, color: Color3)
	local n = math.floor((x2 - x1) / 10)
	for i = 0, n do
		local lit = (math.floor(os.clock() * 7) + i) % 4 == 0
		local x = math.floor(x1 + (x2 - x1) * i / math.max(1, n))
		l:rect(x - 1, y - 1, 5, 5, INK, z)
		l:rect(x, y, 3, 3, if lit then hex("#fff0b0") else color:Lerp(INK, 0.45), z + 1)
	end
end

-- Raised letters like the ones on the cabinet, between two rows of bulbs.
local function heading(l: any, text: string, y: number, z: number, color: Color3, size: number?)
	local s, cx = size or 2, Draw.width / 2
	y -= (1 - enter(0)) * 12
	l:text(text, cx, y + 2 * s, z, color:Lerp(hex("#5a1420"), 0.75), { align = "c", size = s })
	l:text(text, cx, y, z + 1, color, { align = "c", size = s })
	local half = Draw.textWidth(text, s) / 2 + 12
	if half < 200 then
		bulbs(l, cx - 228, cx - half - 4, y + 4 * s, z, color)
		bulbs(l, cx + half, cx + 224, y + 4 * s, z, color)
	end
end

-- A chunky button face: it sits on a dark lip and sinks onto it while you hold it down.
local function plate(l: any, x: number, y: number, w: number, h: number, z: number, edge: Color3, over: boolean, fill: Color3?): number
	local sink = if over and Input.down and Input.mode ~= "gamepad" then 2 else 0
	l:rect(x, y + 2, w, h - 2, INK, z)
	l:rect(x + 1, y + h - 3, w - 2, 2, edge:Lerp(INK, 0.6), z)
	l:panel(x, y + sink, w, h - 2, z + 1, if over then edge:Lerp(WHITE, 0.5) else edge, fill or (if over then edge:Lerp(INK, 0.62) else PLUM))
	return sink
end

-- `loud` fills the button with its color: the one thing to do next.
local function press(l: any, id: string, text: string, x: number, y: number, w: number, h: number, edge: Color3, z: number, loud: boolean?): boolean
	local over, click = button(id, x, y, w, h)
	local sink = plate(l, x, y, w, h, z, edge, over, if loud then edge:Lerp(INK, if over then 0.5 else 0.68) else nil)
	l:text(text, math.floor(x + w / 2), y + sink + math.floor((h - 2 - 7) / 2), z + 8, if over then WHITE else TEXT, { align = "c" })
	return click
end

-- A character can rename a slot (`slotNames = { mag = "HILT" }` in Cores), for weapons without a magazine.
local function slotName(core: string, slot: any): string
	local names = Game.Cores[core].slotNames
	return names and names[slot.id] or slot.name
end

local function weapon(core: string): string
	return if Game.Cores[core].melee then "SWORD" else "GUN"
end

-- The arcade hall behind the machine, also behind every page of the main menu.
local function hall(l: any)
	local w, h = Draw.width, Draw.height
	local cx, top, now = w / 2, h - 270, os.clock()
	l:rect(-20, -20, w + 40, h + 40, hex("#120d20"), 1)
	for i = 0, math.ceil(w / 32) do
		l:sprite("arcwall", i * 32 + 16, top + 180, 2)
		for j = 0, 1 do
			l:sprite("carpet", i * 32 + 16, top + 220 + j * 32, 2)
		end
	end
	for i, c in { "#ff4d8a", "#4a9bff", "#ffc93c", "#b78bff" } do -- neon strips
		local on = math.sin(now * 3 + i * 2) > -0.95
		local x = cx + (i - 2.5) * 150
		l:rect(x - 30, top + 18 + i % 2 * 12, 60, 2, hex(c), 3, if on then 0.9 else 0.25)
		l:rect(x - 34, top + 15 + i % 2 * 12, 68, 8, hex(c), 3, if on then 0.16 else 0.03)
	end
end

---------------------------------------------------------------- arcade menu

local inserted: string? = nil -- the coin on its way into the slot
local insertedAt = 0
local coinSent = false
local toTraining = false -- that coin goes to the training floor
local coinStep = 0 -- which part of the coin toss has made its sound
local selected = 1 -- which character's coin is in front
local wheel = 1 -- animated position of the carousel, follows `selected`
local switchedAt = -9

local function cycle(by: number)
	selected += by
	switchedAt = os.clock()
	Sfx.play("switch")
end

function Menu.selected(): string
	return Game.Cores.Order[(selected - 1) % #Game.Cores.Order + 1]
end

-- Tosses the coin in. training: to the training floor instead of the chosen chapter.
local function insertCoin(core: string, training: boolean)
	inserted, insertedAt, coinSent, coinStep, toTraining = core, os.clock(), false, 0, training
end

function Menu.resetArcade()
	inserted, coinSent = nil, false
end

-- A line of text over the main screen for a few seconds.
local noticeText, noticeAt, noticeTone = "", -9, BAD
function Menu.notice(text: string, tone: Color3?)
	noticeText, noticeAt, noticeTone = text, os.clock(), tone or BAD
end

local asked = false -- whether a newcomer has been offered the training
local again: any = nil -- { core, chapter, nightmare, at }: the results screen asked for another run right away

-- True from clicking a coin until the run is on screen.
function Menu.coinBusy(): boolean
	return inserted ~= nil
end

-- Coin toss, in seconds after pressing start.
local TOSS, LANDS, SINKS, DIVE = 0.16, 1.2, 1.36, 1.95

-- Jump the selector to a chapter you just opened up.
function Menu.chapterUnlocked(n: number)
	chapter, nightmare = n, false
end
local placed = false -- the selector starts on your newest chapter once saves have loaded

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Somebody you have not found yet is a coin so dark that you can only just make out a head on it. No name on the rim.
local denied = -9 -- when somebody last tried a coin like that
local SHAPE = hex("#0c0a12")
local function drawCoin(l: any, core: string, x: number, y: number, z: number, spin: number, scale: number, tall: number?)
	local high = tall or scale
	local c = math.cos(spin)
	local thin = math.max(0.1, math.abs(c))
	-- A stack of darker copies gives the coin an edge while it turns.
	local side = math.sin(spin) * 4 * scale
	if not Game.has(core) then
		for i = 1, 3 do
			l:sprite("coin_Fire", x + side * i / 3, y, z - i, { frame = 2, sx = thin * scale, sy = high, white = true, tint = hex("#121017") })
		end
		l:sprite("coin_Fire", x, y, z, { frame = 2, sx = thin * scale, sy = high, white = true, tint = hex("#3d3947") })
		l:sprite("coin_Fire", x, y, z + 1, { frame = 2, sx = thin * scale * 0.92, sy = high * 0.92, white = true, tint = hex("#2a2732") })
		l:sprite("face_" .. core, x, y + 1.5 * high, z + 1, { sx = thin * scale * 1.7 * (if c < 0 then -1 else 1), sy = high * 1.7, white = true, tint = hex("#17141d") })
		return
	end
	local edge = Game.color(core):Lerp(INK, 0.55)
	for i = 1, 3 do
		l:sprite("coin_" .. core, x + side * i / 3, y, z - i, { frame = 2, sx = thin * scale, sy = high, white = true, tint = edge })
	end
	l:sprite("coin_" .. core, x, y, z, { frame = if c >= 0 then 1 else 2, sx = thin * scale, sy = high })
end

local function arcade(l: any)
	local now = os.clock()
	local w, h = Draw.width, Draw.height
	local cx = w / 2
	local top = h - 270 -- the cabinet stands on the bottom edge
	local cy = top + 135

	-- After the coin lands the camera dives into the screen.
	local since = if inserted then now - insertedAt else 0
	local dive = if inserted then ease((since - DIVE) / 0.75) else 0
	l.zoom, l.zoomX, l.zoomY = 1 + dive * 5, cx, top + 117

	hall(l)
	l:sprite("disc", cx, top + 264, 4, { sx = 5, sy = 0.5, tint = Color3.new(0, 0, 0), alpha = 0.5 })

	-- the machine
	local jolt = if inserted and since > SINKS + 0.26 and since < SINKS + 0.45 then math.random(-2, 2) elseif inserted and since > LANDS and since < LANDS + 0.08 then math.random(-1, 1) else 0
	l:sprite("cabinet", cx + jolt, cy, 10)
	l:sprite("logo", cx + jolt, top + 40 + math.floor(math.sin(now * 2) * 1.5 + 0.5), 14)
	for i = 0, 7 do -- chasing marquee bulbs on the side rails
		local lit = (math.floor(now * 8) + i) % 4 == 0
		if lit then
			for _, side in { -1, 1 } do
				l:rect(cx + side * 98.5 - 4 + jolt, top + 14 + i * 20, 8, 8, WHITE, 15, 0.85)
			end
		end
	end

	-- the screen
	local sx, sy, sw, sh = cx - 78 + jolt, top + 86, 156, 62
	local pickId = inserted or Menu.selected()
	local waiting = coinSent and Game.phase.phase == "lobby" and since > 3.2
	if inserted and since > SINKS + 0.3 then
		local flash = since < SINKS + 0.4
		l:rect(sx, sy, sw, sh, if flash and Settings.flash == 1 then WHITE else hex("#0a1f18"), 16)
		if not flash then
			l:text(if waiting then "WAITING FOR PLAYERS" else "CREDIT 1", cx, sy + 18, 20, GOOD, { align = "c" })
			if math.floor(now * 8) % 2 == 0 then
				l:text("GET READY!", cx, sy + 34, 20, GOLD, { align = "c", size = 2 })
			end
		end
	else
		local met = Game.has(pickId)
		local c, color = Game.Cores[pickId], if met then Game.color(pickId) else SLATE
		l:rect(sx, sy, 38, sh, color:Lerp(INK, 0.72), 16)
		l:sprite(pickId .. (if met then "_run" else "_idle"), sx + 19, sy + 34, 20, { frame = if met then math.floor(now * 13) % 8 + 1 else math.floor(now * 6) % 6 + 1, skin = Game.skin(pickId), white = not met or nil, tint = if met then nil else SHAPE })
		local y = sy + 3
		local function lines(text: string, tint: Color3)
			for _, line in Draw.wrap(text, 114) do
				l:text(line, sx + 42, y, 20, tint)
				y += 9
			end
		end
		if met then
			lines(c.name, color)
			lines(c.tagline, DIM)
			y += 2
			lines(c.gun, TEXT)
			lines(c.gunDesc, DIM)
		else
			lines("???", TEXT)
			lines(if now % 1.2 < 0.8 then "NO SIGNAL" else "", DIM)
		end
		-- static burst when you switch characters
		local fizz = 1 - (now - switchedAt) / 0.18
		if fizz > 0 then
			for k = 1, 14 do
				l:rect(sx + math.random(0, 120), sy + math.random(0, 58), math.random(10, 36), 2, if k % 3 == 0 then color else TEXT, 23, 0.7 * fizz)
			end
		end
	end
	for i = 0, 15 do -- scanlines
		l:rect(sx, sy + i * 4, sw, 1, Color3.new(0, 0, 0), 24, 0.22)
	end
	l:rect(sx, sy + (now * 30) % (sh - 6), sw, 6, WHITE, 24, 0.04)

	-- coin slot glow
	local slotX, slotY = cx + jolt, top + 221
	l:rect(slotX - 16, slotY - 14, 32, 28, hex("#ff8a96"), 12, 0.15 + 0.15 * math.sin(now * 5))

	-- chapter, nightmare and tickets, top left
	if not inserted then
		local data = Game.progress
		local best = if data then data.best else 0
		if data and not placed then
			placed, chapter = true, best + 1
		end
		if again and Game.phase.phase == "lobby" and not (Game.state and Game.state.core) then
			-- Straight back in: same character, the chapter the results screen offered.
			if now - again.at < 4 and again.chapter <= best + 1 then
				selected = table.find(Game.Cores.Order, again.core) or selected
				wheel, switchedAt, chapter, nightmare = selected, now, again.chapter, again.nightmare
				insertCoin(again.core, false)
			end
			again = nil
		end
		local newcomer = best == 0 and (not data or Game.Progress.tickets(data) == 0)
		local zone = Game.zone(chapter)
		local tone = if nightmare then BAD else hex(zone.color)
		l.y = Draw.top -- clear of Roblox's own buttons
		l:panel(8, 8, 122, 34, 60, tone, tone:Lerp(INK, 0.86))
		l:text(`CHAPTER {chapter}`, 69, 14, 66, TEXT, { align = "c" })
		local teaser = false
		for _, dir in { -1, 1 } do
			local can = chapter + dir >= 1 and chapter + dir <= best + 1
			local ax = if dir < 0 then 17 else 121
			local over, click = button(if dir < 0 then "chapterDown" else "chapterUp", ax - 9, 8 + Draw.top, 18, 34)
			if dir > 0 and not can then
				l:sprite("lock", ax - 1, 25, 67, { alpha = if over then 1 else 0.6 })
				teaser = over
			else
				l:sprite("arrow", ax, 25, 67, { rot = if dir < 0 then 90 else -90, scale = if over and can then 2 else 1.5, tint = if can then (if over then WHITE else tone) else hex("#3a3448") })
			end
			if click then
				if can then
					chapter += dir
					nightmare = nightmare and chapter <= best
					Sfx.play("switch")
				else
					Sfx.play("deny")
					if dir > 0 then
						Menu.notice(`BEAT CHAPTER {chapter} TO UNLOCK THE NEXT ONE`, GOLD)
					end
				end
			end
		end
		l:text(if teaser then "BEAT THIS FIRST" else zone.short, 69, 27, 66, tone, { align = "c" })
		local open = chapter <= best
		if not newcomer then -- one thing less to wonder about on the first visit
			local over, click = button("nightmare", 8, 45 + Draw.top, 122, 28)
			local red = hex("#ff8a96")
			l:panel(8, 45, 122, 28, 60, if nightmare then BAD elseif over and open then WHITE else LINE, if nightmare then hex("#4a0a18") else PLUM)
			if not open then
				l:sprite("lock", 36, 53, 66, { alpha = 0.8 })
			end
			l:text(if nightmare then "NIGHTMARE: ON" elseif open then "NIGHTMARE: OFF" else "NIGHTMARE", if open then 69 else 73, 50, 66, if nightmare then red elseif open then TEXT else SLATE, { align = "c" })
			l:text(if open then "HARDER, PAYS DOUBLE" else `BEAT CHAPTER {chapter} FIRST`, 69, 61, 66, if nightmare then red elseif over then TEXT else DIM, { align = "c" })
			if click then
				if open then
					nightmare = not nightmare
					Sfx.play(if nightmare then "nightmare" else "switch")
				else
					Sfx.play("deny")
				end
			end
			l:sprite("ticket", 19, 84, 66)
			l:text(`{Game.Progress.tickets(data)}`, 33, 80, 66, hex("#ff8ad0"))
		end
		l.y = 0
		if press(l, "settings", "SETTINGS", w - 78, 8, 70, 20, SLATE, 60) then
			Menu.open("settings")
		elseif press(l, "controls", "CONTROLS", w - 78, 31, 70, 20, SLATE, 60) then
			Menu.open("controls")
		elseif press(l, "book", "COLLECTION", w - 78, 77, 70, 20, if next(Game.unread) then GOLD else SLATE, 60) then
			Menu.open("book")
		elseif press(l, "training", "TRAINING", w - 78, 54, 70, 20, if newcomer and now % 1 < 0.5 then GOLD else SLATE, 60) then
			asked = true
			insertCoin(if Game.has(Menu.selected()) then Menu.selected() else Game.Cores.Order[1], true)
		end
	end

	-- the chosen character and their gun, on either side of the machine
	local id = inserted or Menu.selected()
	local met = Game.has(id)
	local color = if met then Game.color(id) else SLATE
	local side = math.min(172, w / 2 - 62)
	local slide = (1 - math.clamp((now - switchedAt) / 0.22, 0, 1)) ^ 2
	local away = if inserted then ease(since / 0.5) * 160 else 0
	if not met then
		-- A shape in the dark, and a gun rack with nothing on it.
		local x, floorY = cx - side - slide * 60, top + 236
		local size = if id == "Fire" or id == "Storm" then 78 else 84
		if Settings.fancy == 1 then
			l:sprite("glow", x, floorY - 46, 26, { sx = 2.4, sy = 2.8, tint = hex("#6a6480"), alpha = 0.3 + 0.08 * math.sin(now * 2) })
		end
		l:sprite("disc", x, floorY + 3, 26, { sx = 1.5, sy = 0.3, tint = Color3.new(0, 0, 0), alpha = 0.55 })
		l:sprite(id .. "_idle", x, floorY - size / 2 + 6, 28, { frame = math.floor(now * 4) % 6 + 1, scale = 2.4, alpha = 1 - slide, white = true, tint = SHAPE })
		l:rect(x - 32, floorY + 3, 64, 16, INK, 30, 0.78 * (1 - slide))
		l:text("???", x, floorY + 7, 31, DIM, { align = "c", alpha = 1 - slide })
		local shake = math.max(0, 1 - (now - denied) / 0.35) -- somebody tried the coin
		local gx, gy = cx + side + slide * 60 + math.floor(math.sin(now * 70) * 4 * shake + 0.5), top + 120
		local text = Draw.wrap(Game.Cores[id].unlock.clue, 112)
		l:rect(gx - 62, gy, 124, 34 + #text * 10, INK, 30, 0.72 * (1 - slide))
		l:rect(gx - 62, gy, 124, 1, GOLD, 31, 1 - slide)
		l:sprite("lock", gx, gy + 1, 33, { scale = 1.6, alpha = 1 - slide })
		l:text(Game.Cores[id].unlock.how, gx, gy + 14, 31, GOLD, { align = "c", alpha = 1 - slide })
		for i, line in text do
			l:text(line, gx, gy + 18 + i * 10, 31, TEXT, { align = "c", alpha = 1 - slide })
		end
	else
		local x, floorY = cx - side - slide * 60 - away, top + 236
		if Settings.fancy == 1 then
			l:sprite("glow", x, floorY - 50, 26, { sx = 2.6, sy = 3, tint = color, alpha = 0.4 })
			for i = 1, 9 do
				local k = (now * (0.3 + i % 3 * 0.12) + i * 0.31) % 1
				l:rect(x + math.sin(i * 2.4 + now) * 42, floorY - k * 120, 2, 2, color:Lerp(WHITE, 0.3), 27, math.sin(k * math.pi) * 0.8)
			end
		end
		l:sprite("disc", x, floorY + 3, 26, { sx = 1.5, sy = 0.3, tint = Color3.new(0, 0, 0), alpha = 0.55 })
		-- Click the character for skins.
		local dressed = false
		if not inserted then
			local over, click = button("body", x - 44, floorY - 92, 88, 96)
			dressed = over
			local crates = if Game.progress then Game.Progress.crates(Game.progress) else 0
			local label = if crates > 0 then `{crates} CRATE{if crates == 1 then "" else "S"}!` elseif Input.mode == "touch" then "TAP FOR SKINS" elseif Input.mode == "gamepad" then "SELECT FOR SKINS" else "CLICK FOR SKINS"
			local tone = if crates > 0 then GOLD else color
			local lw = Draw.textWidth(label) + 14
			l:panel(x - lw / 2, floorY - 112 - (if over then 1 else 0), lw, 16, 33, if over then WHITE else tone, if over then tone:Lerp(INK, 0.35) else tone:Lerp(INK, 0.7))
			l:text(label, x, floorY - 108 - (if over then 1 else 0), 38, if over then WHITE else tone:Lerp(WHITE, 0.4 + 0.4 * math.sin(now * 4) ^ 2), { align = "c" })
			if click then
				Menu.openSkins(id)
			end
		end
		-- They show off when you pick them, then fidget now and then.
		local age = now - math.max(switchedAt, 0)
		local anim, frame = "idle", math.floor(now * 6) % 6 + 1
		if age < 1.6 then
			anim, frame = "taunt", math.floor(age * 10) % 8 + 1
		elseif age % 7 > 5.6 then
			anim, frame = "quirk", math.floor(age % 7 * 8) % 8 + 1
		end
		local size = if id == "Fire" or id == "Storm" then 78 else 84
		World.body(l, id, anim, frame, Game.loadout(id).core, x, floorY - size / 2 + 6, 28, { scale = if dressed then 2.5 else 2.4, alpha = 1 - slide, flash = slide * 0.8, skin = Game.skin(id) })
		local gx, gy = cx + side + slide * 60 + away, math.floor(top + 162 + math.sin(now * 2) * 3)
		if Settings.fancy == 1 then
			l:sprite("glow", gx, gy, 26, { sx = 2.4, sy = 1.7, tint = color, alpha = 0.4 })
		end
		-- The gun is a button: corner brackets, a label and a lift on hover say so.
		local over, click = false, false
		if not inserted then
			over, click = button("gun", gx - 60, top + 118, 120, 72)
			local fresh = next(Game.fresh) ~= nil
			local beat = 0.5 + 0.5 * math.sin(now * 4)
			local edge = if over then WHITE else color:Lerp(WHITE, 0.45 * beat)
			local grow = if over then 3 else math.floor(beat * 2 + 0.5)
			l:rect(gx - 58, top + 134, 116, 54, if over then color:Lerp(INK, 0.6) else INK, 25, if over then 0.6 else 0.4)
			for _, dx in { -1, 1 } do
				for _, dy in { -1, 1 } do
					local bx, by = gx + dx * (58 + grow), top + 161 + dy * (27 + grow)
					l:rect(if dx < 0 then bx else bx - 12, if dy < 0 then by else by - 2, 12, 2, edge, 32)
					l:rect(if dx < 0 then bx else bx - 2, if dy < 0 then by else by - 12, 2, 12, edge, 32)
				end
			end
			local label = if fresh then "NEW PART! " else ""
			label ..= if Input.mode == "touch" then "TAP TO EDIT" elseif Input.mode == "gamepad" then "SELECT TO EDIT" else "CLICK TO EDIT"
			local lw = Draw.textWidth(label) + 14
			local tone = if fresh then GOLD else color
			l:panel(gx - lw / 2, top + 114 - (if over then 1 else 0), lw, 16, 33, if over then WHITE else tone, if over then tone:Lerp(INK, 0.35) else tone:Lerp(INK, 0.7))
			l:text(label, gx, top + 118 - (if over then 1 else 0), 38, if over then WHITE elseif fresh then GOLD:Lerp(WHITE, beat) else tone:Lerp(WHITE, 0.4 + 0.4 * beat), { align = "c" })
		end
		GunArt.draw(l, id, Game.loadout(id), gx, gy, 26, { rot = math.sin(now * (if over then 5 else 1.3)) * 4, alpha = 1 - slide, scale = if over then 1.1 else 1 })
		if click then
			Menu.openParts(id)
		end
		local ability = Game.Cores[id].ability
		local text = Draw.wrap(ability.desc, 112)
		l:rect(gx - 60, gy + 27, 120, 34 + #text * 9, INK, 30, 0.72 * (1 - slide))
		l:rect(gx - 60, gy + 27, 120, 1, color, 31, 1 - slide)
		l:text(Game.Cores[id].gun, gx, gy + 32, 31, color, { align = "c", alpha = 1 - slide })
		local key = Input.label("ability")
		l:text(if key ~= "" then `{ability.name} [{key}]` else ability.name, gx, gy + 48, 31, TEXT, { align = "c", alpha = 1 - slide })
		for i, line in text do
			l:text(line, gx, gy + 49 + i * 9, 31, DIM, { align = "c", alpha = 1 - slide })
		end
		local level, into, need = 0, 0, 1
		if Game.progress then
			level, into, need = Game.Progress.level(Game.progress.xp[id])
		end
		local next_ = Game.Progress.nextSlot(level)
		local goal = if next_ then `LV {next_.level}: {slotName(id, next_)} SLOT` else "ALL SLOTS OPEN"
		local wide = math.max(64, Draw.textWidth(goal) + 10)
		l:rect(x - wide / 2, floorY + 3, wide, 28, INK, 30, 0.78 * (1 - slide))
		l:text(`LEVEL {level}`, x, floorY + 6, 31, if level > 0 then GOLD else DIM, { align = "c", alpha = 1 - slide })
		l:rect(x - wide / 2 + 5, floorY + 16, wide - 10, 3, hex("#3a3448"), 31, 1 - slide)
		l:rect(x - wide / 2 + 5, floorY + 16, math.max(1, (wide - 10) * (if level >= Game.Progress.MaxLevel then 1 else into / need)), 3, hex("#7fdcff"), 32, 1 - slide)
		l:text(goal, x, floorY + 22, 31, if next_ then TEXT else DIM, { align = "c", alpha = 1 - slide })
	end

	-- the coin carousel, spinning in front of the coin door
	local count = #Game.Cores.Order
	wheel += (selected - wheel) * 0.16
	local coinY = top + 206
	if inserted then
		local t = since
		if t < SINKS + 0.26 then
			-- Flick, tumble high toward the camera, come down edge-on, clink, then slide into the slot.
			local u = math.clamp((t - TOSS) / (LANDS - TOSS), 0, 1)
			local function at(v: number): (number, number)
				return cx + (slotX - cx) * v, coinY + (slotY - coinY) * v - 4 * v * (1 - v) * 142
			end
			local px, py = at(u)
			local spin = u * math.pi * 8.5
			local wide, tall = 1.3 - 0.75 * u + 0.75 * math.sin(u * math.pi), 1.3 - 0.75 * u + 0.75 * math.sin(u * math.pi)
			if t < TOSS then -- a thumb pressing down before the flick
				local press = math.sin(t / TOSS * math.pi)
				py += press * 7
				wide, tall = wide * (1 + press * 0.12), tall * (1 - press * 0.18)
			elseif t > LANDS and t < SINKS then -- one small hop on the edge of the slot
				py -= math.sin((t - LANDS) / (SINKS - LANDS) * math.pi) * 9
			elseif t >= SINKS then
				local k = (t - SINKS) / 0.26
				tall *= 1 - k
				py += 3 * k
			end
			if u > 0 and u < 1 then
				for i = 1, 9 do -- trail
					local tx, ty = at(math.max(0, u - i * 0.022))
					l:sprite("spark", tx + math.sin(i * 2.1 + t * 30) * 3, ty, 45, { rot = i * 40, tint = if i % 2 == 0 then color else hex("#fff0b0"), scale = 2 - i * 0.18, alpha = 0.85 - i * 0.085 })
				end
				local flash = math.abs(math.cos(spin)) -- glints when a face turns to you
				if flash > 0.93 then
					l:sprite("spark", px - 12 * wide, py - 12 * tall, 58, { scale = 2.2 })
					l:sprite("spark", px - 12 * wide, py - 12 * tall, 58, { scale = 1.5, rot = 90 })
				end
			end
			if Settings.fancy == 1 then
				l:sprite("glow", px, py, 40, { tint = color, alpha = 0.75, scale = 1 + tall })
			end
			drawCoin(l, inserted, px, py, 50, spin, math.max(0.05, wide), math.max(0.03, tall))
			if t > LANDS and t < LANDS + 0.2 then -- clink
				local k = (t - LANDS) / 0.2
				for i = 1, 8 do
					local a = i * 45 + 20
					l:sprite("spark", slotX + math.cos(math.rad(a)) * (8 + 26 * k), slotY + math.sin(math.rad(a)) * (8 + 26 * k), 59, { rot = a, tint = hex("#fff0b0"), scale = 1.6 * (1 - k) })
				end
			end
		elseif t < SINKS + 0.7 then -- light bursts out of the slot
			local k = (t - SINKS - 0.26) / 0.44
			for i = 1, 12 do
				local a = i * 30 + k * 20
				l:sprite("ray", slotX + math.cos(math.rad(a - 90)) * 80 * k, slotY + math.sin(math.rad(a - 90)) * 80 * k, 48, { rot = a, sy = 0.7 * k + 0.1, sx = 0.5, tint = if i % 2 == 0 then color else WHITE, alpha = 1 - k })
			end
			l:sprite("ring", slotX, slotY, 49, { scale = 0.3 + k * 4, tint = color, alpha = 1 - k })
		end
		-- each sound plays once
		local step = if t >= SINKS then 3 elseif t >= LANDS then 2 elseif t >= TOSS then 1 else 0
		if step > coinStep then
			coinStep = step
			Sfx.play(({ "flip", "clink", "insert" })[step])
		end
		if not coinSent and t >= SINKS + 0.26 then
			coinSent = true
			Sfx.play("start")
			if toTraining then
				Menu.send("train", inserted)
			else
				Menu.send("core", inserted, chapter, nightmare)
			end
		end
	else
		local over, click = button("coin", cx - 50, coinY - 50, 100, 100)
		local pulse = 1 + 0.02 * math.sin(now * 4) + (if over then 0.07 else 0)
		if Settings.fancy == 1 then
			l:sprite("glow", cx, coinY, 32, { tint = color, alpha = if over then 0.95 else 0.65, scale = 2.4 + 0.1 * math.sin(now * 3) })
			for i = 1, 8 do
				local a = i * 45 + now * 22
				l:sprite("ray", cx + math.cos(math.rad(a - 90)) * 58, coinY + math.sin(math.rad(a - 90)) * 58, 31, { rot = a, sy = 0.42, sx = 0.6, tint = color, alpha = if over then 0.75 else 0.4 })
			end
		end
		for i = 1, count do
			-- shortest way around the ring, so the list wraps
			local d = (i - wheel + count / 2) % count - count / 2
			if math.abs(d) < 1.6 then
				local near = math.cos(d * 0.95)
				local x = cx + math.sin(d * 0.95) * 80
				local front = math.abs(d) < 0.5
				local core = Game.Cores.Order[i]
				local spin = if front then now * 2.4 else math.sin(now * 1.2 + i) * 0.4
				local scale = (0.3 + 1 * math.max(0, near) ^ 2) * (if front then pulse else 1)
				drawCoin(l, core, x, coinY + (1 - near) * 10, 34 + math.floor(near * 8) * 2, spin, scale)
			end
		end
		local ax = 101 + math.abs(math.sin(now * 3)) * 3
		for i, dir in { -1, 1 } do
			local aOver, aClick = button(if dir < 0 then "prev" else "next", cx + dir * 103 - 13, coinY - 16, 26, 32)
			l:sprite("arrow", cx + dir * ax + dir, coinY + 1, 56, { rot = if dir < 0 then 90 else -90, scale = if aOver then 3.6 else 3, tint = Color3.new(0, 0, 0), alpha = 0.6 })
			l:sprite("arrow", cx + dir * ax, coinY, 57, { rot = if dir < 0 then 90 else -90, scale = if aOver then 3.6 else 3, tint = if aOver then WHITE else color })
			if aClick then
				cycle(dir)
			end
		end
		-- what to do, in case the giant spinning coin was not enough
		local how = if not met then "NOT YOURS YET" elseif Input.mode == "gamepad" then "PRESS A TO PLAY" else `{verb()} THE COIN TO PLAY`
		local first = Game.progress and Game.progress.best == 0
		l:rect(cx - 74, h - 17, 148, 15, INK, 58)
		l:rect(cx - 73, h - 16, 146, 13, if over then hex("#5a4410") else hex("#2a200c"), 59)
		bulbs(l, cx - 71, cx - 71, h - 11, 60, GOLD)
		bulbs(l, cx + 68, cx + 68, h - 11, 60, GOLD)
		l:text(if first or over or not met or math.floor(now / 1.4) % 2 == 1 then how else "INSERT COIN", cx, h - 13, 62, if over or math.floor(now * 3) % 2 == 0 then hex("#fff0b0") else GOLD, { align = "c" })
		-- arrow keys, A and D, d-pad or bumpers cycle; Enter, Space or A starts
		if turned ~= 0 then
			cycle(turned)
		elseif Input.nav and Input.nav.X ~= 0 and (Input.mode ~= "gamepad" or focus == "coin") then
			cycle(Input.nav.X)
		elseif click or (Input.mode == "keyboard" and Input.accept and os.clock() - screenAt > 0.3) then
			if not met then
				denied = now
				Sfx.play("deny")
			elseif Game.progress and Game.Progress.isNew(Game.progress) and not asked then
				Menu.open("first")
			else
				insertCoin(Menu.selected(), false)
			end
		end
	end
	if dive > 0.7 then
		l:rect(-20, -20, w + 40, h + 40, INK, 95, (dive - 0.7) / 0.3)
	end
end

---------------------------------------------------------------- cards

local function title(l: any, text: string, sub: string, color: Color3)
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.84)
	heading(l, text, 14, 128, color)
	l:text(sub, Draw.width / 2, 42, 130, DIM, { align = "c", alpha = enter(0.05) })
end

local function card(l: any, id: string, x: number, y: number, w: number, h: number, edge: Color3, delay: number): (boolean, boolean, number, number, boolean)
	local over, click = button(id, x, y, w, h)
	local t = math.clamp((os.clock() - screenAt - delay) / 0.16, 0, 1)
	-- Cards out of a chest fly up from it; everything else slides in.
	if os.clock() - introAt < INTRO + 0.6 then
		x += (Draw.width / 2 - w / 2 - x) * (1 - t)
		y += (1 - t) * 70
	else
		y += (1 - t) * 40
	end
	y -= if over then 3 else 0
	l:panel(x, y, w, h, 110, if over then edge:Lerp(WHITE, 0.5) else edge, if over and t >= 1 then LIT else PLUM)
	if t < 1 then -- on its way: the back of the card
		l:panel(x + 4, y + 4, w - 8, h - 8, 122, edge:Lerp(INK, 0.4), edge:Lerp(INK, 0.75))
	end
	return over, click, y, x, t >= 1
end

-- Small key cap in a card's corner: the number keys pick cards too.
local function keycap(l: any, i: number, x: number, y: number)
	if Input.mode == "keyboard" then
		l:rect(x, y, 11, 12, INK, 123)
		l:rect(x + 1, y + 1, 9, 10, SLATE, 124)
		l:rect(x + 1, y + 1, 9, 8, hex("#352d4a"), 125)
		l:text(`{i}`, x + 6, y + 1, 126, TEXT, { align = "c" })
	end
end

-- Three level pips. `coming` blinks: the one you are about to get.
local function pips(l: any, x: number, y: number, z: number, level: number, coming: number?)
	for k = 1, Game.Items.MaxLevel do
		local px = x - 14 + (k - 1) * 10
		l:rect(px - 1, y - 1, 10, 5, INK, z)
		l:rect(px, y, 8, 3, if k <= level then GOLD elseif k == coming and os.clock() % 0.6 < 0.35 then GOOD else hex("#3a3448"), z + 1)
	end
end

-- "+90% DAMAGE" becomes "+60% > +90% DAMAGE" for something you already hold.
local function compare(old: { string }?, new: { string }): { string }
	local out = {}
	for i, line in new do
		local was, will = old and old[i] and old[i]:match("^%S+"), line:match("^%S+")
		if was and will and was ~= will and was:find("%d") and will:find("%d") then
			line = if line:sub(1, 1) == "!" then `!{was:sub(2)} > {line:sub(2)}` else `{was} > {line}`
		end
		table.insert(out, line)
	end
	return out
end

-- The five item slots, so a choice can be weighed against what you carry. `mark` is lit up.
local function bag(l: any, x: number, y: number, mark: string?)
	local s = Game.state
	for i = 1, Game.Items.Slots do
		local it, bx = s.items[i], x + (i - 1) * 27
		if it then
			local on = it.id == mark
			l:panel(bx, y, 25, 25, 110, if on and os.clock() % 0.5 < 0.3 then WHITE else Game.itemColor(it.id), if on then hex("#5a4410") else PLUM)
			l:sprite("icon_" .. it.id, bx + 12.5, y + 11, 118)
			for k = 1, it.level do
				l:rect(bx + 4 + (k - 1) * 6, y + 20, 5, 2, GOLD, 119)
			end
		else
			l:panel(bx, y, 25, 25, 110, hex("#3a3448"), hex("#14101e"))
		end
	end
end

-- The chest rises, strains, then bursts open with beams of light. `t` is seconds since it started.
local function chestIntro(l: any, t: number, color: Color3)
	local cx, cy = Draw.width / 2, Draw.height / 2 + 26
	local rise = 1 - (1 - math.clamp(t / 0.38, 0, 1)) ^ 3
	local strain = math.clamp((t - 0.42) / 0.58, 0, 1)
	local burst = t - 1.02
	local x, y = cx, cy + (1 - rise) * 190
	-- After the burst the chest drops away and lets the cards take over.
	local fade = math.clamp(1 - (burst - 0.55) / 0.35, 0, 1)
	if burst > 0.5 then
		y += (burst - 0.5) ^ 2 * 500
	end
	if burst < 0 then
		local s = strain * strain * 4
		x += (math.random() - 0.5) * 2 * s
		y += (math.random() - 0.5) * s - math.abs(math.sin(t * 24)) * strain * 3
	end
	-- light: thin leaks while straining, then a full fan
	local beams = if burst < 0 then math.floor(strain * 5) else 12
	for i = 1, beams do
		local spread = if burst < 0 then (i - 3) * 26 else (i - 6.5) * 26 + math.sin(t * 1.4 + i) * 9
		local long = if burst < 0 then 0.25 + strain * 0.3 + math.random() * 0.1 else math.min(1.5, 0.5 + burst * 6)
		local a = math.rad(spread - 90)
		local len = 200 * long
		local ox, oy = x, y - 4
		l:sprite("ray", ox + math.cos(a) * len / 2, oy + math.sin(a) * len / 2, 112, {
			rot = spread, sx = (if i % 2 == 0 then 1 else 0.55) * (if burst < 0 then 0.4 else 1), sy = long,
			tint = if i % 3 == 0 then WHITE else color, alpha = (if burst < 0 then 0.45 * strain else 0.5) * fade,
		})
	end
	if burst > 0 then
		l:sprite("disc", x, y - 6, 113, { sx = 2.4, sy = 1.5, tint = color, alpha = 0.35 * fade })
		if burst < 0.5 then -- shockwave
			l:sprite("ring", x, y, 118, { scale = 0.5 + burst * 14, tint = WHITE, alpha = 1 - burst * 2 })
		end
	end
	local squash = if burst > 0 and burst < 0.25 then math.sin(burst / 0.25 * math.pi) * 0.18 else (if burst < 0 then math.sin(t * 48) * 0.03 * strain else 0)
	local frame = if burst >= 0 then 3 elseif strain > 0.35 and math.floor(t * 18) % 2 == 0 then 2 else 1
	l:sprite("bigchest", x, y - squash * 30, 115, { frame = frame, sx = 1 - squash * 0.7, sy = 1 + squash, alpha = if fade > 0 then 1 else 0 })
	-- sparks and coins thrown out on the burst
	if burst > 0 then
		for i = 1, 34 do
			local r1, r2, r3 = math.sin(i * 12.99) * 43758 % 1, math.sin(i * 78.23) * 24634 % 1, math.sin(i * 39.43) * 53758 % 1
			local a = -math.pi / 2 + (r1 - 0.5) * 2.7
			local v = 130 + r2 * 220
			local px, py = x + math.cos(a) * v * burst, cy - 6 + math.sin(a) * v * burst + 330 * burst * burst
			if py < Draw.height + 6 then
				if i % 4 == 0 then
					l:sprite("scrap", px, py, 121, { rot = burst * 900 * (r3 + 0.3), tint = hex("#ffe27a") })
				else
					local size = 2 + math.floor(r3 * 3)
					l:rect(px, py, size, size, if i % 3 == 0 then WHITE elseif i % 3 == 1 then color else GOLD, 121, math.clamp(1.6 - burst * 1.4, 0, 1))
				end
			end
		end
	end
	-- blinding flash
	if burst > -0.03 and burst < 0.22 then
		l:rect(0, 0, Draw.width, Draw.height, hex("#fffbe0"), 140, (if Settings.flash == 1 then 0.8 else 0.12) * math.clamp(1 - burst / 0.22, 0, 1))
	end
end

local replacing: number? = nil -- option index waiting for "which item do you throw away?"

local lastTick, burstPlayed = 0, false
local seenChest: number? = nil
local partIcon = Tip.icon
-- Same as Tip.stats. Without a layer it only measures.
local function statLines(l: any, stats: { string }, x: number, y: number, width: number, z: number, align: string): number
	if l then
		return Tip.stats(l, stats, x, y, width, z, align)
	end
	for _, stat in stats do
		y += #Draw.wrap(stat:gsub("^!", ""), width) * 9
	end
	return y
end

local function choice(l: any)
	local s = Game.state
	local c = s.choice
	local items = Game.Items
	local cx = Draw.width / 2
	local now = os.clock()
	if sentId == c.id then
		l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.72) -- answered, waiting for the server
		return
	end
	local intro = now - introAt
	if c.chest and intro < INTRO + 0.6 and not replacing then
		if intro < INTRO - 0.2 and (Input.click or Input.accept) and intro > 0.15 then
			introAt = now - INTRO -- click to skip
			screenAt = now
			intro = INTRO
		end
		if intro < INTRO then
			l:rect(0, 0, Draw.width, Draw.height, INK, 100, math.min(0.72, intro * 3))
			if intro < 1.02 and intro > 0.42 and now - lastTick > 0.1 then
				lastTick = now
				Sfx.play("rattle")
			elseif intro >= 1.02 and not burstPlayed then
				burstPlayed = true
				Sfx.play("burst")
			end
		end
		chestIntro(l, intro, GOLD)
		if intro < INTRO then
			screenAt = now
			return
		end
	end
	if replacing then
		local id = c.options[replacing]
		title(l, "BAG FULL", `{items[id].name} NEEDS A SLOT. WHAT DO YOU THROW AWAY?`, GOLD)
		local tall = 0
		for _, it in s.items do
			tall = math.max(tall, #Draw.wrap(items[it.id].name, 82) * 10 + statLines(nil, items[it.id].stats[it.level], 0, 0, 78, 0, "c"))
		end
		local h = tall + 90
		for i, it in s.items do
			local x = cx - #s.items * 46 + (i - 1) * 92 + 2
			local over, click, y, _, landed = card(l, "slot" .. i, x, 58 + (164 - h) // 2, 88, h, hex("#ff5a6e"), i * 0.03)
			if not landed then
				continue
			end
			local tone = Game.itemColor(it.id)
			l:rect(x + 2, y + 2, 84, 46, tone:Lerp(INK, if over then 0.62 else 0.8), 114)
			l:sprite("glow", x + 44, y + 25, 118, { scale = 0.7, tint = tone, alpha = 0.6 })
			l:sprite("big_" .. it.id, x + 44, y + 25, 120, { rot = if over then math.sin(now * 20) * 4 else 0 })
			local ny = y + 53
			for _, line in Draw.wrap(items[it.id].name, 82) do
				l:text(line, x + 44, ny, 120, tone:Lerp(WHITE, 0.45), { align = "c" })
				ny += 10
			end
			pips(l, x + 44, ny + 3, 118, it.level)
			statLines(l, items[it.id].stats[it.level], x + 44, ny + 13, 78, 120, "c")
			-- what the new one would start at
			l:rect(x + 2, y + h - 18, 84, 16, if over then hex("#1f5a34") else hex("#14301f"), 114)
			l:text(`SWAP FOR LV {math.max(1, it.level - 1)}`, x + 44, y + h - 13, 120, GOOD, { align = "c" })
			if click or Menu.key == i then
				Menu.send("pick", replacing, i)
				sentId = c.id
				replacing = nil
				return
			end
		end
		if press(l, "back", "KEEP MY ITEMS", cx - 62, 234, 124, 24, SLATE, 110) then
			replacing = nil
			screenAt = now
		end
		return
	end
	local full = c.kind == "item" and #s.items >= items.Slots
	if c.kind == "upgrade" then
		title(l, "UPGRADE AN ITEM", "PICK ONE TO LEVEL UP", GOOD)
	elseif c.kind == "overclock" then
		title(l, "OVERCLOCK", "EVERYTHING YOU CARRY IS MAXED", GOLD)
	else
		title(l, "CHOOSE AN ITEM", if full then "YOUR BAG IS FULL. A NEW ITEM TAKES THE PLACE OF ANOTHER" elseif #s.items == 0 then "IT LASTS UNTIL THE END OF THIS RUN" else "PICK A NEW ONE OR LEVEL UP WHAT YOU HOLD", TEXT)
	end
	local n = #c.options
	local w = if n > 4 then 86 elseif n > 3 then 108 else 122
	local mark: string? = nil
	local function held(id: string): number
		for _, it in s.items do
			if it.id == id then
				return it.level
			end
		end
		return 0
	end
	-- All cards are as tall as the wordiest one needs.
	local tall = 0
	for _, id in c.options do
		local it, level = items[id], held(id)
		tall = math.max(tall, #Draw.wrap(it.name, w - 8) * 10 + (if n > 4 then 0 else #Draw.wrap(it.desc, w - 10) * 9) + statLines(nil, compare(it.stats[level], it.stats[level + 1]), 0, 0, w - 8, 0, "c"))
	end
	local h = math.min(168, tall + 90)
	for i, id in c.options do
		local it = items[id]
		local level = held(id)
		local tone = Game.itemColor(id)
		local edge = tone
		local x0 = cx - (n * (w + 6) - 6) / 2 + (i - 1) * (w + 6)
		local over, click, y, x, landed = card(l, "card" .. i, x0, 58 + (164 - h) // 2, w, h, edge, i * 0.05)
		if not landed then
			continue
		end
		if over and level > 0 then
			mark = id
		end
		-- Lit from behind in the item's own color, with a shine that sweeps across the card.
		local clock = os.clock()
		l:rect(x + 2, y + 2, w - 4, 46, tone:Lerp(INK, if over then 0.62 else 0.78), 114)
		for k = 1, 6 do
			local a = k * 60 + clock * (if over then 50 else 16) + i * 20
			l:sprite("ray", x + w / 2 + math.cos(math.rad(a - 90)) * 11, y + 26 + math.sin(math.rad(a - 90)) * 11, 115, { rot = a, sy = 0.11, sx = 0.4, tint = tone, alpha = if over then 0.9 else 0.5 })
		end
		l:sprite("glow", x + w / 2, y + 26, 116, { scale = 0.72, tint = tone, alpha = if over then 0.9 else 0.6 })
		local bob = if over then math.sin(clock * 7) * 1.5 else math.sin(clock * 2 + i) * 1
		l:sprite("big_" .. id, x + w / 2, y + 26 + bob, 120, { scale = if over then 1.12 else 1, rot = if over then math.sin(clock * 5) * 5 else 0 })
		local sweep = (clock * 0.45 + i * 0.22) % 1.6
		if sweep < 1 then
			l:rect(x + 3 + (w - 12) * sweep, y + 3, 5, 44, WHITE, 121, 0.12)
		end
		for k = 1, 3 do -- twinkles
			local tw = (clock * 0.9 + k * 0.37 + i * 0.2) % 1
			l:sprite("spark", x + w / 2 + math.cos(k * 2.4 + i) * 34, y + 26 + math.sin(k * 2.4 + i) * 16, 122, { scale = math.sin(tw * math.pi) * 0.8 + 0.05, tint = tone:Lerp(WHITE, 0.6), alpha = math.sin(tw * math.pi) })
		end
		keycap(l, i, x + 4, y + 4)
		if c.kind ~= "overclock" then
			pips(l, x + w / 2, y + 50, 123, level, level + 1)
		end
		local ny = y + 59
		for _, line in Draw.wrap(it.name, w - 8) do
			l:text(line, x + w / 2, ny, 120, tone:Lerp(WHITE, 0.45), { align = "c" })
			ny += 10
		end
		l:text(if c.kind == "overclock" then "STACKS" elseif level > 0 then `LEVEL {level} > {level + 1}` elseif full then "NEW, NEEDS A SLOT" else "NEW", x + w / 2, ny + 1, 120, if level > 0 then GOOD else GOLD, { align = "c" })
		ny += 12
		for _, line in if n > 4 then {} else Draw.wrap(it.desc, w - 10) do -- five cards are too narrow for the flavor line
			l:text(line, x + w / 2, ny + 1, 120, DIM, { align = "c" })
			ny += 9
		end
		l:rect(x + 14, ny + 4, w - 28, 1, hex("#4a3f6b"), 119)
		statLines(l, compare(it.stats[level], it.stats[level + 1]), x + w / 2, ny + 10, w - 8, 120, "c")
		if click or Menu.key == i then
			if c.kind == "item" and level == 0 and #s.items >= items.Slots then
				replacing = i
				screenAt = os.clock()
			else
				Menu.send("pick", i)
				Sfx.play("item")
				sentId = c.id
			end
			return
		end
	end
	bag(l, cx - 186, 233, mark)
	if press(l, "skip", `SKIP FOR {Game.Run.SkipScrap} SCRAP`, cx + 56, 234, 130, 24, SLATE, 110) then
		Menu.send("pick", 0)
		sentId = c.id
	end
end

-- Why each thing on the shelf is worth it right now, and whether it is of any use to you.
local function pitch(id: string): (string, boolean)
	local s, items = Game.state, Game.Items
	if id == "Upgrade" then
		local n = 0
		for _, it in s.items do
			n += if it.level < items.MaxLevel then 1 else 0
		end
		return if #s.items == 0 then "YOU HOLD NO ITEMS" elseif n == 0 then "ALL YOURS ARE MAXED" elseif n == 1 then "1 CAN LEVEL UP" else `{n} CAN LEVEL UP`, n > 0
	elseif id == "Repair" then
		local hp, after = math.ceil(s.hp), math.ceil(math.min(s.maxHp, s.hp + s.maxHp * 0.5))
		return if s.hp >= s.maxHp - 0.5 then "YOU ARE FULLY HEALED" else `HEALTH {hp} > {after}`, s.hp < s.maxHp - 0.5
	elseif id == "Item" then
		return `YOU HOLD {#s.items} OF {items.Slots}`, true
	end
	return if s.secondary then `DROPS YOUR {Game.Secondaries[s.secondary].name}` else "YOU HAVE NONE", true
end

local spentAt, hadScrap = -9, 0
local function shop(l: any)
	local s = Game.state
	local cx, now = Draw.width / 2, os.clock()
	title(l, "VEND-O-MATIC", "", GOOD)
	local scrap = math.floor(s.scrap)
	if scrap < hadScrap then
		spentAt = now
	end
	hadScrap = scrap
	local purse = `{scrap} SCRAP`
	local pw = Draw.textWidth(purse) + 34
	l:panel(cx - pw / 2, 40, pw, 20, 110, if now - spentAt < 0.3 then WHITE else GOLD, hex("#2a200c"))
	l:sprite("scrap", cx - pw / 2 + 14, 50, 118)
	l:text(purse, cx - pw / 2 + 26, 46, 118, GOLD)
	for i, item in Game.Run.Shop do
		local sold = s.shop[item.id]
		local why, useful = pitch(item.id)
		local can = not sold and useful and s.scrap >= item.price
		local x = cx - 206 + (i - 1) * 104
		local tone = if can then GOLD else LINE
		local over, click, y, _, landed = card(l, "shop" .. i, x, 68, 100, 136, tone, i * 0.04)
		if not landed then
			continue
		end
		local name, desc, picture = item.name, item.desc, "big_" .. item.id
		local new = item.id == "Secondary" and sold and s.secondary -- what came out of the crate
		if new then
			name, desc, why = Game.Secondaries[new].name, Game.Secondaries[new].desc, "YOURS NOW"
		end
		l:rect(x + 2, y + 2, 96, 46, if can or new then hex(if over then "#4a3a14" else "#2f2610") else hex("#17131f"), 114)
		if can or new then
			l:sprite("glow", x + 50, y + 25, 116, { scale = 0.8, tint = GOLD, alpha = if over then 0.9 else 0.5 })
		end
		if new then
			l:sprite("icon_" .. new, x + 50, y + 25, 120, { scale = 2 })
		else
			l:sprite(picture, x + 50, y + 25 + (if over and can then math.sin(now * 7) * 1.5 else 0), 120, { tint = if can then WHITE else hex("#6a6478") })
		end
		if can then
			keycap(l, i, x + 4, y + 4)
		end
		l:text(name, x + 50, y + 53, 120, if can or new then TEXT else DIM, { align = "c" })
		for k, line in Draw.wrap(desc:gsub("%. Your old one.*", ""), 94) do
			l:text(line, x + 50, y + 56 + k * 9, 120, DIM, { align = "c" })
		end
		if not sold or new then
			local lines = Draw.wrap(why, 94)
			for k, line in lines do
				l:text(line, x + 50, y + 113 + (k - #lines) * 9 - 5, 120, if useful then GOOD else BAD, { align = "c" })
			end
		end
		-- price tag
		l:rect(x + 2, y + 118, 96, 16, if can then hex(if over then "#7a5a14" else "#4a3a14") else hex("#120f1a"), 114)
		local short = math.ceil(item.price - s.scrap)
		local tag = if sold then "SOLD" elseif not useful then "NO USE" elseif short > 0 then `{item.price}, NEED {short} MORE` else `{item.price} SCRAP`
		l:text(tag, x + 50, y + 123, 120, if can then GOLD elseif sold or not useful then SLATE else BAD, { align = "c" })
		if not can and click then
			Sfx.play("deny")
		end
		if can and (click or Menu.key == i) then
			Menu.send("buy", i)
			Sfx.play("buy")
		end
	end
	if press(l, "leave", "DONE", cx - 62, 212, 124, 24, GOOD, 110) then
		Game.shopOpen = false
	end
end

local resultsFor: any = nil -- the results `Menu.resultsAt` belongs to
local tallied, countedAt, levelSeen, levelledAt = 0, -9, 0, -9 -- results: rewards that have landed, last counting tick, level reached by the bar
local after: string? = nil -- the button they pressed on the results screen while something was still waiting to be seen
local hurry = false -- show what is waiting right away
local SHOWN = 2.7 -- the results have played after this many seconds
-- Slots to celebrate, then parts to put on. They come up over the results once those have played.
local function waiting(): string?
	local s = Game.state
	return if #Game.opened > 0 then "milestone" elseif s and s.core and s.choice and s.choice.kind == "part" then "offer" else nil
end

local function results(l: any)
	local r, s, P = Menu.results, Game.state, Game.Progress
	local cx, now = Draw.width / 2, os.clock()
	local age = now - screenAt
	local left, wide = cx - 228, 284
	local color, zone, b = if r.win then GOLD else BAD, Game.zone(r.chapter), Game.beaten
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.9)
	l:rect(0, 0, Draw.width, 52, color:Lerp(INK, 0.86), 101)
	l:rect(0, 51, Draw.width, 1, color:Lerp(INK, 0.4), 102)
	heading(l, if r.win then "CHAPTER CLEAR!" else "GAME OVER", 9, 128, color, 2)
	local where = if r.win and b and b.new then `CHAPTER {b.chapter + 1} UNLOCKED: {Game.zone(b.chapter + 1).name}` elseif r.win then `{zone.name} IS SCRAP` else `{zone.name}, FLOOR {r.floor}`
	l:text(if r.nightmare then `NIGHTMARE: {where}` else where, cx, 37, 130, if r.win and b and b.new and now % 0.6 < 0.4 then WHITE elseif r.nightmare then hex("#ff8a96") else TEXT, { align = "c", alpha = enter(0.1) })

	-- Numbers roll up from zero.
	local k = 1 - (1 - math.clamp((age - 0.25) / 0.9, 0, 1)) ^ 3
	if k > 0 and k < 1 and now - countedAt > 0.06 then
		countedAt = now
		Sfx.play("hover", 1, 0.8 + k * 0.6)
	end
	local function count(n: number): string
		return `{math.floor(n * k + 0.5)}`
	end
	local clock = string.format("%d:%02d", r.time * k // 60, math.floor(r.time * k) % 60)
	local floors = Game.phase.floors or Game.Run.Stages
	if #r.stats == 1 then
		-- alone: you on the podium, four big numbers next to you
		local p = r.stats[1]
		local tone = Game.color(p.core)
		l:panel(left, 58, 84, 88, 110, tone, tone:Lerp(INK, 0.8))
		l:sprite("glow", left + 42, 102, 114, { scale = 1.4, tint = tone, alpha = 0.6 })
		l:sprite("disc", left + 42, 134, 114, { sx = 1.1, sy = 0.2, tint = Color3.new(0, 0, 0), alpha = 0.5 })
		World.body(l, p.core, if r.win then "taunt" else "idle", math.floor(now * (if r.win then 10 else 5)) % (if r.win then 8 else 6) + 1, Game.loadout(p.core).core, left + 42, 102, 116, { scale = 1.8, skin = p.skin })
		for i, stat in { { "KILLS", count(p.kills) }, { "DAMAGE", count(p.damage) }, { "TIME", clock }, { "FLOOR", `{r.floor}/{floors}` } } do
			local x, y = left + 88 + (i - 1) % 2 * 100, 58 + (i - 1) // 2 * 46
			local on = enter(i * 0.06)
			if on > 0 then
				l:panel(x, y + (1 - on) * 12, 96, 42, 110, LINE, PLUM)
				l:text(stat[1], x + 48, y + 6 + (1 - on) * 12, 120, DIM, { align = "c" })
				l:text(stat[2], x + 48, y + 19 + (1 - on) * 12, 120, if k < 1 then WHITE else GOLD, { align = "c", size = 2 })
			end
		end
	else
		-- together: one row each, the best numbers in gold
		local most, hardest = 1, 1
		for _, p in r.stats do
			most, hardest = math.max(most, p.kills), math.max(hardest, p.damage)
		end
		for i, p in r.stats do
			local y = 58 + (i - 1) * 22
			local tone = Game.color(p.core)
			l:panel(left, y, wide, 20, 110, tone, tone:Lerp(INK, 0.84))
			l:sprite("face_" .. p.core, left + 14, y + 9, 120, { scale = 0.5, skin = p.skin })
			local name = p.name
			while Draw.textWidth(string.upper(name)) > 108 do
				name = name:sub(1, -2)
			end
			l:text(name, left + 28, y + 7, 120, tone)
			l:text(`{count(p.kills)} KILLS`, left + 192, y + 7, 120, if p.kills == most then GOLD else TEXT, { align = "r" })
			l:text(`{count(p.damage)} DMG`, left + wide - 7, y + 7, 120, if p.damage == hardest then GOLD else TEXT, { align = "r" })
		end
	end

	-- the XP bar fills up from where this run started
	if Game.progress and s and s.core then
		local total = Game.progress.xp[s.core]
		local gained = math.min(total, Game.xp and Game.xp.total or 0)
		local fill = math.clamp((age - 0.9) / 1.3, 0, 1)
		local level, into, need = P.level(math.floor(total - gained * (1 - fill)))
		if age < 0.3 then
			levelSeen = level
		elseif level > levelSeen then
			levelSeen, levelledAt = level, now
			Sfx.play("level")
		end
		local fresh = now - levelledAt < 0.35
		local core, before = Game.color(s.core), (P.level(total - gained))
		l:panel(left, 150, wide, 40, 110, if fresh then WHITE else LINE, if fresh then hex("#2a4a5a") else PLUM)
		l:text(`{Game.Cores[s.core].name}, LEVEL {level}`, left + 8, 156, 120, core)
		l:text(if gained > 0 then `+{math.floor(gained * fill)} XP` else "BEAT A FLOOR FOR XP", left + wide - 8, 156, 120, if gained > 0 then hex("#7fdcff") else DIM, { align = "r" })
		l:rect(left + 7, 167, wide - 14, 7, Color3.new(0, 0, 0), 116)
		l:rect(left + 8, 168, wide - 16, 5, hex("#3a3448"), 117)
		l:rect(left + 8, 168, math.max(1, (wide - 16) * (if level >= P.MaxLevel then 1 else into / need)), 5, if fresh then WHITE else hex("#7fdcff"), 118)
		-- what the levels gave you, or what the next one will
		local slotAt: any = nil
		for _, slot in Game.Parts.Slots do
			if level > before and slot.level > before and slot.level <= level then
				slotAt = slot
			end
		end
		local n = level + 1
		local line = if slotAt then `{slotName(s.core, slotAt)} SLOT UNLOCKED` elseif level > before then "LEVEL UP!" elseif level >= P.MaxLevel then "MAX LEVEL" else `{need - into} XP TO LEVEL {n}`
		l:text(line, left + 8, 178, 120, if level > before then GOLD else DIM)
	end

	-- the build you ended with
	if s and s.items then
		bag(l, left, 196)
		l:text(if #s.items == 0 then "NO ITEMS THIS TIME" elseif r.win then "THE BUILD THAT DID IT" else "YOUR BUILD", left + 142, 205, 120, DIM)
	end

	-- What you take home, landing one after the other. Point at a part to read it.
	local rx, rw = left + wide + 6, 166
	local rewards: { any } = {}
	if Game.tickets > 0 then
		table.insert(rewards, { icon = "ticket", tone = hex("#ff8ad0"), name = `+{Game.tickets} TICKETS`, sub = "FOR SKINS" })
	end
	if b and b.crates > 0 then
		table.insert(rewards, { icon = "chest", tone = GOLD, name = if b.crates == 1 then "SKIN CRATE" else `{b.crates} SKIN CRATES`, sub = "OPEN IT ON THE MAIN MENU" })
	end
	for i = #Game.found, 1, -1 do
		local d = Game.found[i]
		local tone = Game.rarityColor(d.rarity)
		table.insert(rewards, { icon = partIcon(d.id), tone = tone, name = Game.Parts.get(d.id).name, sub = `{Game.Parts.Rarities[d.rarity].name} PART`, part = d })
	end
	local hoverPart, hoverY: any = nil, 0
	local step = math.min(33, math.floor(164 / math.max(1, #rewards)))
	local landed = 0
	for i, d in rewards do
		local on = enter(0.35 + i * 0.16, 0.12)
		if on == 0 then
			continue
		end
		landed += 1
		local x, y, h = rx + (1 - on) * 30, 58 + (i - 1) * step, step - 3
		local over = d.part ~= nil and button("found" .. i, rx, y, rw, h)
		l:panel(x, y, rw, h, 110, if on < 1 or over then WHITE else d.tone, d.tone:Lerp(INK, if over then 0.65 else 0.82))
		l:sprite("glow", x + 17, y + h / 2, 114, { scale = math.min(0.6, h / 48), tint = d.tone, alpha = 0.7 })
		l:sprite(d.icon, x + 17, y + h / 2, 120, { scale = if d.icon == "chest" and h < 32 then 0.75 else 1 })
		l:text(d.name, x + 35, y + (if h >= 24 then math.floor(h / 2) - 9 else math.floor(h / 2) - 4), 120, d.tone:Lerp(WHITE, 0.4))
		if h >= 24 then
			l:text(d.sub, x + 35, y + math.floor(h / 2) + 2, 120, d.tone)
		end
		if over then
			hoverPart, hoverY = d.part, y
		end
	end
	if landed > tallied then
		Sfx.play(if rewards[landed].part then "snap" else "coin")
	end
	tallied = landed
	if #rewards == 0 then
		l:panel(rx, 58, rw, 60, 110, LINE, PLUM)
		for i, line in { "NOTHING TO TAKE HOME", "BEAT A FLOOR'S BOSS FOR", "XP, TICKETS AND PARTS" } do
			l:text(line, rx + rw / 2, 60 + i * 12, 120, if i == 1 then TEXT else DIM, { align = "c" })
		end
	end
	if hoverPart then
		local tip = Tip.part(hoverPart.id, hoverPart.rarity)
		Tip.draw(l, tip, rx - Tip.Width - 6, math.clamp(hoverY, 58, 226 - Tip.height(tip)), 200)
	end

	-- what now
	local pressed = after
	if press(l, "menu", "MAIN MENU", left, 232, 110, 26, SLATE, 110) then
		pressed = "menu"
	end
	local go = if r.win then r.chapter + 1 else r.chapter
	local dark = r.nightmare and (not r.win or Game.progress ~= nil and go <= Game.progress.best)
	local tone = if dark then BAD else GOLD
	if press(l, "again", if r.win then `PLAY CHAPTER {go}: {Game.zone(go).short}` else "TRY AGAIN", left + 116, 232, 340, 26, if now % 0.8 < 0.4 then tone else tone:Lerp(WHITE, 0.35), 110, true) then
		pressed = "again"
	end
	if pressed and waiting() then
		after, hurry = pressed, true
	elseif pressed then
		if pressed == "again" and s and s.core then
			again = { core = s.core, chapter = go, nightmare = dark, at = now }
		end
		after = nil
		Menu.send("restart")
	end
end

---------------------------------------------------------------- a new slot, and what to do with a new part

-- The four slots in the order they open, on a line that fills up with levels.
local function road(l: any, core: string, x: number, y: number, w: number, z: number, level: number, part: number)
	local slots = table.clone(Game.Parts.Slots)
	table.sort(slots, function(a, b)
		return a.level < b.level
	end)
	local gap = w / #slots
	local from, at = 0, 0 -- how much of the line is lit
	for i, slot in slots do
		at += gap * math.clamp((level + part - from) / (slot.level - from), 0, 1) * (if i == 1 or level >= from then 1 else 0)
		from = slot.level
	end
	l:rect(x - 1, y + 5, w + 2, 5, INK, z)
	l:rect(x, y + 6, w, 3, hex("#3a3448"), z + 1)
	l:rect(x, y + 6, math.max(1, at), 3, hex("#7fdcff"), z + 2)
	local coming = true
	for i, slot in slots do
		local open = level >= slot.level
		local nx = math.floor(x + gap * i) - 6
		local tone = if open then GOLD elseif coming then (if os.clock() % 1 < 0.6 then WHITE else hex("#7fdcff")) else SLATE
		l:panel(nx, y, 13, 14, z + 3, tone, if open then hex("#5a4410") else PLUM)
		if open then
			l:rect(nx + 4, y + 5, 5, 4, GOLD, z + 9)
		else
			l:text(`{slot.level}`, nx + 7, y + 4, z + 9, tone, { align = "c" })
		end
		l:text(slotName(core, slot), nx + 6, y + 17, z + 9, if open then GOLD elseif coming then TEXT else DIM, { align = "c" })
		coming = coming and open
	end
end

-- A slot opened: the lock on it breaks and its first part drops in.
local BREAK, DROP = 1.05, 1.5
local shook, broke, dropped = 0, false, false
local function milestone(l: any)
	local d = Game.opened[1]
	local core, slot, now = d.core, Game.Parts.slot(d.slot), os.clock()
	local t = now - screenAt
	local cx, color = Draw.width / 2, Game.color(core)
	local data = Game.progress
	local tone = if d.rarity then Game.rarityColor(d.rarity) else GOLD
	if t < 0.05 then
		shook, broke, dropped = 0, false, false
	end
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, math.min(0.93, 0.5 + t * 3))
	local open = t >= BREAK
	heading(l, if open then `{slotName(core, slot)} SLOT OPEN` else "SOMETHING CAME LOOSE", 10, 128, if open then GOLD else TEXT)
	l:text(`{Game.Cores[core].name} REACHED LEVEL {slot.level}`, cx, 38, 130, color, { align = "c", alpha = enter(0.05) })
	-- the gun, with everything already on it
	-- The slot sits on the side of the gun it belongs to.
	local back = slot.id == "core" or slot.id == "grip"
	local gx, gy, size = cx + (if back then 34 else -34), 106, 1.7
	local shake = if not open and t > 0.35 then math.random(-1, 1) * math.min(2, (t - 0.35) * 3) else 0
	local k = math.max(0, t - BREAK)
	for i = 1, if open then 12 else 0 do
		local a = i * 30 + now * 16
		local far = 60 * math.min(1, k * 6)
		l:sprite("ray", gx + math.cos(math.rad(a - 90)) * far, gy + math.sin(math.rad(a - 90)) * far, 104, { rot = a, sy = 0.55 * math.min(1, k * 6), sx = 0.8, tint = if i % 2 == 0 then color else GOLD, alpha = 0.32 })
	end
	l:sprite("glow", gx, gy, 105, { sx = 4, sy = 2.2, tint = color, alpha = 0.55 })
	local wearing = table.clone(Game.loadout(core))
	GunArt.draw(l, core, wearing, gx + shake, gy + math.sin(now * 2) * 2, 112, { scale = size })
	-- the slot
	local sx, sy = cx + (if back then -150 else 106) + shake, gy - 22
	local a = GunArt.anchor[core] and GunArt.anchor[core][slot.id] or { 0, 0 }
	l:line(sx + (if back then 44 else 0), sy + 22, gx + a[1] * size, gy + a[2] * size, 2, if open then GOLD else SLATE, 111, 0.9)
	l:panel(sx, sy, 44, 44, 118, if k > 0 and k < 0.12 then WHITE elseif open then tone else SLATE, if open then tone:Lerp(INK, 0.75) else PLUM)
	if not open then
		l:sprite("lock", sx + 22, sy + 22, 124, { scale = 2.4, rot = math.sin(now * 50) * 12 * math.clamp(t - 0.35, 0, 0.7) })
		if t > 0.35 and now - shook > 0.12 then
			shook = now
			Sfx.play("rattle", 0.7, 1 + t * 0.5)
		end
	else
		if not broke then
			broke = true
			Sfx.play("burst")
			Sfx.play("level")
		end
		for i = 1, 16 do -- what is left of the lock
			local way, far = i * 2.4, 40 + i % 5 * 16
			local px, py = sx + 22 + math.cos(way) * far * k * 2.4, sy + 22 + math.sin(way) * far * k * 2.4 + 190 * k * k
			l:rect(px, py, 2 + i % 3, 2 + i % 3, if i % 3 == 0 then WHITE elseif i % 3 == 1 then hex("#c3cad8") else GOLD, 126, math.clamp(1.4 - k * 1.6, 0, 1))
		end
		if k < 0.4 then
			l:sprite("ring", sx + 22, sy + 22, 125, { scale = 0.5 + k * 9, tint = WHITE, alpha = 1 - k / 0.4 })
		end
		if k < 0.18 then
			l:rect(0, 0, Draw.width, Draw.height, hex("#fffbe0"), 140, (if Settings.flash == 1 then 0.7 else 0.12) * (1 - k / 0.18))
		end
	end
	local part = d.part and Game.Parts.get(d.part)
	if part and t > DROP then
		local fall = math.min(1, (t - DROP) / 0.22)
		if fall >= 1 and not dropped then
			dropped = true
			Sfx.play("snap")
		end
		l:sprite("glow", sx + 22, sy + 22, 123, { scale = 0.8, tint = tone, alpha = fall })
		l:sprite(partIcon(d.part), sx + 22, sy + 22 - (1 - fall) ^ 2 * 90, 124, { scale = 1.6 })
		local on = enter(DROP + 0.2)
		l:text(if d.new then "IT CAME WITH A PART" else "YOU HAVE HAD ONE FOR IT ALL ALONG", cx, 156, 130, DIM, { align = "c", alpha = on })
		l:text(`{part.name}, {Game.Parts.Rarities[d.rarity].name}`, cx, 167, 130, tone:Lerp(WHITE, 0.35), { align = "c", alpha = on })
	elseif not open then
		l:text("...", cx, 160, 130, DIM, { align = "c" })
	end
	if data then
		local level, into, need = Game.Progress.level(data.xp[core])
		if enter(BREAK + 0.2) > 0 then
			road(l, core, cx - 150, 187, 300, 112, level, if level >= Game.Progress.MaxLevel then 0 else into / need)
		end
	end
	if t > BREAK + 0.5 and press(l, "nice", if part then "LET'S SEE IT" else "GOOD", cx - 73, 228, 146, 28, GOLD, 110, true) then
		table.remove(Game.opened, 1)
		quietUntil = os.clock() + 0.3
	end
end

-- One side of an offer: a part, or the hole where one could be.
local function partCard(l: any, x: number, y: number, w: number, h: number, id: string?, rarity: number, header: string, lit: boolean, delay: number)
	local on = enter(delay)
	y += (1 - on) * 30
	local tone = if id then Game.rarityColor(rarity) else SLATE
	l:panel(x, y, w, h, 110, if lit then WHITE else tone, tone:Lerp(INK, if lit then 0.72 else 0.84))
	l:rect(x + 2, y + 2, w - 4, 13, tone:Lerp(INK, 0.6), 114)
	l:text(header, x + w / 2, y + 5, 120, if lit then WHITE else tone:Lerp(WHITE, 0.4), { align = "c" })
	if not id then
		l:panel(x + w / 2 - 14, y + 24, 28, 28, 115, hex("#3a3448"), hex("#14101e"))
		l:text("NOTHING", x + w / 2, y + 60, 120, DIM, { align = "c" })
		l:text("THE SLOT IS EMPTY", x + w / 2, y + 71, 120, SLATE, { align = "c" })
		return
	end
	local part = Game.Parts.get(id)
	l:sprite("glow", x + w / 2, y + 36, 116, { scale = 0.9, tint = tone, alpha = 0.8 })
	l:sprite(partIcon(id), x + w / 2, y + 36, 120, { scale = if lit then 1.7 else 1.5 })
	local ty = y + 57
	for _, line in Draw.wrap(part.name, w - 10) do
		l:text(line, x + w / 2, ty, 120, tone:Lerp(WHITE, 0.45), { align = "c" })
		ty += 9
	end
	l:text(Game.Parts.Rarities[math.max(1, rarity)].name, x + w / 2, ty, 120, tone, { align = "c" })
	ty += 12
	for _, line in Draw.wrap(part.desc, w - 12) do
		l:text(line, x + w / 2, ty, 120, DIM, { align = "c" })
		ty += 9
	end
	statLines(l, Game.Parts.lines(id, math.max(1, rarity)), x + w / 2, ty + 3, w - 10, 120, "c")
end

-- A part you did not have: put it on, or leave the gun as it is. Neither is chosen for you.
local function offer(l: any)
	local s = Game.state
	local c, core = s.choice, s.core
	if sentId == c.id then -- answered, waiting for the server
		l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.9)
		return
	end
	local id = c.options[1]
	local part = Game.Parts.get(id)
	local rarity = math.max(1, Game.rarity(id))
	local worn = Game.loadout(core)[part.slot]
	local wornRarity = if worn then math.max(1, Game.rarity(worn)) else 0
	local cx, now, tone = Draw.width / 2, os.clock(), Game.rarityColor(rarity)
	Game.fresh[id] = nil -- looking at it right now
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.93)
	heading(l, `NEW {slotName(core, Game.Parts.slot(part.slot))} PART`, 9, 128, tone:Lerp(WHITE, 0.2))
	l:text("IT IS YOURS EITHER WAY. SWAP PARTS ON THE MAIN MENU WHENEVER YOU LIKE", cx, 36, 130, TEXT, { align = "c", alpha = enter(0.05) })
	local left, w, top, h = cx - 228, 222, 218, 38
	local keepOver, keep = button("keep", left, top, w, h)
	local putOver, put = button("put", left + 234, top, w, h)
	-- before and after
	partCard(l, left, 52, 136, 160, worn, wornRarity, "ON YOUR GUN NOW", keepOver, 0)
	partCard(l, left + 320, 52, 136, 160, id, rarity, "THE NEW ONE", putOver, 0.08)
	local mx, mw, color = left + 142, 172, Game.color(core)
	l:panel(mx, 52, mw, 160, 110, LINE, hex("#151021"))
	button("look", mx, 52, mw, 80) -- where a gamepad starts: on neither answer
	-- Your gun, with the part flicking on and off until you lean one way.
	local with = if putOver then true elseif keepOver then false else now % 2.4 < 1.6
	local parts = table.clone(Game.loadout(core))
	if with then
		parts[part.slot] = id
	end
	l:sprite("glow", mx + mw / 2, 92, 114, { sx = 2.6, sy = 1.3, tint = color, alpha = 0.5 })
	GunArt.draw(l, core, parts, mx + mw / 2, 97 + math.sin(now * 2) * 1.5, 116, { scale = 1.25 })
	local a = GunArt.anchor[core] and GunArt.anchor[core][part.slot]
	if with and a then
		local gx, gy = mx + mw / 2 + a[1] * 1.25, 97 + a[2] * 1.25
		l:sprite("ring", gx, gy, 122, { scale = 0.35 + now * 1.2 % 1 * 0.5, tint = tone, alpha = 1 - now * 1.2 % 1 })
	end
	l:text(if with then "WITH IT" else "AS IT IS", mx + mw / 2, 55, 122, if with then tone:Lerp(WHITE, 0.4) else DIM, { align = "c" })
	l:rect(mx + 10, 126, mw - 20, 1, LINE, 116)
	l:text("WHAT CHANGES", mx + mw / 2, 131, 120, DIM, { align = "c" })
	statLines(l, Game.Parts.changes(id, rarity, worn, wornRarity), mx + mw / 2, 143, mw - 10, 120, "c")
	-- two answers of the same size
	for i, b in { { keepOver, left, SLATE, if worn then "KEEP MINE" else "LEAVE IT OFF" }, { putOver, left + 234, GOOD, "PUT IT ON" } } do
		local sink = plate(l, b[2], top, w, h, 110, b[3], b[1])
		l:text(b[4], b[2] + w / 2, top + 11 + sink, 120, if b[1] then WHITE else TEXT, { align = "c", size = 2 })
	end
	if keep or put then
		Menu.send("pick", if put then 1 else 0)
		sentId = c.id
		quietUntil = now + 0.4
		if put then
			Sfx.play("snap")
		end
	end
end

-- Somebody joins you: the shape from the main menu steps into the light.
local met = false
local function joined(l: any)
	local core, now = Game.opened[1].core, os.clock()
	local t = now - screenAt
	local c, cx, color = Game.Cores[core], Draw.width / 2, Game.color(core)
	local k = t - BREAK
	if t < 0.05 then
		met = false
	end
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, math.min(0.94, 0.5 + t * 3))
	heading(l, if k > 0 then `{c.name} JOINS YOU` else "SOMEBODY NEW", 10, 128, if k > 0 then color:Lerp(WHITE, 0.2) else TEXT)
	local x, floorY = cx - 92, 206
	local size = if core == "Fire" or core == "Storm" then 78 else 84
	for i = 1, if k > 0 then 12 else 0 do
		local a = i * 30 + now * 16
		local far = 66 * math.min(1, k * 6)
		l:sprite("ray", x + math.cos(math.rad(a - 90)) * far, 130 + math.sin(math.rad(a - 90)) * far, 104, { rot = a, sy = 0.6 * math.min(1, k * 6), sx = 0.9, tint = if i % 2 == 0 then color else GOLD, alpha = 0.32 })
	end
	l:sprite("glow", x, 130, 105, { sx = 3.4, sy = 3.4, tint = if k > 0 then color else SLATE, alpha = 0.55 })
	l:sprite("disc", x, floorY + 3, 106, { sx = 1.7, sy = 0.3, tint = Color3.new(0, 0, 0), alpha = 0.6 })
	if k <= 0 then
		l:sprite(core .. "_idle", x + (if t > 0.5 then math.random(-1, 1) else 0), floorY - size / 2 - 2, 112, { frame = math.floor(now * 6) % 6 + 1, scale = 2.8, white = true, tint = SHAPE })
		return
	end
	if not met then
		met = true
		Sfx.play("burst")
		Sfx.play("taunt_" .. core)
	end
	World.body(l, core, if k < 1.6 then "taunt" else "idle", if k < 1.6 then math.floor(k * 10) % 8 + 1 else math.floor(now * 6) % 6 + 1, nil, x, floorY - size / 2 - 2, 112, { scale = 2.8, flash = math.max(0, 1 - k * 4), tint = WHITE })
	if k < 0.4 then
		l:sprite("ring", x, 130, 125, { scale = 0.5 + k * 9, tint = WHITE, alpha = 1 - k / 0.4 })
	end
	if k < 0.18 then
		l:rect(0, 0, Draw.width, Draw.height, hex("#fffbe0"), 140, (if Settings.flash == 1 then 0.7 else 0.12) * (1 - k / 0.18))
	end
	-- who they are and what they fight with
	local on, rx = enter(BREAK + 0.15), cx + 92
	l:text(c.tagline, rx, 44, 130, DIM, { align = "c", alpha = on })
	GunArt.draw(l, core, {}, rx, 86 + math.sin(now * 2) * 2, 112, { scale = 1.2, alpha = on })
	l:text(c.gun, rx, 118, 130, color, { align = "c", alpha = on })
	local y = 130
	for _, line in Draw.wrap(c.gunDesc, 170) do
		l:text(line, rx, y, 130, TEXT, { align = "c", alpha = on })
		y += 10
	end
	y += 8
	l:text(c.ability.name, rx, y, 130, GOLD, { align = "c", alpha = on })
	for _, line in Draw.wrap(c.ability.desc, 170) do
		y += 10
		l:text(line, rx, y + 1, 130, TEXT, { align = "c", alpha = on })
	end
	if k > 0.5 and press(l, "nice", "WELCOME ABOARD", cx - 73, 232, 146, 28, GOLD, 110, true) then
		table.remove(Game.opened, 1)
		selected, wheel = table.find(Game.Cores.Order, core) or selected, table.find(Game.Cores.Order, core) or wheel -- in front when they get back to the menu
		quietUntil = now + 0.3
	end
end

---------------------------------------------------------------- pause, settings, controls

local overlay = "" -- "" | "pause" | "settings" | "controls" | "quit" | "parts" | "skins" | "book" | "first" | "trained"
local OUTSIDE: { [string]: boolean } = { settings = true, controls = true, parts = true, skins = true, book = true, first = true, trained = true } -- pages of the main menu
local changed = false -- settings to send when the page closes
local dragging: string? = nil

local function inRun(): boolean
	return Game.playing()
end

-- Opens a page ("" closes everything) and tells the server when the run should pause or resume.
function Menu.open(page: string)
	if changed and overlay == "settings" and page ~= "settings" then
		changed = false
		local values = {}
		for _, o in Options do
			values[o.id] = Settings[o.id]
		end
		Menu.send("settings", values)
	end
	if inRun() and (overlay == "") ~= (page == "") then
		Menu.send("pause", page ~= "")
	end
	overlay, dragging = page, nil
end

function Menu.togglePause()
	if overlay ~= "" then
		-- Back out one page at a time.
		Menu.open(if overlay == "pause" or not inRun() then "" else "pause")
		Sfx.play("ui")
	elseif inRun() then
		Menu.open("pause")
		Sfx.play("ui")
	end
end

-- Gamepad B and the bumpers inside menus. Returns whether it did something.
function Menu.pad(action: string): boolean
	local now = Menu.current()
	if action == "reload" then
		if overlay ~= "" then
			Menu.togglePause()
		elseif now == "choice" and replacing then
			replacing, screenAt = nil, os.clock()
			Sfx.play("ui")
		elseif now == "shop" then
			Game.shopOpen = false
			Sfx.play("ui")
		else
			return false
		end
		return true
	elseif action == "ability" or action == "secondary" then
		turned = if action == "ability" then -1 else 1
		return true
	end
	return false
end

local function textButton(l: any, id: string, text: string, y: number, edge: Color3, width: number?): boolean
	local w = width or 130
	return press(l, id, text, Draw.width / 2 - w / 2, y, w, 24, edge, 160)
end

local function backdrop(l: any, text: string)
	if inRun() then
		l:rect(0, 0, Draw.width, Draw.height, INK, 150, 0.88)
	else
		hall(l)
		l:rect(0, 0, Draw.width, Draw.height, INK, 150, 0.84)
	end
	heading(l, text, 9, 166, GOLD)
end

local function pausePage(l: any)
	local s = Game.state
	backdrop(l, "PAUSED")
	-- Your build. Hover an item to read what it does.
	local list = {}
	for _, it in s.items do
		table.insert(list, { id = it.id, level = it.level })
	end
	for _, slot in Game.Parts.Slots do
		local id = Game.loadout(s.core)[slot.id]
		if id then
			table.insert(list, { id = id, level = 0 })
		end
	end
	local cx = Draw.width / 2
	if s.secondary then
		table.insert(list, 1, { id = s.secondary, level = 0, card = Tip.secondary(s.secondary) })
	end
	table.insert(list, 1, { id = "ab_" .. s.core, level = 0, card = Tip.ability(s.core) })
	l:text(if not Clock.paused then "YOUR TEAM IS STILL FIGHTING" elseif Input.mode == "touch" then "TAP ANYTHING YOU CARRY TO READ IT" else "POINT AT ANYTHING YOU CARRY TO READ IT", cx, 40, 168, if Clock.paused then DIM else BAD, { align = "c" })
	local shown: any = nil
	for i, it in list do
		local x = cx - #list * 15 + (i - 1) * 30 + 2
		local over = button("item" .. i, x, 54, 26, 26)
		local card = it.card or (if Game.Parts.get(it.id) then Tip.part(it.id, Game.rarity(it.id)) else Tip.item(it.id, it.level))
		local y = 54 + (1 - enter(i * 0.02)) * 10
		l:panel(x, y, 26, 26, 160, if over then WHITE else card.tone, if over then card.tone:Lerp(INK, 0.6) else card.tone:Lerp(INK, 0.86))
		l:sprite(card.icon, x + 13, y + 13, 166)
		for k = 1, it.level do
			l:rect(x + 4 + (k - 1) * 6, y + 21, 5, 2, GOLD, 167)
		end
		if over then
			shown = card
		end
	end
	-- the floor so far, left of the buttons
	local mx, tone = cx - 152, hex(Game.zone().color)
	l:panel(mx - 82, 90, 156, 154, 160, tone, hex("#151021"))
	l:rect(mx - 80, 92, 152, 14, tone:Lerp(INK, 0.75), 164)
	l:text(if Game.phase.training then "TRAINING" else `{Game.zone().short}, FLOOR {Game.phase.floor}`, mx - 4, 95, 168, tone, { align = "c" })
	-- Cells as large as the floor allows: they are buttons while nothing is fighting you.
	local x1, x2, y1, y2 = 99, -99, 99, -99
	for _, r in Game.phase.map do
		x1, x2, y1, y2 = math.min(x1, r.x), math.max(x2, r.x), math.min(y1, r.y), math.max(y2, r.y)
	end
	local cw = math.clamp(148 // (x2 - x1 + 1), 12, 26)
	local ch = math.clamp(96 // (y2 - y1 + 1), 10, 20)
	local calm, target = Game.phase.phase == "clear" and not s.down, nil :: any
	Hud.map(l, mx - 4, 166, cw, ch, 11, 11, 163, false, if calm
		then function(r, x, y)
			local over, click = button(`room{r.x}_{r.y}`, x, y, cw, ch)
			if click then
				target = r
			end
			return over
		end
		else nil)
	l:text(if calm then `{verb()} A ROOM TO TELEPORT` else "CLEAR THE ROOM TO TELEPORT", mx - 4, 222, 168, if calm then GOOD else DIM, { align = "c" })
	l:text("GOLD DOT: LOOT LEFT BEHIND", mx - 4, 232, 168, DIM, { align = "c" })
	if target then
		Menu.open("")
		Menu.send("warp", target.x, target.y)
		return
	end
	-- right of the buttons: what you are pointing at, or how the run is going
	if shown then
		Tip.draw(l, shown, cx + 76, 90, 170)
	else
		local color = Game.color(s.core)
		l:panel(cx + 78, 90, 156, 154, 160, color, hex("#151021"))
		l:rect(cx + 80, 92, 152, 14, color:Lerp(INK, 0.75), 164)
		l:text(if Game.phase.nightmare then "NIGHTMARE RUN" else "THIS RUN", cx + 156, 95, 168, if Game.phase.nightmare then BAD else color, { align = "c" })
		local level = if Game.progress then (Game.Progress.level(Game.progress.xp[s.core])) else 0
		local rows = {
			{ "CHAPTER", `{Game.phase.chapter or 1}`, TEXT }, { "FLOOR", `{Game.phase.floor} OF {Game.phase.floors or Game.Run.Stages}`, TEXT },
			{ "HEALTH", `{math.ceil(s.hp)}/{math.ceil(s.maxHp)}`, if s.hp < s.maxHp * 0.3 then BAD else GOOD }, { "SCRAP", `{math.floor(s.scrap)}`, GOLD },
			{ "ITEMS", `{#s.items} OF {Game.Items.Slots}`, TEXT }, { "PARTS FOUND", `{#Game.found}`, TEXT }, { "TICKETS EARNED", `{Game.tickets}`, hex("#ff8ad0") },
			{ `{Game.Cores[s.core].name} LEVEL`, `{level}`, hex("#7fdcff") },
		}
		for i, row in rows do
			local y = 95 + i * 16
			l:text(row[1], cx + 86, y, 168, DIM)
			l:text(row[2], cx + 226, y, 168, row[3], { align = "r" })
			if i > 1 then
				l:rect(cx + 86, y - 5, 140, 1, hex("#2a2338"), 164)
			end
		end
	end
	if textButton(l, "resume", "RESUME", 90, GOOD) then
		Menu.open("")
	elseif textButton(l, "build", weapon(s.core) .. " SETUP", 116, Game.color(s.core)) then
		Menu.toggleBuild()
	elseif textButton(l, "book", "COLLECTION", 142, if next(Game.unread) then GOLD else SLATE) then
		Menu.open("book")
	elseif textButton(l, "settings", "SETTINGS", 168, SLATE) then
		Menu.open("settings")
	elseif textButton(l, "controls", "CONTROLS", 194, SLATE) then
		Menu.open("controls")
	elseif textButton(l, "quit", if Game.phase.training then "LEAVE TRAINING" else "MAIN MENU", 220, hex("#ff5a6e")) then
		Menu.open("quit")
	end
end

local function quitPage(l: any)
	backdrop(l, if Game.phase.training then "SEEN ENOUGH?" else "LEAVE THE RUN?")
	local cx = Draw.width / 2
	l:panel(cx - 130, 64, 260, 74, 160, BAD, hex("#1c1019"))
	for i, line in if Game.phase.training then { { "THE TRAINING FLOOR STAYS OPEN", TEXT }, { "", TEXT }, { "YOU FIND IT ON THE MAIN MENU", GOOD } } else { { "YOU LOSE", BAD }, { "YOUR ITEMS, SCRAP AND PROGRESS IN THIS CHAPTER", TEXT }, { "YOU KEEP", GOOD }, { "GUN PARTS, XP AND TICKETS", TEXT } } do
		l:text(line[1], cx, 59 + i * 13 + (if i > 2 then 6 else 0), 168, line[2], { align = "c" })
	end
	if textButton(l, "no", "KEEP PLAYING", 152, GOOD, 160) then
		Menu.open("pause")
	elseif textButton(l, "yes", "LEAVE", 184, hex("#ff5a6e"), 160) then
		Menu.open("")
		Menu.send("leave")
	end
end

local function settingsPage(l: any)
	backdrop(l, "SETTINGS")
	local cx = Draw.width / 2
	if not Input.down then
		dragging = nil
	end
	local step = math.min(21, 176 // #Options)
	for i, o in Options do
		local y = 25 + step + (i - 1) * step
		local value = Settings[o.id]
		local x, w = cx + 14, 110
		local over, click = button((if o.kind == "slider" then "slider" else "toggle") .. o.id, cx - 150, y - 6, 300, step)
		l:rect(cx - 150, y - 6, 300, step - 2, if over then LIT else PLUM, 160)
		l:rect(cx - 150, y - 6, 2, step - 2, if over then GOLD else LINE, 161)
		l:text(o.name, cx - 142, y + 1, 168, if over then WHITE else TEXT)
		local new = value
		if o.kind == "slider" then
			if over and Input.click then
				dragging = o.id
			end
			if dragging == o.id and Input.mode ~= "gamepad" then
				new = o.min + math.clamp((Input.pointer.X - x) / w, 0, 1) * (o.max - o.min)
			elseif over and Input.mode == "gamepad" and Input.nav then
				new = value + Input.nav.X * o.step
			end
			new = math.clamp(math.floor(new / o.step + 0.5) * o.step, o.min, o.max)
			local at = (new - o.min) / (o.max - o.min)
			l:rect(x - 1, y + 1, w + 2, 7, Color3.new(0, 0, 0), 162)
			l:rect(x, y + 2, w, 5, hex("#3a3448"), 163)
			if at > 0 then
				l:rect(x, y + 2, w * at, 5, GOLD, 164)
			end
			l:rect(x + w * at - 3, y - 2, 6, 13, Color3.new(0, 0, 0), 165)
			l:rect(x + w * at - 2, y - 1, 4, 11, WHITE, 166)
			l:text(if o.max == 100 then `{new}` else `{new}X`, x + w + 21, y + 1, 168, DIM, { align = "r" })
		else
			if click then
				new = 1 - value
			end
			l:panel(x, y - 2, 34, 13, 162, if new == 1 then GOOD else hex("#6d6486"))
			l:rect(if new == 1 then x + 19 else x + 3, y + 1, 12, 7, if new == 1 then GOOD else DIM, 167)
			l:text(if new == 1 then "ON" else "OFF", x + 42, y + 1, 168, if new == 1 then GOOD else DIM)
		end
		if new ~= value then
			Settings[o.id] = new
			changed = true
			Sfx.play("hover")
		end
	end
	if press(l, "reset", "RESET TO DEFAULT", cx - 150, 228, 146, 26, SLATE, 160) then
		for _, o in Options do
			Settings[o.id] = o.default
		end
		changed = true
	elseif press(l, "back", "BACK", cx + 4, 228, 146, 26, GOOD, 160) then
		Menu.open(if inRun() then "pause" else "")
	end
end

-- One tab per character, in Cores.Order. Returns the one you switched to by clicking or with the bumpers.
local function tabs(l: any, current: string, data: any, levels: boolean): string?
	local order = {} -- nobody you have not found
	for _, id in Game.Cores.Order do
		if Game.has(id) then
			table.insert(order, id)
		end
	end
	local n, picked = #order, nil :: string?
	local small = n > 5 -- smaller faces, so six or more still show their names
	local gap = if small then 2 else 4
	local tw = math.min(116, 460 / n)
	for i, id in order do
		local x, w = math.floor(Draw.width / 2 - 228 + (i - 1) * tw), math.floor(tw - gap)
		local over, click = button("tab" .. id, x, 38, w, 32)
		local on, color = id == current, Game.color(id)
		l:panel(x, 38, w, 32, 160, if on then color elseif over then WHITE else LINE, if on then color:Lerp(INK, 0.75) else nil)
		l:sprite("face_" .. id, x + (if small then 11 else 17), 54, 166, { scale = if small then 0.6 else 0.8, skin = data.wearing[id] })
		local tx, name = x + (if small then 21 else 33), Game.Cores[id].name
		while #name > 1 and tx + Draw.textWidth(name) > x + w - 1 do
			name = name:sub(1, -2)
		end
		l:text(name, tx, if levels then 45 else 51, 168, if on then color else DIM)
		if levels then
			local level = Game.Progress.level(data.xp[id])
			l:text(if small then `LV {level}` else `LEVEL {level}`, tx, 57, 168, if on then TEXT else DIM)
		end
		if click then
			picked = id
		end
	end
	if turned ~= 0 and not picked then
		picked = order[((table.find(order, current) or 1) - 1 + turned) % n + 1]
		Sfx.play("switch")
	end
	return picked
end

local partsCore, partsSlot = "Fire", "core"

function Menu.openParts(core: string)
	partsCore, partsSlot = core, "core"
	Menu.open("parts")
end

-- In a run the same page opens for your own gun, to look at but not change.
function Menu.toggleBuild()
	if not inRun() then
		return
	elseif overlay == "parts" then
		Menu.open("")
	elseif overlay ~= "" or Menu.current() == "" then
		partsCore, partsSlot = Game.state.core, "core"
		Menu.open("parts")
	end
	Sfx.play("ui")
end

-- The workbench: your gun with four slots around it, and every part that fits the chosen slot.
local function partsPage(l: any)
	local looking = inRun()
	backdrop(l, weapon(if looking then Game.state.core else partsCore) .. (if looking then " SETUP" else " PARTS"))
	local Parts, P, data = Game.Parts, Game.Progress, Game.progress
	local cx, now = Draw.width / 2, os.clock()
	if textButton(l, "back", "BACK", 239, GOOD) then
		Menu.open(if looking then "pause" else "")
		return
	end
	if not data then
		l:text("LOADING...", cx, 120, 168, DIM, { align = "c" })
		return
	end
	if looking then
		partsCore = Game.state.core
		local color = Game.color(partsCore)
		l:panel(cx - 228, 38, 456, 32, 160, color, color:Lerp(INK, 0.8))
		l:sprite("face_" .. partsCore, cx - 211, 54, 166, { scale = 0.8, skin = Game.skin(partsCore) })
		l:text(`{Game.Cores[partsCore].name}, LEVEL {P.level(data.xp[partsCore])}`, cx - 194, 45, 168, color)
		l:text("PARTS CAN ONLY BE CHANGED BETWEEN RUNS, ON THE MAIN SCREEN", cx - 194, 57, 168, TEXT)
	end
	if not looking then
		partsCore = tabs(l, partsCore, data, true) or partsCore
	end
	local core, color = partsCore, Game.color(partsCore)
	local loadout = data.loadout[core]
	local level, into, need = P.level(data.xp[core])

	-- the gun
	local x, y = cx - 228, 75
	local gx, gy = x + 111, y + 46
	l:panel(x, y, 222, 92, 160, color, hex("#1d182a"))
	for i = 1, 8 do
		l:rect(x + 3, y + i * 10, 216, 1, hex("#2a2338"), 164)
	end
	l:sprite("glow", gx, gy, 164, { sx = 2.6, sy = 1.3, tint = color, alpha = 0.45 })
	GunArt.draw(l, core, loadout, gx, gy + math.floor(math.sin(now * 2) * 2), 165, {})
	for _, slot in Parts.Slots do
		local left, up = slot.id == "core" or slot.id == "grip", slot.id == "core" or slot.id == "barrel"
		local sx, sy = if left then x + 5 else x + 189, if up then y + 5 else y + 59
		local id = loadout[slot.id]
		local locked = level < slot.level
		local over, click = button("slot" .. slot.id, sx, sy, 28, 28)
		local on = partsSlot == slot.id
		local edge = if id then Game.rarityColor(data.parts[id]) elseif on then WHITE else hex("#6d6486")
		local a = GunArt.anchor[core] and GunArt.anchor[core][slot.id] or { 0, 0 }
		l:line(sx + (if left then 28 else 0), sy + 14, gx + a[1], gy + a[2], 1, if on then WHITE else edge, 170, if on then 0.9 else 0.45)
		l:panel(sx, sy, 28, 28, 171, if on and math.sin(now * 7) > 0 then WHITE else edge, if over then hex("#2c2440") else nil)
		if id then
			l:sprite("glow", sx + 14, sy + 14, 176, { scale = 0.4, tint = edge, alpha = 0.8 })
			l:sprite(partIcon(id), sx + 14, sy + 14, 177)
		else
			if locked then
				l:sprite("lock", sx + 14, sy + 9, 177)
				l:text(`LV{slot.level}`, sx + 14, sy + 17, 178, DIM, { align = "c" })
			else
				l:text("+", sx + 14, sy + 11, 177, DIM, { align = "c" })
			end
		end
		l:text(slotName(core, slot), if left then sx + 32 else sx - 4, if up then sy + 1 else sy + 20, 177, if on then WHITE else DIM, { align = if left then "l" else "r" })
		for _, part in Parts.list(slot.id, core) do
			if Game.fresh[part] and not looking then -- something in here you have not looked at
				local up_ = math.floor(math.abs(math.sin(now * 5)) * 2)
				l:panel(if left then sx + 21 else sx - 4, sy - 4 - up_, 11, 12, 180, GOLD, hex("#5a4410"))
				l:text("!", if left then sx + 27 else sx + 2, sy - 2 - up_, 186, WHITE, { align = "c" })
				break
			end
		end
		if click then
			partsSlot = slot.id
		end
	end

	-- the parts that fit
	local slot = Parts.slot(partsSlot)
	local locked = level < slot.level
	local list = Parts.list(partsSlot, core)
	local owned, show = 0, loadout[partsSlot]
	-- A few parts get a row each. The long lists go in two columns, so all of them fit and nothing has to scroll.
	local small = #list > 4
	local cols = if small then 2 else 1
	local rx, rw, rh = cx + 2, if small then 112 else 226, if small then math.floor(148 / math.ceil(#list / 2)) else 37
	for i, id in list do
		local part, rarity, known = Parts.get(id), data.parts[id] or 0, Game.known(id)
		local bx, ry = rx + (i - 1) % cols * (rw + 2), 88 + (i - 1) // cols * rh
		local h = rh - (if small then 1 else 3)
		local mid = ry + math.floor(h / 2)
		local tone = Game.rarityColor(rarity)
		local equipped = loadout[partsSlot] == id
		local over, click = button("part" .. id, bx, ry, rw, h)
		if rarity > 0 then
			owned += 1
		end
		if over then
			show = id
			Game.fresh[id] = nil
		end
		l:panel(bx, ry, rw, h, 160, if equipped then GOLD elseif over then WHITE else tone, tone:Lerp(INK, if over then 0.7 else 0.84))
		if known then
			l:sprite("glow", bx + (if small then 16 else 19), mid, 164, { scale = if small then 0.42 else 0.5, tint = tone, alpha = if over then 1 else 0.7 })
			local sweep = (now * 0.35 + i * 0.3) % 2
			if rarity >= 3 and sweep < 1 then
				l:rect(bx + 3 + (rw - 10) * sweep, ry + 2, 4, h - 4, WHITE, 165, 0.12)
			end
		end
		l:sprite(partIcon(id), bx + (if small then 16 else 19), mid, 167, if known then { scale = if over and not small then 1.15 else 1 } else { tint = Color3.new(0, 0, 0), alpha = 0.7 })
		local note = if equipped then "EQUIPPED" elseif not known or looking then "" elseif locked then `LEVEL {slot.level}` elseif Game.fresh[id] then "NEW" elseif over then "EQUIP" else ""
		if small then
			local lines = if known then Draw.wrap(part.name, rw - 37) else { "???" }
			for k, line in lines do
				l:text(line, bx + 34, mid - (if known then 2 else 0) - math.floor(#lines * 9 / 2) + (k - 1) * 9, 168, if known then tone:Lerp(WHITE, 0.5) else hex("#6d6486"))
			end
			if equipped or note == "NEW" then
				l:text(if equipped then "ON" else note, bx + rw - 4, ry + h - 11, 169, GOLD, { align = "r" })
			end
		else
			l:text(if known then part.name else "???", bx + 38, ry + 8, 168, if known then tone:Lerp(WHITE, 0.5) else hex("#6d6486"))
			l:text(if known then Parts.Rarities[math.max(1, rarity)].name else "NOT FOUND YET", bx + 38, ry + 20, 168, if known then tone else hex("#5a5270"))
			l:text(note, bx + rw - 7, ry + 8, 168, if locked then BAD else GOLD, { align = "r" })
		end
		for k = 1, if known then 4 else 0 do -- how far this part has come
			l:rect(if small then bx + 34 + (k - 1) * 7 else bx + rw - 34 + (k - 1) * 7, if small then ry + h - 7 else ry + 22, 5, if small then 3 else 4, if k <= rarity then Game.rarityColor(math.max(k, rarity)) else hex("#3a3448"), 168)
		end
		if click and rarity > 0 and not locked and not looking then
			Menu.send("equip", core, partsSlot, if equipped then nil else id)
			Sfx.play(if equipped then "ui" else "snap")
		end
	end
	l:text(if locked then `{slotName(core, slot)}: OPENS AT LEVEL {slot.level}, YOU ARE {level}` else slotName(core, slot), rx, 77, 168, if locked then BAD else TEXT)
	l:text(`{owned}/{#list} FOUND`, rx + 225, 77, 168, DIM, { align = "r" })

	-- what the hovered or equipped part does
	l:panel(x, 170, 222, 66, 160, if show then Game.rarityColor(data.parts[show] or 0) else hex("#4a3f6b"))
	if show and not Game.known(show) then
		l:text("???", x + 111, 188, 168, DIM, { align = "c", size = 2 })
		l:text("YOU HAVE NOT FOUND THIS ONE YET.", x + 111, 212, 168, DIM, { align = "c" })
	elseif show then
		local part, rarity = Parts.get(show), data.parts[show] or 0
		local base = if part.core then Parts.CoreRarity else 1
		for k, line in Draw.wrap(part.name, 92) do
			l:text(line, x + 7, 167 + k * 9, 168, Game.rarityColor(math.max(rarity, base)))
		end
		for k, line in Draw.wrap(part.desc, 92) do
			l:text(line, x + 7, 186 + k * 9, 168, DIM)
		end
		statLines(l, Tip.partLines(show, math.max(rarity, base), core), x + 106, 176, 112, 168, "l")
		local worn = loadout[partsSlot]
		if rarity > 0 and worn and worn ~= show and not part.core then
			l:text("INSTEAD OF", x + 106, 215, 168, DIM)
			l:text(Parts.get(worn).name, x + 106, 224, 168, Game.rarityColor(data.parts[worn]))
		end
	else
		l:text("BOSSES DROP GUN PARTS.", x + 111, 186, 168, TEXT, { align = "c" })
		l:text("BETTER COPIES REPLACE WORSE ONES.", x + 111, 198, 168, DIM, { align = "c" })
		l:text("LEVELS UNLOCK SLOTS AND IMPROVE LUCK.", x + 111, 210, 168, DIM, { align = "c" })
	end
	-- what the next level brings, and the way to the next slot
	local topped = level >= P.MaxLevel
	l:text(if topped then "MAX LEVEL" else `LEVEL {level + 1} IN {need - into} XP`, x + 1, 240, 168, DIM)
	if not topped then
		local opens = P.nextSlot(level)
		local reward = if opens and opens.level == level + 1 then `{slotName(core, opens)} SLOT` elseif (level + 1) % P.LevelPartEvery == 0 then "RARE PART" else nil
		l:text(if reward then `+{reward}` else `+{P.LevelTickets} TICKETS`, x + 1, 250, 168, GOLD)
	end
	l:rect(x - 1, 260, 142, 6, Color3.new(0, 0, 0), 160)
	l:rect(x, 261, 140, 4, hex("#3a3448"), 161)
	l:rect(x, 261, 140 * (if topped then 1 else into / need), 4, hex("#7fdcff"), 162)
	road(l, core, cx + 70, 239, 152, 162, level, if topped then 0 else into / need)
end

---------------------------------------------------------------- skins

local skinCore, trying = "Fire", nil :: string? -- trying: the skin being previewed
local buying, buyingAt = nil :: string?, -9 -- skin waiting for a second click, so nobody spends tickets by accident
local crate, crateAt = nil :: any, -9 -- what the last crate held and when it opened

function Menu.openSkins(core: string)
	skinCore, trying, crate, buying = core, Game.skin(core), nil, nil
	Menu.open("skins")
end

function Menu.crateOpened(d: any)
	crate, crateAt, burstPlayed = d, os.clock(), false
	Sfx.play("rattle")
end

local function crateScreen(l: any)
	local t = os.clock() - crateAt
	local skin = Game.Skins.get(crate.skin)
	local tone = if skin then hex(Game.Skins.Rarities[skin.rarity].color) else hex("#ff8ad0")
	l:rect(0, 0, Draw.width, Draw.height, INK, 190, 0.86)
	l.lift = 100 -- the chest was drawn for a lower layer
	chestIntro(l, t, tone)
	l.lift = 0
	if t > 1.02 and not burstPlayed then
		burstPlayed = true
		Sfx.play("burst")
		Sfx.play(if not skin then "coin" else ({ "drop_rare", "drop_epic", "drop_legendary" })[skin.rarity])
	end
	if t < 1.4 then
		return
	end
	local cx, now = Draw.width / 2, os.clock()
	local grow = math.min(1, (t - 1.4) / 0.2)
	for i = 1, 10 do
		local a = i * 36 + now * 25
		l:sprite("ray", cx + math.cos(math.rad(a - 90)) * 70, 118 + math.sin(math.rad(a - 90)) * 70, 250, { rot = a, sy = 0.6 * grow, sx = 0.7, tint = if i % 2 == 0 then tone else WHITE, alpha = 0.4 })
	end
	if skin then
		World.body(l, skin.core, "taunt", math.floor(now * 10) % 8 + 1, nil, cx, 118, 260, { scale = 2.4 * grow, skin = skin.id })
		l:text(skin.name, cx, 178, 270, tone:Lerp(WHITE, 0.4), { align = "c", size = 2 })
		l:text(if crate.duplicate then `ALREADY OWNED: +{crate.duplicate} TICKETS` else `{Game.Skins.Rarities[skin.rarity].name} SKIN FOR {Game.Cores[skin.core].name}`, cx, 200, 270, tone, { align = "c" })
	else
		l:sprite("ticket", cx, 118, 260, { scale = 4 * grow, rot = math.sin(now * 3) * 6 })
		l:text(`+{crate.tickets} TICKETS`, cx, 178, 270, tone:Lerp(WHITE, 0.4), { align = "c", size = 2 })
	end
	l:text(if math.floor(now * 2) % 2 == 0 then `{if Input.mode == "gamepad" then "PRESS A" else verb()} TO CONTINUE` else "", cx, 244, 270, DIM, { align = "c" })
	if t > 1.9 and (Input.click or Input.accept) then
		if skin and not crate.duplicate then
			skinCore, trying = skin.core, skin.id
		end
		crate = nil
		screenAt = now
	end
end

local function skinsPage(l: any)
	backdrop(l, "SKINS")
	local S, P, data = Game.Skins, Game.Progress, Game.progress
	local cx, now = Draw.width / 2, os.clock()
	if textButton(l, "back", "BACK", 239, GOOD) and not crate then
		Menu.open("")
		return
	end
	if not data then
		l:text("LOADING...", cx, 120, 168, DIM, { align = "c" })
		return
	end
	local other = tabs(l, skinCore, data, false)
	if other and not crate then
		skinCore, trying, buying = other, data.wearing[other], nil
	end
	local core, color = skinCore, Game.color(skinCore)
	local tryTone = if S.get(trying) then hex(S.Rarities[S.get(trying).rarity].color) else color
	-- on stage
	local x, y = cx - 228, 75
	l:panel(x, y, 190, 126, 160, tryTone, hex("#1d182a"))
	for i = 1, 8 do
		local a = i * 45 + now * 14
		l:sprite("ray", x + 95 + math.cos(math.rad(a - 90)) * 28, y + 62 + math.sin(math.rad(a - 90)) * 28, 163, { rot = a, sy = 0.28, sx = 0.6, tint = tryTone, alpha = 0.3 })
	end
	l:sprite("glow", x + 95, y + 62, 164, { scale = 1.7, tint = tryTone, alpha = 0.6 })
	l:sprite("disc", x + 95, y + 114, 164, { sx = 1.6, sy = 0.25, tint = Color3.new(0, 0, 0), alpha = 0.5 })
	local show = now % 6
	local anim, frame = "idle", math.floor(now * 6) % 6 + 1
	if show < 1.6 then
		anim, frame = "taunt", math.floor(show * 10) % 8 + 1
	elseif show > 3.4 then
		anim, frame = "run", math.floor(now * 13) % 8 + 1
	end
	World.body(l, core, anim, frame, nil, x + 95, y + 68, 168, { scale = 2.6, skin = trying })
	-- tickets and crates
	l:sprite("ticket", x + 11, 217, 168)
	l:text(if P.tickets(data) >= 1000 then `{P.tickets(data)}` else `{P.tickets(data)} TICKETS`, x + 26, 213, 168, hex("#ff8ad0"))
	local crates = P.crates(data)
	local cClick = press(l, "crate", if crates > 0 then `OPEN CRATE ({crates})` else "NO CRATES", x + 90, 205, 100, 26, if crates == 0 then hex("#3a3448") elseif math.sin(now * 6) > 0 then GOLD else hex("#a8700f"), 160)
	if crates == 0 then
		l:text("BEAT A NIGHTMARE", x + 1, 243, 168, DIM)
		l:text("CHAPTER FOR A CRATE", x + 1, 253, 168, DIM)
	end
	l:text("BOSSES PAY TICKETS", cx + 227, 248, 168, DIM, { align = "r" })
	if cClick and not crate then
		if crates > 0 then
			Menu.send("openCrate")
		else
			Sfx.play("deny")
		end
	end
	-- the rack
	if now - buyingAt > 4 then
		buying = nil
	end
	local rows: { any } = { { name = "ORIGINAL", rarity = 0 } }
	for _, s in S.of(core) do
		table.insert(rows, s)
	end
	local rx, rw = cx - 32, 260
	for i, s in rows do
		local ry = 75 + (i - 1) * 30
		local owned = s.id == nil or data.skins[s.id]
		local worn = data.wearing[core] == s.id
		local tone = if s.id then hex(S.Rarities[s.rarity].color) else color
		local over, click = button("skin" .. i, rx, ry, rw, 27)
		if over and not crate then
			trying = s.id
		end
		l:panel(rx, ry, rw, 27, 160, if worn then GOLD elseif over then WHITE else tone, tone:Lerp(INK, if over then 0.7 else 0.84))
		l:sprite("face_" .. core, rx + 16, ry + 13, 166, { scale = 0.75, skin = s.id })
		l:text(s.name, rx + 34, ry + 5, 168, tone:Lerp(WHITE, 0.5))
		l:text(if s.id then S.Rarities[s.rarity].name else "FREE", rx + 34, ry + 15, 168, tone)
		local pass = s.id and S.robux[s.id]
		local price = if s.id then S.Rarities[s.rarity].tickets else 0
		if owned then
			l:text(if worn then "WEARING" else "WEAR", rx + rw - 8, ry + 10, 168, if worn then GOLD elseif over then WHITE else DIM, { align = "r" })
		elseif pass then
			l:text("BUY WITH ROBUX", rx + rw - 8, ry + 10, 168, GOOD, { align = "r" })
		else
			local short = price - P.tickets(data)
			if buying == s.id then
				l:text(if now % 0.5 < 0.3 then `{verb()} AGAIN TO BUY` else "", rx + rw - 30, ry + 10, 168, GOLD, { align = "r" })
			elseif short > 0 and over then
				l:text(`{short} MORE TO GO`, rx + rw - 30, ry + 10, 168, BAD, { align = "r" })
			else
				l:text(`{price}`, rx + rw - 30, ry + 10, 168, if short <= 0 then hex("#ff8ad0") else SLATE, { align = "r" })
			end
			l:sprite("ticket", rx + rw - 16, ry + 13, 168, { tint = if short <= 0 then WHITE else hex("#8a80a8") })
		end
		if click and not crate then
			if owned then
				Menu.send("wearSkin", core, s.id)
				Sfx.play("snap")
			elseif pass then
				game:GetService("MarketplaceService"):PromptGamePassPurchase(game:GetService("Players").LocalPlayer, pass)
			elseif P.tickets(data) >= price then
				if buying == s.id then
					Menu.send("buySkin", s.id)
					Menu.send("wearSkin", core, s.id)
					Sfx.play("buy")
					buying = nil
				else
					buying, buyingAt = s.id, now
				end
			else
				Sfx.play("deny")
			end
		end
	end
	if crate then
		crateScreen(l)
	end
end

local function controlsPage(l: any)
	backdrop(l, "CONTROLS")
	local cx = Draw.width / 2
	local column = if Input.mode == "touch" then 4 elseif Input.mode == "gamepad" then 3 else 2
	local step = math.min(15, 172 // #Input.guide)
	for i, row in Input.guide do
		local y = 38 + (i - 1) * step
		l:rect(cx - 150, y, 300, step, if i % 2 == 0 then PLUM else hex("#262036"), 160)
		l:text(row[1], cx - 142, y + step // 2 - 3, 168, TEXT)
		l:text(row[column], cx + 142, y + step // 2 - 3, 168, GOLD, { align = "r" })
	end
	l:text(if inRun() and Game.Cores[Game.state.core].melee then "EVERY HIT FILLS THE RAGE BAR. FULL, HE STOPS HOLDING BACK" else "RELOAD: PRESS IT AGAIN IN THE GOLD WINDOW FOR A BOOST", cx, 214, 168, GOOD, { align = "c" })
	if press(l, "back", "BACK", cx - 73, 230, 146, 26, GOOD, 160) then
		Menu.open(if inRun() then "pause" else "")
	end
end

---------------------------------------------------------------- training

-- Asked once, before the very first run.
local function firstPage(l: any)
	backdrop(l, "FIRST TIME HERE?")
	local core = Menu.selected()
	local cx, now, color = Draw.width / 2, os.clock(), Game.color(core)
	asked = true
	l:text("THERE IS A TRAINING FLOOR. NOTHING IN IT CAN KILL YOU FOR LONG", cx, 40, 168, TEXT, { align = "c", alpha = enter(0.05) })
	for i, d in { { "learn", "SHOW ME HOW", "ABOUT 2 MINUTES", GOLD }, { "skip", "SKIP IT", "STRAIGHT TO CHAPTER 1", SLATE } } do
		local x, y, w, h = cx - 206 + (i - 1) * 210, 60 + (1 - enter(i * 0.06)) * 30, 202, 164
		local over, click = button(d[1], x, 60, w, h)
		y -= if over then 3 else 0
		l:panel(x, y, w, h, 160, if over then WHITE else d[4], if over then LIT else PLUM)
		l:rect(x + 2, y + 2, w - 4, 104, (if i == 1 then GOLD else color):Lerp(INK, if over then 0.72 else 0.82), 164)
		l:sprite("glow", x + w / 2, y + 60, 165, { scale = 1.6, tint = if i == 1 then GOLD else color, alpha = 0.5 })
		if i == 1 then
			World.body(l, core, "taunt", math.floor(now * 9) % 8 + 1, Game.loadout(core).core, x + 58, y + 62, 168, { scale = 1.7, skin = Game.skin(core) })
			l:sprite("Dummy_move", x + 144, y + 62, 168, { frame = math.floor(now * 5) % 6 + 1, scale = 1.7, flip = true })
		else
			World.body(l, core, "run", math.floor(now * 13) % 8 + 1, Game.loadout(core).core, x + 48, y + 62, 169, { scale = 1.7, skin = Game.skin(core) })
			for k = 1, 3 do
				l:sprite("Chaser_move", x + 90 + k * 26, y + 66 + k % 2 * 10, 168 + k % 2, { frame = math.floor(now * 9 + k) % 6 + 1, scale = 1.1, flip = true })
			end
		end
		l:text(d[2], x + w / 2, y + 117, 170, if over then WHITE else TEXT, { align = "c", size = 2 })
		l:text(d[3], x + w / 2, y + 141, 170, if i == 1 then GOLD else DIM, { align = "c" })
		if click then
			Menu.open("")
			insertCoin(core, i == 1)
		end
	end
	l:text("IT STAYS ON THE MAIN MENU, UNDER TRAINING", cx, 240, 168, DIM, { align = "c" })
end

local prize = 0
-- Out of the training floor, by its last door. tickets: 0 if it was not the first time.
function Menu.trained(tickets: number)
	prize, chapter, nightmare, placed, asked = tickets, 1, false, true, true
	overlay = "trained"
	Sfx.play("win")
end

local function trainedPage(l: any)
	backdrop(l, "YOU'RE READY")
	local core = Menu.selected()
	local cx, now, color = Draw.width / 2, os.clock(), Game.color(core)
	l:text("AS READY AS ANYBODY EVER IS", cx, 38, 168, DIM, { align = "c", alpha = enter(0.05) })
	for i = 1, 12 do
		local a = i * 30 + now * 14
		l:sprite("ray", cx - 140 + math.cos(math.rad(a - 90)) * 44, 128 + math.sin(math.rad(a - 90)) * 44, 161, { rot = a, sy = 0.45, sx = 0.7, tint = if i % 2 == 0 then color else GOLD, alpha = 0.45 })
	end
	l:sprite("disc", cx - 140, 176, 162, { sx = 1.6, sy = 0.28, tint = Color3.new(0, 0, 0), alpha = 0.5 })
	World.body(l, core, "taunt", math.floor(now * 10) % 8 + 1, Game.loadout(core).core, cx - 140, 128, 166, { scale = 2.5, skin = Game.skin(core) })
	-- the rest of what there is to know
	for i, row in {
		{ "map_boss", "A CHAPTER IS 5 FLOORS. EVERY FLOOR ENDS WITH A BOSS" },
		{ "chest", "ITEMS AND SCRAP ARE GONE AFTER A RUN. PARTS, LEVELS AND TICKETS STAY" },
		{ "lock", `LEVEL {Game.Progress.nextSlot(0).level} OPENS THE FIRST SLOT ON YOUR GUN` },
	} do
		local y = 58 + (i - 1) * 38 + (1 - enter(0.1 + i * 0.1)) * 20
		l:panel(cx - 50, y, 276, 34, 160, LINE, PLUM)
		l:sprite(row[1], cx - 32, y + 16, 168, { scale = if row[1] == "chest" then 0.8 else 1.5 })
		local lines = Draw.wrap(row[2], 230)
		for k, line in lines do
			l:text(line, cx - 12, y + 14 - #lines * 4.5 + (k - 1) * 10, 168, TEXT)
		end
	end
	if prize > 0 and enter(0.6) > 0 then
		l:panel(cx + 36, 176, 104, 22, 160, hex("#ff8ad0"), hex("#3a1a30"))
		l:sprite("ticket", cx + 52, 187, 168)
		l:text(`+{prize} TICKETS`, cx + 68, 184, 168, hex("#ff8ad0"))
	end
	if press(l, "back", "MAIN MENU", cx - 228, 214, 146, 30, SLATE, 160) then
		Menu.open("")
	elseif press(l, "play", "PLAY CHAPTER 1", cx - 76, 214, 304, 30, if now % 0.8 < 0.4 then GOLD else GOLD:Lerp(WHITE, 0.35), 160, true) then
		Menu.open("")
		insertCoin(core, false)
	end
end

---------------------------------------------------------------- which screen is open

Menu.key = 0
function Menu.current(): string
	local s, phase = Game.state, Game.phase.phase
	if overlay ~= "" and (Game.playing() or OUTSIDE[overlay] and phase ~= "results") then
		return overlay
	end
	if phase == "results" then
		if not Menu.results or Clock.now() <= Game.lootUntil then
			return ""
		end
		local more = waiting()
		return if more and resultsFor == Menu.results and (hurry or os.clock() - Menu.resultsAt > SHOWN) then more else "results"
	elseif not s or not s.core or phase == "lobby" or (inserted and os.clock() - insertedAt < DIVE + 0.75) then
		return "arcade"
	elseif phase == "clear" and (s.choice or #Game.opened > 0) and not s.down and Clock.now() > math.max(Game.lootUntil, Game.phaseAt + (if Game.phase.kind == "boss" then 1.6 else 0.7)) then
		return waiting() or "choice"
	elseif phase == "clear" and Game.phase.kind == "shop" and Game.shopOpen then
		return "shop"
	end
	return ""
end

-- Where a gamepad starts on each screen.
local START: { [string]: string } = {
	arcade = "coin", choice = "card1", shop = "shop1", results = "again", pause = "resume", settings = "slider" .. Options[1].id, controls = "back", quit = "no", offer = "look", milestone = "nice", first = "learn", trained = "play", parts = "slotcore", skins = "skin1", book = "entry1",
}

-- Blinking corners around the button a gamepad is on.
local function brackets(l: any)
	local b = nil
	for _, x in buttons do
		b = if x.id == focus then x else b
	end
	if Input.mode ~= "gamepad" or not b or focus == "coin" or focus == "gun" or focus == "body" or crate then
		return
	end
	local grow = if os.clock() % 0.5 < 0.25 then 2 else 3
	for _, dx in { -1, 1 } do
		for _, dy in { -1, 1 } do
			local x, y = b.x + dx * (b.w / 2 + grow), b.y + dy * (b.h / 2 + grow)
			for i, c in { INK, GOLD } do
				local o, long, thick = 2 - i, if i == 1 then 9 else 7, if i == 1 then 4 else 2
				l:rect(if dx < 0 then x - o else x - long + o, if dy < 0 then y - o else y - thick + o, long, thick, c, 286 + i)
				l:rect(if dx < 0 then x - o else x - thick + o, if dy < 0 then y - o else y - long + o, thick, long, c, 286 + i)
			end
		end
	end
end

-- Pages of the main menu change behind a blocky diagonal wipe.
local function wipe(l: any)
	local t = (os.clock() - wipeAt) / 0.3
	if t >= 1 then
		return
	end
	local size = 30
	local across, down = math.ceil(Draw.width / size), math.ceil(Draw.height / size)
	for i = 0, across do
		for j = 0, down do
			local k = math.clamp(1.5 + (i + j) / (across + down) * 1.5 - t * 3, 0, 1)
			k = math.floor(k * 5 + 0.5) / 5
			if k > 0 then
				l:rect(i * size + size * (1 - k) / 2, j * size + size * (1 - k) / 2, size * k, size * k, INK, 285)
			end
		end
	end
end

function Menu.draw(l: any)
	-- The run ended while a pause page was open.
	if overlay ~= "" and not Game.playing() and (not OUTSIDE[overlay] or Game.phase.phase == "results") then
		overlay = ""
	end
	local now = Menu.current()
	-- An answer only counts for the choice in front of you: the training floor and the real run number theirs alike.
	local waiting = Game.state and Game.state.choice
	if not waiting or waiting.id ~= sentId then
		sentId = nil
	end
	if not waiting then
		seenChest = nil
	end
	-- A new offer counts as a new screen, so it animates in and ignores leftover clicks.
	local key = now
	if now == "choice" or now == "offer" then
		key = "choice:" .. Game.state.choice.id
	elseif now == "milestone" then
		key = if Game.opened[1].who then "who:" .. Game.opened[1].core else "slot:" .. Game.opened[1].slot
	end
	if key ~= screen then
		-- Only between full pages: in a run the game should come back at once.
		if screen ~= "" and now ~= "" and not Game.playing() and now ~= "results" then
			wipeAt = os.clock()
		end
		screen, screenAt = key, os.clock()
		if now == "results" then
			if resultsFor ~= Menu.results then
				resultsFor, Menu.resultsAt, after, hurry, tallied = Menu.results, screenAt, nil, false, 0
			end
			screenAt = Menu.resultsAt -- coming back to it does not play it again
		elseif now == "offer" or now == "milestone" then
			quietUntil = os.clock() + 0.6
		end
		if now == "choice" and Game.state.choice.chest and Game.state.choice.id ~= seenChest then
			introAt, burstPlayed, seenChest = screenAt, false, Game.state.choice.id
		else
			introAt = -9
		end
		replacing, hovered, focus, tallied = nil, "", START[now] or "", if now == "results" then tallied else 0
		if Input.mode == "touch" then
			Input.pointer = Vector2.new(-99, -99) -- the last tap belongs to the old screen
		end
	end
	Game.menuOpen = now ~= ""
	l.zoom = 1
	lastButtons, buttons = buttons, {}
	navigate()
	if now == "arcade" then
		arcade(l)
	elseif now == "choice" then
		choice(l)
		Lessons.overCards(l)
	elseif now == "offer" then
		offer(l)
	elseif now == "milestone" then
		(if Game.opened[1].who then joined else milestone)(l)
	elseif now == "first" then
		firstPage(l)
	elseif now == "trained" then
		trainedPage(l)
	elseif now == "shop" then
		shop(l)
	elseif now == "results" then
		results(l)
	elseif now == "pause" then
		pausePage(l)
	elseif now == "settings" then
		settingsPage(l)
	elseif now == "parts" then
		partsPage(l)
	elseif now == "skins" then
		skinsPage(l)
	elseif now == "book" then
		if Book.page(l, { button = button, press = press, backdrop = backdrop, turned = turned }) then
			Menu.open(if inRun() then "pause" else "")
		end
	elseif now == "controls" then
		controlsPage(l)
	elseif now == "quit" then
		quitPage(l)
	end
	if now == "arcade" and os.clock() - noticeAt < 3 then
		local wide = Draw.textWidth(noticeText) + 20
		l:panel(math.floor(Draw.width / 2 - wide / 2), 120, wide, 20, 270, noticeTone)
		l:text(noticeText, Draw.width / 2, 126, 276, WHITE, { align = "c" })
	end
	if now == "" then
		Menu.resetArcade()
	end
	if now ~= "" then
		brackets(l)
		wipe(l)
	end
	Menu.key, turned = 0, 0
	if now ~= "" and Input.mode == "keyboard" then
		l:sprite("pointer", Input.pointer.X + 5, Input.pointer.Y + 7, 290)
	end
end

function Menu.introStart(): number
	return introAt
end

function Menu.press(i: number)
	if os.clock() - screenAt > 0.3 then
		Menu.key = i
	end
end

return Menu
