-- Permanent progress. Each character has their own XP. Every level gives one point to spend on that character.
-- Fully upgraded is roughly +27% damage per second and +25% health, so skill still matters.
local Progress = {
	MaxLevel = 30,
	MaxRank = 5,
	-- XP for beating a floor: 100, 150, 200, 250...
	FloorXp = 100,
	FloorXpStep = 50,
	WinXp = 100,
	Order = { "health", "damage", "rate", "handling", "speed", "ability" },
	health = { name = "HEALTH", per = 0.05, text = "MAX HEALTH" },
	damage = { name = "DAMAGE", per = 0.03, text = "GUN DAMAGE" },
	rate = { name = "FIRE RATE", per = 0.02, text = "FIRE RATE" },
	handling = { name = "HANDLING", per = 0.05, text = "FASTER RELOAD OR SLOWER HEAT" },
	speed = { name = "MOVE SPEED", per = 0.015, text = "MOVE SPEED" },
	ability = { name = "ABILITY", per = 0.04, text = "SHORTER ABILITY COOLDOWN" },
}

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

function Progress.spent(ranks: any): number
	local n = 0
	for _, id in Progress.Order do
		n += ranks and ranks[id] or 0
	end
	return n
end

-- Makes loaded data safe: known characters and stats only, and never more points than the level allows.
function Progress.clean(data: any, cores: { string }): any
	local out: any = { xp = {}, ranks = {} }
	data = if type(data) == "table" then data else {}
	for _, core in cores do
		local xp = type(data.xp) == "table" and data.xp[core]
		out.xp[core] = if type(xp) == "number" and xp == xp then math.clamp(math.floor(xp), 0, 1e7) else 0
		local ranks, from = {}, type(data.ranks) == "table" and type(data.ranks[core]) == "table" and data.ranks[core] or {}
		local points = (Progress.level(out.xp[core]))
		for _, id in Progress.Order do
			local r = from[id]
			r = if type(r) == "number" and r == r then math.clamp(math.floor(r), 0, math.min(Progress.MaxRank, points)) else 0
			ranks[id] = r
			points -= r
		end
		out.ranks[core] = ranks
	end
	return out
end

return Progress
