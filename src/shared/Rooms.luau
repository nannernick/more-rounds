-- Cover boxes { centerX, centerZ, sizeX, sizeZ, kind? } in studs. kind "wall": part of the building, for rooms that are not plain
-- rectangles. kind "pit": stops feet, not bullets. No kind: crates. Edges must land on multiples of 4 so tiles line up.
-- Keep the middle of each wall clear: that's where doors are. Leave gaps of 8 or more, or big enemies get stuck.
-- Every layout is also used mirrored, so a room's layout number is index + 100 * flip (1 = left/right, 2 = up/down, 3 = both).
local Rooms = {
	Boss = {
		{ { -34, 18, 4, 4 }, { 34, 18, 4, 4 }, { -34, -18, 4, 4 }, { 34, -18, 4, 4 } },
		{ { -30, 0, 4, 8 }, { 30, 0, 4, 8 } },
		{ { -26, 14, 12, 4 }, { 26, 14, 12, 4 } },
		{ { -36, 16, 8, 8 }, { 36, 16, 8, 8 }, { -22, -18, 4, 4 }, { 22, -18, 4, 4 } },
	},
	Layouts = {
		{},
		{ { -20, -12, 8, 8 }, { 20, -12, 8, 8 }, { -20, 12, 8, 8 }, { 20, 12, 8, 8 } },
		{ { 0, 0, 8, 8 } },
		{ { -16, 0, 8, 16 }, { 16, 0, 8, 16 } },
		{ { -24, -10, 16, 4 }, { 24, 10, 16, 4 }, { 24, -10, 16, 4 }, { -24, 10, 16, 4 } },
		{ { -14, -6, 4, 4 }, { 14, -6, 4, 4 }, { -14, 6, 4, 4 }, { 14, 6, 4, 4 }, { -30, -14, 4, 4 }, { 30, 14, 4, 4 }, { 30, -14, 4, 4 }, { -30, 14, 4, 4 } },
		{ { 0, -10, 24, 4 }, { 0, 10, 24, 4 } },
		{ { -30, 0, 4, 24 }, { 30, 0, 4, 24 } },
		{ { -22, -14, 20, 4 }, { -30, -6, 4, 12 }, { 22, 14, 20, 4 }, { 30, 6, 4, 12 } },
		{ { 0, 0, 24, 8 } },
		-- pinwheel
		{ { -10, -14, 20, 4 }, { 22, -6, 4, 20 }, { 10, 14, 20, 4 }, { -22, 6, 4, 20 } },
		-- crossroads
		{ { -16, -2, 16, 4 }, { 16, 2, 16, 4 }, { 2, -12, 4, 8 }, { -2, 12, 4, 8 } },
		-- two bunkers facing each other
		{ { -28, -10, 16, 4 }, { -28, 10, 16, 4 }, { -34, 0, 4, 16 }, { 28, -10, 16, 4 }, { 28, 10, 16, 4 }, { 34, 0, 4, 16 } },
		-- zigzag
		{ { -26, -8, 4, 24 }, { -10, 8, 4, 24 }, { 10, -8, 4, 24 }, { 26, 8, 4, 24 } },
		-- diagonal steps
		{ { -32, -16, 8, 8 }, { -16, -4, 8, 8 }, { 16, 4, 8, 8 }, { 32, 16, 8, 8 } },
		-- broken ring
		{ { -14, -14, 12, 4 }, { 14, -14, 12, 4 }, { -14, 14, 12, 4 }, { 14, 14, 12, 4 }, { -30, 0, 4, 16 }, { 30, 0, 4, 16 } },
		-- alcoves
		{ { -18, -18, 4, 20 }, { 18, 18, 4, 20 }, { 0, 0, 8, 8 } },
		-- corners
		{ { -26, -14, 12, 4 }, { -30, -8, 4, 8 }, { 26, -14, 12, 4 }, { 30, -8, 4, 8 }, { -26, 14, 12, 4 }, { -30, 8, 4, 8 }, { 26, 14, 12, 4 }, { 30, 8, 4, 8 } },
		-- lanes
		{ { -22, -10, 28, 4 }, { 22, -10, 28, 4 }, { 0, 10, 40, 4 } },
		-- islands
		{ { -24, 0, 16, 8 }, { 24, 0, 16, 8 }, { 0, -14, 8, 4 }, { 0, 14, 8, 4 } },
		-- scattered pillars
		{ { -34, -14, 4, 4 }, { -22, 6, 4, 4 }, { -10, -10, 4, 4 }, { 10, 10, 4, 4 }, { 22, -6, 4, 4 }, { 34, 14, 4, 4 }, { -10, 18, 4, 4 }, { 10, -18, 4, 4 } },
		-- one long wall with a bite out of it
		{ { -22, 2, 36, 4 }, { 26, 2, 28, 4 } },
		-- three rooms in one
		{ { -14, -20, 4, 16 }, { -14, 14, 4, 12 }, { 14, -14, 4, 12 }, { 14, 20, 4, 16 } },
		-- not every room is a rectangle: plus, dumbbell, L, S
		{ { -36, -20, 24, 16, "wall" }, { 36, -20, 24, 16, "wall" }, { -36, 20, 24, 16, "wall" }, { 36, 20, 24, 16, "wall" } },
		{ { -18, -20, 20, 16, "wall" }, { 18, -20, 20, 16, "wall" }, { -18, 20, 20, 16, "wall" }, { 18, 20, 20, 16, "wall" } },
		{ { -30, -18, 36, 20, "wall" }, { 20, 8, 8, 8 } },
		{ { -30, -12, 36, 8, "wall" }, { 30, 12, 36, 8, "wall" } },
		-- pits: a canal, a moat with corners cut, two pools, a chasm
		{ { -22, 0, 28, 8, "pit" }, { 22, 0, 28, 8, "pit" } },
		{ { 0, -10, 32, 4, "pit" }, { 0, 10, 32, 4, "pit" }, { -30, 0, 4, 16 }, { 30, 0, 4, 16 } },
		{ { -20, -4, 16, 16, "pit" }, { 20, 4, 16, 16, "pit" } },
		{ { -14, -14, 4, 28, "pit" }, { 14, 14, 4, 28, "pit" } },
		-- two hammers, an H, a wide bridge
		{ { -24, -10, 24, 4 }, { -24, -4, 4, 8 }, { 24, 10, 24, 4 }, { 24, 4, 4, 8 } },
		{ { -20, 0, 4, 24 }, { 20, 0, 4, 24 }, { 0, 0, 36, 4 } },
		{ { -26, 0, 16, 24, "pit" }, { 26, 0, 16, 24, "pit" } },
	},
	-- Things standing on the floor of some rooms. Chances grow a little with each floor.
	Barrels = { chance = 0.5, min = 2, max = 4, radius = 1.6, blast = 10, damage = 60, share = 0.5, hurt = 12 }, -- share: part of an enemy's full health taken at least
	-- What a vent is depends on the zone (`hazard` in Zones.luau): vent = burst, frost = burst that chills, slime and sand = slows whoever stands in it,
	-- laser = a beam from wall to wall.
	Vents = { chance = 0.4, min = 2, max = 4, radius = 5, every = 4.5, delay = 1.1, share = 0.3, hurt = 9 },
}

-- One combat room per floor (from floor 2, or any floor after chapter 1) has one of these, marked on its door and the map.
Rooms.Mods = {
	Order = { "Swarm", "Bounty", "Volatile", "Blackout" },
	Pay = 6, -- scrap for everyone when it is cleared
	Swarm = { name = "SWARM", desc = "MANY MORE ENEMIES, BUT WEAKER", color = "#ff6ab0", count = 1.5, hp = 0.6 },
	Bounty = { name = "BOUNTY", desc = "ONE BIG TARGET WITH A LOT OF SCRAP", color = "#ffc93c", count = 0.6, hp = 1, bossHp = 1.55, scrap = 8 },
	Volatile = { name = "VOLATILE", desc = "BARRELS EVERYWHERE. MIND YOUR AIM", color = "#ff7a2b", count = 1.15, hp = 1, barrels = 7 },
	Blackout = { name = "BLACKOUT", desc = "THE LIGHTS ARE OUT", color = "#8a9aff", count = 1, hp = 0.9 },
}

local shotStop: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
-- The same boxes without the pits: what stops bullets and blocks sight.
function Rooms.cover(boxes: { any }): { any }
	local out = shotStop[boxes]
	if not out then
		out = {}
		for _, b in boxes do
			if b[5] ~= "pit" then
				table.insert(out, b)
			end
		end
		if #out == #boxes then
			out = boxes
		end
		shotStop[boxes] = out
	end
	return out
end

local made: { [string]: { { number } } } = {}
-- The boxes of a room, mirrored if its layout number says so.
function Rooms.boxes(kind: string, layout: number): { { number } }
	local source = if kind == "boss" then Rooms.Boss elseif kind == "combat" then Rooms.Layouts else nil
	local base = source and source[layout % 100]
	local key = `{kind}{layout}`
	if not base then
		made.none = made.none or {}
		return made.none
	end
	if not made[key] then
		local flip, out = layout // 100, {}
		for i, b in base do
			out[i] = { if flip % 2 == 1 then -b[1] else b[1], if flip >= 2 then -b[2] else b[2], b[3], b[4], b[5] }
		end
		made[key] = out
	end
	return made[key]
end

return Rooms
