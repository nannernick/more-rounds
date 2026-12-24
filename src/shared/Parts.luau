-- Gun parts: permanent gear that drops from bosses and is slotted into a character's gun between runs.
-- `core` parts belong to one character and change how they play and look. Barrels, mags and grips fit every gun.
-- You own each part once, at the best rarity you have found. All numbers below are per rarity, in Rarities order.
local Parts = {
	Rarities = {
		{ name = "COMMON", color = "#c3cad8", weight = 74 },
		{ name = "RARE", color = "#4da3ff", weight = 21 },
		{ name = "EPIC", color = "#c062ff", weight = 4.2 },
		{ name = "LEGENDARY", color = "#ffb52e", weight = 0.8 },
		-- Weight 0: never drops. Reserved for later (game passes, events). Give one with Sim:givePart.
		{ name = "OP", color = "#ff3d6e", weight = 0 },
	},
	LuckPerFloor = 0.08, -- each floor past the first makes better rarities this much more likely
	LuckPerLevel = 0.004, -- and so does each character level
	DropChance = 0.45, -- bosses on the way drop a part this often. The last boss of a chapter always does
	CoreChance = 0.12, -- the last boss of a chapter brings a core part this often, on top
	CoreRarity = 3, -- core parts are always epic or better
	DuplicateXp = 25, -- when nothing you could get is an improvement

	-- level: when a character opens the slot. Opening one is a big moment, see Sim:openSlot.
	Slots = {
		{ id = "core", name = "CORE", level = 5 },
		{ id = "barrel", name = "BARREL", level = 2 },
		{ id = "mag", name = "MAG", level = 9 },
		{ id = "grip", name = "GRIP", level = 14 },
	},

	-- Stat ids: how a part's `stats` read on screen. Values are fractions unless `flat`.
	Text = {
		damage = "BULLET DAMAGE", rate = "FIRE RATE", reload = "RELOAD OR COOLING SPEED", ammo = "AMMO OR HEAT LIMIT", health = "MAX HEALTH",
		speed = "MOVE SPEED", ability = "ABILITY RECHARGE", secondary = "SECONDARY RECHARGE", close = "DAMAGE UP CLOSE", crit = "CRIT CHANCE",
		heal = "HEALTH PER KILL", pierce = "PIERCE", through = "DAMAGE PER ENEMY PIERCED", last = "DAMAGE IN THE LAST THIRD",
		range = "RANGE", far = "DAMAGE FROM FAR AWAY", boss = "DAMAGE TO BOSSES", first = "DAMAGE TO UNHURT ENEMIES", low = "DAMAGE BELOW 30% HEALTH", velocity = "BULLET SPEED",
		dash = "DASH RECHARGE", guard = "LESS DAMAGE TAKEN", scrap = "SCRAP FOUND", clear = "HEALTH BACK PER CLEARED ROOM",
	} :: { [string]: string },
	Flat = { heal = true, pierce = true } :: { [string]: boolean },

	-- The list everything but core parts is drawn from. Small numbers on purpose: most of your power comes from the run.
	Order = {
		"Heavy", "Vented", "Needle", "Bayonet", "Long", "Slayer", "Opener", "Rifled", "Rusty", "Brake",
		"Extended", "Quick", "Hollow", "Leech", "Last", "Taped", "Hot", "Box", "Panic", "Feeder",
		"Stock", "Tape", "Coil", "Holster", "Rubber", "Spring", "Charm", "Bandage", "Weighted", "Split",
	},
	Heavy = { slot = "barrel", name = "HEAVY BARREL", desc = "Thick steel. Hits like it looks", stats = { damage = { 0.01, 0.02, 0.035, 0.06, 0.25 } } },
	Vented = { slot = "barrel", name = "VENTED BARREL", desc = "Holes make it faster. Science", stats = { rate = { 0.01, 0.02, 0.035, 0.06, 0.25 } } },
	Needle = { slot = "barrel", name = "NEEDLE BARREL", desc = "Comes out the other side angrier", stats = { through = { 0.02, 0.035, 0.06, 0.1, 0.3 }, pierce = { 0, 0, 0, 1, 2 } } },
	Bayonet = { slot = "barrel", name = "BAYONET", desc = "For conversations up close", stats = { close = { 0.025, 0.045, 0.075, 0.12, 0.4 } } },
	Long = { slot = "barrel", name = "LONG BARREL", desc = "For people you would rather not meet", stats = { range = { 0.03, 0.055, 0.09, 0.14, 0.3 }, far = { 0.015, 0.03, 0.05, 0.08, 0.3 } } },
	Slayer = { slot = "barrel", name = "BIG GAME BARREL", desc = "Made for things with a health bar", stats = { boss = { 0.015, 0.03, 0.05, 0.09, 0.3 } } },
	Opener = { slot = "barrel", name = "FIRST IMPRESSION", desc = "The first hit is the one they remember", stats = { first = { 0.03, 0.055, 0.09, 0.14, 0.5 } } },
	Rifled = { slot = "barrel", name = "RIFLED BARREL", desc = "Straighter, quicker, slightly smug", stats = { velocity = { 0.04, 0.07, 0.11, 0.18, 0.4 }, damage = { 0.005, 0.01, 0.02, 0.035, 0.15 } } },
	Rusty = { slot = "barrel", name = "RUSTY PIPE", desc = "Technically a barrel", stats = { damage = { 0.02, 0.035, 0.055, 0.09, 0.3 }, rate = { -0.01, -0.015, -0.02, -0.03, 0 } } },
	Brake = { slot = "barrel", name = "MUZZLE BRAKE", desc = "Less kick, more often", stats = { rate = { 0.02, 0.035, 0.055, 0.09, 0.3 }, damage = { -0.01, -0.015, -0.02, -0.03, 0 } } },
	Extended = { slot = "mag", name = "LONG MAG", desc = "It just keeps going", stats = { ammo = { 0.03, 0.055, 0.09, 0.14, 0.5 } } },
	Quick = { slot = "mag", name = "QUICK MAG", desc = "Pull tab, swap, done", stats = { reload = { 0.025, 0.045, 0.075, 0.12, 0.5 } } },
	Hollow = { slot = "mag", name = "HOLLOW POINTS", desc = "Now and then one really hurts", stats = { crit = { 0.004, 0.008, 0.015, 0.025, 0.12 } } },
	Leech = { slot = "mag", name = "LEECH MAG", desc = "The bullets bring something back", stats = { heal = { 0.04, 0.07, 0.11, 0.18, 0.8 } } },
	Last = { slot = "mag", name = "LAST WORD", desc = "Saves the best for the end", stats = { last = { 0.03, 0.055, 0.09, 0.15, 0.5 } } },
	Taped = { slot = "mag", name = "TAPED MAGS", desc = "Two of them, held together by hope", stats = { reload = { 0.015, 0.025, 0.04, 0.065, 0.25 }, ammo = { 0.015, 0.03, 0.045, 0.07, 0.25 } } },
	Hot = { slot = "mag", name = "HOT LOADS", desc = "More powder than the box says", stats = { damage = { 0.015, 0.03, 0.05, 0.08, 0.3 }, ammo = { -0.02, -0.03, -0.04, -0.05, 0 } } },
	Box = { slot = "mag", name = "BOX MAG", desc = "Holds a lot. Moves like it", stats = { ammo = { 0.06, 0.1, 0.15, 0.22, 0.7 }, reload = { -0.02, -0.03, -0.04, -0.05, 0 } } },
	Panic = { slot = "mag", name = "PANIC ROUNDS", desc = "They can tell when it is going badly", stats = { low = { 0.03, 0.055, 0.09, 0.15, 0.5 } } },
	Feeder = { slot = "mag", name = "SCRAP FEEDER", desc = "Eats litter, spits change", stats = { scrap = { 0.03, 0.055, 0.09, 0.15, 0.5 } } },
	Stock = { slot = "grip", name = "PADDED STOCK", desc = "Takes the hit so you do not", stats = { health = { 0.015, 0.028, 0.045, 0.075, 0.3 } } },
	Tape = { slot = "grip", name = "GRIP TAPE", desc = "Lighter feet, better hold", stats = { speed = { 0.005, 0.01, 0.017, 0.03, 0.12 } } },
	Coil = { slot = "grip", name = "CHARGE COIL", desc = "Feeds spare power to your ability", stats = { ability = { 0.02, 0.035, 0.055, 0.09, 0.4 } } },
	Holster = { slot = "grip", name = "SIDE HOLSTER", desc = "Your second gun is always closer", stats = { secondary = { 0.02, 0.035, 0.055, 0.09, 0.4 } } },
	Rubber = { slot = "grip", name = "RUBBER GRIP", desc = "Soaks up a little of everything", stats = { guard = { 0.008, 0.015, 0.025, 0.045, 0.15 } } },
	Spring = { slot = "grip", name = "SPRING GRIP", desc = "Bounces back quicker than you do", stats = { dash = { 0.02, 0.035, 0.055, 0.09, 0.4 } } },
	Charm = { slot = "grip", name = "LUCKY CHARM", desc = "A rabbit was involved", stats = { crit = { 0.002, 0.004, 0.008, 0.014, 0.06 }, scrap = { 0.015, 0.025, 0.04, 0.065, 0.25 } } },
	Bandage = { slot = "grip", name = "BANDAGED GRIP", desc = "Mostly clean", stats = { clear = { 0.004, 0.008, 0.014, 0.024, 0.08 } } },
	Weighted = { slot = "grip", name = "WEIGHTED GRIP", desc = "Steady hands, slow feet", stats = { damage = { 0.015, 0.03, 0.05, 0.08, 0.3 }, speed = { -0.005, -0.008, -0.012, -0.018, 0 } } },
	Split = { slot = "grip", name = "SPLIT GRIP", desc = "A bit of both. A lot of neither", stats = { ability = { 0.01, 0.018, 0.03, 0.05, 0.2 }, secondary = { 0.01, 0.018, 0.03, 0.05, 0.2 } } },

	-- `text` lists what the mechanic does ("!" marks a drawback). `grows`: its damage is fixed and scales with floors like secondaries. Its code is in server/Players.luau and server/Combat.luau.
	Cores = {
		Fire = { "Dragon", "Phoenix", "Meteor" },
		Storm = { "Railgun", "Tesla", "Blink" },
		Frost = { "Avalanche", "Casket", "Winter" },
		Steel = { "Twin", "Meltdown", "RedHot" },
		Blood = { "Vein", "Colony", "Noon" },
		Samurai = { "Moon", "Oni", "Mirror" },
	} :: { [string]: { string } },
	Dragon = { name = "DRAGON THROAT", desc = "Your shotgun becomes a flamethrower", text = { "+460% FIRE RATE", "+2 PIERCE", "45 AMMO", "!-64% BULLET DAMAGE", "!3 BULLETS PER SHOT" } },
	Phoenix = { name = "PHOENIX HEART", grows = true, desc = "Come back from the dead in a blast of fire", text = { "REVIVE AT 50% HEALTH", "ONCE PER FLOOR", "150 BLAST DAMAGE", "KILLS SPREAD FIRE" } },
	Meteor = { name = "FALLING STAR", grows = true, desc = "Flame Ring also calls down meteors", text = { "+5 METEORS", "90 DAMAGE EACH", "SETS TARGETS ON FIRE" } },
	Railgun = { name = "RAIL SPINE", desc = "Your rifle becomes a railgun", text = { "+650% BULLET DAMAGE", "PIERCES EVERYTHING", "EVERY HIT CHAINS", "!-85% FIRE RATE", "!6 AMMO" } },
	Tesla = { name = "TESLA HEART", grows = true, desc = "You constantly shock anyone who gets close", text = { "22 DAMAGE TWICE A SECOND", "HITS 3 ENEMIES" } },
	Blink = { name = "BLINK DRIVE", grows = true, desc = "Your dashes explode with lightning", text = { "45 DAMAGE AT BOTH ENDS", "HITS CHAIN FOR 1.2S" } },
	Avalanche = { name = "AVALANCHE", desc = "Your shots burst into ice", text = { "50% SPLASH DAMAGE", "+25 CHILL TO EVERYONE HIT" } },
	Casket = { name = "OPEN CASKET", grows = true, desc = "Frozen kills release hunting ghosts", text = { "+2 GHOSTS PER KILL", "+2 PER FROZEN BOSS", "70 DAMAGE EACH", "CHILLS TARGETS" } },
	Winter = { name = "DEAD WINTER", desc = "Freezing one enemy freezes the crowd", text = { "+1S FREEZE TIME", "+55 CHILL TO NEARBY", "+30% DAMAGE TO THE FROZEN" } },
	Twin = { name = "SECOND REGRET", desc = "A second minigun", text = { "+1 BULLET PER SHOT", "!+30% HEAT" } },
	Meltdown = { name = "MELTDOWN", grows = true, desc = "Overheating explodes instead of locking your gun", text = { "160 BLAST DAMAGE", "NEVER LOCKS UP" } },
	RedHot = { name = "RED HOT ROUNDS", desc = "The hotter your gun, the harder it hits", text = { "+2 PIERCE", "UP TO +60% BULLET DAMAGE", "LOCKDOWN IS FULLY HOT" } },
	Vein = { name = "OPEN VEIN", desc = "The closer to death, the harder you hit", text = { "UP TO +120% BULLET DAMAGE", "!SHOTS CAN TAKE YOU TO 1 HEALTH" } },
	Colony = { name = "BAT COLONY", grows = true, desc = "Bats pour out of the barrels", text = { "A BAT EVERY 5TH HIT", "45 DAMAGE EACH", "EACH BRINGS BACK 1 HEALTH" } },
	Moon = { name = "HALF MOON", desc = "Every third cut leaves the blade and keeps going", text = { "WAVE FLIES 26 STUDS", "70% OF THE CUT'S DAMAGE" } },
	Oni = { name = "ONI MASK", desc = "The rage does not want to stop", text = { "SUPER LASTS 3S LONGER", "KILLS ADD 0.4S TO IT", "!RAGE DRAINS TWICE AS FAST" } },
	Mirror = { name = "MIRROR EDGE", grows = true, desc = "Bullets you cut go back where they came from", text = { "45 DAMAGE EACH", "+3 RAGE PER BULLET CUT" } },
	Noon = { name = "HIGH NOON", grows = true, desc = "Last Call also empties both guns at everyone in sight", text = { "+12 AIMED SHOTS", "42 DAMAGE EACH", "COSTS NO HEALTH" } },
}

local slotOf: { [string]: any } = {}
for _, slot in Parts.Slots do
	slotOf[slot.id] = slot
end
local coreIds = {}
for core, ids in Parts.Cores do
	for _, id in ids do
		local part = Parts[id]
		part.core, part.slot = core, "core"
		-- Better copies of a core part also hit harder.
		part.stats = { damage = { 0, 0, 0, 0.05, 0.2 } }
		table.insert(coreIds, id)
	end
end

function Parts.slot(id: string): any
	return slotOf[id]
end

-- The part's data, or nil for anything that is not a part (including this module's own functions).
function Parts.get(id: any): any
	local part = type(id) == "string" and Parts[id]
	return if type(part) == "table" and part.slot then part else nil
end

function Parts.fits(id: any, slot: any, core: string): boolean
	local part = Parts.get(id)
	return part ~= nil and slotOf[slot] ~= nil and part.slot == slot and (part.core == nil or part.core == core)
end

-- Every part a character can put in a slot.
function Parts.list(slot: string, core: string): { string }
	if slot == "core" then
		return Parts.Cores[core]
	end
	local out = {}
	for _, id in Parts.Order do
		if Parts[id].slot == slot then
			table.insert(out, id)
		end
	end
	return out
end

-- Adds up the stats of everything equipped: { damage = 0.12, crit = 0.05, ... }
function Parts.total(progress: any, core: string?): { [string]: number }
	local out: { [string]: number } = {}
	for _, id in core and progress.loadout[core] or {} do
		for stat, values in Parts[id].stats do
			out[stat] = (out[stat] or 0) + values[progress.parts[id]]
		end
	end
	return out
end

-- Card text, in the same format as item stats.
function Parts.lines(id: string, rarity: number): { string }
	local part = Parts[id]
	local out = table.clone(part.text or {})
	for _, stat in { "pierce", "through", "damage", "rate", "reload", "ammo", "last", "crit", "close", "range", "far", "velocity", "first", "boss", "low", "heal", "clear", "health", "guard", "speed", "dash", "ability", "secondary", "scrap" } do
		local v = part.stats[stat] and part.stats[stat][rarity] or 0
		if v ~= 0 then
			local n = if Parts.Flat[stat] then `{math.abs(v)}` else `{math.floor(math.abs(v) * 1000 + 0.5) / 10}%`
			table.insert(out, `{if v < 0 then "!-" else "+"}{n} {Parts.Text[stat]}`)
		end
	end
	if part.grows then
		table.insert(out, "GROWS EACH FLOOR")
	end
	return out
end

-- What putting one part in place of another changes, in the same format. Without an old one the slot is empty.
function Parts.changes(id: string, rarity: number, old: string?, oldRarity: number?): { string }
	local new, was = Parts[id], if old then Parts[old] else nil
	local out, list = {}, {}
	for _, line in new.text or {} do
		table.insert(out, line)
	end
	local seen = {}
	for _, stats in { new.stats, if was then was.stats else {} } do
		for stat in stats do
			if not seen[stat] then
				seen[stat] = true
				local v = (new.stats[stat] and new.stats[stat][rarity] or 0) - (was and was.stats[stat] and was.stats[stat][oldRarity] or 0)
				if math.abs(v) > 1e-6 then
					table.insert(list, { v = v, stat = stat })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return if (a.v > 0) ~= (b.v > 0) then a.v > 0 else a.stat < b.stat
	end)
	for _, c in list do
		local n = if Parts.Flat[c.stat] then `{math.floor(math.abs(c.v) * 100 + 0.5) / 100}` else `{math.floor(math.abs(c.v) * 1000 + 0.5) / 10}%`
		table.insert(out, `{if c.v < 0 then "!-" else "+"}{n} {Parts.Text[c.stat]}`)
	end
	if was and was.text then
		table.insert(out, `!YOU LOSE {was.name}`)
	end
	return out
end

local function rarityRoll(luck: number, rand: () -> number): number
	local sum = 0
	for i, r in Parts.Rarities do
		sum += r.weight * (if i > 1 then luck else 1)
	end
	local at = rand() * sum
	for i, r in Parts.Rarities do
		at -= r.weight * (if i > 1 then luck else 1)
		if at < 0 then
			return i
		end
	end
	return 1
end

local function better(progress: any, ids: { string }, rarity: number, rand: () -> number): string?
	local list = {}
	for _, id in ids do
		if (progress.parts[id] or 0) < rarity then
			table.insert(list, id)
		end
	end
	return list[math.min(#list, math.floor(rand() * #list) + 1)]
end

-- A barrel, mag or grip for one player: id and rarity, or nil when the rarity it rolled would not be new or an improvement.
function Parts.roll(progress: any, floor: number, level: number, rand: () -> number): (string?, number)
	local rarity = rarityRoll(1 + Parts.LuckPerFloor * (floor - 1) + Parts.LuckPerLevel * level, rand)
	return better(progress, Parts.Order, rarity, rand), rarity
end

-- A core part for this character: epic, sometimes legendary. New ones first.
function Parts.rollCore(progress: any, core: string, rand: () -> number): (string?, number)
	local rarity = Parts.CoreRarity + (if rand() < 0.12 then 1 else 0)
	local new = {}
	for _, id in Parts.Cores[core] do
		if not progress.parts[id] then
			table.insert(new, id)
		end
	end
	return better(progress, if #new > 0 then new else Parts.Cores[core], rarity, rand), rarity
end

-- One common part for a slot that just opened, if you own nothing that fits it.
function Parts.starter(progress: any, slot: string, core: string, rand: () -> number): string?
	local list = Parts.list(slot, core)
	for _, id in list do
		if progress.parts[id] then
			return nil
		end
	end
	return list[math.min(#list, math.floor(rand() * #list) + 1)]
end

return Parts
