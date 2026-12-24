-- Draws a gun with its parts: in the HUD, on the menus and in players' hands.
local Draw = require(script.Parent.Draw)
local hex = Draw.hex

local GunArt = {}

-- Where parts sit on each big gun, from its center.
GunArt.anchor = {
	Fire = { core = { -21, -3 }, barrel = { 42, -3 }, mag = { 10, 14 }, grip = { -28, 14 } },
	Storm = { core = { -13, -11 }, barrel = { 41, 0 }, mag = { -9, 15 }, grip = { -30, 14 } },
	Frost = { core = { -13, -3 }, barrel = { 41, -4 }, mag = { 8, 14 }, grip = { -28, 14 } },
	Steel = { core = { -29, -4 }, barrel = { 41, -3 }, mag = { -24, 15 }, grip = { 4, 16 } },
	Samurai = { core = { -19, -7 }, barrel = { 22, -10 }, mag = { -35, -7 }, grip = { 10, 14 } },
	Blood = { core = { -22, -3 }, barrel = { 40, -2 }, mag = { -4, 14 }, grip = { -34, 16 } },
}

-- The big gun with its parts on. Uses z to z + 4.
function GunArt.draw(l: any, core: string, parts: { [string]: string }, x: number, y: number, z: number, o: any)
	local flip: boolean = o.flip or false
	local side = if flip then -1 else 1
	local rot, alpha, frame, scale = o.rot or 0, o.alpha or 1, o.frame or 1, o.scale or 1
	local now = os.clock()
	if parts.core == "Twin" then
		l:sprite("hud_" .. core, x + 5 * scale * side, y - 7 * scale, z, { frame = if frame == 7 then 7 else frame % 3 + (if frame > 3 then 4 else 1), rot = rot, scale = scale, flip = flip, alpha = alpha, tint = hex("#b8b0c8") })
	end
	l:sprite("hud_" .. core, x, y, z + 1, { frame = frame, rot = rot, scale = scale, flip = flip, alpha = alpha })
	l:sprite("core_" .. core, x, y, z + 2, { frame = o.coreFrame or math.floor(now * 9) % 4 + 1, rot = rot, scale = scale, flip = flip, alpha = alpha })
	local c, s = math.cos(math.rad(rot)), math.sin(math.rad(rot))
	for _, slot in { "grip", "mag", "barrel" } do
		if parts[slot] then
			local a = GunArt.anchor[core][slot]
			l:sprite("part_" .. parts[slot], x + (a[1] * side * c - a[2] * s) * scale, y + (a[1] * side * s + a[2] * c) * scale, z + 3, { rot = rot, scale = scale, flip = flip, alpha = alpha })
		end
	end
	if parts.core then
		l:sprite(`u_{parts.core}_hud`, x, y, z + 4, { frame = math.floor(now * 6) % 2 + 1, rot = rot, scale = scale, flip = flip, alpha = alpha })
	end
end

return GunArt
