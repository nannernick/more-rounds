-- Checks the server rejects bad requests and that weapons, abilities and upgrades do what their text says.
--   lune run tests/rules.luau
local Sim = require("../src/server/Sim") :: any
local defs = {
	Tuning = require("../src/shared/Tuning"), Cores = require("../src/shared/Cores"), Secondaries = require("../src/shared/Secondaries"),
	Items = require("../src/shared/Items"), Enemies = require("../src/shared/Enemies"), Run = require("../src/shared/Run"),
	Rooms = require("../src/shared/Rooms"), Parts = require("../src/shared/Parts"), Progress = (require("../src/shared/Progress") :: any).use(require("../src/shared/Parts"), require("../src/shared/Skins")),
	Zones = require("../src/shared/Zones"), Skins = require("../src/shared/Skins"), Geo = require("../src/shared/Geo"),
}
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
	e.hp, e.maxHp, e.nextAttack = 5000, 5000, math.huge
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
check("a part drops into an empty slot mid-run", sim:givePart(1, "Heavy", 2) and p.progress.loadout.Fire.barrel == "Heavy" and p.stats.damage > baseDamage * 1.07)
sim:givePart(1, "Meteor", 3)
check("a core part changes how you play right away", p.unique == "Meteor")
check("a worse copy never replaces a better one", not sim:givePart(1, "Heavy", 1) and p.progress.parts.Heavy == 2)
sim:equip(1, "Fire", "barrel", nil)
check("the gun cannot be changed during a run", p.progress.loadout.Fire.barrel == "Heavy")
sim:leaveRun(1)
check("leaving a solo run returns to the menu", sim.phase == "lobby" and p.core == nil)
sim:equip(1, "Fire", "barrel", nil)
check("parts come out between runs", p.progress.loadout.Fire.barrel == nil)
sim:equip(1, "Fire", "barrel", "Vented")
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
check("slotted parts count from the first room", p.unique == "Meteor" and p.maxHp > baseHp * 1.2 and p.hp == p.maxHp)
sim:equip(1, {}, 5, sim)
local cheat = defs.Progress.clean({ xp = { Fire = 100 }, parts = { Heavy = 99, Vented = 0 / 0, Dragon = 1, get = 3, Order = 2 }, loadout = { Fire = { barrel = "Heavy", grip = "Stock", core = "Railgun" }, Storm = 4 } }, defs.Cores.Order)
check("bad save data is cleaned", cheat.parts.Heavy == #defs.Parts.Rarities and cheat.parts.Vented == nil and cheat.parts.Dragon == 3 and cheat.parts.get == nil and cheat.parts.Order == nil
	and cheat.loadout.Fire.barrel == "Heavy" and cheat.loadout.Fire.grip == nil and cheat.loadout.Fire.core == nil)

-- Drop odds
local rolled = { 0, 0, 0, 0, 0 }
local rng = Sim.new(defs, 77, function() end)
local function rand(): number
	return rng:rand()
end
local collection = defs.Progress.clean(nil, defs.Cores.Order)
local firstId, firstRarity = defs.Parts.roll(collection, "Frost", 1, 0, rand)
check("a character's first drop is one of its core parts", defs.Parts.get(firstId).core == "Frost" and firstRarity >= 3)
collection.parts[firstId] = firstRarity
for _ = 1, 20000 do
	local _, r = defs.Parts.roll(collection, "Frost", 1, 0, rand)
	rolled[r] += 1
end
for i, r in defs.Parts.Rarities do
	check(`{r.name} drops about {r.weight}% of the time`, math.abs(rolled[i] / 200 - r.weight) < 1.5)
end
check("the OP rarity never drops", rolled[5] == 0)
local bosses = 0
for _ = 1, 5000 do
	local id, r = defs.Parts.roll(collection, "Frost", 2, 5, rand)
	if id then
		assert(r > (collection.parts[id] or 0) and (defs.Parts.get(id).core or "Frost") == "Frost", "useless drop")
		collection.parts[id] = r
	end
	bosses += 1
	local left = false
	for _, slot in defs.Parts.Slots do
		for _, part in defs.Parts.list(slot.id, "Frost") do
			left = left or collection.parts[part] ~= 4
		end
	end
	if not left then
		break
	end
end
print(`every part at legendary for one character takes about {bosses} bosses`)
check("a finished collection drops nothing useless", defs.Parts.roll(collection, "Frost", 2, 5, rand) == nil)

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
check("starting later gives an item per skipped floor", #q2.choices == defs.Run.Stages)
s2, q2 = startAt(9, 9)
check("up to the cap", #q2.choices == defs.Run.SkipItemsMax)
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
check("crate odds: 75% tickets, 20% common, 4% rare, 1% legendary", math.abs(pulls.tickets / 200 - 75) < 1.2 and math.abs(pulls[1] / 200 - 20) < 1.2 and math.abs(pulls[2] / 200 - 4) < 0.7 and math.abs(pulls[3] / 200 - 1) < 0.4)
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
	wait(sim, 1.2)
	check(kind .. " deals damage", e.hp < 5000)
	check(kind .. " applies the core's element", e.burn > 0)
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

-- Every item and core part must be used by game code and have an icon, so no card does nothing.
local fs = require("@lune/fs")
local code = fs.readFile("src/server/Players.luau") .. fs.readFile("src/server/Combat.luau")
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
	check(stat .. " parts are implemented", code:find(`:part(p, "{stat}")`, 1, true) or code:find(`:bonus(p, "{stat}")`, 1, true))
end
for id, item in everything do
	if type(item) == "table" and item.name then
		check(id .. " is implemented", code:find(`"{id}"`, 1, true))
		check(id .. " has an icon", art:find(`icon_{id} =`, 1, true))
	end
end
print(`{passed} checks passed`)
