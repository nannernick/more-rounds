-- Turns the pixel data in Art.luau into images at startup, so nothing needs uploading to Roblox.
-- In a published game this needs "Enable Mesh / Image APIs" (Creator Dashboard > Configure > Settings).
-- Prefer uploaded images? Upload art/sheet.png and art/sheet_white.png and put their ids here instead.
local COLOR_ID = "" -- e.g. "rbxassetid://1234567890"
local WHITE_ID = ""

local AssetService = game:GetService("AssetService")
local Art = require(script.Parent.Art)
local Sheet = { color = nil :: any, white = nil :: any, failed = false }

local function decode(): (buffer, buffer)
	local lookup = {}
	for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
		lookup[c] = i - 1
	end
	local palette, whites = {}, {}
	for i = 1, #Art.Palette, 8 do
		local r, g, b, a = tonumber(Art.Palette:sub(i, i + 1), 16), tonumber(Art.Palette:sub(i + 2, i + 3), 16), tonumber(Art.Palette:sub(i + 4, i + 5), 16), tonumber(Art.Palette:sub(i + 6, i + 7), 16)
		assert(r and g and b and a)
		table.insert(palette, bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), bit32.lshift(a, 24)))
		table.insert(whites, bit32.bor(0xffffff, bit32.lshift(a, 24)))
	end
	local size = Art.Width * Art.Height
	local color, white = buffer.create(size * 4), buffer.create(size * 4)
	local at, run = 0, nil :: number?
	-- base64 -> (run length, palette index) pairs
	local function byte(v: number)
		if not run then
			run = v
			return
		end
		local c, w = palette[v + 1], whites[v + 1]
		for i = at, at + run - 1 do
			buffer.writeu32(color, i * 4, c)
			buffer.writeu32(white, i * 4, w)
		end
		at += run
		run = nil
	end
	for _, chunk in Art.Pixels do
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

if COLOR_ID ~= "" and WHITE_ID ~= "" then
	Sheet.color, Sheet.white = Content.fromUri(COLOR_ID), Content.fromUri(WHITE_ID)
else
	local ok, err = pcall(function()
		local size = Vector2.new(Art.Width, Art.Height)
		local color, white = decode()
		local function make(pixels: buffer): any
			local image = AssetService:CreateEditableImage({ Size = size })
			image:WritePixelsBuffer(Vector2.zero, size, pixels)
			return Content.fromObject(image)
		end
		Sheet.color, Sheet.white = make(color), make(white)
	end)
	if not ok then
		Sheet.failed = true
		warn("MORE ROUNDS! could not create its art. Turn on 'Allow Mesh / Image APIs' in the game settings. " .. tostring(err))
	end
end

return Sheet
