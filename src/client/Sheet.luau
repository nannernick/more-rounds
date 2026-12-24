--!native
-- Turns the pixel data in ArtSheet1-13 into images at startup, so nothing needs uploading to Roblox.
-- In a published game this needs "Enable Mesh / Image APIs" (Creator Dashboard > Configure > Settings).
-- Prefer uploaded images? Upload the 26 PNG sheets in art/ and list their ids here, in this order:
-- sheet.png, sheet_white.png, sheet2.png, sheet2_white.png, sheet3.png, ... sheet13_white.png
local IDS: { string } = {} -- e.g. { "rbxassetid://1", "rbxassetid://2", ... }

local AssetService = game:GetService("AssetService")
local Art = require(script.Parent.Art)
local SHEETS: { any } = {}
for i = 1, 13 do
	SHEETS[i] = require(script.Parent:WaitForChild("ArtSheet" .. i))
end
local Skins = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Skins"))
local Sheet = { color = {} :: { any }, white = {} :: { any }, failed = false }

-- Returns the color pixels and, unless recoloring, a white copy.
-- recolor: changes palette entries (0-1 RGB in and out) for skins
local function decode(sheet: any, recolor: ((number, number, number) -> (number, number, number))?): (buffer, buffer?)
	local lookup = {}
	for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
		lookup[c] = i - 1
	end
	local palette, whites = {}, {}
	for i = 1, #sheet.Palette, 8 do
		local r, g, b, a = tonumber(sheet.Palette:sub(i, i + 1), 16), tonumber(sheet.Palette:sub(i + 2, i + 3), 16), tonumber(sheet.Palette:sub(i + 4, i + 5), 16), tonumber(sheet.Palette:sub(i + 6, i + 7), 16)
		assert(r and g and b and a)
		if recolor and a > 0 then
			local nr, ng, nb = recolor(r / 255, g / 255, b / 255)
			r, g, b = math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5)
		end
		table.insert(palette, bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), bit32.lshift(a, 24)))
		table.insert(whites, bit32.bor(0xffffff, bit32.lshift(a, 24)))
	end
	local size = Art.Width * sheet.Height
	local color, white = buffer.create(size * 4), if recolor then nil else buffer.create(size * 4)
	local at, run = 0, nil :: number?
	-- base64 -> (run length, palette index) pairs
	local function byte(v: number)
		if not run then
			run = v
			return
		end
		local c, w = palette[v + 1], whites[v + 1]
		if bit32.rshift(c, 24) > 0 then -- new buffers are already see-through
			for i = at, at + run - 1 do
				buffer.writeu32(color, i * 4, c)
			end
			if white then
				for i = at, at + run - 1 do
					buffer.writeu32(white, i * 4, w)
				end
			end
		end
		at += run
		run = nil
	end
	for _, chunk in sheet.Pixels do
		for i = 1, #chunk, 4 do
			local a, b, c, d = string.byte(chunk, i, i + 3)
			local n = bit32.bor(bit32.lshift(lookup[a], 18), bit32.lshift(lookup[b], 12), bit32.lshift(lookup[c] or 0, 6), lookup[d] or 0)
			byte(bit32.rshift(n, 16))
			if c ~= 61 then
				byte(bit32.band(bit32.rshift(n, 8), 255))
			end
			if d ~= 61 then
				byte(bit32.band(n, 255))
			end
		end
	end
	assert(at == size, "art data is damaged, run art/build.py again")
	return color, white
end

if #IDS == #SHEETS * 2 then
	for i in SHEETS do
		Sheet.color[i], Sheet.white[i] = Content.fromUri(IDS[i * 2 - 1]), Content.fromUri(IDS[i * 2])
	end
else
	local whites = {}
	local function make(i: number, pixels: buffer): any
		local size = Vector2.new(Art.Width, SHEETS[i].Height)
		local image = AssetService:CreateEditableImage({ Size = size })
		image:WritePixelsBuffer(Vector2.zero, size, pixels)
		return Content.fromObject(image)
	end
	local LATE = 10 -- bosses. You cannot meet one in the first seconds, so they are made while the menu is up.
	local ok, err = pcall(function()
		for i = 1, LATE - 1 do
			local color
			color, whites[i] = decode(SHEETS[i])
			Sheet.color[i] = make(i, color)
		end
	end)
	-- The white copies (hit flashes, outlines) come second: a weak device that runs out of image memory loses those, not the game.
	local function copy(i: number)
		local fine, white = pcall(make, i, whites[i])
		Sheet.white[i] = if fine then white else Sheet.color[i]
		whites[i] = nil
	end
	if ok then
		for i = 1, LATE - 1 do
			copy(i)
		end
		for i = LATE, #SHEETS do
			Sheet.color[i], Sheet.white[i] = Sheet.color[1], Sheet.white[1]
		end
		task.spawn(function()
			for i = LATE, #SHEETS do
				task.wait(0.1)
				local fine = pcall(function()
					local color
					color, whites[i] = decode(SHEETS[i])
					Sheet.color[i] = make(i, color)
				end)
				if fine then
					task.wait()
					copy(i)
				end
			end
		end)
	end
	if not ok then
		Sheet.failed = true
		warn("MORE ROUNDS! could not create its art. Turn on 'Allow Mesh / Image APIs' in the game settings. " .. tostring(err))
	end
end

-- See shared/Skins.luau for what the numbers mean.
local function painter(skin: any): (number, number, number) -> (number, number, number)
	return function(r, g, b)
		local h, s, v = Color3.new(r, g, b):ToHSV()
		if skin.all then
			if v < 0.12 then
				return r, g, b
			end
			local all = skin.all
			h, s, v = all[1] / 360, math.min(1, all[2] * (1 - math.max(0, v - 0.7) * 1.6)), math.min(1, v * all[3])
		else
			local hue, hit = h * 360, false
			for _, w in skin.swap do
				if s >= (w[6] or 0.14) and hue >= w[1] and hue <= w[2] then
					h, s, v, hit = w[3] / 360, math.min(1, s * w[4]), math.min(1, v * w[5]), true
					break
				end
			end
			if not hit then
				return r, g, b
			end
		end
		local c = Color3.fromHSV(h, s, v)
		return c.R, c.G, c.B
	end
end

-- The color sheet in a skin's colors, made the first time someone wears it. At most one per frame or so: until its turn comes
-- the normal colors are returned, with false.
local dyed: { [string]: any } = {}
local dyedAt = 0
function Sheet.dye(i: number, id: string): (any, boolean)
	local key = `{i}{id}`
	if not dyed[key] then
		if os.clock() - dyedAt < 0.04 then
			return Sheet.color[i], false
		end
		local ok, content = pcall(function()
			local size = Vector2.new(Art.Width, SHEETS[i].Height)
			local image = AssetService:CreateEditableImage({ Size = size })
			image:WritePixelsBuffer(Vector2.zero, size, (decode(SHEETS[i], painter(Skins.get(id)))))
			return Content.fromObject(image)
		end)
		dyed[key] = if ok then content else Sheet.color[i]
		dyedAt = os.clock()
	end
	return dyed[key], true
end

return Sheet
