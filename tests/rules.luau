-- Checks the server rejects bad requests and that weapons, abilities and upgrades do what their text says.
--   lune run tests/rules.luau
local Sim = require("../src/server/Sim") :: any
local defs = {
	Tuning = require("../src/shared/Tuning"), Cores = require("../src/shared/Cores"), Secondaries = require("../src/shared/Secondaries"),
	Items = require("../src/shared/Items"), Enemies = require("../src/shared/Enemies"), Run = require("../src/shared/Run"),
	Rooms = require("../src/shared/Rooms"), Parts = require("../src/shared/Parts"), Progress = (require("../src/shared/Progress") :: any).use(require("../src/shared/Parts"), require("../src/shared/Skins"), { Enemies = require("../src/shared/Enemies"), Items = require("../src/shared/Items"), Secondaries = require("../src/shared/Secondaries"), Cores = require("../src/shared/Cores") }),
	Zones = require("../src/shared/Zones"), Skins = require("../src/shared/Skins"), Geo = require("../src/shared/Geo"),
}
-- Everybody has been found already, unless a test says otherwise.
local meetAll = Sim.addPlayer
function Sim:addPlayer(...)
	local p = meetAll(self, ...)
	p.progress.cores = { Steel = true, Blood = true, Samurai = true }
	return p
end
local function setup(core: string, items: { [string]: number }?, unique: string?): (any, any)
	local sim = Sim.new(defs, 5, function() end)
	local p = sim:addPlayer(1, "a")
	sim:selectCore(1, core)
	for _ = 1, 40 do
		sim:step(1 / 30)
	end
	assert(sim.floor == 1 and sim.room)
	sim.boxes, sim.spawned, sim.phase = {}, true, "combat"
	sim.pendingSpawns = 1 -- keeps the empty test room from counting as cleared
	for id, level in items or {} do
		table.insert(p.items, { id = id, level = level })
	end
	p.unique = unique
	sim:recompute(p)
	p.hp, p.ammo = p.maxHp, p.stats.mag or 0
	p.x, p.z, p.fireTokens = 0, 0, 2
	return sim, p
end
local function dummy(sim: any, x: number, z: number): any
	local e = sim:spawn("Charger", false, x, z)
	e.hp, e.maxHp, e.nextAttack, e.flank = 5000, 5000, math.huge, 0
	e.def = setmetatable({ speed = 0, ai = "charge" }, { __index = e.def })
	table.insert(e.history, { x, z })
	return e
end
local function wait(sim: any, t: number)
	for _ = 1, math.ceil(t * 30) do
		sim:step(1 / 30)
	end
end
local passed = 0
local function check(name: string, ok: any)
	assert(ok, "FAILED: " .. name)
	passed += 1
end

-- Cheating
local sim, p = setup("Frost")
local e = dummy(sim, 20, 0)
sim:claimHit(1, 99, 1, e.id)
check("hit without a shot is ignored", e.hp == 5000)
sim:fire(1, 1, math.pi, 0, 0)
wait(sim, 0.4)
sim:claimHit(1, 1, 1, e.id)
check("hit in the wrong direction is ignored", e.hp == 5000)
sim:fire(1, 2, 0, 0, 0)
sim:claimHit(1, 2, 1, e.id)
check("hit before the bullet could arrive is ignored", e.hp == 5000)
wait(sim, 0.3)
sim:claimHit(1, 2, 1, e.id)
check("honest hit lands", e.hp < 5000)
local hp = e.hp
sim:claimHit(1, 2, 1, e.id)
sim:claimHit(1, 2, 2, e.id)
check("double hits and fake pellets are ignored", e.hp == hp)
p.shots = {}
for i = 10, 60 do
	sim:fire(1, i, 0, 0, 0)
end
local n = 0
for _ in p.shots do
	n += 1
end
check("fire rate is capped", n <= 2)
sim.boxes = { { 10, 0, 6, 6 } }
wait(sim, 2)
sim:fire(1, 70, 0, 0, 0)
wait(sim, 0.3)
hp = e.hp
sim:claimHit(1, 70, 1, e.id)
check("shots through walls are ignored", e.hp == hp)
sim:buy(1, 1)
sim:pickItem(1, 1)
sim:selectCore(1, "Fire")
check("no shopping, free items or character swaps mid-room", p.core == "Frost" and #p.items == 0)

-- Ammo, timed reload, heat
sim, p = setup("Frost")
sim.boxes = {}
for i = 1, 7 do
	p.fireTokens = 2
	sim:fire(1, i, 0, 0, 0)
end
check("an empty magazine starts a reload", p.ammo == 0 and p.reloadAt ~= nil)
p.fireTokens = 2
sim:fire(1, 8, 0, 0, 0)
check("no shooting while reloading", p.shots[8] == nil)
sim:reload(1)
check("pressing reload too early jams it", p.reloadTried and p.ammo == 0)
wait(sim, 1.6)
check("a jammed reload still finishes, without the bonus", p.ammo == 7 and not p.power)
p.fireTokens = 2
sim:fire(1, 9, 0, 0, 0)
sim:reload(1)
wait(sim, 1.45 * 0.58)
sim:reload(1)
check("a timed reload finishes early with bonus damage", p.ammo == 7 and p.power)
p.fireTokens = 2
sim:fire(1, 10, 0, 0, 0)
check("the bonus applies to shots", p.shots[10].bonus == defs.Tuning.PerfectBonus)
sim, p = setup("Steel")
for i = 1, 80 do
	p.fireTokens = 2
	sim:fire(1, i, 0, 0, 0)
end
check("the minigun overheats and locks", p.overheatUntil > sim.time and p.shots[80] == nil)
sim:ability(1)
p.fireTokens = 2
sim:fire(1, 81, 0, 0, 0)
check("Lockdown clears heat and roots you", p.heat == 0 and p.shots[81] ~= nil and sim:walkSpeed(p) == 0)
check("Lockdown is active", p.lockUntil > sim.time)
sim.pendingSpawns = 0
sim:step(1 / 30)
check("Lockdown ends when the room is cleared", sim.phase == "clear" and p.lockUntil < sim.time and sim:walkSpeed(p) > 0)
p.abilityAt = 0
sim:ability(1)
check("no Lockdown in a cleared room", p.lockUntil < sim.time)
sim, p = setup("Steel", nil, "Meltdown")
local near = dummy(sim, 8, 0)
p.heat = 99
sim:reportOverheat(1)
check("Meltdown explodes instead of locking", near.hp < 5000 and p.overheatUntil < sim.time)

-- Items
sim, p = setup("Storm")
sim.phase = "clear"
for i = 1, 5 do
	p.choices = { { kind = "item", options = { defs.Items.Order[i] } } }
	sim:pickItem(1, 1)
end
check("five items fit", #p.items == 5)
p.choices = { { kind = "item", options = { "Drone" } } }
sim:pickItem(1, 1)
check("a sixth needs a slot to replace", #p.items == 5 and sim:has(p, "Drone") == 0)
sim:pickItem(1, 1, 2)
check("replacing a slot works", #p.items == 5 and p.items[2].id == "Drone")
p.choices = { { kind = "item", options = { "Drone" } } }
sim:pickItem(1, 1)
check("picking an item you hold levels it up", sim:has(p, "Drone") == 2)
-- Scrap
sim, p = setup("Fire")
sim.room.scrap = { [7] = { id = 7, x = 10, z = 0, amount = 2 } }
wait(sim, 0.1)
check("scrap stays put until you walk over it", p.scrap == 0)
p.x = 8
wait(sim, 0.1)
check("walking over scrap collects it", p.scrap == 2 and next(sim.room.scrap) == nil)

-- Permanent progress
sim, p = setup("Fire")
local baseDamage, baseHp = p.stats.damage, p.maxHp
sim:awardXp(100)
check("XP goes to the character you play", p.progress.xp.Fire == 100 and p.progress.xp.Storm == 0)
sim:givePart(1, "Heavy", 2)
check("parts for a locked slot are kept, not offered", p.progress.parts.Heavy == 2 and #p.choices == 0 and p.progress.loadout.Fire.barrel == nil)
local opened
sim.emit = function(name, data)
	opened = if name == "slot" then data else opened
end
sim:addXp(p, 700)
check("opening the barrel slot is announced and offers the part that was waiting for it", defs.Progress.level(p.progress.xp.Fire) == 2 and opened.slot == "barrel" and opened.part == "Heavy" and opened.rarity == 2 and not opened.new
	and #p.choices == 1 and p.choices[1].options[1] == "Heavy" and p.progress.loadout.Fire.barrel == nil)
sim.phase = "clear"
sim:pickItem(1, 0)
sim:givePart(1, "Vented", 2)
check("a new part is offered, never slotted by itself", p.choices[1].kind == "part" and p.progress.loadout.Fire.barrel == nil)
sim:pickItem(1, 0)
check("keeping things as they are still keeps the part", p.progress.loadout.Fire.barrel == nil and p.progress.parts.Vented == 2 and #p.choices == 0)
sim:givePart(1, "Rusty", 4)
sim:pickItem(1, 1)
check("taking the offer slots it mid-run", p.progress.loadout.Fire.barrel == "Rusty" and p.stats.damage > baseDamage * 1.05)
sim:givePart(1, "Vented", 3)
check("a better copy of a part you know is not offered again", #p.choices == 0 and p.progress.parts.Vented == 3)
sim:addXp(p, 1600)
check("the core slot never opens empty", opened.slot == "core" and opened.new and opened.rarity == defs.Parts.CoreRarity and defs.Progress.level(p.progress.xp.Fire) >= 5 and p.choices[1] and defs.Parts.get(p.choices[1].options[1]).core == "Fire")
local firstCore = p.choices[1].options[1]
sim:pickItem(1, 1)
check("a core part changes how you play right away", p.unique == firstCore)
check("a worse copy never replaces a better one", not sim:givePart(1, "Heavy", 1) and p.progress.parts.Heavy == 2)
sim:equip(1, "Fire", "barrel", nil)
check("the gun cannot be changed during a run", p.progress.loadout.Fire.barrel == "Rusty")
sim:leaveRun(1)
check("leaving a solo run returns to the menu", sim.phase == "lobby" and p.core == nil)
sim:equip(1, "Fire", "barrel", nil)
check("parts come out between runs", p.progress.loadout.Fire.barrel == nil)
sim:equip(1, "Fire", "barrel", "Brake")
check("you cannot equip a part you do not own", p.progress.loadout.Fire.barrel == nil)
sim:givePart(1, "Stock", 4)
sim:equip(1, "Fire", "grip", "Stock")
sim:equip(1, "Fire", "barrel", "Stock")
sim:equip(1, "Storm", "core", "Meteor")
check("parts only fit their own slot, character and level", next(p.progress.loadout.Storm) == nil and p.progress.loadout.Fire.grip == nil and p.progress.loadout.Fire.barrel == nil)
p.progress.xp.Fire = 1e5
sim:equip(1, "Fire", "grip", "Stock")
check("levels unlock slots", p.progress.loadout.Fire.grip == "Stock")
sim:selectCore(1, "Fire")
check("slotted parts count from the first room", p.unique == firstCore and p.maxHp > baseHp * 1.06 and p.hp == p.maxHp)
sim:equip(1, {}, 5, sim)
local cheat = defs.Progress.clean({ xp = { Fire = 700 }, parts = { Heavy = 99, Vented = 0 / 0, Dragon = 1, get = 3, Order = 2 }, loadout = { Fire = { barrel = "Heavy", grip = "Stock", core = "Railgun" }, Storm = 4 } }, defs.Cores.Order)
check("bad save data is cleaned", cheat.parts.Heavy == #defs.Parts.Rarities and cheat.parts.Vented == nil and cheat.parts.Dragon == 3 and cheat.parts.get == nil and cheat.parts.Order == nil
	and cheat.loadout.Fire.barrel == "Heavy" and cheat.loadout.Fire.grip == nil and cheat.loadout.Fire.core == nil)

-- Offers outlive the run they came from, items do not.
sim, p = setup("Fire")
p.progress.xp.Fire = 1000
sim:addChoice(p, "item")
sim:givePart(1, "Heavy", 1)
sim:givePart(1, "Vented", 2)
sim:finish(true)
check("the results screen only asks about parts", #p.choices == 2 and p.choices[1].options[1] == "Heavy")
sim:pickItem(1, 2)
sim:pickItem(1, "1")
check("an offer takes yes or no and nothing else", #p.choices == 2)
sim:pickItem(1, 1)
check("a part can go on after the run is over", p.progress.loadout.Fire.barrel == "Heavy" and #p.choices == 1)
sim:pickItem(1, 0)
check("and the next one can stay off", p.progress.loadout.Fire.barrel == "Heavy" and p.progress.parts.Vented == 2 and #p.choices == 0)
sim:pickItem(1, 1)
check("answering twice does nothing", p.progress.loadout.Fire.barrel == "Heavy")
sim, p = setup("Fire")
sim:givePart(1, "Leech", 1)
check("no offer while the slot is locked", #p.choices == 0 and p.progress.parts.Leech == 1)
sim, p = setup("Fire")
sim.floor, sim.room = defs.Run.Stages, { kind = "boss", x = 0, y = 0, scrap = {}, pickups = {}, barrels = {}, vents = {} }
p.progress.xp.Fire = 500
sim:roomCleared()
check("beating the last boss can open a slot, and its part is offered on the results screen", sim.phase == "results" and #p.choices >= 1 and p.choices[1].kind == "part")
check("the next slot is known", defs.Progress.nextSlot(0).id == "barrel" and defs.Progress.nextSlot(2).id == "core" and defs.Progress.nextSlot(14) == nil)

-- The training floor, played through once per kind of gun by someone who does what it says.
local function train(core: string, clumsy: boolean): (any, any, { string }, { string })
	local steps, notes, over = {}, {}, false
	local t = Sim.new(defs, 11, function(name, data)
		if name == "lesson" and data.id then
			table.insert(steps, data.id)
		elseif name == "lesson" and data.note then
			table.insert(notes, data.note)
		elseif name == "trained" then
			over = true
		elseif name == "xp" or name == "tickets" or name == "part" then
			error("training must not pay: " .. name)
		end
	end)
	t.training = {}
	local q = t:addPlayer(1, "a")
	t:selectCore(1, core)
	local shot, shotAt, once = 0, 0, {} :: any
	local function go(x: number, z: number)
		local d = math.sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2)
		local far = math.min(d, t:walkSpeed(q) / 30)
		if d > 0.1 then
			q.x += (x - q.x) / d * far
			q.z += (z - q.z) / d * far
		end
	end
	local function shoot(e: any)
		local aim = math.atan2(e.z - q.z, e.x - q.x)
		shot += 1
		t:fire(1, shot, aim, q.x, q.z)
		local id = shot
		t:after(0.4, function()
			t:claimHit(1, id, math.ceil(q.stats.pellets / 2), e.id)
		end)
	end
	local function fight()
		local _, e = next(t.enemies)
		if e then
			local d = math.sqrt((e.x - q.x) ^ 2 + (e.z - q.z) ^ 2)
			if d > (if q.stats.melee then 6 else 14) then
				go(e.x, e.z)
			end
			shoot(e)
		end
	end
	local step, seconds = nil, 0
	while not over and seconds < 400 do
		seconds += 1 / 30
		t:step(1 / 30)
		local T = t.training
		step = T.step and T.step.id
		if not step or T.doneAt then
			continue
		end
		local fresh = once.step ~= T.at
		once.step = T.at
		if fresh then
			once.at, once.tried = t.time, nil
		end
		if step == "move" then
			go(T.mark[1], T.mark[2])
		elseif step == "dash" then
			if clumsy and not once.walked then
				go(4, 0)
				once.walked = q.x > 0
			elseif math.abs(q.x + 8) > 7 then
				go(if q.x < -8 then -14 else -2, 0)
			else
				local side = if q.x < -8 then 1 else -1
				if t:dash(1, side, 0) then
					q.x += side * 15
				end
			end
		elseif step == "shoot" or step == "rage" or step == "fight" then
			if clumsy and step == "fight" and not once.died then
				once.died = true
				q.safeUntil = 0
				t:hurt(q, 9999, 0, 0)
				assert(q.down)
			end
			fight()
		elseif step == "heat" then
			if q.heat < (if clumsy and #notes < 3 then 200 else 80) and not once.tried then
				fight()
			else
				once.tried = true
			end
		elseif step == "reload" then
			if not q.reloadAt then
				t:reload(1)
			elseif not q.reloadTried and (clumsy or (t.time - q.reloadAt) / q.stats.reload > 0.55) then
				t:reload(1)
			end
		elseif step == "barrel" then
			local _, b = next(t.barrels)
			if math.abs(b.x - q.x) > (if q.stats.melee then 5 else 18) then
				go(b.x, b.z)
			end
			shoot(b)
		elseif step == "ability" then
			if clumsy and not once.alone then
				once.alone = true
				q.x, q.z = -40, 20
				t:ability(1)
			else
				go(0, 0)
				if math.abs(q.x) + math.abs(q.z) < 1 then
					t:ability(1, 1, 0)
				end
			end
		elseif step == "take" then
			go(-26, 0)
			t:interact(1)
		elseif step == "throw" then
			if clumsy and not once.missed then
				once.missed = true
				t:useSecondary(1, q.x - 20, q.z + 20)
			else
				t:useSecondary(1, 4, -17)
			end
		elseif step == "chest" then
			go(0, 3)
			if #q.choices == 0 then
				t:interact(1)
			else
				t:pickItem(1, 1)
			end
		elseif step == "scrap" then
			go(-24, 0)
		elseif step == "shop" then
			go(0, 3)
			t:buy(1, if clumsy then 3 else 2)
			t:buy(1, 1)
			if #q.choices > 0 then
				t:pickItem(1, 1)
			end
		elseif step == "door" or step == "exit" then
			go(47, 0)
		end
	end
	check(`{core} gets through training{if clumsy then " the hard way" else ""}, stuck at {step}`, over)
	check("nobody goes home with XP", q.progress.xp[core] == 0 and next(q.progress.parts) == nil and not q.down)
	return t, q, steps, notes
end
for _, core in defs.Cores.Order do
	local _, _, steps = train(core, false)
	local gun = if defs.Cores[core].melee then "rage" elseif defs.Cores[core].heat then "heat" else "reload"
	check(core .. " learns their own gun", steps[4] == gun and #steps == 16 and steps[16] == "exit")
end
for _, core in { "Fire", "Steel" } do
	local _, _, _, notes = train(core, true)
	local said = table.concat(notes, " ")
	check("mistakes are explained and forgiven: " .. said, said:find("walked") and said:find(if core == "Steel" then "hot" else "jam") and said:find("alone") and said:find("missed") and said:find("down"))
end
sim = Sim.new(defs, 3, function() end)
p = sim:addPlayer(1, "a")
check("someone new is offered the training", defs.Progress.isNew(p.progress))
check("finishing it pays once", sim:trained(1) and not sim:trained(1) and p.progress.ticketsEarned == defs.Progress.TrainingTickets and not defs.Progress.isNew(p.progress))
p.away = true
sim:addPlayer(2, "b")
sim:selectCore(2, "Fire")
wait(sim, 1.2)
check("a run does not wait for someone in training", sim.phase ~= "lobby" and p.core == nil)

-- Drop odds
local rolled = { 0, 0, 0, 0, 0 }
local rng = Sim.new(defs, 77, function() end)
local function rand(): number
	return rng:rand()
end
local collection = defs.Progress.clean(nil, defs.Cores.Order)
for _ = 1, 40000 do
	local _, r = defs.Parts.roll(collection, 1, 0, rand)
	rolled[r] += 1
end
for i, r in defs.Parts.Rarities do
	check(`{r.name} drops about {r.weight}% of the time`, math.abs(rolled[i] / 400 - r.weight) < 0.9)
end
check("the OP rarity never drops", rolled[5] == 0)
local coreId, coreRarity = defs.Parts.rollCore(collection, "Frost", rand)
check("core parts are epic or better and fit the character", defs.Parts.get(coreId).core == "Frost" and coreRarity >= 3)
-- No single part, and no full set of ordinary parts, is worth more than a couple of items.
for _, id in defs.Parts.Order do
	for stat, values in defs.Parts[id].stats do
		assert(#values == #defs.Parts.Rarities, id)
		assert(defs.Parts.Text[stat], stat)
		if not defs.Parts.Flat[stat] then
			assert(math.abs(values[1]) <= 0.06 and math.abs(values[4]) <= 0.22, `{id} is too strong`)
		end
	end
end
local bosses = 0
for _ = 1, 20000 do
	local id, r = defs.Parts.roll(collection, 5, 5, rand)
	if id then
		assert(r > (collection.parts[id] or 0), "useless drop")
		collection.parts[id] = r
	end
	bosses += 1
	local left = false
	for _, part in defs.Parts.Order do
		left = left or collection.parts[part] ~= 4
	end
	if not left then
		break
	end
end
print(`every ordinary part at legendary takes about {bosses} drops`)
check("a finished collection drops nothing useless", defs.Parts.roll(collection, 2, 5, rand) == nil)

-- Chapters
sim, p = setup("Fire")
local function startAt(best: number, chapter: any, dark: boolean?): any
	local s = Sim.new(defs, 9, function() end)
	local q = s:addPlayer(1, "a")
	s:setProgress(1, { best = best })
	s:selectCore(1, "Fire", chapter, dark)
	for _ = 1, 60 do
		s:step(1 / 30)
	end
	return s, q
end
check("a new player starts at chapter 1", startAt(0, 1).chapter == 1)
check("locked chapters fall back to chapter 1", startAt(0, 3).chapter == 1 and startAt(2, "x").chapter == 1 and startAt(2, 1.5).chapter == 1)
check("beating a chapter opens the next", startAt(1, 2).chapter == 2)
check("nightmare needs the chapter beaten first", not startAt(0, 1, true).nightmare and startAt(1, 1, true).nightmare and not startAt(1, 2, true).nightmare)
local s2, q2 = startAt(1, 2)
check("starting later gives nothing extra", #q2.choices == 0 and #q2.items == 0)
for chapter = 1, 8 do
	s2 = startAt(20, chapter)
	for floor = 1, defs.Run.Stages do
		check("the zone's own boss waits on the last floor only", (s2.bossKind == s2:zone().boss) == (floor == defs.Run.Stages))
		if floor < defs.Run.Stages then
			s2:nextFloor()
		end
	end
end
s2, q2 = startAt(1, 1, true)
s2.floor = defs.Run.Stages
s2.room.kind = "boss"
s2:roomCleared()
check("beating the last boss ends the run", s2.phase == "results")
check("a nightmare chapter pays a crate and tickets", q2.progress.cratesEarned == 1 and q2.progress.nightmare == 1 and q2.progress.ticketsEarned == (defs.Run.TicketsPerBoss + defs.Run.TicketsPerChapter) * 2)

-- Tickets, crates and skins
s2:openCrate(1)
check("no crates during a run", q2.progress.cratesOpened == 0)
s2.phaseTime = 5
s2:restart(1)
s2:openCrate(1)
s2:openCrate(1)
check("a crate opens once", q2.progress.cratesOpened == 1)
s2:buySkin(1, "Gilded")
check("skins cost tickets", not q2.progress.skins.Gilded)
q2.progress.ticketsEarned = q2.progress.ticketsSpent + 1400
s2:buySkin(1, "Gilded")
s2:buySkin(1, "Gilded")
check("buying takes the price once", q2.progress.skins.Gilded and defs.Progress.tickets(q2.progress) == 0)
q2.progress.skins.Hellion = nil -- in case the crate held it
s2:wearSkin(1, "Storm", "Gilded")
s2:wearSkin(1, "Fire", "Hellion")
check("you can only wear your own skins on their character", q2.progress.wearing.Storm == nil and q2.progress.wearing.Fire == nil)
s2:wearSkin(1, "Fire", "Gilded")
check("wearing works", q2.progress.wearing.Fire == "Gilded")
local pulls = { tickets = 0, [1] = 0, [2] = 0, [3] = 0 }
for _ = 1, 20000 do
	local got = defs.Skins.open({}, rand)
	if got.skin then
		pulls[defs.Skins.get(got.skin).rarity] += 1
	else
		pulls.tickets += 1
	end
end
check("crate odds are what Skins.luau says", math.abs(pulls.tickets / 200 - defs.Skins.Crate.tickets) < 1.2 and math.abs(pulls[1] / 200 - defs.Skins.Crate.common) < 1.2 and math.abs(pulls[2] / 200 - defs.Skins.Crate.rare) < 0.7 and math.abs(pulls[3] / 200 - defs.Skins.Crate.legendary) < 0.4)
local all = {}
for _, skin in defs.Skins.List do
	all[skin.id] = true
	assert(defs.Cores[skin.core] and (skin.swap or skin.all), skin.id)
end
for _ = 1, 200 do
	local got = defs.Skins.open(all, rand)
	assert(got.tickets or got.duplicate and got.duplicate > 0, "a crate gave nothing")
end
local junk = defs.Progress.clean({ best = -4, ticketsEarned = 5, ticketsSpent = 900, cratesEarned = 0 / 0, skins = { Gilded = true, get = true }, wearing = { Fire = "Gilded", Storm = "Gilded", Steel = 4 } }, defs.Cores.Order)
check("bad shop data is cleaned", junk.best == 0 and defs.Progress.tickets(junk) == 0 and junk.cratesEarned == 0 and junk.wearing.Fire == "Gilded" and junk.wearing.Storm == nil and junk.skins.get == nil)

-- Pausing
sim, p = setup("Fire")
sim:setPaused(true)
local before = sim.time
wait(sim, 1)
check("a solo pause freezes the run", sim.time == before and sim:walkSpeed(p) == 0)
sim:addPlayer(2, "b")
check("a second player joining ends the pause", not sim.paused)
sim:setPaused(true)
check("co-op cannot be paused", not sim.paused)

-- Floors
for seed = 1, 200 do
	local f = Sim.new(defs, seed * 31, function() end)
	f.floor = seed % 6 + 1
	f:buildFloor()
	local kinds: { [string]: number } = {}
	for _, room in f.rooms do
		kinds[room.kind] = (kinds[room.kind] or 0) + 1
	end
	assert(kinds.boss == 1 and kinds.item == 1 and kinds.shop == 1 and kinds.start == 1, "bad floor")
end
check("200 floors each have one boss, item room and shop", true)

-- Elements and abilities
sim, p = setup("Frost")
e = dummy(sim, 8, 0)
sim:ability(1)
check("Ice Blast chills", e.chill >= 60 and e.hp < 5000)
sim:chill(e, 50, p)
check("full chill freezes", sim:isFrozen(e))
p.abilityAt, hp = 0, e.hp
sim:ability(1)
check("Ice Blast shatters frozen enemies", hp - e.hp >= 130)
hp = e.hp
sim:ability(1)
check("ability cooldown holds", e.hp == hp)

sim, p = setup("Fire", nil, "Meteor")
e = dummy(sim, 8, 0)
sim:ability(1)
hp = e.hp
wait(sim, 1.6)
check("Falling Star lands after Flame Ring", hp - e.hp > 90)
sim, p = setup("Fire", nil, "Phoenix")
sim:hurt(p, 999, 0, 0)
check("Phoenix Heart cheats death once", not p.down and p.hp > 0)
p.safeUntil = 0
sim:hurt(p, 999, 0, 0)
check("but only once per floor", p.down)

sim, p = setup("Storm")
e = dummy(sim, 6, 0)
local others = { dummy(sim, 14, 0), dummy(sim, 22, 0), dummy(sim, 30, 0), dummy(sim, 38, 0) }
sim:ability(1)
sim:bulletHit(p, e, 10, 6, p.stats)
check("Overcharge chains to 2", others[2].hp < 5000 and others[3].hp == 5000)

-- Secondaries
for _, kind in defs.Secondaries.Order do
	sim, p = setup("Fire")
	e = dummy(sim, 5, 0)
	p.secondary = kind
	sim:useSecondary(1, 5, 0)
	local burned = false
	for i = 1, 60 do
		if kind == "Gloves" then
			sim:fire(1, 500 + i, 0, 0, 0)
		elseif kind == "Mines" and i == 25 and sim.mines[1] then
			e.x, e.z = sim.mines[1].x, sim.mines[1].z
		end
		sim:step(1 / 30)
		burned = burned or e.burn > 0
	end
	if kind ~= "Watch" then
		check(kind .. " deals damage", e.hp < 5000)
		check(kind .. " applies the core's element", burned)
	end
end
sim, p = setup("Fire")
p.secondary = "Wall"
sim:useSecondary(1, 10, 0)
sim:shoot(20, 0, math.pi, 25, 10, 0.8)
wait(sim, 1.2)
check("Shield Wall stops bullets", p.hp == p.maxHp and #sim.bullets == 0)

-- Bullets, dash, freeze-cancel
sim, p = setup("Fire")
sim:shoot(10, 0, math.pi, 25, 10, 0.8)
wait(sim, 1)
check("enemy bullets hurt", p.hp == 90)
sim, p = setup("Fire")
sim:strike(0, 0, 5, 0.1, 10)
sim:dash(1, 1, 0)
wait(sim, 0.25)
check("dashing dodges hits", p.hp == 100)
sim, p = setup("Frost")
local bomb = sim:spawn("Exploder", false, 4, 0)
bomb.hp = 9999
wait(sim, 0.2)
check("Volatile lights its fuse", bomb.state == "windup" and #sim.strikes == 1)
sim:chill(bomb, 200, p)
wait(sim, 0.1)
check("freezing cancels the explosion", #sim.strikes == 0)

-- Nocturne
local blood = defs.Cores.Blood.blood
sim, p = setup("Blood")
e = dummy(sim, 12, 0)
sim:fire(1, 1, 0, 0, 0)
check("Nocturne's shots cost health and hit harder", math.abs(p.maxHp - blood.cost - p.hp) < 1e-6 and math.abs(p.shots[1].bonus - 1 - blood.bonus) < 1e-6)
p.hp, p.fireTokens = p.maxHp * blood.floor, 2
sim:fire(1, 2, 0, 0, 0)
check("she stops paying when she is low, and hits normally", p.hp == p.maxHp * blood.floor and p.shots[2].bonus == 1)
sim.phase, p.hp, p.fireTokens = "clear", p.maxHp, 2
sim:fire(1, 3, 0, 0, 0)
check("shooting in a cleared room is free", p.hp == p.maxHp)
sim.phase, p.hp = "combat", 50
sim:kill(sim:spawn("Chaser", false, 5, 0), p)
check("kills give blood back", p.hp == 50 + blood.drink)
p.hp = 50
sim:ability(1)
check("Last Call hurts and heals", e.hp < 5000 and p.hp == 50 + defs.Cores.Blood.ability.heal)
sim, p = setup("Blood", nil, "Vein")
p.hp = 1.2
sim:fire(1, 1, 0, 0, 0)
check("Open Vein never kills you and pays best near death", p.hp == 1.2 and p.shots[1].bonus > 2.1)
p.hp, p.fireTokens = 20, 2
sim:fire(1, 2, 0, 0, 0)
check("Open Vein keeps paying below the floor", p.hp == 20 - blood.cost)
sim, p = setup("Blood", nil, "Colony")
e = dummy(sim, 12, 0)
p.hp = 50
for _ = 1, 5 do
	sim:bulletHit(p, e, 1, 12, p.stats)
end
wait(sim, 0.6)
check("every fifth hit sends a bat", e.hp <= 5000 - 5 - 45 and p.hp == 51)
sim, p = setup("Blood", nil, "Noon")
e = dummy(sim, 30, 0)
sim:ability(1)
wait(sim, 1.5)
check("High Noon shoots past the drain's reach", math.abs(e.hp - (5000 - 12 * 42)) < 1e-6)

-- The new enemies
sim, p = setup("Storm")
p.safeUntil = math.huge
sim:kill(sim:spawn("Sludge", false, 20, 0), p)
wait(sim, 0.3)
local minis = {}
for _, o in sim.enemies do
	table.insert(minis, o)
end
check("Sludge splits in two smaller ones", #minis == 2 and minis[1].mini and minis[1].radius < defs.Enemies.Sludge.radius and minis[1].drop == 0)
sim:kill(minis[1], p)
sim:kill(minis[2], p)
wait(sim, 0.3)
check("and those do not split again", sim.enemyCount == 0)
local function fight(kind: string, seconds: number, x: number): (any, any, { [string]: number }, number, number)
	local events: { [string]: number } = {}
	local s, q = setup("Storm")
	s.emit = function(name: string)
		events[name] = (events[name] or 0) + 1
	end
	q.safeUntil = math.huge
	local foe = s:spawn(kind, false, x, 0)
	foe.hp, foe.maxHp = 1e6, 1e6
	local strikes, bullets = 0, 0
	for _ = 1, seconds * 30 do
		s:step(1 / 30)
		strikes, bullets = math.max(strikes, #s.strikes), math.max(bullets, #s.bullets)
	end
	return foe, s, events, strikes, bullets
end
local foe, _, ev, strikes, bullets = fight("Spitter", 6, 22)
check("rats lob over cover", ev.goo and ev.goo >= 2 and strikes >= 1 and bullets == 0)
foe, _, ev, strikes, bullets = fight("Dealer", 4, 20)
check("dealers throw three cards", bullets >= 3)
foe, _, ev = fight("Roller", 5, 20)
check("dice charge three times in a row", ev.line >= 3)
foe, _, ev, strikes = fight("Thorn", 5, 20)
check("flytraps never move but reach you", foe.x == 20 and foe.z == 0 and strikes >= 3)
foe, _, ev = fight("Buzzer", 5, 30)
check("hornets dart in", ev.line >= 2)
foe, _, ev, strikes, bullets = fight("Drifter", 5, 30)
check("drifters blink next to you and let go of a ring", ev.warp >= 1 and bullets >= 5)
foe, _, ev, strikes = fight("Stinger", 5, 18)
check("scorpions throw three in a row", strikes >= 2 and ev.goo >= 2)
foe, _, ev, strikes = fight("Thorn", 5, 46)
check("far away flytraps still reach you", strikes >= 3)
foe, _, ev, strikes = fight("Icebox", 5, 12)
check("freezers breathe a cone", strikes == 3 and ev.ring >= 1)
do
	local s, q = setup("Storm")
	local cold = s:spawn("Icebox", false, 9, 0)
	cold.nextAttack = 0
	s:step(1 / 30)
	check("freezers warn first", cold.state == "windup" and q.hp == q.maxHp)
	local pace = s:walkSpeed(q)
	wait(s, 0.8)
	check("and slow whoever they catch", q.hp < q.maxHp and s:walkSpeed(q) < pace)
	cold.nextAttack = 0
	wait(s, 0.1)
	s:chill(cold, 200, q)
	s:step(1 / 30)
	check("freezing one cancels the whole cone", #s.strikes == 0)

	s, q = setup("Storm")
	q.safeUntil = math.huge
	local box, crab, far = s:spawn("Boombox", false, 26, 0), s:spawn("Chaser", false, 20, 0), s:spawn("Chaser", false, -40, 20)
	box.nextAttack = 0
	wait(s, 1)
	check("a boombox speeds up those near it, not the rest", crab.hypeUntil and crab.hypeUntil > s.time and not far.hypeUntil and not box.hypeUntil)

	-- A volatile hurts its friends too.
	s, q = setup("Storm")
	q.safeUntil = math.huge
	local boom, tough = s:spawn("Exploder", false, 5, 0), s:spawn("Charger", false, 9, 0)
	tough.nextAttack, boom.hp = math.huge, 9999
	wait(s, 1.2)
	check("a volatile hurts whoever stands next to it", boom.dead and tough.hp < tough.maxHp)

	-- A rammer that hits a crate is dizzy for longer, and its line stops there.
	local line
	s, q = setup("Storm")
	s.emit = function(name, data)
		line = if name == "line" then data else line
	end
	q.x, q.safeUntil = 20, math.huge
	s.boxes = { { 30, 0, 8, 8 } }
	local ram = s:spawn("Charger", false, 5, 0)
	ram.nextAttack = 0
	wait(s, 1.45)
	check("a rammer's line ends at cover", line and line.len < 25)
	check("and hitting it leaves them dizzy", ram.state == "rest" and ram.stateEnd - s.time > defs.Enemies.Charger.rest)

	-- Shooters take turns.
	s, q = setup("Storm")
	q.safeUntil = math.huge
	for i = 1, 6 do
		s:spawn("Shooter", false, 24, i * 4 - 14).nextAttack = 0
	end
	local before, most = 0, 0
	for _ = 1, 60 do
		s:step(1 / 30)
		local winding = 0
		for _, o in s.enemies do
			winding += if o.state == "windup" then 1 else 0
		end
		most, before = math.max(most, winding - before), winding
	end
	check("shooters do not all fire at once", most == 1)

	-- The last one comes looking for you.
	s, q = setup("Storm")
	s.pendingSpawns, s.reserve = 0, {}
	q.safeUntil = math.huge
	s:spawn("Shooter", false, 40, 20).nextAttack = math.huge
	wait(s, 2.5)
	check("the last one hunts you", s.hunting)
end

-- Rooms: every wave has a shape, nothing arrives on top of you, everything planned does arrive.
for chapter = 1, 8 do
	for seed = 1, 12 do
		local s, q = setup("Storm")
		s.chapter, s.floor, s.rngState = chapter, seed % 5 + 1, seed * 7919 + chapter
		s:buildFloor()
		for _, r in s.rooms do
			if r.kind == "combat" and r.dist > 0 then
				local planned, came, bounty, room = 0, 0, 0, s.room
				s.emit = function(name, d)
					if name == "warn" and not d.danger then
						assert((d.x - q.x) ^ 2 + (d.z - q.z) ^ 2 > 10 ^ 2, "an enemy arrives on top of you")
					elseif name == "spawn" then
						came += 1
						bounty += if d.bounty then 1 else 0
					end
				end
				s:enterRoom(r, "W")
				s:spawnRoom()
				planned = s.pendingSpawns
				for _, wave in s.reserve do
					planned += #wave.squad
					local kinds, n = {}, 0
					for _, foe2 in wave.squad do
						n += if kinds[foe2[1]] then 0 else 1
						kinds[foe2[1]] = true
					end
					assert(n >= 1 and n <= 6, "a wave is a jumble")
				end
				assert(planned >= 4 and planned <= 60, `{planned} enemies in a room`)
				for _ = 1, 30 * 40 do
					q.hp, q.safeUntil = q.maxHp, math.huge
					s:step(1 / 30)
					for _, foe2 in table.clone(s.enemies) do
						s:kill(foe2, nil)
						foe2.def = nil
					end
					if s.phase == "clear" then
						break
					end
				end
				assert(s.phase == "clear", "the room never ends")
				assert(came >= planned, `{came} of {planned} arrived`)
				assert(bounty == (if r.mod == "Bounty" then 1 else 0), "a bounty room has one target")
			end
		end
	end
end
check("rooms are built, arrive and end", true)
foe, sim, ev, strikes = fight("Orbiter", 5, 25)
check("watchers fire a beam", ev.line >= 1 and strikes == 1)
sim.boxes = {}
for _ = 1, 300 do
	if foe.state == "windup" then
		break
	end
	sim:step(1 / 30)
end
sim:chill(foe, 200, sim.players[1])
sim:step(1 / 30)
check("freezing a watcher cancels its beam", #sim.strikes == 0)
for _, id in defs.Run.Bosses do
	local used = {}
	for _, pattern in defs.Enemies[id].patterns do
		for _, attack in pattern do
			used[attack] = true
		end
	end
	local boss, world = setup("Storm"), nil
	boss.pendingSpawns = 1
	for _, q in boss.players do
		q.safeUntil = math.huge
	end
	world = boss:spawn(id, false, 0, -10)
	boss.floor = 5
	for phase = 1, 3 do
		world.hp = world.maxHp * (1.05 - phase / 3)
		world.small = false
		for _ = 1, 30 * 25 do
			boss:step(1 / 30)
		end
		assert(world.bossPhase == phase, `{id} did not reach phase {phase}`)
	end
	check(id .. " gets through all three phases", next(used) ~= nil and (not used.summon or defs.Enemies[defs.Enemies[id].minion] ~= nil))
end

-- Boss fights: every attack is there, warned about and followed by a break.
local seenBy: { [string]: string } = {}
for _, id in defs.Run.Bosses do
	local d = defs.Enemies[id]
	local early = {}
	for phase, pattern in d.patterns do
		for _, attack in pattern do
			check(`{id} knows how to do {attack}`, Sim.BossAttacks[attack] ~= nil)
			check(`only one boss does {attack}`, attack == "summon" or attack == "charge" or (seenBy[attack] or id) == id)
			seenBy[attack] = id
			early[attack] = early[attack] or phase
		end
	end
	check(id .. " opens its last phase with something new", early[d.patterns[3][1]] == 3 and #d.rage == 2)
	for _, players in { 1, 4 } do
		local s = setup("Storm")
		for i = 2, players do
			s:addPlayer(i, "p" .. i)
			s:selectCore(i, "Storm")
		end
		s.phase, s.pendingSpawns, s.floor = "combat", 1, 5
		s.boxes = defs.Rooms.Boss[1]
		local boss, calm, minions = nil, s.time, 0
		local strike, laser, shoot = s.strike, s.laser, s.shoot
		s.strike = function(_, x, z, r, delay, dmg)
			assert(delay >= 0.7, `{id}: a circle with only {delay} s of warning`)
			assert(s.time > calm + 0.6, `{id}: attacked while arriving or raging`)
			return strike(s, x, z, r, delay, dmg)
		end
		s.laser = function(_, x, z, a, len, w, delay, dmg, color)
			assert(delay >= 0.7, `{id}: a beam with only {delay} s of warning`)
			return laser(s, x, z, a, len, w, delay, dmg, color)
		end
		s.shoot = function(_, x, z, a, speed, dmg, r, look)
			assert(speed <= 34, `{id}: bullets too fast to dodge`)
			if (x - boss.x) ^ 2 + (z - boss.z) ^ 2 > 1 and look ~= "rat" and look ~= "petal" then -- those two run along a marked lane or leave a pod
				for _, q in s.players do
					assert((q.x - x) ^ 2 + (q.z - z) ^ 2 > 4.9 ^ 2, `{id}: a bullet appeared on top of somebody`)
				end
			end
			return shoot(s, x, z, a, speed, dmg, r, look)
		end
		boss = s:spawn(id, false, 0, -4)
		for _, q in s.players do
			q.hp, q.maxHp = 1e9, 1e9
			q.x, q.z = -30 + q.key * 14, 18 - q.key * 3
		end
		for phase = 1, 3 do
			boss.hp = boss.maxHp * (1.05 - phase / 3)
			local rested = false
			for _ = 1, 30 * 28 do
				for _, helper in s.enemies do
					if helper ~= boss then
						helper.frozenUntil = math.huge -- only the boss is on trial
					end
				end
				local was = boss.bossPhase
				s:step(1 / 30)
				if boss.bossPhase ~= was then
					calm = s.time
				end
				rested = rested or boss.state == "dazed" and boss.bossPhase == phase
				minions = math.max(minions, s.enemyCount - 1 + s.pendingSpawns - 1)
				assert(math.abs(boss.x) <= defs.Tuning.Half.x and math.abs(boss.z) <= defs.Tuning.Half.z, `{id} left the room`)
				assert(#s.bullets < 180, `{id}: too many bullets`)
			end
			assert(rested, `{id} never stops for breath in phase {phase}`)
		end
		check(`{id} keeps its helpers within bounds`, minions <= 6 + 2 * (players - 1))
	end
end
local function lone(id: string, phase: number, x: number, z: number): (any, any, any)
	local s, q = setup("Storm")
	local boss = s:spawn(id, false, x, z)
	boss.small, boss.bossPhase, boss.hurry, boss.nextAttack, boss.hp = false, phase, 1, math.huge, boss.maxHp * (1.05 - phase / 3)
	q.hp, q.maxHp = 1e9, 1e9
	return s, q, boss
end
local bull
sim, p, bull = lone("Grinder", 1, 0, 0)
p.x, p.z = 20, 0
Sim.BossAttacks.ram(sim, bull, p)
wait(sim, 0.8)
p.z = 10
wait(sim, 1.2)
check("stepping aside makes the Grinder hit the wall and see stars", bull.x > 42 and bull.state == "dazed" and p.hp == 1e9)
local ghost
sim, p, ghost = lone("Stowaway", 3, 0, 0)
Sim.BossAttacks.echo(sim, ghost, p)
for i = 1, 30 * 6 do -- 16 studs per second in a wide circle
	p.x, p.z = math.cos(i / 30) * 16, math.sin(i / 30) * 16
	sim:step(1 / 30)
end
check("whoever keeps walking is never hit by the echo", p.hp == 1e9)
p.x, p.z = 0, 20
Sim.BossAttacks.echo(sim, ghost, p)
wait(sim, 2)
check("whoever stands still is", p.hp < 1e9)
local rolled
sim, p, rolled = lone("LadyLuck", 3, 0, 0)
local reel, rings = 0, {}
sim.emit = function(name: string, d: any)
	if name == "jackpot" then
		reel = d.n
	end
end
local shoot = sim.shoot
sim.shoot = function(...)
	rings[sim.time] = true
	return shoot(...)
end
local function count(): number
	local n = 0
	for _ in rings do
		n += 1
	end
	return n
end
for _ = 1, 12 do
	table.clear(rings)
	Sim.BossAttacks.jackpot(sim, rolled, p)
	wait(sim, 4)
	assert(count() == reel and reel >= 1 and reel <= 4, "the reels must show the number of rings")
end
table.clear(rings)
Sim.BossAttacks.sevens(sim, rolled, p)
wait(sim, 5.5)
check("three sevens pay seven rings, then she is broke", reel == 7 and count() == 7 and rolled.state == "dazed")
table.clear(rings)
rolled.state = "move"
rolled.bossPhase = 2
rolled.hp = rolled.maxHp * 0.6
Sim.BossAttacks.jackpot(sim, rolled, p)
rolled.hp = rolled.maxHp * 0.2
wait(sim, 2.5)
check("losing a phase calls off the attack it was in", count() == 0 and rolled.bossPhase == 3)
local worm2
sim, p, worm2 = lone("SandWorm", 3, 0, 0)
p.x, p.z = 10, 5
Sim.BossAttacks.hunt(sim, worm2, p)
local far = 0
for _ = 1, 30 * 10 do
	local x, z = worm2.x, worm2.z
	sim:step(1 / 30)
	far += if worm2.state == "charge" then math.sqrt((worm2.x - x) ^ 2 + (worm2.z - z) ^ 2) else 0
end
check("the hunt crosses the room three times", far > 120 and not worm2.fly)

-- Rooms: every layout, mirrored too, leaves the doors and all of its floor reachable for a large enemy.
do
	local Rooms, Geo, T = defs.Rooms, defs.Geo, defs.Tuning
	local bad = {}
	for _, kind in { "combat", "boss" } do
		for i in if kind == "boss" then Rooms.Boss else Rooms.Layouts do
			for flip = 0, 3 do
				local boxes = Rooms.boxes(kind, i + flip * 100)
				-- Enemies path through any gap they see, so a gap is either closed or wide enough for the largest.
				for a = 1, #boxes do
					for axis, lim in { T.Half.x, T.Half.z } do
						local gap = lim - math.abs(boxes[a][axis]) - boxes[a][axis + 2] / 2
						if gap > 0 and gap < 7.5 then
							table.insert(bad, `{kind} {i}: {gap} from the wall`)
						end
					end
					for b = a + 1, #boxes do
						local A, B = boxes[a], boxes[b]
						local dx = math.max(0, math.abs(A[1] - B[1]) - (A[3] + B[3]) / 2)
						local dz = math.max(0, math.abs(A[2] - B[2]) - (A[4] + B[4]) / 2)
						local gap = math.sqrt(dx * dx + dz * dz)
						if gap > 0 and gap < 7.5 then
							table.insert(bad, `{kind} {i}: gap of {gap}`)
						end
					end
				end
				local open, count = {}, 0
				for x = -44, 44, 2 do
					for z = -24, 24, 2 do
						local rx, rz = Geo.resolve(x, z, 2.9, boxes, T.Half)
						if rx == x and rz == z then
							open[x * 1000 + z] = { x, z }
							count += 1
						end
					end
				end
				local queue, seen, n = { { 44, 0 } }, { [44000] = true }, 0
				while #queue > 0 do
					local c = table.remove(queue) :: any
					n += 1
					for _, d in { { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 } } do
						local k = (c[1] + d[1]) * 1000 + c[2] + d[2]
						if open[k] and not seen[k] then
							seen[k] = true
							table.insert(queue, open[k])
						end
					end
				end
				if n ~= count or not (seen[-44000] and seen[24] and seen[-24]) then
					table.insert(bad, `{kind} {i} flip {flip}: {n} of {count}`)
				end
			end
		end
	end
	check("every layout is fully connected: " .. table.concat(bad, ", "), #bad == 0)
end

-- Barrels and vents
sim, p = setup("Storm")
p.safeUntil = 0
sim.boxes = {}
sim.barrels[900] = { id = 900, x = 26, z = 0 }
sim.barrels[901] = { id = 901, x = 34, z = 0 }
e = dummy(sim, 30, 5)
e.speed = 0
sim:fire(1, 1, 0, 0, 0)
sim:claimHit(1, 1, 1, 900)
check("a shot cannot reach a barrel before it could have flown there", not sim.barrels[900].lit)
wait(sim, 0.3)
sim:claimHit(1, 1, 1, 900)
check("shooting a barrel lights it", sim.barrels[900] and sim.barrels[900].lit)
wait(sim, 0.5)
check("it hurts enemies and sets off the next one", sim.barrels[900] == nil and sim.barrels[901] == nil and e.hp < 5000 * 0.55)
check("barrels far away do not hurt you", p.hp == p.maxHp)
sim.barrels[902] = { id = 902, x = p.x + 3, z = p.z }
sim:popBarrel(sim.barrels[902], p)
wait(sim, 0.3)
check("standing next to one does", p.hp < p.maxHp)
local made = 0
for seed = 1, 40 do
	local s = setup("Fire")
	s.rngState = seed * 7919
	s.floor = 2
	s:buildFloor()
	for _, r in s.rooms do
		for _, list in { r.barrels, r.vents } do
			for _, thing in list do
				made += 1
				local x, z = defs.Geo.resolve(thing.x, thing.z, 1.5, defs.Rooms.boxes(r.kind, r.layout), defs.Tuning.Half)
				assert(x == thing.x and z == thing.z, "a barrel or vent is inside cover")
			end
		end
	end
end
check("floors get barrels and vents", made > 100)

-- Teleporting between cleared rooms
sim, p = setup("Storm")
local home = sim.room
local other
for _, r in sim.rooms do
	if r.kind == "combat" and r ~= home then
		other = r
	end
end
sim.phase = "clear"
sim:warp(1, other.x, other.y)
check("you cannot teleport to a room you have not cleared", sim.room == home)
other.seen, other.cleared = true, true
sim.phase = "combat"
sim:warp(1, other.x, other.y)
check("or out of a fight", sim.room == home)
sim.phase, sim.lootUntil = "clear", 0
sim:warp(1, other.x, other.y)
check("alone it is instant", sim.room == other and sim.phase == "clear")
for i, layout in defs.Rooms.Layouts do
	home.layout, home.kind, home.cleared, home.seen = i, "combat", true, true
	sim:warpTo(home)
	local x, z = defs.Geo.resolve(p.x, p.z, defs.Tuning.PlayerRadius, sim.boxes, defs.Tuning.Half)
	assert(math.abs(x - p.x) + math.abs(z - p.z) < 0.01, `teleported into cover in layout {i}`)
end

-- Sight over pits, modifiers, second wave, overclock
sim, p = setup("Storm")
sim.boxes = { { 10, 0, 8, 8, "pit" }, { 30, 0, 8, 8 } }
check("bullets cross pits but not crates", #sim:cover() == 1)
for _, id in defs.Items.Order do
	if #p.items < defs.Items.Slots then
		table.insert(p.items, { id = id, level = defs.Items.MaxLevel })
	end
end
sim:recompute(p)
p.levels.Coin = 0 -- no lucky hits while measuring
e = dummy(sim, 20, 0)
sim:damage(e, 100, p, "hit")
p.choices = {}
sim:addChoice(p, "item")
check("with everything maxed you are offered an overclock", p.choices[1].kind == "overclock")
hp = e.hp
sim:pickItem(1, 1)
p.levels.Coin = 0
sim:damage(e, 100, p, "boom")
check("which adds 5% to every kind of damage", math.abs(hp - e.hp - 105) < 1e-6)
for n = 1, 20 do
	local s = setup("Fire")
	s.rngState, s.floor = n * 7919, 2
	s:buildFloor()
	local mods = 0
	for _, r in s.rooms do
		mods += if r.mod then 1 else 0
	end
	assert(mods == 1, "one modified room per floor")
end
passed += 1

-- Scrap slides to you; the worm dives, cannot be hurt down there, and comes up near you
sim, p = setup("Storm")
sim.phase, p.x, p.z = "combat", 0, 0
sim.room.scrap[77] = { id = 77, x = 9, z = 0, amount = 1 }
sim.room.scrap[78] = { id = 78, x = 20, z = 0, amount = 1 }
wait(sim, 2.5)
check("scrap close by comes to you", sim.room.scrap[77] == nil)
check("scrap far away stays", sim.room.scrap[78] ~= nil and sim.room.scrap[78].x == 20)
sim, p = setup("Storm")
local worm = sim:spawn("SandWorm", false, -30, 0)
worm.bossPhase, worm.step, worm.nextAttack, p.x, p.z, p.safeUntil = 1, 0, 0, 10, 0, math.huge
sim:step(1 / 30)
check("it starts by diving", worm.state == "under")
wait(sim, 0.3)
local whole = worm.hp
sim:damage(worm, 500, p, "hit")
check("it cannot be hurt under the sand", worm.hp == whole)
wait(sim, 1.2)
check("it comes up near you", (worm.x - 10) ^ 2 + worm.z ^ 2 < 60 and worm.state == "rise")
wait(sim, 1)
sim:damage(worm, 500, p, "hit")
check("and can be hurt again", worm.hp < whole)

-- Ronin: arcs, rage, super, cutting bullets
sim, p = setup("Samurai")
sim.boxes = {}
local front, behind = dummy(sim, 7, 0), dummy(sim, -9, 0)
sim:fire(1, 1, 0, 0, 0)
check("a cut hits in front, not behind", front.hp < 5000 and behind.hp == 5000)
check("hitting builds rage", p.rage > 0)
local slow = sim:fireRate(p)
p.rage = 90
check("rage makes him faster", sim:fireRate(p) > slow * 1.6)
sim.bullets = { { id = 7001, x = 6, z = 1, vx = 0, vz = 0, at = sim.time - 0.1, life = 5, r = 0.8, dmg = 5 } }
wait(sim, 0.5)
p.fireTokens = 2
sim:fire(1, 2, 0, 0, 0)
check("bullets in the arc are cut", #sim.bullets == 0)
p.rage, p.rageAt = 99, sim.time
sim:addRage(p, 5)
check("a full bar starts the super by itself", p.superUntil > sim.time and sim:fireRate(p) > slow * 2)
wait(sim, 5.2)
check("and empties it", p.superUntil == 0 and p.rage == 0)
p.rage, p.rageAt = 50, sim.time
wait(sim, 5)
check("rage drains out of a fight", p.rage < 30)
front.x, front.z, hp = 20, 0, front.hp
p.abilityAt = 0
check("Last Step moves you", sim:ability(1, 1, 0) == true)
wait(sim, 0.6)
check("and cuts what it passes", front.hp < hp - 100)

-- Modified Watch
sim, p = setup("Storm")
sim.boxes = {}
e = sim:spawn("Shooter", false, 30, 0)
sim.bullets = { { id = 7002, x = 20, z = 0, vx = -20, vz = 0, at = sim.time, life = 5, r = 0.8, dmg = 5 } }
sim:strike(p.x, p.z, 6, 0.8, 50)
p.secondary = "Watch"
sim:useSecondary(1, 5, 0)
hp = p.hp
local ex = e.x
wait(sim, 2.5)
check("stopped time stops enemies, bullets and warnings", e.x == ex and p.hp == hp and #sim.bullets == 1 and #sim.strikes == 1)
wait(sim, 1.6)
check("then everything carries on", p.hp < hp)

-- Utility items
sim, p = setup("Fire")
sim.boxes = {}
e = dummy(sim, 8.5, 0)
p.items = { { id = "Ball", level = 1 } }
sim:refit(p)
for _ = 1, 90 do
	e.x, e.z = 8, 0
	sim:step(1 / 30)
end
check("Spike Ball hits what it passes", e.hp < 5000)
local walk = sim:walkSpeed(p)
p.items = { { id = "Skates", level = 3 }, { id = "Plate", level = 2 } }
sim:refit(p)
check("Ice Skates are fast", sim:walkSpeed(p) > walk * 1.4)
p.safeUntil, hp = 0, p.hp
sim:hurt(p, 10, 0, 0)
check("Riot Plate softens hits", math.abs(hp - p.hp - 9) < 0.01)
p.items = { { id = "Magnet", level = 1 } }
sim:refit(p)
e.x, e.z = 18, 3
table.clear(e.history)
sim:fire(1, 900, 0, 0, 0)
wait(sim, 0.4)
hp = e.hp
sim:claimHit(1, 900, 3, e.id)
check("Magnetized Rounds may bend a little", e.hp < hp)
e.x, e.z = 5, 18
table.clear(e.history)
hp = e.hp
sim:claimHit(1, 900, 4, e.id)
check("but not around corners", e.hp == hp)

-- Leaving a barrel behind, vent kills, quitting, attacks that cancel each other
sim, p = setup("Storm")
sim.room.barrels[7] = { id = 7, x = 30, z = 0, lit = true }
sim:enterRoom(sim.room)
check("a barrel you ran from can still be shot later", sim.barrels[7] and not sim.barrels[7].lit)
sim, p = setup("Storm")
sim.pendingSpawns = 1
sim:kill(sim:spawn("Sludge", false, 20, 0), nil)
wait(sim, 0.3)
check("Sludge killed by a vent still splits", sim.enemyCount == 2)
sim, p = setup("Fire", nil, "Phoenix")
p.safeUntil, p.hp = 0, 1
for i = 1, 3 do
	local bomb = sim:spawn("Exploder", false, 4 + i, 0)
	bomb.hp, bomb.state, bomb.stateEnd = 1, "windup", math.huge
	bomb.strike = sim:strike(0, 0, 5, 0, 50)
end
wait(sim, 0.3)
check("a Phoenix revive in the middle of an attack does not break anything", p.hp > 1)
sim, p = setup("Storm")
local q = sim:addPlayer(2, "b", 77)
sim:selectCore(2, "Fire")
sim:leaveRun(2)
sim:selectCore(2, "Fire")
check("leaving a fight is not a free revive", q.core == nil)
sim.phase = "clear"
sim:selectCore(2, "Fire")
check("you can rejoin once the room is clear", q.core == "Fire")
sim:leaveRun(2)
sim:removePlayer(1)
check("a run nobody is in ends", sim.phase == "lobby")
defs.Skins.robux.BlueBlood = 123
q.progress.ticketsEarned = 1e6
sim:buySkin(2, "BlueBlood")
check("skins sold for Robux cannot be bought with tickets", not q.progress.skins.BlueBlood)
defs.Skins.robux.BlueBlood = nil
q.locked = true
sim:buySkin(2, "BlueBlood")
check("no spending while the save is loading", not q.progress.skins.BlueBlood)

-- Secondaries on the floor
sim, p = setup("Fire")
p.secondary = "Grenade"
sim.phase, sim.room.kind = "clear", "shop"
p.scrap, p.x, p.z = 50, 3, 0
for i, item in defs.Run.Shop do
	if item.id == "Secondary" then
		sim:buy(1, i)
	end
end
local dropped = nil
for _, pk in sim.pickups do
	dropped = pk
end
check("a gun crate drops your old secondary on the floor", p.secondary ~= "Grenade" and dropped and dropped.kind == "Grenade" and dropped.x > defs.Tuning.InteractRange)
local fresh = p.secondary
p.x, p.z = dropped.x, dropped.z
sim:interact(1)
check("and you can swap back", p.secondary == "Grenade" and select(2, next(sim.pickups)).kind == fresh)
for id, w in defs.Secondaries do
	if type(w) == "table" and w.cooldown then
		check(id .. " explains itself", #w.stats >= 2 and #w.desc > 10)
	end
end

-- Cards say what the code does
local Items = defs.Items
local function says(text: string, value: number, what: string)
	check(`the card is right about {what}: {text}`, text:find(`{math.round(value * 10) / 10}`, 1, true))
end
for level = 1, Items.MaxLevel do
	local _, bare = setup("Storm")
	for id, stat in { Slugs = { "damage", 1 }, Trigger = { "interval", -1 }, Mag = { "heat", -1 }, Drill = { "through", 0 }, Energy = { "recharge", -1 } } do
		local core = if id == "Mag" then "Steel" else "Storm" -- magazines round to whole bullets, heat does not
		local _, with = setup(core, { [id] = level })
		local _, bare = setup(core)
		local key, sign = stat[1], stat[2]
		local value = if sign == 0 then with.stats[key] elseif sign > 0 then with.stats[key] / bare.stats[key] - 1 else bare.stats[key] / with.stats[key] - 1
		local line = Items[id].stats[level]
		says(if id == "Drill" or id == "Energy" then line[2] else line[1], math.round(value * 100), id)
	end
	local s, w = setup("Storm", { Barrel = level })
	check("Sawn Barrel adds bullets and total damage", w.stats.pellets == 1 + level and math.abs(w.stats.pellets * w.stats.damage / bare.stats.damage - 1 - 0.14 * level) < 1e-6)
	says(Items.Barrel.stats[level][2], 14 * level, "Barrel")
	s, w = setup("Storm", { Plate = level })
	says(Items.Plate.stats[level][1], w.maxHp - bare.maxHp, "Plate")
	-- damage and healing, measured
	s, w = setup("Storm", { Boots = level })
	local foe = dummy(s, 6, 0)
	s:dash(1, 1, 0)
	says(Items.Boots.stats[level][1], 5000 - foe.hp, "Boots")
	s, w = setup("Storm", { Knuckles = level })
	foe = dummy(s, 6, 0)
	s:bulletHit(w, foe, 100, 11, w.stats)
	says(Items.Knuckles.stats[level][1], 5000 - foe.hp - 100, "Knuckles")
	foe.hp = 5000
	s:bulletHit(w, foe, 100, 13, w.stats)
	check("and Brass Knuckles do nothing further out", foe.hp == 4900)
	s, w = setup("Storm", { Knuckles = level, Boots = 1 })
	foe = dummy(s, 6, 0)
	s:dash(1, 1, 0)
	check("they count for dashes", math.abs(5000 - foe.hp - 80 * (1 + 0.28 * level)) < 1e-6)
	s, w = setup("Storm", { Keg = level })
	foe = dummy(s, 6, 0)
	local victim = dummy(s, 9, 0)
	victim.maxHp = 1000
	s:kill(victim, w)
	wait(s, 0.15)
	says(Items.Keg.stats[level][1], (5000 - foe.hp) / 10, "Keg")
	s, w = setup("Storm", { Fang = level })
	w.hp = 50
	s:kill(dummy(s, 9, 0), w)
	says(Items.Fang.stats[level][1], w.hp - 50, "Fang")
	s, w = setup("Storm", { Tags = level })
	w.abilityAt = 100
	s:kill(dummy(s, 9, 0), w)
	says(Items.Tags.stats[level][1], 100 - w.abilityAt, "Tags")
	s, w = setup("Storm", { Fork = level })
	foe = dummy(s, 6, 0)
	local reached = 0
	for i = 1, 5 do
		dummy(s, 6 + i * 6, 0)
	end
	s:bulletHit(w, foe, 100, 20, w.stats)
	for _, o in s.enemies do
		reached += if o ~= foe and math.abs(5000 - o.hp - 30) < 1e-6 then 1 else 0
	end
	says(Items.Fork.stats[level][1], reached, "Fork")
	s, w = setup("Storm", { Drone = level })
	dummy(s, 20, 0)
	w.damageDone = 0
	wait(s, 15)
	check("Scrap Drone shoots as often as it says", math.abs(w.damageDone / 15 / 22 - level / 0.75) < 0.35)
	s, w = setup("Storm", { Spinner = level })
	w.secondary = "Blast"
	says(Items.Spinner.stats[level][1], math.round((1 - s:secondaryCooldown(w) / defs.Secondaries.Blast.cooldown) * 100), "Spinner")
end

-- Cards only have room for so many lines
local widths = {}
for n in require("@lune/fs").readFile("src/client/Art.luau"):match("FontWidths = (%b{})"):gmatch("%d+") do
	table.insert(widths, tonumber(n))
end
local function widthOf(text: string): number
	local w = -1
	for i = 1, #text do
		w += (widths[text:byte(i) - 31] or 2) + 1
	end
	return w
end
local function linesOf(list: { string }, width: number): number
	local n = 0
	for _, stat in list do
		local line = nil
		for word in stat:gsub("^!", ""):upper():gmatch("%S+") do
			if line and widthOf(line .. " " .. word) <= width then
				line ..= " " .. word
			else
				n, line = n + 1, word
			end
		end
	end
	return n
end
for _, id in Items.Order do
	for level = 1, Items.MaxLevel do
		check(id .. " fits on its card", linesOf({ Items[id].desc }, 112) + linesOf(Items[id].stats[level], 116) <= 7)
	end
end
for id in defs.Parts do
	if defs.Parts.get(id) then
		for r = if defs.Parts.get(id).core then 3 else 1, 4 do
			check(`{id} fits in the gun setup, rarity {r}: {linesOf(defs.Parts.lines(id, r), 112)}`, linesOf(defs.Parts.lines(id, r), 112) <= 6)
		end
	end
end

-- Synergies
sim, p = setup("Frost", { Drill = 3 })
local line = { dummy(sim, 10, 0), dummy(sim, 18, 0) }
sim:fire(1, 1, 0, 0, 0)
wait(sim, 0.4)
sim:claimHit(1, 1, 1, line[1].id)
sim:claimHit(1, 1, 1, line[2].id)
check("Drill Bits hit the second one harder", math.abs((5000 - line[2].hp) / (5000 - line[1].hp) - 1.24) < 1e-6)
sim, p = setup("Fire", { Fork = 1 })
line = { dummy(sim, 10, 0), dummy(sim, 18, 0) }
sim:bulletHit(p, line[1], 10, 20, p.stats)
check("Tuning Fork spreads fire", line[2].burn > 0 and line[2].burn < line[1].burn)
sim, p = setup("Storm", { Mag = 1 })
p.ammo = p.stats.mag
sim:fire(1, 1, 0, 0, 0)
p.ammo, p.fireTokens = 5, 2
sim:fire(1, 2, 0, 0, 0)
check("Drum Mag pays off in the last third", p.shots[1].bonus == 1 and p.shots[2].bonus == 1.18)
sim, p = setup("Steel", { Mag = 1 }, "RedHot")
sim:fire(1, 1, 0, 0, 0)
sim:ability(1)
p.fireTokens = 2
sim:fire(1, 2, 0, 0, 0)
check("a gun near its limit counts too, and Lockdown is fully hot", p.shots[1].bonus == 1 and math.abs(p.shots[2].bonus - 1.6 * 1.18) < 1e-6)
sim, p = setup("Storm")
e = dummy(sim, 20, 0)
for _ = 1, 4 do
	sim:bulletHit(p, e, 10, 20, p.stats)
end
check("Volt's 4th hit jumps back when there is only one target", math.abs(5000 - e.hp - 44.2) < 1e-6)
sim, p = setup("Frost", nil, "Casket")
e = dummy(sim, 20, 0)
e.boss = true
sim:chill(e, 300, p)
wait(sim, 0.8)
check("Open Casket works on bosses", 5000 - e.hp == 140)
sim, p = setup("Frost", nil, "Winter")
e = dummy(sim, 20, 0)
sim:chill(e, 100, p)
sim:damage(e, 100, p, "hit")
check("Dead Winter hurts the frozen more and holds them longer", math.abs(5000 - e.hp - 130) < 1e-6 and e.frozenUntil - sim.time > defs.Tuning.FreezeTime + 0.9)

-- Down and up again, and spending on nothing
sim, p = setup("Storm")
p.ammo = 0
sim:startReload(p)
sim:hurt(p, 999, 0, 0)
check("going down stops the reload", p.down and p.reloadAt == nil)
sim:heal(p, 50)
check("nothing heals you while you are down", p.hp == 0)
sim:revive(p)
check("you get up with a full magazine", not p.down and p.ammo == p.stats.mag)
sim.phase, sim.room.kind, p.hp, p.scrap, p.x = "clear", "shop", p.maxHp, 50, 3
local meat
for i, item in defs.Run.Shop do
	meat = if item.id == "Repair" then i else meat
end
sim:buy(1, meat)
check("no paying for a heal at full health", p.scrap == 50 and not p.shop.Repair)
p.hp = 10
sim:buy(1, meat)
check("it works when you are hurt", p.scrap < 50 and p.hp == 10 + p.maxHp * 0.5)

-- Two players with the same effect keep their own credit
sim, p = setup("Fire", { Fang = 1 })
q = sim:addPlayer(2, "b")
sim.phase = "clear"
sim:selectCore(2, "Fire")
sim.phase = "combat"
q.x, q.z = 0, 5
e = dummy(sim, 20, 0)
e.hp, p.hp, q.hp = 5, 50, 50
sim:burn(e, 1, p)
sim:burn(e, 5, q)
wait(sim, 0.7)
check("a burn kill belongs to whoever lit it last", e.dead and q.kills == 1 and p.kills == 0 and p.hp == 50)
sim:burn(dummy(sim, 20, 0), 5, q)
sim:removePlayer(2)
wait(sim, 1)
check("fires keep burning after their owner leaves", next(sim.enemies) ~= nil)

-- The collection
local told: { any } = {}
sim = Sim.new(defs, 5, function(name, data, only)
	if name == "found" then
		table.insert(told, { data.id, data.kind, only })
	end
end)
p, q = sim:addPlayer(1, "a"), sim:addPlayer(2, "b")
sim:selectCore(1, "Fire")
for _ = 1, 400 do
	sim:step(1 / 30)
end
check("a run is going", sim.floor == 1 and sim.room)
table.clear(told)
p.progress.seen, sim.phase = {}, "combat"
sim:spawn("Icebox", false, 30, 0)
sim:spawn("Icebox", false, 30, 5)
check("meeting an enemy adds it once, and says so once", p.progress.seen.Icebox and #told == 1 and told[1][1] == "Icebox" and told[1][2] == "enemy" and told[1][3] == 1)
check("but not for someone still at the arcade", next(q.progress.seen) == nil)
sim.phase = "clear"
sim:selectCore(2, "Frost")
check("joining a fight counts for what is still alive", q.progress.seen.Icebox)
sim:spawn("Warden", false, 30, 0)
check("bosses are their own kind", told[#told][1] == "Warden" and told[#told][2] == "boss" and p.progress.seen.Warden and q.progress.seen.Warden)
sim.enemies, sim.enemyCount, sim.boss, sim.pickups, p.choices, p.x, p.z = {}, 0, nil, {}, {}, 0, 0
local first, second = { id = 900, kind = "item", options = { "Fork", "Keg" } }, { id = 901, kind = "item", options = { "Coin" } }
p.choices = { first, second }
sim.phase = "combat"
sim:lookAround(p)
check("cards you cannot see yet do not count", not p.progress.seen.Fork)
sim.phase = "clear"
sim:lookAround(p)
check("items on the cards in front of you do, the next offer does not", p.progress.seen.Fork and p.progress.seen.Keg and not p.progress.seen.Coin)
p.items = { { id = "Drone", level = 1 } }
sim:recompute(p)
check("so does an item you hold", p.progress.seen.Drone)
p.choices = { { id = 902, kind = "overclock", options = { "Power", "Vigor" } } }
sim:lookAround(p)
check("overclocks are not in the collection", not p.progress.seen.Power)
p.choices = {}
sim:addPickup("Saw", 20, 0)
sim:lookAround(p)
check("a gun across the room stays unknown", not p.progress.seen.Saw)
p.x = 18
sim:lookAround(p)
check("standing next to it is enough", p.progress.seen.Saw)
sim:takeSecondary(p, "Wall", 0, 0)
check("so is getting one from a crate", p.progress.seen.Wall)
sim.training = true
sim:discover(p, "Turret")
sim:spawn("Chaser", false, 30, 0)
check("nothing counts during the tutorial", not p.progress.seen.Turret and not p.progress.seen.Chaser)
sim.training = nil
local P = defs.Progress
check("owning a part is knowing it", not P.known(p.progress, "Heavy") and sim:givePart(1, "Heavy", 1) and P.known(p.progress, "Heavy"))
local cleaned = P.clean({ seen = { Fork = true, Traits = true, Elite = true, Order = true, Power = true, use = true, [3] = true, Heavy = true, Warden = 1 } }, defs.Cores.Order)
local left = 0
for _ in cleaned.seen do
	left += 1
end
check("only real things stay in the collection", left == 2 and cleaned.seen.Fork and cleaned.seen.Warden)
check("saves from before it, and broken ones, load", next(P.clean({ best = 3 }, defs.Cores.Order).seen) == nil and next(P.clean({ seen = 5 }, defs.Cores.Order).seen) == nil)
-- One list of ids for everything, so no two things may share one. And every enemy lives somewhere the page can point to.
local kinds: { [string]: string } = {}
local lives: { [string]: boolean } = {}
for _, zone in defs.Zones do
	lives[zone.boss] = true
	for _, s in zone.spawns do
		lives[s[1]] = true
	end
end
local function only(id: string, kind: string)
	check(`{id} is only one thing`, not kinds[id] and (kind == "part" or P.kind(id) == kind))
	kinds[id] = kind
end
for id, d in defs.Enemies do
	if P.kind(id) == "enemy" or P.kind(id) == "boss" then
		only(id, if d.boss then "boss" else "enemy")
		check(id .. " is in the collection with all its text", lives[id] and d.desc and d.attack and d.tip)
		check(id .. " fits on its page", linesOf({ d.desc }, 186) + linesOf({ d.attack, d.tip }, 180) <= 6)
	end
end
for _, id in Items.Order do
	only(id, "item")
	check(id .. " fits on its page", linesOf(Items[id].stats[1], 160) + linesOf(Items[id].stats[2], 160) + linesOf(Items[id].stats[3], 160) <= 11 and linesOf({ Items[id].desc }, 136) <= 4)
end
for _, id in defs.Secondaries.Order do
	only(id, "secondary")
end
for id in defs.Parts do
	if defs.Parts.get(id) then
		only(id, "part")
	end
end

-- Every zone points at things that exist.
local artText = require("@lune/fs").readFile("src/client/Art.luau")
local ids, sounds = require("../src/shared/AudioIds") :: any, (require("../src/shared/Sounds") :: any).Songs
for _, zone in defs.Zones do
	check(zone.id .. " has its boss, song and room art", defs.Enemies[zone.boss].boss and ids[zone.song] ~= nil and sounds[zone.song] and artText:find(`floor{zone.art} =`, 1, true) and artText:find(`cover{zone.art} =`, 1, true))
	for _, s in zone.spawns do
		check(`{zone.id} spawns {s[1]}`, defs.Enemies[s[1]].hp and artText:find(`{s[1]}_move =`, 1, true) and artText:find(`{s[1]}_wind =`, 1, true))
	end
	check(zone.id .. " starts with something to fight", zone.spawns[1][2] == 0)
end
for _, id in defs.Cores.Order do
	check(id .. " has skins, parts and art", #defs.Skins.of(id) == 4 and #defs.Parts.Cores[id] == 3 and artText:find(`{id}_run =`, 1, true) and artText:find(`hud_{id} =`, 1, true) and artText:find(`coin_{id} =`, 1, true) and artText:find(`shot_{id} =`, 1, true))
end

-- Every item and core part must be used by game code and have an icon, so no card does nothing.
local fs = require("@lune/fs")
local code = fs.readFile("src/server/Players.luau") .. fs.readFile("src/server/Sim.luau") .. fs.readFile("src/server/Combat.luau")
local art = fs.readFile("src/client/Art.luau")
local everything = table.clone(defs.Items)
for id, part in defs.Parts do
	if defs.Parts.get(id) then
		if part.core then
			everything[id] = part
		else
			for _, slot in defs.Parts.list(part.slot, "Fire") do
				assert(defs.Parts.get(slot))
			end
			check(id .. " has part art", art:find(`part_{id} =`, 1, true))
			for r = 1, #defs.Parts.Rarities do
				check(`{id} does something at every rarity`, #defs.Parts.lines(id, r) > 0)
			end
		end
	end
end
for stat in defs.Parts.Text do
	check(stat .. " parts are implemented", code:find(`:part%(%a, "{stat}"%)`) or code:find(`:bonus%(%a, "{stat}"%)`))
end
for id, item in everything do
	if type(item) == "table" and item.name then
		check(id .. " is implemented", code:find(`"{id}"`, 1, true) or code:find(`p.over.{id}`, 1, true))
		check(id .. " has an icon", art:find(`icon_{id} =`, 1, true))
	end
end
-- Every sound the game asks for exists, and has something to stand in for it until its file is uploaded.
local all = require("../src/shared/Sounds") :: any
local stand = fs.readFile("src/client/Sfx.luau"):match("local STAND_IN.-\n}\n") :: string
local rest = {}
for name in all.Effects2 do
	local old, volume, pitch = stand:match(`%f[%w_]{name} = %\{ "([%w_]+)", ([%d.]+), ([%d.]+) }`)
	check(name .. " has a stand-in", old and all.Effects[old] and not all.Effects[name] and tonumber(volume) and tonumber(pitch))
	rest[name] = true
end
for _, file in fs.readDir("src/client") do
	for args in fs.readFile("src/client/" .. file):gmatch("Sfx%.play(%b())") do
		args = args:gsub('[=~]= "[%w_]+"', "") -- what it compares with is not a sound
		for name in args:gmatch('"([%l_%d]+%u?%l*)"') do
			check(`the sound {name} in {file} exists`, all.Effects[name] or rest[name] or name:sub(-1) == "_" or all.Effects["drop_" .. name])
		end
	end
end

-- Characters that have to be found
local Cores = defs.Cores
local function hunt(chapter: number, floor: number, unlocked: { [string]: boolean }?): (any, any, any)
	local seen = {} :: any
	local sim = Sim.new(defs, 11, function(name, data)
		seen[name] = data
	end)
	local p = sim:addPlayer(1, "a")
	p.progress.cores, p.progress.best = unlocked or {}, 8
	sim:selectCore(1, "Fire", chapter)
	wait(sim, 1.5)
	while sim.floor < floor do
		sim:nextFloor()
	end
	sim.lootUntil = 0
	return sim, p, seen
end
local function guest(sim: any): (any, any)
	for _, r in sim.rooms do
		if r.guest then
			return r.guest, r
		end
	end
	return nil, nil
end
local starters = 0
for _, id in Cores.Order do
	local c = Cores[id]
	starters += if c.unlock then 0 else 1
	if c.unlock then
		local zone = false
		for _, z in defs.Zones do
			zone = zone or z.id == c.unlock.zone
		end
		check(id .. " can be found", zone and c.unlock.from >= 1 and c.unlock.from < defs.Run.Stages)
		check(id .. " has a clue that fits", #c.unlock.clue < 90 and not c.unlock.clue:upper():find(c.name, 1, true) and not c.unlock.how:find(c.name, 1, true))
		sim, p = hunt(1, 1)
		sim:toLobby()
		sim:selectCore(1, id)
		check(id .. " cannot be picked before that", p.core == nil)
	end
end
check("a few characters are there from the start", starters >= 3 and not Cores.Fire.unlock)
local clean = defs.Progress.clean({ cores = { Steel = true, Fire = true, Nobody = true, Blood = 1 } }, Cores.Order)
check("only real unlocks load", clean.cores.Steel and not clean.cores.Fire and not clean.cores.Nobody and not clean.cores.Blood)

sim, p, e = hunt(1, 1)
check("Tetanus is not on the first floor", not guest(sim))
sim, p, e = hunt(1, 2)
local g, where = guest(sim)
check("he sits in the first room of the second", g.id == "Steel" and where.kind == "start" and where == sim.room)
local far
for _, r in sim.rooms do
	far = if r.battery then r else far
end
check("his battery is in a fight", far and far.kind == "combat")
p.x, p.z = g.x, g.z + 3
sim:interact(1)
check("nothing happens without it", g.state == "waiting")
sim:enterRoom(far)
sim.spawned = true
wait(sim, 0.2)
local pk = next(sim.pickups) and select(2, next(sim.pickups))
for _, each in sim.pickups do
	pk = if each.kind == "Battery" then each else pk
end
check("clearing that room leaves the battery", pk and pk.kind == "Battery" and not far.battery)
p.secondary, p.x, p.z = "Turret", pk.x, pk.z
sim:interact(1)
local dropped = false
for _, each in sim.pickups do
	dropped = dropped or each.kind == "Turret"
end
check("taking it costs a hand", p.secondary == "Battery" and dropped)
sim:useSecondary(1, 0, 0)
check("it is a weapon anywhere else", p.secondary == "Battery" and p.secondaryAt > sim.time)
sim:enterRoom(where)
p.x, p.z = g.x, g.z + 3
sim:useSecondary(1, 0, 0)
sim:interact(1)
check("and wakes him up next to him, cooldown or not", g.state == "power" and p.secondary == nil and p.progress.cores.Steel and e.unlocked.core == "Steel")
sim:enterRoom(far)
check("then he is gone", not where.guest)
sim:nextFloor()
check("and does not come back", not guest(sim))
check("he is not there for people who have him", not guest((hunt(1, 2, { Steel = true }))))
check("nor on the last floor", not guest((hunt(1, defs.Run.Stages))))
sim, p = hunt(1, 2)
p.secondary = "Battery"
sim:nextFloor()
far = nil
for _, r in sim.rooms do
	far = if r.battery then r else far
end
check("a battery you still carry counts on the next floor", guest(sim) and not far)

for _, hit in { false, true } do
	sim, p, e = hunt(2, 3)
	g, where = guest(sim)
	check("Ronin watches a fight", g.id == "Samurai" and where.kind == "combat" and not where.mod)
	sim:enterRoom(where)
	sim.spawned = true
	p.safeUntil = 0
	if hit then
		sim:hurt(p, 1, 0, 0)
	end
	wait(sim, 0.2)
	check(if hit then "one hit and he leaves" else "no hits and he joins", (p.progress.cores.Samurai == true) == not hit and g.state == (if hit then "gone" else "bow") and sim.phase == "clear")
	sim:nextFloor()
	check("he tries again on the next floor only if he has to", (guest(sim) ~= nil) == hit)
end

sim, p, e = hunt(3, 2)
g, where = guest(sim)
check("Nocturne waits in the desert", g.id == "Blood" and where == sim.room)
wait(sim, 1)
check("he does nothing unless you ask", sim.phase == "clear" and sim.enemyCount == 0)
p.x, p.z = g.x, g.z + 4
sim:interact(1)
check("asking closes the doors", sim.phase == "combat" and g.state == "duel")
wait(sim, 2)
check("and he draws", sim.boss and sim.boss.kind == "Duelist" and not p.progress.seen.Duelist)
p.hp, p.maxHp = 1e6, 1e6
local moved, fired = 0, 0
for _ = 1, 30 * 30 do
	local bx, bz = sim.boss.x, sim.boss.z
	sim:step(1 / 30)
	moved += math.abs(sim.boss.x - bx) + math.abs(sim.boss.z - bz)
	fired = math.max(fired, #sim.bullets)
end
check("he moves, shoots and hits somebody who stands still", moved > 100 and fired > 5 and p.hp < 1e6 - 50)
local cleared = sim.cleared
sim:damage(sim.boss, 1e6, p, "hit")
wait(sim, 0.2)
check("beating him counts, but not as a room", p.progress.cores.Blood and g.state == "beaten" and sim.phase == "clear" and sim.cleared == cleared and e.unlocked.core == "Blood")

-- A team: everyone in the run gets Tetanus and Nocturne, but respect is personal.
sim, p = hunt(2, 3)
local q = sim:addPlayer(2, "b")
q.progress.cores = {}
sim:selectCore(2, "Storm")
g, where = guest(sim)
sim:enterRoom(where)
sim.spawned, q.safeUntil = true, 0
sim:hurt(q, 1, 0, 0)
wait(sim, 0.2)
check("only who was not hit", p.progress.cores.Samurai and not q.progress.cores.Samurai and g.state == "bow")
-- crates do not give away who is still out there
for i = 1, 400 do
	local got = defs.Skins.open({}, math.random, function(core)
		return core == "Fire"
	end)
	assert(not got.skin or defs.Skins.get(got.skin).core == "Fire", "a crate spoiled somebody")
end
print(`{passed} checks passed`)
