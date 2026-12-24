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
local Options = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Options"))
local hex = Draw.hex

local Menu = { send = function(_name: string, ...: any) end, results = nil :: any, resultsAt = 0 }
local INK, TEXT, DIM, GOLD, BAD, GOOD = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0"), hex("#ffc93c"), hex("#ff3d55"), hex("#4fd06b")
local WHITE = Color3.new(1, 1, 1)
local chapter, nightmare = 1, false -- where the next coin takes you
local wantFocus: string? = nil -- button a gamepad should start on
local hovered = ""
local focus = 1 -- gamepad selection
local buttons: { any } = {}
local lastButtons: { any } = {}
local screen, screenAt = "", 0
local introAt, INTRO = -9, 1.55 -- chest opening: when it started and how long until the cards land
local sentId: number? = nil -- the choice we already answered

---------------------------------------------------------------- buttons

-- Registers a clickable area. Returns (hovering, clicked).
local function button(id: string, x: number, y: number, w: number, h: number): (boolean, boolean)
	table.insert(buttons, { id = id, x = x + w / 2, y = y + h / 2, slider = id:sub(1, 6) == "slider" or id == "coin" })
	if wantFocus == id then
		focus, wantFocus = #buttons, nil
	end
	local p = Input.pointer
	local over = p.X >= x and p.X <= x + w and p.Y >= y and p.Y <= y + h
	if Input.mode == "gamepad" then
		over = lastButtons[focus] ~= nil and lastButtons[focus].id == id
	end
	if over and hovered ~= id then
		hovered = id
		Sfx.play("hover")
	end
	local clicked = false
	-- Short lock so a held trigger doesn't choose something the instant a screen appears.
	if os.clock() - screenAt > 0.3 then
		clicked = if Input.mode == "gamepad" then over and Input.accept else over and Input.click ~= nil
	end
	if clicked then
		Sfx.play("ui")
	end
	return over, clicked
end

local function navigate()
	local nav = Input.nav
	local from = lastButtons[focus]
	if not from then
		focus = 1
		return
	end
	if nav and not (from.slider and nav.X ~= 0) then
		local best, bestD = nil, math.huge
		for i, b in lastButtons do
			local dx, dy = b.x - from.x, b.y - from.y
			local ahead = dx * nav.X + dy * nav.Y
			if i ~= focus and ahead > 2 then
				local d = ahead + 2.5 * math.abs(dx * nav.Y + dy * nav.X)
				if d < bestD then
					best, bestD = i, d
				end
			end
		end
		focus = best or focus
	end
end

---------------------------------------------------------------- arcade menu

local inserted: string? = nil -- the coin on its way into the slot
local insertedAt = 0
local coinSent = false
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

function Menu.resetArcade()
	inserted, coinSent = nil, false
end

-- A line of text over the main screen for a few seconds.
local noticeText, noticeAt = "", -9
function Menu.notice(text: string)
	noticeText, noticeAt = text, os.clock()
end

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

local function drawCoin(l: any, core: string, x: number, y: number, z: number, spin: number, scale: number, tall: number?)
	local high = tall or scale
	local c = math.cos(spin)
	local thin = math.max(0.1, math.abs(c))
	-- A stack of darker copies gives the coin an edge while it turns.
	local edge = Game.color(core):Lerp(INK, 0.55)
	local side = math.sin(spin) * 4 * scale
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

	-- room behind the machine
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
		local c, color = Game.Cores[pickId], Game.color(pickId)
		l:rect(sx, sy, 38, sh, color:Lerp(INK, 0.72), 16)
		l:sprite(pickId .. "_run", sx + 19, sy + 34, 20, { frame = math.floor(now * 13) % 8 + 1, skin = Game.skin(pickId) })
		local y = sy + 3
		local function lines(text: string, tint: Color3)
			for _, line in Draw.wrap(text, 114) do
				l:text(line, sx + 42, y, 20, tint)
				y += 9
			end
		end
		lines(c.name, color)
		lines(c.tagline, DIM)
		y += 2
		lines(c.gun, TEXT)
		lines(c.gunDesc, DIM)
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
		local zone = Game.zone(chapter)
		local tone = if nightmare then BAD else hex(zone.color)
		l.y = Draw.top -- clear of Roblox's own buttons
		l:panel(8, 8, 122, 34, 60, tone, tone:Lerp(INK, 0.86))
		l:text(`CHAPTER {chapter}`, 69, 14, 66, TEXT, { align = "c" })
		l:text(zone.short, 69, 27, 66, tone, { align = "c" })
		for _, dir in { -1, 1 } do
			local can = chapter + dir >= 1 and chapter + dir <= best + 1
			local ax = if dir < 0 then 17 else 121
			local over, click = button(if dir < 0 then "chapterDown" else "chapterUp", ax - 9, 8 + Draw.top, 18, 34)
			l:sprite("arrow", ax, 25, 67, { rot = if dir < 0 then 90 else -90, scale = if over and can then 2 else 1.5, tint = if can then (if over then WHITE else tone) else hex("#3a3448") })
			if click then
				if can then
					chapter += dir
					nightmare = nightmare and chapter <= best
					Sfx.play("switch")
				else
					Sfx.play("deny")
				end
			end
		end
		local open = chapter <= best
		local over, click = button("nightmare", 8, 46 + Draw.top, 122, 17)
		l:panel(8, 46, 122, 17, 60, if nightmare then BAD elseif over and open then WHITE else hex("#4a3f6b"), if nightmare then hex("#4a0a18") else hex("#1d182a"))
		l:text(if nightmare then "NIGHTMARE: ON" elseif open then "NIGHTMARE: OFF" elseif over then "BEAT CHAPTER FIRST" else "NIGHTMARE: LOCKED", 69, 51, 66, if nightmare then hex("#ff8a96") elseif open then TEXT else hex("#6d6486"), { align = "c" })
		if click then
			if open then
				nightmare = not nightmare
				Sfx.play(if nightmare then "nightmare" else "switch")
			else
				Sfx.play("deny")
			end
		end
		if data then
			l:sprite("ticket", 19, 74, 66)
			l:text(`{Game.Progress.tickets(data)}`, 33, 70, 66, hex("#ff8ad0"))
		end
		l.y = 0
	end
	if not inserted then
		local bx, by = w - 74, 8
		local over, click = button("settings", bx, by, 66, 17)
		l:panel(bx, by, 66, 17, 60, if over then TEXT else hex("#6d6486"), if over then hex("#2c2440") else nil)
		l:text("SETTINGS", bx + 33, by + 5, 66, if over then TEXT else DIM, { align = "c" })
		if click then
			Menu.open("settings")
		end
	end

	-- the chosen character and their gun, on either side of the machine
	local id = inserted or Menu.selected()
	local color = Game.color(id)
	local side = math.min(172, w / 2 - 62)
	local slide = (1 - math.clamp((now - switchedAt) / 0.22, 0, 1)) ^ 2
	local away = if inserted then ease(since / 0.5) * 160 else 0
	do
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
		l:text(ability.name, gx, gy + 48, 31, TEXT, { align = "c", alpha = 1 - slide })
		for i, line in text do
			l:text(line, gx, gy + 49 + i * 9, 31, DIM, { align = "c", alpha = 1 - slide })
		end
		local level = if Game.progress then (Game.Progress.level(Game.progress.xp[id])) else 0
		l:rect(x - 32, floorY + 9, 64, 13, INK, 30, 0.72 * (1 - slide))
		l:text(`LEVEL {level}`, x, floorY + 12, 31, if level > 0 then GOLD else DIM, { align = "c", alpha = 1 - slide })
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
			Menu.send("core", inserted, chapter, nightmare)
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
		l:text(if math.floor(now * 1.6) % 3 ~= 2 then "INSERT COIN" else "", cx, h - 11, 60, GOLD, { align = "c" })
		-- arrow keys, A and D, d-pad or bumpers cycle; Enter, Space or A starts
		if Input.nav and Input.nav.X ~= 0 and (Input.mode ~= "gamepad" or (lastButtons[focus] ~= nil and lastButtons[focus].id == "coin")) then
			cycle(Input.nav.X)
		elseif click or (Input.mode == "keyboard" and Input.accept and os.clock() - screenAt > 0.3) then
			inserted, insertedAt, coinSent, coinStep = Menu.selected(), now, false, 0
		end
	end
	if dive > 0.7 then
		l:rect(-20, -20, w + 40, h + 40, INK, 95, (dive - 0.7) / 0.3)
	end
end

---------------------------------------------------------------- cards

local function title(l: any, text: string, sub: string, color: Color3)
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.72)
	local t = math.min(1, (os.clock() - screenAt) / 0.18)
	l:text(text, Draw.width / 2, 26 - (1 - t) * 20, 130, color, { align = "c", size = 2, alpha = t })
	l:text(sub, Draw.width / 2, 47, 130, DIM, { align = "c", alpha = t })
end

local function card(l: any, id: string, x: number, y: number, w: number, h: number, edge: Color3, delay: number): (boolean, boolean, number, number)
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
	l:panel(x, y, w, h, 110, if over then edge:Lerp(WHITE, 0.5) else edge, if over then hex("#2c2440") else hex("#1d182a"), t)
	return over, click, y, x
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
local statLines, partIcon = Tip.stats, Tip.icon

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
		local new = items[c.options[replacing]]
		title(l, "BAG FULL", `THROW AWAY WHICH ITEM FOR {new.name}?`, GOLD)
		for i, it in s.items do
			local x = cx - #s.items * 41 + (i - 1) * 82
			local _, click, y = card(l, "slot" .. i, x, 84, 78, 96, hex("#ff5a6e"), i * 0.03)
			l:sprite("glow", x + 39, y + 28, 118, { scale = 0.7, tint = Game.itemColor(it.id), alpha = 0.6 })
			l:sprite("big_" .. it.id, x + 39, y + 28, 120)
			for k, line in Draw.wrap(items[it.id].name, 70) do
				l:text(line, x + 39, y + 48 + k * 10, 120, TEXT, { align = "c" })
			end
			l:text(`LV {it.level}`, x + 39, y + 82, 120, GOLD, { align = "c" })
			l:text(`NEW ONE: LV {math.max(1, it.level - 1)}`, x + 39, y + 102, 120, GOOD, { align = "c" })
			if click then
				Menu.send("pick", replacing, i)
				sentId = c.id
				replacing = nil
				return
			end
		end
		local _, back, y = card(l, "back", cx - 40, 206, 80, 20, hex("#6d6486"), 0.1)
		l:text("BACK", cx, y + 6, 120, TEXT, { align = "c" })
		if back then
			replacing = nil
			screenAt = os.clock()
		end
		return
	end
	if c.kind == "upgrade" then
		title(l, "UPGRADE AN ITEM", "", GOOD)
	elseif c.kind == "overclock" then
		title(l, "OVERCLOCK", "EVERYTHING YOU CARRY IS MAXED", GOLD)
	else
		title(l, "CHOOSE AN ITEM", `HOLDING {#s.items} OF {items.Slots}`, TEXT)
	end
	local n = #c.options
	local w = if n > 3 then 86 else 122
	for i, id in c.options do
		local it = items[id]
		local level = 0
		for _, h in s.items do
			if h.id == id then
				level = h.level
			end
		end
		local tone = Game.itemColor(id)
		local edge = tone
		local x0 = cx - (n * (w + 6) - 6) / 2 + (i - 1) * (w + 6)
		local over, click, y, x = card(l, "card" .. i, x0, 60, w, 158, edge, i * 0.05)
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
		local ny = y + 51
		for _, line in Draw.wrap(it.name, w - 8) do
			l:text(line, x + w / 2, ny, 120, tone:Lerp(WHITE, 0.45), { align = "c" })
			ny += 10
		end
		l:text(if c.kind == "overclock" then "STACKS" elseif level > 0 then `LEVEL {level} > {level + 1}` else "NEW", x + w / 2, ny + 1, 120, if level > 0 then GOOD else GOLD, { align = "c" })
		ny += 12
		for _, line in Draw.wrap(it.desc, w - 10) do
			l:text(line, x + w / 2, ny + 1, 120, DIM, { align = "c" })
			ny += 9
		end
		l:rect(x + 14, ny + 4, w - 28, 1, hex("#4a3f6b"), 119)
		statLines(l, it.stats[level + 1], x + w / 2, ny + 9, w - 6, 120, "c")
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
	local _, skip, y = card(l, "skip", cx - 62, 226, 124, 20, hex("#6d6486"), 0.2)
	l:text(`SKIP FOR {Game.Run.SkipScrap} SCRAP`, cx, y + 6, 120, DIM, { align = "c" })
	if skip then
		Menu.send("pick", 0)
		sentId = c.id
	end
end

local function shop(l: any)
	local s = Game.state
	title(l, "VEND-O-MATIC", `YOU HAVE {math.floor(s.scrap)} SCRAP`, GOOD)
	local cx = Draw.width / 2
	for i, item in Game.Run.Shop do
		local sold = s.shop[item.id]
		local blocked = false
		if item.id == "Upgrade" then
			blocked = true
			for _, it in s.items do
				blocked = blocked and it.level >= Game.Items.MaxLevel
			end
		end
		local can = not sold and not blocked and s.scrap >= item.price
		local x = cx - 206 + (i - 1) * 104
		local _, click, y = card(l, "shop" .. i, x, 70, 100, 126, if can then GOLD else hex("#4a3f6b"), i * 0.04)
		l:sprite("icon_" .. item.id, x + 50, y + 28, 120, { scale = 2, alpha = if can then 1 else 0.4 })
		if item.id == "Secondary" and sold and s.secondary then
			-- What came out of the crate.
			local card2 = Tip.secondary(s.secondary)
			card2.note = "YOUR OLD ONE IS ON THE FLOOR"
			Tip.draw(l, card2, x + 50 - 60, 74, 130, 120)
			continue
		end
		l:text(item.name, x + 50, y + 54, 120, if can then TEXT else DIM, { align = "c" })
		for k, line in Draw.wrap(item.desc, 88) do
			l:text(line, x + 50, y + 58 + k * 10, 120, DIM, { align = "c" })
		end
		l:text(if sold then "SOLD OUT" elseif blocked then "CAN'T USE" else `{item.price} SCRAP`, x + 50, y + 110, 120, if can then GOLD elseif sold then DIM else BAD, { align = "c" })
		if not can and click then
			Sfx.play("deny")
		end
		if can and (click or Menu.key == i) then
			Menu.send("buy", i)
			Sfx.play("buy")
		end
	end
	local _, leave, y = card(l, "leave", cx - 50, 212, 100, 22, GOOD, 0.2)
	l:text("DONE", cx, y + 7, 120, GOOD, { align = "c" })
	if leave then
		Game.shopOpen = false
	end
end

local function results(l: any)
	local r = Menu.results
	local cx, now = Draw.width / 2, os.clock()
	l:rect(0, 0, Draw.width, Draw.height, INK, 100, 0.85)
	local color = if r.win then GOLD else BAD
	l:text(if r.win then "CHAPTER CLEAR!" else "GAME OVER", cx, 24, 130, color, { align = "c", size = 4 })
	local zone = Game.zone(r.chapter)
	local b = Game.beaten
	l:text(if r.win and b and b.new then `CHAPTER {b.chapter + 1} UNLOCKED: {Game.zone(b.chapter + 1).name}` elseif r.win then `{zone.name} IS SCRAP` else `{zone.name}, FLOOR {r.floor}` , cx, 62, 130, if r.win and b and b.new then GOLD else TEXT, { align = "c" })
	if r.nightmare then
		l:text("NIGHTMARE", cx, 8, 130, BAD, { align = "c" })
	end
	l:text(string.format("TIME %d:%02d", r.time // 60, r.time % 60), cx, 76, 130, DIM, { align = "c" })
	for i, p in r.stats do
		local y = 67 + i * 25
		l:panel(cx - 130, y, 260, 23, 110, Game.color(p.core))
		l:sprite("face_" .. p.core, cx - 114, y + 11, 120, { scale = 0.6, skin = p.skin })
		l:text(p.name, cx - 96, y + 8, 120, Game.color(p.core))
		l:text(`{p.kills} KILLS`, cx + 40, y + 8, 120, TEXT, { align = "r" })
		l:text(`{p.damage} DMG`, cx + 122, y + 8, 120, TEXT, { align = "r" })
	end
	-- gun parts found this run, newest first. Point at one to read it.
	local hoverPart: any = nil
	local count = math.min(3, #Game.found)
	for i = 1, count do
		local d = Game.found[#Game.found + 1 - i]
		local x, y = cx + 138, 48 + i * 44
		local tone = Game.rarityColor(d.rarity)
		l:panel(x, y, 96, 40, 110, tone, tone:Lerp(INK, 0.82))
		l:sprite("glow", x + 17, y + 20, 111, { scale = 0.6, tint = tone, alpha = 0.7 })
		l:sprite(partIcon(d.id), x + 17, y + 20, 120)
		for k, line in Draw.wrap(Game.Parts.get(d.id).name, 62) do
			l:text(line, x + 33, y - 4 + k * 10, 120, TEXT)
		end
		l:text(Game.Parts.Rarities[d.rarity].name, x + 33, y + 28, 120, tone)
		if button("found" .. i, x, y, 96, 40) then
			hoverPart = d
		end
	end
	if hoverPart then
		Tip.draw(l, Tip.part(hoverPart.id, hoverPart.rarity), cx - 24, 92, 200)
	end
	if count > 0 then
		l:text(if #Game.found == 1 then "PART FOUND" else `{#Game.found} PARTS FOUND`, cx + 186, 81, 120, GOLD, { align = "c" })
	end
	local s = Game.state
	if Game.progress and s and s.core then
		local level, into, need = Game.Progress.level(Game.progress.xp[s.core])
		local gained = Game.xp and Game.xp.total or 0
		l:text(`{Game.Cores[s.core].name} LEVEL {level}`, cx - 60, 200, 130, Game.color(s.core))
		l:text(if gained > 0 then `+{gained} XP` else "BEAT A FLOOR FOR XP", cx + 60, 200, 130, if gained > 0 then hex("#7fdcff") else DIM, { align = "r" })
		l:rect(cx - 61, 210, 122, 7, Color3.new(0, 0, 0), 128)
		l:rect(cx - 60, 211, 120, 5, hex("#3a3448"), 129)
		l:rect(cx - 60, 211, 120 * (if level >= Game.Progress.MaxLevel then 1 else into / need), 5, hex("#7fdcff"), 130)
	end
	-- tickets and crates, left side
	if Game.tickets > 0 then
		l:panel(cx - 234, 92, 96, 26, 110, hex("#ff8ad0"), hex("#2a1426"))
		l:sprite("ticket", cx - 220, 105, 120)
		l:text(`+{Game.tickets}`, cx - 205, 101, 120, hex("#ff8ad0"))
		if b and b.crates > 0 then
			l:panel(cx - 234, 122, 96, 40, 110, GOLD, hex("#2a200c"))
			l:sprite("chest", cx - 214, 142, 120)
			l:text(if b.crates == 1 then "SKIN" else `{b.crates} SKIN`, cx - 194, 132, 120, GOLD)
			l:text(if b.crates == 1 then "CRATE" else "CRATES", cx - 194, 144, 120, GOLD)
		end
	end
	local _, again, y = card(l, "again", cx - 62, 226, 124, 24, GOLD, 0.2)
	l:text(if math.floor(now * 2.5) % 2 == 0 then "CONTINUE?" else "INSERT COIN", cx, y + 8, 120, GOLD, { align = "c" })
	if again then
		Menu.send("restart")
	end
end

---------------------------------------------------------------- pause, settings, controls

local overlay = "" -- "" | "pause" | "settings" | "controls" | "quit" | "parts" | "skins"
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

local function textButton(l: any, id: string, text: string, y: number, edge: Color3, width: number?): boolean
	local w = width or 130
	local x = Draw.width / 2 - w / 2
	local over, click = button(id, x, y, w, 22)
	l:panel(x, y, w, 22, 160, if over then edge:Lerp(WHITE, 0.4) else edge, if over then hex("#2c2440") else hex("#1d182a"))
	l:text(text, Draw.width / 2, y + 7, 168, if over then WHITE else TEXT, { align = "c" })
	return click
end

local function backdrop(l: any, heading: string)
	l:rect(0, 0, Draw.width, Draw.height, INK, 150, 0.8)
	l:text(heading, Draw.width / 2, 11, 168, GOLD, { align = "c", size = 3 })
end

local function pausePage(l: any)
	local s = Game.state
	backdrop(l, "PAUSED")
	if not Clock.paused then
		l:text("YOUR TEAM IS STILL FIGHTING", Draw.width / 2, 42, 168, BAD, { align = "c" })
	end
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
	l:text(if #list == 0 then "NO ITEMS YET" else "YOUR ITEMS AND GUN PARTS. POINT AT ONE TO READ IT", cx, 86, 168, DIM, { align = "c" })
	if s.secondary then
		table.insert(list, 1, { id = s.secondary, level = 0, card = Tip.secondary(s.secondary) })
	end
	table.insert(list, 1, { id = "ab_" .. s.core, level = 0, card = Tip.ability(s.core) })
	local shown: any = nil
	for i, it in list do
		local x = cx - #list * 15 + (i - 1) * 30 + 2
		local over = button("item" .. i, x, 54, 26, 26)
		local card = it.card or (if Game.Parts.get(it.id) then Tip.part(it.id, Game.rarity(it.id)) else Tip.item(it.id, it.level))
		l:panel(x, 54, 26, 26, 160, if over then WHITE else card.tone)
		l:sprite(card.icon, x + 13, 67, 166)
		for k = 1, it.level do
			l:rect(x + 4 + (k - 1) * 5, 75, 4, 2, GOLD, 167)
		end
		if over then
			shown = card
		end
	end
	-- the floor so far, left of the buttons
	local mx = cx - 152
	l:panel(mx - 82, 100, 156, 116, 160, hex(Game.zone().color), hex("#151021"))
	l:text(`{Game.zone().short}, FLOOR {Game.phase.floor}`, mx - 4, 104, 168, hex(Game.zone().color), { align = "c" })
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
	l:text(if not calm then "CLEAR THE ROOM TO TELEPORT" elseif Input.mode == "touch" then "TAP A ROOM TO TELEPORT" else "CLICK A ROOM TO TELEPORT", mx - 4, 221, 168, if calm then GOOD else DIM, { align = "c" })
	l:text("GOLD DOT: LOOT LEFT BEHIND", mx - 4, 232, 168, DIM, { align = "c" })
	if target then
		Menu.open("")
		Menu.send("warp", target.x, target.y)
		return
	end
	if shown then -- shown beside the buttons so nothing moves around
		Tip.draw(l, shown, cx + 76, 100, 170)
	end
	if textButton(l, "resume", "RESUME", 100, GOOD) then
		Menu.open("")
	elseif textButton(l, "build", "GUN SETUP", 126, Game.color(s.core)) then
		Menu.toggleBuild()
	elseif textButton(l, "settings", "SETTINGS", 152, hex("#6d6486")) then
		Menu.open("settings")
	elseif textButton(l, "controls", "CONTROLS", 178, hex("#6d6486")) then
		Menu.open("controls")
	elseif textButton(l, "quit", "MAIN MENU", 204, hex("#ff5a6e")) then
		Menu.open("quit")
	end
end

local function quitPage(l: any)
	backdrop(l, "LEAVE THE RUN?")
	l:text("YOU WILL LOSE ALL ITEMS AND PROGRESS FROM THIS RUN", Draw.width / 2, 80, 168, TEXT, { align = "c" })
	if textButton(l, "no", "KEEP PLAYING", 112, GOOD) then
		Menu.open("pause")
	elseif textButton(l, "yes", "LEAVE", 142, hex("#ff5a6e")) then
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
	for i, o in Options do
		local y = 30 + i * 21
		local value = Settings[o.id]
		local x, w = cx + 14, 110
		local over, click = button((if o.kind == "slider" then "slider" else "toggle") .. o.id, cx - 150, y - 6, 300, 21)
		l:rect(cx - 150, y - 6, 300, 19, if over then hex("#2c2440") else hex("#1d182a"), 160)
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
	if textButton(l, "reset", "RESET TO DEFAULT", 212, hex("#6d6486")) then
		for _, o in Options do
			Settings[o.id] = o.default
		end
		changed = true
	elseif textButton(l, "back", "BACK", 236, GOOD) then
		Menu.open(if inRun() then "pause" else "")
	end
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
	backdrop(l, if looking then "GUN SETUP" else "GUN PARTS")
	local Parts, P, data = Game.Parts, Game.Progress, Game.progress
	local cx, now = Draw.width / 2, os.clock()
	if textButton(l, "back", "BACK", 242, GOOD) then
		if not looking then
			table.clear(Game.fresh)
		end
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
	for i, id in if looking then {} else Game.Cores.Order do
		local tw = 460 / #Game.Cores.Order
		local x = cx - 228 + (i - 1) * tw
		local over, click = button("tab" .. id, x, 38, tw - 4, 32)
		local on, color = id == partsCore, Game.color(id)
		l:panel(x, 38, tw - 4, 32, 160, if on then color elseif over then WHITE else hex("#4a3f6b"), if on then color:Lerp(INK, 0.75) else nil)
		l:sprite("face_" .. id, x + 17, 54, 166, { scale = 0.8, skin = Game.skin(id) })
		l:text(Game.Cores[id].name, x + 32, 45, 168, if on then color else DIM)
		l:text(`LEVEL {(P.level(data.xp[id]))}`, x + 32, 57, 168, if on then TEXT else DIM)
		if click then
			partsCore = id
		end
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
		local a = GunArt.anchor[core][slot.id]
		l:line(sx + (if left then 28 else 0), sy + 14, gx + a[1], gy + a[2], 1, if on then WHITE else edge, 170, if on then 0.9 else 0.45)
		l:panel(sx, sy, 28, 28, 171, if on and math.sin(now * 7) > 0 then WHITE else edge, if over then hex("#2c2440") else nil)
		if id then
			l:sprite("glow", sx + 14, sy + 14, 176, { scale = 0.4, tint = edge, alpha = 0.8 })
			l:sprite(partIcon(id), sx + 14, sy + 14, 177)
		else
			l:text(if locked then `LV{slot.level}` else "+", sx + 14, sy + 11, 177, if locked then BAD else DIM, { align = "c" })
		end
		l:text(slot.name, if left then sx + 32 else sx - 4, if up then sy + 1 else sy + 20, 177, if on then WHITE else DIM, { align = if left then "l" else "r" })
		if click then
			partsSlot = slot.id
		end
	end

	-- the parts that fit
	local slot = Parts.slot(partsSlot)
	local locked = level < slot.level
	local list = Parts.list(partsSlot, core)
	local owned, show = 0, loadout[partsSlot]
	local rx, rw = cx + 2, 226
	for i, id in list do
		local part, rarity = Parts.get(id), data.parts[id] or 0
		local ry = 88 + (i - 1) * 37
		local tone = Game.rarityColor(rarity)
		local equipped = loadout[partsSlot] == id
		local over, click = button("part" .. id, rx, ry, rw, 34)
		if rarity > 0 then
			owned += 1
		end
		if over then
			show = id
			Game.fresh[id] = nil
		end
		l:panel(rx, ry, rw, 34, 160, if equipped then GOLD elseif over then WHITE else tone, tone:Lerp(INK, if over then 0.7 else 0.84))
		if rarity > 0 then
			l:sprite("glow", rx + 19, ry + 17, 164, { scale = 0.5, tint = tone, alpha = if over then 1 else 0.7 })
			local sweep = (now * 0.35 + i * 0.3) % 2
			if rarity >= 3 and sweep < 1 then
				l:rect(rx + 3 + (rw - 10) * sweep, ry + 2, 4, 30, WHITE, 165, 0.12)
			end
		end
		l:sprite(partIcon(id), rx + 19, ry + 17, 167, if rarity > 0 then { scale = if over then 1.15 else 1 } else { tint = Color3.new(0, 0, 0), alpha = 0.7 })
		l:text(part.name, rx + 38, ry + 8, 168, if rarity > 0 then tone:Lerp(WHITE, 0.5) else hex("#6d6486"))
		l:text(if rarity > 0 then Parts.Rarities[rarity].name else "NOT FOUND YET", rx + 38, ry + 20, 168, if rarity > 0 then tone else hex("#5a5270"))
		local note = if equipped then "EQUIPPED" elseif rarity == 0 then "" elseif locked then `LEVEL {slot.level}` elseif Game.fresh[id] then "NEW" elseif over and not looking then "EQUIP" else ""
		l:text(note, rx + rw - 7, ry + 8, 168, if locked then BAD else GOLD, { align = "r" })
		for k = 1, 4 do -- how far this part has come
			l:rect(rx + rw - 34 + (k - 1) * 7, ry + 22, 5, 4, if k <= rarity then Game.rarityColor(math.max(k, rarity)) else hex("#3a3448"), 168)
		end
		if click and rarity > 0 and not locked and not looking then
			Menu.send("equip", core, partsSlot, if equipped then nil else id)
			Sfx.play(if equipped then "ui" else "snap")
		end
	end
	l:text(if locked then `{slot.name}: UNLOCKS AT LEVEL {slot.level}` else slot.name, rx, 77, 168, if locked then BAD else TEXT)
	l:text(`{owned}/{#list} FOUND`, rx + rw, 77, 168, DIM, { align = "r" })

	-- what the hovered or equipped part does
	l:panel(x, 170, 222, 66, 160, if show then Game.rarityColor(data.parts[show] or 0) else hex("#4a3f6b"))
	if show then
		local part, rarity = Parts.get(show), data.parts[show] or 0
		-- Not found yet: show what the lowest rarity would give.
		local base = if part.core then Parts.CoreRarity else 1
		for k, line in Draw.wrap(part.name, 92) do
			l:text(line, x + 7, 167 + k * 9, 168, Game.rarityColor(math.max(rarity, base)))
		end
		for k, line in Draw.wrap(part.desc, 92) do
			l:text(line, x + 7, 186 + k * 9, 168, DIM)
		end
		statLines(l, Parts.lines(show, math.max(rarity, base)), x + 106, 176, 112, 168, "l")
	else
		l:text("BOSSES DROP GUN PARTS.", x + 111, 186, 168, TEXT, { align = "c" })
		l:text("BETTER COPIES REPLACE WORSE ONES.", x + 111, 198, 168, DIM, { align = "c" })
		l:text("LEVELS UNLOCK SLOTS AND IMPROVE LUCK.", x + 111, 210, 168, DIM, { align = "c" })
	end
	l:text(if level >= P.MaxLevel then "MAX LEVEL" else `{into}/{need} XP`, x, 243, 168, DIM)
	if level < P.MaxLevel then
		local n = level + 1
		local reward = if n < P.LevelRewardsFrom
			then "NEW SLOT"
			elseif n % P.LevelPartEvery == 0 then `{P.LevelTickets} TICKETS + RARE PART`
			else `{P.LevelTickets} TICKETS`
		l:text("NEXT: " .. reward, x + 140, 243, 168, GOLD, { align = "r" })
	end
	l:rect(x - 1, 253, 142, 7, Color3.new(0, 0, 0), 160)
	l:rect(x, 254, 140, 5, hex("#3a3448"), 161)
	l:rect(x, 254, 140 * (if level >= P.MaxLevel then 1 else into / need), 5, hex("#7fdcff"), 162)
end

---------------------------------------------------------------- skins

local skinCore, trying = "Fire", nil :: string? -- trying: the skin being previewed
local crate, crateAt = nil :: any, -9 -- what the last crate held and when it opened

function Menu.openSkins(core: string)
	skinCore, trying, crate = core, Game.skin(core), nil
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
	l:text(if math.floor(now * 2) % 2 == 0 then "CLICK TO CONTINUE" else "", cx, 244, 270, DIM, { align = "c" })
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
	if textButton(l, "back", "BACK", 242, GOOD) and not crate then
		Menu.open("")
		return
	end
	if not data then
		l:text("LOADING...", cx, 120, 168, DIM, { align = "c" })
		return
	end
	for i, id in Game.Cores.Order do
		local tw = 460 / #Game.Cores.Order
		local x = cx - 228 + (i - 1) * tw
		local over, click = button("tab" .. id, x, 38, tw - 4, 32)
		local on, color = id == skinCore, Game.color(id)
		l:panel(x, 38, tw - 4, 32, 160, if on then color elseif over then WHITE else hex("#4a3f6b"), if on then color:Lerp(INK, 0.75) else nil)
		l:sprite("face_" .. id, x + 17, 54, 166, { scale = 0.8, skin = data.wearing[id] })
		l:text(Game.Cores[id].name, x + 34, 51, 168, if on then color else DIM)
		if click and not crate then
			skinCore, trying = id, data.wearing[id]
		end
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
	l:sprite("ticket", x + 13, 215, 168)
	l:text(`{P.tickets(data)} TICKETS`, x + 28, 211, 168, hex("#ff8ad0"))
	local crates = P.crates(data)
	local cOver, cClick = button("crate", x + 98, 205, 92, 20)
	l:panel(x + 98, 205, 92, 20, 160, if crates == 0 then hex("#3a3448") elseif cOver then WHITE elseif math.sin(now * 6) > 0 then GOLD else hex("#a8700f"), if crates > 0 then hex("#3a2a0c") else nil)
	l:text(if crates > 0 then `OPEN CRATE ({crates})` else "NO CRATES", x + 144, 211, 168, if crates > 0 then GOLD else hex("#6d6486"), { align = "c" })
	if cClick and not crate then
		if crates > 0 then
			Menu.send("openCrate")
		else
			Sfx.play("deny")
		end
	end
	-- the rack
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
			l:sprite("ticket", rx + rw - 14, ry + 13, 168)
			l:text(`{price}`, rx + rw - 28, ry + 10, 168, if P.tickets(data) >= price then hex("#ff8ad0") else BAD, { align = "r" })
		end
		if click and not crate then
			if owned then
				Menu.send("wearSkin", core, s.id)
				Sfx.play("snap")
			elseif pass then
				game:GetService("MarketplaceService"):PromptGamePassPurchase(game:GetService("Players").LocalPlayer, pass)
			elseif P.tickets(data) >= price then
				Menu.send("buySkin", s.id)
				Sfx.play("buy")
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
	for i, row in Input.guide do
		local y = 34 + i * 15
		l:rect(cx - 120, y - 4, 240, 15, if i % 2 == 0 then hex("#1d182a") else hex("#262036"), 160)
		l:text(row[1], cx - 112, y, 168, TEXT)
		l:text(row[column], cx + 112, y, 168, GOLD, { align = "r" })
	end
	l:text("RELOAD: PRESS IT AGAIN IN THE GOLD WINDOW FOR A BOOST", cx, 210, 168, DIM, { align = "c" })
	if textButton(l, "back", "BACK", 230, GOOD) then
		Menu.open("pause")
	end
end

---------------------------------------------------------------- which screen is open

Menu.key = 0
function Menu.current(): string
	local s, phase = Game.state, Game.phase.phase
	if overlay ~= "" and (Game.playing() or (overlay == "settings" or overlay == "parts" or overlay == "skins") and phase ~= "results") then
		return overlay
	end
	if phase == "results" then
		return if Menu.results and Clock.now() > Game.lootUntil then "results" else ""
	elseif not s or not s.core or phase == "lobby" or (inserted and os.clock() - insertedAt < DIVE + 0.75) then
		return "arcade"
	elseif phase == "clear" and s.choice and not s.down and Clock.now() > math.max(Game.lootUntil, Game.phaseAt + (if Game.phase.kind == "boss" then 1.6 else 0.7)) then
		return "choice"
	elseif phase == "clear" and Game.phase.kind == "shop" and Game.shopOpen then
		return "shop"
	end
	return ""
end

function Menu.draw(l: any)
	-- The run ended while a pause page was open.
	if overlay ~= "" and not Game.playing() and ((overlay ~= "settings" and overlay ~= "parts" and overlay ~= "skins") or Game.phase.phase == "results") then
		overlay = ""
	end
	local now = Menu.current()
	-- A new offer counts as a new screen, so it animates in and ignores leftover clicks.
	local key = now
	if now == "choice" then
		key = "choice:" .. Game.state.choice.id
	end
	if key ~= screen then
		screen, screenAt = key, os.clock()
		if now == "choice" and Game.state.choice.chest and Game.state.choice.id ~= seenChest then
			introAt, burstPlayed, seenChest = screenAt, false, Game.state.choice.id
		else
			introAt = -9
		end
		replacing, focus, hovered = nil, 1, ""
		wantFocus = if key == "arcade" then "coin" else nil
	end
	Game.menuOpen = now ~= ""
	l.zoom = 1
	lastButtons, buttons = buttons, {}
	navigate()
	if now == "arcade" then
		arcade(l)
	elseif now == "choice" then
		choice(l)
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
	elseif now == "controls" then
		controlsPage(l)
	elseif now == "quit" then
		quitPage(l)
	end
	if now == "arcade" and os.clock() - noticeAt < 3 then
		local wide = Draw.textWidth(noticeText) + 20
		l:panel(math.floor(Draw.width / 2 - wide / 2), 120, wide, 20, 270, BAD)
		l:text(noticeText, Draw.width / 2, 126, 276, WHITE, { align = "c" })
	end
	if now == "" then
		Menu.resetArcade()
	end
	Menu.key = 0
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
