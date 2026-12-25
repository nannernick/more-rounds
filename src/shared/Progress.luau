-- Permanent progress: XP per character, owned gun parts and loadouts, chapters beaten, tickets, crates and skins.
-- Levels unlock part slots and make better drops slightly more likely. See Parts.luau.
local Parts: any, Skins: any, Finds: any, Cores: any = nil, nil, nil, {} -- set with Progress.use, so the tests and the game can both load this file

local Progress = {
	MaxLevel = 30,
	-- XP for beating a floor, more for each floor and chapter.
	FloorXp = 80,
	FloorXpStep = 15,
	ChapterXp = 25,
	WinXp = 120,
	-- Each level pays a few tickets, and every fifth one that opens no slot a rare or better part.
	LevelRewardsFrom = 1,
	LevelTickets = 2,
	LevelPartEvery = 5,
	-- These only ever go up, so two servers saving at once can never erase anything. Tickets left = earned - spent.
	Counters = { "best", "nightmare", "ticketsEarned", "ticketsSpent", "cratesEarned", "cratesOpened", "trained" },
	TrainingTickets = 5, -- once, for finishing the training floor (`trained` is 1 from then on)
}

-- Can they play this character? Most have to be found first: see `unlock` in Cores.luau.
function Progress.has(data: any, core: string): boolean
	return not Cores[core] or not Cores[core].unlock or data ~= nil and data.cores[core] == true
end

-- finds: { Enemies, Items, Secondaries }, everything that can be discovered besides gun parts.
function Progress.use(parts: any, skins: any, finds: any): any
	Parts, Skins, Finds = parts, skins, finds or Finds
	Cores = Finds and Finds.Cores or Cores
	return Progress
end

-- XP needed to go from `level` to the next one.
function Progress.need(level: number): number
	return 300 + 70 * level
end

-- Returns level, XP into that level, XP needed for the next.
function Progress.level(xp: number): (number, number, number)
	local level = 0
	while level < Progress.MaxLevel and xp >= Progress.need(level) do
		xp -= Progress.need(level)
		level += 1
	end
	return level, xp, Progress.need(level)
end

-- Can this character put this part in this slot right now?
function Progress.canEquip(data: any, core: string, slot: any, id: any): boolean
	return Parts.fits(id, slot, core) and data.parts[id] ~= nil and (Progress.level(data.xp[core])) >= Parts.slot(slot).level
end

-- What an id in `seen` stands for, or nil for anything that cannot be discovered. Gun parts are not in there: owning one is enough.
function Progress.kind(id: any): string?
	if type(id) ~= "string" then
		return nil
	end
	local enemy = Finds.Enemies[id]
	if type(enemy) == "table" and enemy.ai and enemy.ai ~= "dummy" and enemy.ai ~= "duel" then
		return if enemy.boss then "boss" else "enemy"
	end
	return if table.find(Finds.Items.Order, id) then "item" elseif table.find(Finds.Secondaries.Order, id) then "secondary" else nil
end

-- Has this player met this enemy, or found this item, secondary or part?
function Progress.known(data: any, id: string): boolean
	return data.seen[id] == true or data.parts[id] ~= nil
end

-- Makes loaded data safe: known characters and parts only, real rarities, and only parts you own in slots you have.
function Progress.clean(data: any, cores: { string }): any
	local out: any = { xp = {}, parts = {}, loadout = {}, skins = {}, wearing = {}, seen = {}, cores = {} }
	data = if type(data) == "table" then data else {}
	for _, name in Progress.Counters do
		local n = data[name]
		out[name] = if type(n) == "number" and n == n then math.clamp(math.floor(n), 0, 1e9) else 0
	end
	out.ticketsSpent, out.cratesOpened = math.min(out.ticketsSpent, out.ticketsEarned), math.min(out.cratesOpened, out.cratesEarned)
	for id in if type(data.skins) == "table" then data.skins else {} do
		if Skins.get(id) then
			out.skins[id] = true
		end
	end
	for id, has in if type(data.cores) == "table" then data.cores else {} do
		if has == true and Cores[id] and Cores[id].unlock then
			out.cores[id] = true
		end
	end
	for id in if type(data.seen) == "table" then data.seen else {} do
		if Progress.kind(id) then
			out.seen[id] = true
		end
	end
	for id, rarity in if type(data.parts) == "table" then data.parts else {} do
		if Parts.get(id) and type(rarity) == "number" and rarity == rarity then
			out.parts[id] = math.clamp(math.floor(rarity), if Parts.get(id).core then Parts.CoreRarity else 1, #Parts.Rarities)
		end
	end
	for _, core in cores do
		local xp = type(data.xp) == "table" and data.xp[core]
		out.xp[core] = if type(xp) == "number" and xp == xp then math.clamp(math.floor(xp), 0, 1e7) else 0
		local from = type(data.loadout) == "table" and type(data.loadout[core]) == "table" and data.loadout[core] or {}
		out.loadout[core] = {}
		local worn = Skins.get(type(data.wearing) == "table" and data.wearing[core])
		if worn and worn.core == core and out.skins[worn.id] then
			out.wearing[core] = worn.id
		end
		for _, slot in Parts.Slots do
			if Progress.canEquip(out, core, slot.id, from[slot.id]) then
				out.loadout[core][slot.id] = from[slot.id]
			end
		end
	end
	return out
end

function Progress.tickets(data: any): number
	return data.ticketsEarned - data.ticketsSpent
end

-- Someone who has never got anywhere, for whom the game explains itself.
function Progress.isNew(data: any): boolean
	for _, xp in data.xp do
		if xp > 0 then
			return false
		end
	end
	return data.best == 0 and data.trained == 0
end

-- The next slot a character opens, or nil once all four are.
function Progress.nextSlot(level: number): any
	local best = nil
	for _, slot in Parts.Slots do
		if slot.level > level and (not best or slot.level < best.level) then
			best = slot
		end
	end
	return best
end

function Progress.crates(data: any): number
	return data.cratesEarned - data.cratesOpened
end

-- Chapters you may start: everything you have beaten, plus the next. Nightmare only for ones you have beaten.
function Progress.canStart(data: any, chapter: any, nightmare: boolean): boolean
	return type(chapter) == "number" and chapter % 1 == 0 and chapter >= 1 and chapter <= data.best + (if nightmare then 0 else 1)
end

return Progress
