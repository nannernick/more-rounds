-- Skins recolor a character; the art is the same, so adding one only takes a few lines.
-- swap: { hue from, hue to, new hue, saturation x, brightness x, only colors at least this saturated }. Hues are 0-360.
-- all: { hue, saturation, brightness x } paints everything one color instead (metal, ghost, void).
-- aura: color of the glow and sparks around them.
-- tickets: price. robux: a game pass id sells it for Robux instead of tickets (0 = not for sale yet).
local Skins = {
	Rarities = {
		{ name = "COMMON", color = "#c3cad8", tickets = 150 },
		{ name = "RARE", color = "#4da3ff", tickets = 450 },
		{ name = "LEGENDARY", color = "#ffb52e", tickets = 1400 },
	},
	-- Nightmare crates, in percent. They are only earned, never sold: selling random items for Robux has its own rules.
	Crate = { tickets = 86.5, common = 11, rare = 2, legendary = 0.5, ticketsFrom = 10, ticketsTo = 30, duplicate = 15 },

	List = {
		{ id = "GasBlue", core = "Fire", name = "GAS FLAME", rarity = 1, swap = { { 12, 50, 205, 1, 1, 0.66 } } },
		{ id = "Copperhead", core = "Fire", name = "COPPERHEAD", rarity = 1, swap = { { 12, 50, 95, 0.85, 0.95, 0.66 }, { 250, 330, 30, 1, 1 } } },
		{ id = "Hellion", core = "Fire", name = "HELLION", rarity = 2, swap = { { 12, 50, 345, 1.2, 0.95, 0.66 }, { 250, 330, 0, 0.4, 0.55 } }, aura = "#ff2a4a" },
		{ id = "Gilded", core = "Fire", name = "GILDED", rarity = 3, all = { 44, 0.78, 1.1 }, aura = "#ffd75a" },

		{ id = "Hazard", core = "Storm", name = "HAZARD", rarity = 1, swap = { { 240, 300, 50, 1, 1 } } },
		{ id = "Mint", core = "Storm", name = "MINT CONDITION", rarity = 1, swap = { { 240, 300, 160, 0.9, 1 } } },
		{ id = "RedAlert", core = "Storm", name = "RED ALERT", rarity = 2, swap = { { 240, 300, 355, 1.25, 1 } }, aura = "#ff3d55" },
		{ id = "Hologram", core = "Storm", name = "HOLOGRAM", rarity = 3, all = { 186, 0.72, 1.25 }, aura = "#6af4ff" },

		{ id = "Widow", core = "Frost", name = "BLACK WIDOW", rarity = 1, swap = { { 170, 215, 352, 1.3, 0.95 }, { 215, 250, 340, 0.45, 0.7 } } },
		{ id = "Bride", core = "Frost", name = "GHOST BRIDE", rarity = 1, swap = { { 215, 250, 210, 0.15, 2.1 } } },
		{ id = "Plague", core = "Frost", name = "PLAGUE NURSE", rarity = 2, swap = { { 170, 215, 105, 1.2, 0.95 }, { 215, 250, 130, 0.7, 0.8 } }, aura = "#7dff5a" },
		{ id = "Obsidian", core = "Frost", name = "OBSIDIAN", rarity = 3, all = { 268, 0.62, 0.62 }, aura = "#a86bff" },

		{ id = "Navy", core = "Steel", name = "SUBMARINER", rarity = 1, swap = { { 4, 40, 212, 0.9, 0.95 } } },
		{ id = "Tractor", core = "Steel", name = "TRACTOR", rarity = 1, swap = { { 4, 40, 118, 0.85, 0.85 } } },
		{ id = "Arcade", core = "Steel", name = "OUT OF ORDER", rarity = 2, swap = { { 4, 40, 318, 0.95, 1.1 }, { 215, 240, 190, 1.6, 1 } }, aura = "#ff5ad0" },
		{ id = "Chrome", core = "Steel", name = "CHROME", rarity = 3, all = { 215, 0.14, 1.02 }, aura = "#e8f0ff" },

		{ id = "BlueBlood", core = "Blood", name = "BLUE BLOOD", rarity = 1, swap = { { 335, 360, 212, 1, 1.1, 0.4 }, { 0, 8, 212, 1, 1.1, 0.4 } } },
		{ id = "Daywalker", core = "Blood", name = "DAYWALKER", rarity = 1, swap = { { 255, 330, 32, 1.1, 1.9 }, { 335, 360, 24, 0.95, 1, 0.4 } } },
		{ id = "Absinthe", core = "Blood", name = "NIGHTSHADE", rarity = 2, swap = { { 335, 360, 96, 0.95, 1.1, 0.4 }, { 0, 8, 96, 0.95, 1.1, 0.4 }, { 255, 330, 160, 1.1, 1 } }, aura = "#b4ff4a" },
		{ id = "BloodMoon", core = "Blood", name = "BLOOD MOON", rarity = 3, all = { 352, 0.86, 1.15 }, aura = "#ff2a4a" },

		{ id = "Sakura", core = "Samurai", name = "SAKURA", rarity = 1, swap = { { 120, 175, 335, 0.8, 1.15 }, { 340, 360, 200, 0.7, 1 }, { 0, 12, 200, 0.7, 1 } } },
		{ id = "Bluesteel", core = "Samurai", name = "BLUE STEEL", rarity = 1, swap = { { 120, 175, 205, 1, 1.1 }, { 340, 360, 220, 0.6, 0.7 }, { 0, 12, 220, 0.6, 0.7 } } },
		{ id = "Masterless", core = "Samurai", name = "OUTLAW", rarity = 2, swap = { { 120, 175, 2, 1.2, 1.05 }, { 340, 360, 45, 0.9, 1.1 }, { 0, 12, 45, 0.9, 1.1 } }, aura = "#ff4a3d" },
		{ id = "GoldenHour", core = "Samurai", name = "GOLDEN HOUR", rarity = 3, all = { 38, 0.8, 1.15 }, aura = "#ffc94a" },
	} :: { any },
	robux = {} :: { [string]: number }, -- skin id = game pass id, for example Gilded = 123456
}

local byId: { [string]: any } = {}
for _, s in Skins.List do
	byId[s.id] = s
end

function Skins.get(id: any): any
	return if type(id) == "string" then byId[id] else nil
end

function Skins.of(core: string): { any }
	local out = {}
	for _, s in Skins.List do
		if s.core == core then
			table.insert(out, s)
		end
	end
	return out
end

-- Opens a crate: { tickets = n } or { skin = id, duplicate = tickets? }
function Skins.open(owned: { [string]: boolean }, rand: () -> number, has: ((string) -> boolean)?): any
	local c = Skins.Crate
	local roll = rand() * 100
	if roll < c.tickets then
		return { tickets = c.ticketsFrom + math.floor(rand() * ((c.ticketsTo - c.ticketsFrom) / 5 + 1)) * 5 }
	end
	local rarity = if roll < c.tickets + c.common then 1 elseif roll < c.tickets + c.common + c.rare then 2 else 3
	local new, any_ = {}, {}
	for _, s in Skins.List do
		if s.rarity == rarity and not Skins.robux[s.id] and (not has or has(s.core)) then
			table.insert(any_, s.id)
			if not owned[s.id] then
				table.insert(new, s.id)
			end
		end
	end
	-- Something new if there is anything new at this rarity.
	local from = if #new > 0 then new else any_
	local id = from[math.min(#from, math.floor(rand() * #from) + 1)]
	return { skin = id, duplicate = if #new == 0 then c.duplicate * rarity ^ 2 else nil }
end

return Skins
