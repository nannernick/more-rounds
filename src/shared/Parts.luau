-- Gun parts: permanent gear that drops from bosses and is slotted into a character's gun between runs.
-- `core` parts belong to one character and change how they play and look. Barrels, mags and grips fit every gun.
-- You own each part once, at the best rarity you have found. All numbers below are per rarity, in Rarities order.
local Parts = {
	Rarities = {
		{ name = "COMMON", color = "#c3cad8", weight = 50 },
		{ name = "RARE", color = "#4da3ff", weight = 30 },
		{ name = "EPIC", color = "#c062ff", weight = 15 },
		{ name = "LEGENDARY", color = "#ffb52e", weight = 5 },
		-- Weight 0: never drops. Reserved for later (game passes, events). Give one with Sim:givePart.
		{ name = "OP", color = "#ff3d6e", weight = 0 },
	},
	LuckPerFloor = 0.25, -- each floor past the first makes better rarities this much more likely
	LuckPerLevel = 0.01, -- and so does each character level
	CoreChance = 0.5, -- an epic or better drop is this likely to be a core part
	CoreRarity = 3, -- core parts are always epic or better
	DuplicateXp = 40, -- when nothing you could get is an improvement

	Slots = {
		{ id = "core", name = "CORE", level = 0 },
		{ id = "barrel", name = "BARREL", level = 0 },
		{ id = "mag", name = "MAG", level = 2 }, -- character level that unlocks the slot
		{ id = "grip", name = "GRIP", level = 4 },
	},

	-- Stat ids: how a part's `stats` read on screen. Values are fractions unless `flat`.
	Text = {
		damage = "BULLET DAMAGE", rate = "FIRE RATE", reload = "RELOAD OR COOLING SPEED", ammo = "AMMO OR HEAT LIMIT", health = "MAX HEALTH",
		speed = "MOVE SPEED", ability = "ABILITY RECHARGE", secondary = "SECONDARY RECHARGE", close = "DAMAGE UP CLOSE", crit = "CRIT CHANCE",
		heal = "HEALTH PER KILL", pierce = "PIERCE", through = "DAMAGE FOR EACH ENEMY PIERCED", last = "DAMAGE IN THE LAST THIRD OF IT",
	} :: { [string]: string },
	Flat = { heal = true, pierce = true } :: { [string]: boolean },

	Order = { "Heavy", "Vented", "Needle", "Bayonet", "Extended", "Quick", "Hollow", "Leech", "Stock", "Tape", "Coil", "Holster" },
	Heavy = { slot = "barrel", name = "HEAVY BARREL", desc = "Thick steel. Hits like it looks", stats = { damage = { 0.05, 0.08, 0.12, 0.17, 0.35 } } },
	Vented = { slot = "barrel", name = "VENTED BARREL", desc = "Holes make it faster. Science", stats = { rate = { 0.08, 0.13, 0.19, 0.27, 0.5 } } },
	Needle = { slot = "barrel", name = "NEEDLE BARREL", desc = "Thin enough to go through one more", stats = { pierce = { 1, 1, 1, 1, 3 }, through = { 0.08, 0.12, 0.16, 0.22, 0.4 }, damage = { -0.08, -0.06, -0.04, -0.02, 0.15 } } },
	Bayonet = { slot = "barrel", name = "BAYONET", desc = "For conversations up close", stats = { close = { 0.1, 0.16, 0.24, 0.34, 0.7 } } },
	Extended = { slot = "mag", name = "LONG MAG", desc = "It just keeps going", stats = { ammo = { 0.12, 0.2, 0.3, 0.45, 0.9 }, last = { 0.1, 0.16, 0.24, 0.34, 0.7 } } },
	Quick = { slot = "mag", name = "QUICK MAG", desc = "Pull tab, swap, done", stats = { reload = { 0.15, 0.25, 0.36, 0.5, 1 } } },
	Hollow = { slot = "mag", name = "HOLLOW POINTS", desc = "Now and then one really hurts", stats = { crit = { 0.03, 0.05, 0.08, 0.12, 0.25 } } },
	Leech = { slot = "mag", name = "LEECH MAG", desc = "The bullets bring something back", stats = { heal = { 0.2, 0.35, 0.5, 0.75, 1.5 } } },
	Stock = { slot = "grip", name = "PADDED STOCK", desc = "Takes the hit so you do not", stats = { health = { 0.06, 0.1, 0.15, 0.22, 0.45 } } },
	Tape = { slot = "grip", name = "GRIP TAPE", desc = "Lighter feet, better hold", stats = { speed = { 0.02, 0.035, 0.05, 0.075, 0.15 } } },
	Coil = { slot = "grip", name = "CHARGE COIL", desc = "Feeds spare power to your ability", stats = { ability = { 0.08, 0.14, 0.2, 0.3, 0.6 } } },
	Holster = { slot = "grip", name = "SIDE HOLSTER", desc = "Your second gun is always closer", stats = { secondary = { 0.08, 0.14, 0.2, 0.3, 0.6 } } },

	-- `text` lists what the mechanic does ("!" marks a drawback). `grows`: its damage is fixed and scales with floors like secondaries. Its code is in server/Players.luau and server/Combat.luau.
	Cores = {
		Fire = { "Dragon", "Phoenix", "Meteor" },
		Storm = { "Railgun", "Tesla", "Blink" },
		Frost = { "Avalanche", "Casket", "Winter" },
		Steel = { "Twin", "Meltdown", "RedHot" },
		Blood = { "Vein", "Colony", "Noon" },
	} :: { [string]: { string } },
	Dragon = { name = "DRAGON THROAT", desc = "Your shotgun becomes a flamethrower", text = { "+460% FIRE RATE", "+2 PIERCE", "45 AMMO", "!-64% BULLET DAMAGE", "!3 BULLETS PER SHOT" } },
	Phoenix = { name = "PHOENIX HEART", grows = true, desc = "Come back from the dead in a blast of fire", text = { "REVIVE AT 50% HEALTH", "ONCE PER FLOOR", "150 BLAST DAMAGE", "BURNING KILLS SPREAD FIRE" } },
	Meteor = { name = "FALLING STAR", grows = true, desc = "Flame Ring also calls down meteors", text = { "+5 METEORS", "90 DAMAGE EACH", "SETS TARGETS ON FIRE" } },
	Railgun = { name = "RAIL SPINE", desc = "Your rifle becomes a railgun", text = { "+650% BULLET DAMAGE", "PIERCES EVERYTHING", "EVERY HIT CHAINS", "!-85% FIRE RATE", "!6 AMMO" } },
	Tesla = { name = "TESLA HEART", grows = true, desc = "You constantly shock anyone who gets close", text = { "22 DAMAGE TWICE A SECOND", "HITS 3 ENEMIES" } },
	Blink = { name = "BLINK DRIVE", grows = true, desc = "Your dashes explode with lightning", text = { "45 DAMAGE AT BOTH ENDS", "HITS CHAIN FOR 1.2S" } },
	Avalanche = { name = "AVALANCHE", desc = "Your shots burst into ice", text = { "50% SPLASH DAMAGE", "+25 CHILL TO EVERYONE HIT" } },
	Casket = { name = "OPEN CASKET", grows = true, desc = "Frozen kills release hunting ghosts", text = { "+2 GHOSTS PER KILL", "BOSSES RELEASE THEM WHEN THEY FREEZE", "70 DAMAGE EACH", "CHILLS TARGETS" } },
	Winter = { name = "DEAD WINTER", desc = "Freezing one enemy freezes the crowd", text = { "+1S FREEZE TIME", "+55 CHILL TO NEARBY", "+30% DAMAGE TO THE FROZEN" } },
	Twin = { name = "SECOND REGRET", desc = "A second minigun", text = { "+1 BULLET PER SHOT", "!+30% HEAT" } },
	Meltdown = { name = "MELTDOWN", grows = true, desc = "Overheating explodes instead of locking your gun", text = { "160 BLAST DAMAGE", "NEVER LOCKS UP" } },
	RedHot = { name = "RED HOT ROUNDS", desc = "The hotter your gun, the harder it hits", text = { "+2 PIERCE", "UP TO +100% BULLET DAMAGE", "LOCKDOWN COUNTS AS FULLY HOT" } },
	Vein = { name = "OPEN VEIN", desc = "The closer to death, the harder you hit", text = { "UP TO +120% BULLET DAMAGE", "!SHOTS CAN TAKE YOU TO 1 HEALTH" } },
	Colony = { name = "BAT COLONY", grows = true, desc = "Bats pour out of the barrels", text = { "A BAT EVERY 5TH HIT", "45 DAMAGE EACH", "EACH BRINGS BACK 1 HEALTH" } },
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
		part.stats = { damage = { 0, 0, 0, 0.1, 0.25 } }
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
	for _, stat in { "pierce", "through", "damage", "rate", "reload", "ammo", "last", "crit", "close", "heal", "health", "speed", "ability", "secondary" } do
		local v = part.stats[stat] and part.stats[stat][rarity] or 0
		if v ~= 0 then
			local n = if Parts.Flat[stat] then `{math.abs(v)}` else `{math.floor(math.abs(v) * 1000 + 0.5) / 10}%`
			table.insert(out, `{if v < 0 then "!-" else "+"}{n} {Parts.Text[stat]}`)
		end
	end
	if part.grows then
		table.insert(out, "DAMAGE GROWS WITH EVERY FLOOR")
	end
	return out
end

-- Rolls what a boss drops for one player. Returns part id and rarity, or nil when nothing would be an improvement.
-- The first drop for a character is always one of its core parts.
function Parts.roll(progress: any, core: string, floor: number, level: number, rand: () -> number): (string?, number)
	local owned = progress.parts
	local first = true
	for _, id in Parts.Cores[core] do
		first = first and owned[id] == nil
	end
	local luck = 1 + Parts.LuckPerFloor * (floor - 1) + Parts.LuckPerLevel * level
	local sum = 0
	for i, r in Parts.Rarities do
		sum += r.weight * (if i > 1 then luck else 1)
	end
	local at, rarity = rand() * sum, 1
	for i, r in Parts.Rarities do
		at -= r.weight * (if i > 1 then luck else 1)
		if at < 0 then
			rarity = i
			break
		end
	end
	if first then
		rarity = math.max(rarity, Parts.CoreRarity)
	end
	local function pick(ids: { string }): string?
		local better = {}
		for _, id in ids do
			if (owned[id] or 0) < rarity then
				table.insert(better, id)
			end
		end
		return better[math.min(#better, math.floor(rand() * #better) + 1)]
	end
	local found: string? = nil
	if first or rarity >= Parts.CoreRarity and rand() < Parts.CoreChance then
		found = pick(Parts.Cores[core])
	end
	found = found or pick(Parts.Order) or (if rarity >= Parts.CoreRarity then pick(Parts.Cores[core]) else nil)
	return found, rarity
end

return Parts
