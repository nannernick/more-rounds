-- Description cards: a picture, a name, one plain line, then what it does. Used by the HUD, the menus and things on the floor.
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)
local hex = Draw.hex

local Tip = {}
local INK, DIM, GOLD, GOOD, BAD = hex("#0d0a12"), hex("#a79fc0"), hex("#ffc93c"), hex("#6fe08a"), hex("#ff6a78")
local WHITE = Color3.new(1, 1, 1)
Tip.Width = 158

-- One line per stat change: green helps, red hurts. Returns the next free y.
function Tip.stats(l: any, stats: { string }, x: number, y: number, width: number, z: number, align: string, alpha: number?): number
	for _, stat in stats do
		local bad = stat:sub(1, 1) == "!"
		for _, line in Draw.wrap(if bad then stat:sub(2) else stat, width) do
			l:text(line, x, y, z, if bad then BAD else GOOD, { align = align, alpha = alpha })
			y += 9
		end
	end
	return y
end

-- Icon of an item or gun part, for a 26 pixel frame.
function Tip.icon(id: string): string
	local part = Game.Parts.get(id)
	return if part and not part.core then "part_" .. id else "icon_" .. id
end

---------------------------------------------------------------- what to say about each kind of thing
-- A card: { icon, name, tone, sub, desc, stats, note }

function Tip.item(id: string, level: number): any
	local it = Game.Items[id]
	return {
		icon = "icon_" .. id, name = it.name, tone = Game.itemColor(id), sub = `ITEM, LEVEL {level} OF {Game.Items.MaxLevel}`, desc = it.desc, stats = it.stats[level],
		note = if level < Game.Items.MaxLevel then "FIND IT AGAIN TO LEVEL IT UP" else "MAX LEVEL",
	}
end

-- What a gun part's stats are called on a blade.
local BLADE: { [string]: string } = {
	["BULLET DAMAGE"] = "DAMAGE", ["FIRE RATE"] = "CUTTING SPEED", ["RELOAD OR COOLING SPEED"] = "RAGE GAINED", ["AMMO OR HEAT LIMIT"] = "RAGE GAINED",
	["DAMAGE PER ENEMY PIERCED"] = "DAMAGE PER EXTRA ENEMY HIT", ["DAMAGE IN THE LAST THIRD"] = "DAMAGE IN THE LAST THIRD OF RAGE",
}
function Tip.partLines(id: string, rarity: number, core: string?): { string }
	local lines: { string } = table.clone(Game.Parts.lines(id, rarity) :: any)
	if core and Game.Cores[core].melee then
		for i, line in lines do
			for gun, blade in BLADE do
				local from, to = line:find(gun, 1, true)
				if from and to == #line then
					lines[i] = line:sub(1, from - 1) .. blade
				end
			end
		end
	end
	return lines
end

function Tip.part(id: string, rarity: number): any
	local part = Game.Parts.get(id)
	local r = Game.Parts.Rarities[rarity]
	local slot = Game.Parts.slot(part.slot)
	return {
		icon = Tip.icon(id), name = part.name, tone = Game.rarityColor(rarity), sub = `{if r then r.name else "NOT FOUND"} {slot.name} PART`, desc = part.desc,
		stats = Tip.partLines(id, math.max(1, rarity), Game.state and Game.state.core), note = if part.core then `ONLY FITS {Game.Cores[part.core].name}` else "FITS ANY CHARACTER",
	}
end

function Tip.secondary(id: string): any
	local w = Game.Secondaries[id]
	local stats = table.clone(w.stats)
	if w.damage then -- stopping time hurts nobody
		table.insert(stats, Game.Cores[Game.state.core].element)
		table.insert(stats, "STRONGER EVERY FLOOR")
	end
	return { icon = "icon_" .. id, name = w.name, tone = GOLD, sub = `SECONDARY, EVERY {w.cooldown}S`, desc = w.desc, stats = stats }
end

function Tip.ability(core: string): any
	local a = Game.Cores[core].ability
	return { icon = "icon_ab_" .. core, name = a.name, tone = Game.color(core), sub = `ABILITY, EVERY {a.cooldown}S`, desc = a.desc, stats = {} }
end

---------------------------------------------------------------- drawing

local function layout(card: any, w: number): (any, number)
	local function wrap(text: string?, width: number): { string }
		return if text and text ~= "" then Draw.wrap(text, width) else {}
	end
	local lines = { name = wrap(card.name, w - 38), sub = wrap(card.sub, w - 38), desc = wrap(card.desc, w - 12), note = wrap(card.note, w - 12) }
	local h = math.max(32, 9 + #lines.name * 9 + #lines.sub * 9) + #lines.desc * 9 + 2
	for _, stat in card.stats or {} do
		h += #Draw.wrap(if stat:sub(1, 1) == "!" then stat:sub(2) else stat, w - 12) * 9
	end
	if card.stats and #card.stats > 0 then
		h += 4
	end
	if #lines.note > 0 then
		h += 3 + #lines.note * 9
	end
	return lines, h + 3
end

function Tip.height(card: any, w: number?): number
	local _, h = layout(card, w or Tip.Width)
	return h
end

-- Draws the card with its top left corner at x, y. Returns its height.
function Tip.draw(l: any, card: any, x: number, y: number, z: number, w: number?, alpha: number?): number
	local width = w or Tip.Width
	local lines, h = layout(card, width)
	local a = alpha or 1
	x, y = math.floor(x), math.floor(y)
	l:panel(x, y, width, h, z, card.tone, card.tone:Lerp(INK, 0.86), a)
	l:sprite("glow", x + 17, y + 17, z + 5, { scale = 0.5, tint = card.tone, alpha = 0.7 * a })
	l:sprite(card.icon, x + 17, y + 17, z + 6, { alpha = a })
	local ty = y + 7
	for _, line in lines.name do
		l:text(line, x + 33, ty, z + 6, card.tone:Lerp(WHITE, 0.45), { alpha = a })
		ty += 9
	end
	for _, line in lines.sub do
		l:text(line, x + 33, ty, z + 6, DIM, { alpha = a })
		ty += 9
	end
	ty = math.max(ty + 2, y + 32)
	for _, line in lines.desc do
		l:text(line, x + 6, ty, z + 6, WHITE, { alpha = a })
		ty += 9
	end
	if card.stats and #card.stats > 0 then
		ty = Tip.stats(l, card.stats, x + 6, ty + 3, width - 12, z + 6, "l", a)
	end
	for i, line in lines.note do
		l:text(line, x + 6, ty + 3 + (i - 1) * 9, z + 6, GOLD, { alpha = a })
	end
	return h
end

return Tip
