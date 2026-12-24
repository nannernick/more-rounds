-- What the game teaches, one thing at a time: the training floor, whose steps the server checks (server/Training.luau), and short
-- reminders during the first floor for whoever skipped it.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local Input = require(script.Parent.Input)
local Gun = require(script.Parent.Gun)
local View = require(script.Parent.View)
local World = require(script.Parent.World)
local Sfx = require(script.Parent.Sfx)
local Clock = require(script.Parent.Clock)
local hex = Draw.hex

local Lessons = { active = false } -- active: something is being taught right now
local INK, TEXT, DIM, GOLD, GOOD, EMPTY = hex("#0d0a12"), hex("#f4ecd6"), hex("#a79fc0"), hex("#ffc93c"), hex("#4fd06b"), hex("#3a3448")
local WHITE = Color3.new(1, 1, 1)
local me = game:GetService("Players").LocalPlayer

---------------------------------------------------------------- words

-- key: the button to show, by action. say: keyboard, gamepad, touch (the last one is used for the rest). why: the second line.
local WORDS: { [string]: any } = {
	move = { say = { "MOVE WITH WASD. GO STAND IN THE RING", "MOVE WITH THE LEFT STICK. GO STAND IN THE RING", "DRAG ON THE LEFT TO MOVE. GO STAND IN THE RING" }, why = "YOU HAVE PROBABLY DONE THIS BEFORE" },
	dash = { key = "dash", say = { "DASH THROUGH THE RED LINE", "DASH THROUGH THE RED LINE", "TAP DASH TO GO THROUGH THE RED LINE" }, why = "NOTHING CAN HIT YOU DURING A DASH" },
	shoot = { say = { "HOLD LEFT CLICK TO SHOOT. AIM AT THE VOLUNTEERS", "AIM WITH THE RIGHT STICK TO SHOOT THE VOLUNTEERS", "HOLD AND DRAG ON THE RIGHT TO SHOOT THE VOLUNTEERS" }, why = "THEY SIGNED SOMETHING. PROBABLY" },
	reload = { key = "reload", say = { "RELOAD, THEN PRESS IT AGAIN IN THE GOLD", "RELOAD, THEN PRESS IT AGAIN IN THE GOLD", "TAP R TO RELOAD, AND AGAIN WHEN IT TURNS GOLD" }, why = "GET IT RIGHT AND THE WHOLE MAGAZINE HITS HARDER" },
	heat = { say = { "SHOOT UNTIL THE GAUGE IS NEARLY FULL, THEN LET GO" }, why = "THIS GUN NEVER RELOADS. IT DOES SULK" },
	rage = { say = { "KEEP CUTTING UNTIL THE RAGE BAR IS FULL" }, why = "RAGE MAKES YOU FASTER. FULL MAKES YOU A PROBLEM" },
	barrel = { say = { "SHOOT THE RED BARREL" }, why = "KEEP YOUR DISTANCE. IT IS NOT ON ANYONE'S SIDE" },
	ability = { key = "ability", say = { "STAND IN THE MIDDLE AND USE ", "STAND IN THE MIDDLE AND USE ", "STAND IN THE MIDDLE AND TAP " }, why = "IT COMES BACK BY ITSELF, SO DON'T SAVE IT" },
	door = { say = { "ROOM CLEAR. TAKE THE DOOR ON THE RIGHT" }, why = "DOORS STAY SHUT WHILE THERE IS A FIGHT ON" },
	take = { key = "interact", say = { "PICK UP THE GRENADE LAUNCHER", "PICK UP THE GRENADE LAUNCHER", "WALK UP TO THE LAUNCHER AND TAP TAKE" }, why = "A SECONDARY. YOU CARRY ONE AT A TIME" },
	throw = { key = "secondary", say = { "AIM AT THE GROUP AND FIRE IT", "AIM AT THE GROUP AND FIRE IT", "FACE THE GROUP AND TAP ITS ICON" }, why = "NO AMMO TO FIND. JUST WAIT FOR IT" },
	chest = { key = "interact", say = { "OPEN THE CHEST AND TAKE AN ITEM", "OPEN THE CHEST AND TAKE AN ITEM", "WALK UP TO THE CHEST AND TAP OPEN" }, why = "ONE ROOM ON EVERY FLOOR HAS ONE" },
	scrap = { say = { "WALK OVER THE SCRAP" }, why = "ENEMIES DROP IT. YOUR WHOLE TEAM GETS IT" },
	shop = { key = "interact", say = { "SPEND YOUR SCRAP AT THE MACHINE", "SPEND YOUR SCRAP AT THE MACHINE", "WALK UP TO THE MACHINE AND TAP SHOP" }, why = "IT IS WORTH NOTHING ONCE THE RUN IS OVER" },
	fight = { say = { "NOW A REAL FIGHT. CLEAR THE ROOM" }, why = "THESE DID NOT VOLUNTEER" },
	exit = { say = { "THAT WAS ALL OF IT. TAKE THE DOOR OUT" }, why = "NO CERTIFICATE. BUDGET CUTS" },
}
local NOTES: { [string]: string } = {
	walked = "YOU CAN WALK THROUGH IT TOO. IT HURTS. NOW DASH BACK",
	jam = "TOO EARLY OR TOO LATE JAMS IT. ONCE MORE",
	hot = "TOO FAR. NOW IT NEEDS A MOMENT, AND SO DO YOU",
	alone = "THAT HIT NOBODY. STAND BETWEEN THEM AND TRY AGAIN",
	missed = "CLOSE. HAVE ANOTHER ONE",
	down = "UP YOU GET. OUTSIDE IT WOULD HAVE COUNTED",
}
-- The same things, away from the props of the training floor.
local REMIND: { [string]: { string } } = {
	move = { "MOVE WITH WASD", "MOVE WITH THE LEFT STICK", "DRAG ON THE LEFT TO MOVE" }, dash = { "DASH", "DASH", "TAP DASH" },
	shoot = { "HOLD LEFT CLICK TO SHOOT", "AIM AND SHOOT WITH THE RIGHT STICK", "HOLD AND DRAG ON THE RIGHT TO SHOOT" },
}
local PRAISE = { "GOOD", "THAT'S IT", "FINE WORK", "NOT BAD", "SEE? EASY" }
local ORDER: { [string]: number } = { keyboard = 1, gamepad = 2, touch = 3 }

local function words(id: string): (string, string, string)
	local w = WORDS[id]
	local say = w.say[ORDER[Input.mode]] or w.say[1]
	if id == "ability" then
		say = (if Game.phase.training then say elseif Input.mode == "touch" then "TAP " else "USE ") .. Game.Cores[Game.state.core].ability.name
	end
	return if w.key and Input.mode ~= "touch" then Input.label(w.key) else "", say, w.why
end

---------------------------------------------------------------- the panel

-- Top middle, on the back wall. The key sinks now and then, as if somebody pressed it.
local function panel(l: any, key: string, say: string, why: string, whyColor: Color3, age: number, done: number?, n: number, of: number)
	local touch = Input.mode == "touch"
	local kw = if key ~= "" then math.max(17, Draw.textWidth(key) + 9) else 0
	-- Between the HUD's corners.
	local left, right = if touch then 160 else 90, Draw.width - (if touch then 118 else 96)
	local lines = Draw.wrap(say, right - left - 16 - kw)
	local under = Draw.wrap(why, right - left - 12)
	local w = Draw.textWidth(why)
	for _, line in lines do
		w = math.max(w, Draw.textWidth(line) + (if kw > 0 then kw + 5 else 0))
	end
	w = math.min(right - left, w + 18)
	local h = 12 + math.max(#lines * 9, if kw > 0 then 13 else 0) + #under * 9
	local color = if done then GOOD else GOLD
	local cx = math.floor((left + right) / 2)
	local open = 1 - (1 - math.min(1, age / 0.18)) ^ 3
	local x, y = math.floor(cx - w / 2), math.floor(5 - (1 - open) * 40)
	l:rect(x, y, w, h, INK, 60, 0.86)
	l:rect(x, y, w, 1, color, 61)
	l:rect(x, y + h - 1, w, 1, color, 61)
	if done and done < 0.16 or age < 0.1 then
		l:rect(x, y, w, h, color, 66, if done then 0.7 * (1 - done / 0.16) else 0.5)
	end
	-- how far along you are
	local step = math.min(9, (w - 8) / of)
	for i = 1, of do
		l:rect(math.floor(cx - step * of / 2 + (i - 1) * step), y + 3, math.max(2, step - 2), 2, if i < n or done and i == n then GOOD elseif i == n then GOLD else EMPTY, 62)
	end
	local ty = y + 9
	local tw = 0
	for _, line in lines do
		tw = math.max(tw, Draw.textWidth(line))
	end
	local tx = math.floor(cx - (tw + (if kw > 0 then kw + 5 else 0)) / 2)
	if kw > 0 then
		local sink = if not done and Clock.now() % 1.1 < 0.18 then 2 else 0
		l:rect(tx, ty + 3, kw, 11, hex("#6d6486"), 62)
		l:rect(tx, ty - 1 + sink, kw, 13, TEXT, 63)
		l:rect(tx + 1, ty + sink, kw - 2, 10, hex("#2c2440"), 64)
		l:text(key, tx + math.floor(kw / 2) + 1, ty + 1 + sink, 65, WHITE, { align = "c" })
		tx += kw + 5
	end
	local down = if kw > 0 and #lines == 1 then 2 else 0
	for i, line in lines do
		l:text(line, if kw > 0 then tx else cx, ty + down + (i - 1) * 9, 64, if done then GOOD else TEXT, { align = if kw > 0 then "l" else "c" })
	end
	ty += math.max(#lines * 9, if kw > 0 then 14 else 0) + 1
	for i, line in under do
		l:text(line, cx, ty + (i - 1) * 9, 64, whyColor, { align = "c" })
	end
end

-- Phones: a ring closes in on the button that is meant.
local function showButton(l: any, id: string)
	local name = WORDS[id].key
	if Input.mode ~= "touch" or not name then
		return
	end
	for _, b in Input.touchButtons do
		if b.name == name then
			local t = Clock.now() * 1.3 % 1
			l:sprite("ring", b.x, b.y, 67, { scale = b.r / 32 * (2.1 - t), tint = GOLD, alpha = t })
			l:sprite("ring", b.x, b.y, 67, { scale = b.r / 32 * 1.05, tint = GOLD, alpha = 0.5 + 0.5 * math.sin(Clock.now() * 9) })
		end
	end
end

---------------------------------------------------------------- the training floor

local step: any = nil -- { id, n, of, mark, at }
local note: string?, noteAt, doneAt = nil, -9, nil :: number?

-- Straight from the server: a new step, a new place to go, a remark, or that it is done.
function Lessons.event(d: any)
	local now = Clock.now()
	if d.id then
		step, note, doneAt = { id = d.id, n = d.n, of = d.of, mark = d.mark, at = now }, nil, nil
	elseif d.note then
		note, noteAt = d.note, now
		Sfx.play(if d.note == "down" then "revive" else "deny", 0.7)
	elseif step and d.mark then
		step.mark = d.mark
	elseif step and d.done and not doneAt then
		doneAt = now
		Sfx.play("lesson")
	end
end

function Lessons.clear()
	step, note, doneAt = nil, nil, nil
end

-- The place to go to, on the floor.
function Lessons.world(l: any)
	local mark = step and step.mark
	if not Game.phase.training or not mark or doneAt or mark[3] == 0 then
		return
	end
	local x, y = View.screen(mark[1], mark[2])
	local now = Clock.now()
	local size = mark[3] * 8 / 64
	l:sprite("disc", x, y, 7, { scale = size, tint = GOLD, alpha = 0.16 + 0.08 * math.sin(now * 5) })
	l:sprite("ring", x, y, 8, { scale = size, tint = GOLD, alpha = 0.9 })
	l:sprite("ring", x, y, 8, { scale = size * (1 + now * 0.9 % 1), tint = GOLD, alpha = 0.6 * (1 - now * 0.9 % 1) })
end

local function training(l: any)
	if not step then
		return
	end
	local now = Clock.now()
	local key, say, why = words(step.id)
	local color = DIM
	if doneAt then
		why, color = PRAISE[(step.n - 1) % #PRAISE + 1], GOOD
	elseif note and now - noteAt < 5 then
		why, color = NOTES[note] or "", hex("#ff8a96")
	end
	panel(l, key, say, why, color, now - step.at, if doneAt then now - doneAt else nil, step.n, step.of)
	if doneAt then
		return
	end
	showButton(l, step.id)
	if step.mark then
		local x, y = View.screen(step.mark[1], step.mark[2])
		l:sprite("arrow", x, y - (if step.mark[3] > 0 then 24 else 40) + math.floor(math.sin(now * 7) * 3 + 0.5), 40, { tint = GOLD, scale = 2 })
	end
end

-- On top of the item cards: how to read one.
function Lessons.overCards(l: any)
	if Game.phase.training and step then
		local text = "GREEN HELPS, RED COSTS YOU. THE SMALL BARS ARE ITS LEVEL"
		local w = Draw.textWidth(text) + 16
		l:rect(Draw.width / 2 - w / 2, 218, w, 13, INK, 130, 0.9)
		l:text(text, Draw.width / 2, 221, 131, GOLD, { align = "c" })
	end
end

---------------------------------------------------------------- the first floor, without training

local lesson, lessonTime, lastDone, walked, lastPos, seenAt = 1, 0, nil :: number?, 0, nil :: Vector3?, 0
local function reminders(l: any, busy: boolean)
	local s, data, now = Game.state, Game.progress, Clock.now()
	local dt = math.clamp(now - seenAt, 0, 0.1)
	seenAt = now
	if lesson > 5 or not data or Game.phase.floor ~= 1 or Game.phase.chapter ~= 1 or s.down then
		return
	elseif not Game.Progress.isNew(data) then
		lesson = 6
		return
	end
	walked += if lastPos then math.min(2, (Game.pos - lastPos).Magnitude) else 0
	lastPos = Game.pos
	if busy then -- one thing to read at a time
		return
	end
	local gun = if s.stats.heat then "heat" elseif s.stats.mag then "reload" else "rage"
	-- { step, done, worth showing now }
	local steps: { any } = {
		{ "move", walked > 12, true },
		{ "dash", now - World.actor(me).dashAt < 1, true },
		{ "shoot", now - Gun.lastShot < 1, true },
		{ gun, if gun == "heat" then Gun.heat > 55 elseif gun == "reload" then now - Gun.perfectAt < 1 else (s.rage or 0) > 60, gun ~= "reload" or Gun.ammo < s.stats.mag },
		{ "ability", Game.left(s.ability) > 0, next(World.enemies) ~= nil },
	}
	local this = steps[lesson]
	if not lastDone and this[2] and lessonTime > 0.8 then
		lastDone = now
		Sfx.play("lesson")
	end
	if lastDone and now - lastDone > 0.5 or lessonTime > 25 then
		lesson, lessonTime, lastDone = lesson + 1, 0, nil
		return
	end
	if not this[3] and not lastDone then
		return
	end
	lessonTime += dt
	Lessons.active = true
	local key, say, why = words(this[1])
	local short = REMIND[this[1]]
	say = if short then short[ORDER[Input.mode]] else say
	panel(l, key, say, why, DIM, lessonTime, if lastDone then now - lastDone else nil, lesson, 5)
	showButton(l, this[1])
end

-- busy: something else is being announced
function Lessons.draw(l: any, busy: boolean)
	Lessons.active = false
	if Game.menuOpen then
		return
	elseif Game.phase.training then
		Lessons.active = true
		training(l)
	else
		reminders(l, busy)
	end
end

return Lessons
