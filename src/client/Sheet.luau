-- Turns the pixel data in ArtSheet1-4 into images at startup, so nothing needs uploading to Roblox.
-- In a published game this needs "Enable Mesh / Image APIs" (Creator Dashboard > Configure > Settings).
-- Prefer uploaded images? Upload the eight PNG sheets in art/ and list their ids here, in this order:
-- sheet.png, sheet_white.png, sheet2.png, sheet2_white.png, sheet3.png, ... sheet4_white.png
local IDS: { string } = {} -- e.g. { "rbxassetid://1", "rbxassetid://2", ... }

local AssetService = game:GetService("AssetService")
local Art = require(script.Parent.Art)
local SHEETS: { any } = { require(script.Parent.ArtSheet1), require(script.Parent.ArtSheet2), require(script.Parent.ArtSheet3), require(script.Parent.ArtSheet4) }
local Sheet = { color = {} :: { any }, white = {} :: { any }, failed = false }

local function decode(sheet: any): (buffer, buffer)
	local lookup = {}
	for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
		lookup[c] = i - 1
	end
	local palette, whites = {}, {}
	for i = 1, #sheet.Palette, 8 do
		local r, g, b, a = tonumber(sheet.Palette:sub(i, i + 1), 16), tonumber(sheet.Palette:sub(i + 2, i + 3), 16), tonumber(sheet.Palette:sub(i + 4, i + 5), 16), tonumber(sheet.Palette:sub(i + 6, i + 7), 16)
		assert(r and g and b and a)
		table.insert(palette, bit32.bor(r, bit32.lshift(g, 8), bit32.lshift(b, 16), bit32.lshift(a, 24)))
		table.insert(whites, bit32.bor(0xffffff, bit32.lshift(a, 24)))
	end
	local size = Art.Width * sheet.Height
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
	local ok, err = pcall(function()
		for i, sheet in SHEETS do
			local size = Vector2.new(Art.Width, sheet.Height)
			local color, white = decode(sheet)
			local function make(pixels: buffer): any
				local image = AssetService:CreateEditableImage({ Size = size })
				image:WritePixelsBuffer(Vector2.zero, size, pixels)
				return Content.fromObject(image)
			end
			Sheet.color[i], Sheet.white[i] = make(color), make(white)
		end
	end)
	if not ok then
		Sheet.failed = true
		warn("MORE ROUNDS! could not create its art. Turn on 'Allow Mesh / Image APIs' in the game settings. " .. tostring(err))
	end
end

return Sheet
