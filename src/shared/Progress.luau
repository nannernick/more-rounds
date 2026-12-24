-- Permanent progress: XP per character, the gun parts you own, and which ones each character has slotted.
-- Levels unlock part slots and make better drops slightly more likely. See Parts.luau.
local Parts: any = nil -- set with Progress.use, so the tests and the game can both load this file

local Progress = {
	MaxLevel = 30,
	-- XP for beating a floor: 100, 150, 200, 250...
	FloorXp = 100,
	FloorXpStep = 50,
	WinXp = 100,
}

function Progress.use(parts: any): any
	Parts = parts
	return Progress
end

-- XP needed to go from `level` to the next one.
function Progress.need(level: number): number
	return 100 + 20 * level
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

-- Makes loaded data safe: known characters and parts only, real rarities, and only parts you own in slots you have.
function Progress.clean(data: any, cores: { string }): any
	local out: any = { xp = {}, parts = {}, loadout = {} }
	data = if type(data) == "table" then data else {}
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
		for _, slot in Parts.Slots do
			if Progress.canEquip(out, core, slot.id, from[slot.id]) then
				out.loadout[core][slot.id] = from[slot.id]
			end
		end
	end
	return out
end

return Progress
