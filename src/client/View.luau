-- Where the room sits on screen. 1 stud = 4 art pixels.
local Draw = require(script.Parent.Draw)

local Settings = require(script.Parent.Settings)

local View = { x = 0, y = 0, shake = 0, slideX = 0, slideY = 0 }

function View.addShake(amount: number)
	View.shake = math.min(1.6, View.shake + amount)
end

-- The room nearly fills a 16:9 screen; the camera only drifts when part of it would be cut off.
function View.step(dt: number, px: number, pz: number)
	local w, h = Draw.width, Draw.height
	local function axis(size: number, before: number, after: number, view: number, p: number): number
		local full = size + before + after
		if full <= view then
			return (view - full) / 2 + before + size / 2
		end
		return math.clamp(view / 2 - p, view - size / 2 - after, size / 2 + before)
	end
	View.shake = math.max(0, View.shake - dt * 4)
	View.slideX *= math.exp(-dt * 13)
	View.slideY *= math.exp(-dt * 13)
	local s = View.shake * View.shake * 5 * Settings.shake / 100
	View.x = axis(384, 16, 16, w, px * 4) + (math.random() - 0.5) * s + View.slideX
	View.y = axis(224, 40, 16, h, pz * 4) + (math.random() - 0.5) * s + View.slideY
end

function View.screen(x: number, z: number): (number, number)
	return View.x + x * 4, View.y + z * 4
end

function View.world(sx: number, sy: number): (number, number)
	return (sx - View.x) / 4, (sy - View.y) / 4
end

return View
