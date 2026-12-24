--!native
-- Turns the pixel data in the ArtSheet modules into images while the game runs, so nothing needs uploading to Roblox.
-- In a published game this needs "Allow Mesh / Image APIs" (Studio: Experience Settings > Security).
-- Prefer uploaded images? Upload the PNG sheets in art/ and list their ids here, in this order:
-- sheet.png, sheet_white.png, sheet2.png, sheet2_white.png, sheet3.png, ... and so on
local IDS: { string } = {} -- e.g. { "rbxassetid://1", "rbxassetid://2", ... }

-- Published games get a small, device-dependent budget for EditableImages (people report 5-6 of 1024x1024; Studio has no limit).
-- All the art is about 28 MB, so each image is turned into ordinary static content and its editable copy destroyed at once.
local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local Art = require(script.Parent.Art)
local Skins = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Skins"))

-- What is on each sheet is up to art/build.py. The ones with enemies come late: the game starts once everything else (font, menu,
-- rooms, characters) is there.
local COUNT = 0
local late: { [number]: boolean } = {}
for name, frame in Art.Frames do
	COUNT = math.max(COUNT, frame[1])
	if name:match("_move$") then
		late[frame[1]] = true
	end
end
local CROWD = Art.Frames.Chaser_move[1] -- regular enemies

local Sheet = {
	version = 0, -- goes up whenever an image is added or replaced
	progress = 0, -- of the loading screen, 0-1
	ready = false,
	late = late,
	failed = nil :: string?, -- what to tell the player when there is no art at all
}
type Job = { i: number, kind: string } -- kind: "color", "white" (silhouettes for flashes and outlines) or a skin id
type Made = { content: any, shrink: number, image: any }
local made: { [string]: { [number]: Made } } = { color = {}, white = {} }
local queue: { Job } = {}
local asked: { [string]: { [number]: boolean } } = {}
local source: { [number]: any } = {}

---------------------------------------------------------------- decoding

-- Loading works in slices, so the game keeps drawing.
local slice, sliceAt = 0.012, os.clock()
local function rest()
	if os.clock() - sliceAt > slice then
		task.wait()
		sliceAt = os.clock()
	end
end

local LOOKUP = table.create(256, 0)
for i, c in { string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", 1, 64) } do
	LOOKUP[c + 1] = i - 1
end

local function base64(text: buffer): buffer
	local ok, out = pcall(function()
		return game:GetService("EncodingService"):Base64Decode(text)
	end)
	if ok and typeof(out) == "buffer" then
		return out
	end
	local len = buffer.len(text)
	out = buffer.create(len // 4 * 3 + 1) -- each step writes one byte too many
	for i = 0, len - 4, 4 do
		local w = buffer.readu32(text, i)
		local n = LOOKUP[bit32.band(w, 255) + 1] * 262144 + LOOKUP[bit32.extract(w, 8, 8) + 1] * 4096 + LOOKUP[bit32.extract(w, 16, 8) + 1] * 64 + LOOKUP[bit32.rshift(w, 24) + 1]
		buffer.writeu32(out, i // 4 * 3, bit32.byteswap(n) // 256)
		if i % 4096 == 0 then
			rest()
		end
	end
	return out
end

local function palette(sheet: any, kind: string, recolor: ((number, number, number) -> (number, number, number))?): { number }
	local colors = {}
	for i = 1, #sheet.Palette, 8 do
		local n = tonumber(sheet.Palette:sub(i, i + 7), 16) :: number
		local r, g, b, a = n // 16777216, n // 65536 % 256, n // 256 % 256, n % 256
		if kind == "white" then
			r, g, b = 255, 255, 255
		elseif recolor and a > 0 then
			local nr, ng, nb = recolor(r / 255, g / 255, b / 255)
			r, g, b = math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5)
		end
		-- See-through stays 0: new buffers already are.
		table.insert(colors, if a > 0 then r + g * 256 + b * 65536 + a * 16777216 else 0)
	end
	return colors
end

-- (run length, palette index) pairs -> RGBA pixels
local function decode(sheet: any, colors: { number }, step: ((number) -> ())?): buffer
	local data = base64(buffer.fromstring(table.concat(sheet.Pixels)))
	local size = Art.Width * sheet.Height * 4
	local out = buffer.create(size)
	local at = 0
	for i = 0, buffer.len(data) - 2, 2 do
		if at >= size then
			break
		end
		local run, c = buffer.readu8(data, i) * 4, colors[buffer.readu8(data, i + 1) + 1]
		if c > 0 then
			for k = at, at + math.min(run, 32) - 4, 4 do
				buffer.writeu32(out, k, c)
			end
			local have = 32
			while have < run do -- long runs: copy what is there, doubling each time
				local n = math.min(have, run - have)
				buffer.copy(out, at + have, out, at, n)
				have += n
			end
		end
		at += run
		if i % 8192 == 0 then
			if step then
				step(at / size)
			end
			rest()
		end
	end
	assert(at == size, "art data is damaged, run art/build.py again")
	return out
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

---------------------------------------------------------------- images

local baking = 0 -- images on their way to becoming static

-- Swaps in the static copy and frees the editable one.
local function settle(m: Made, static: any)
	local image = m.image
	m.content, m.image = static, nil
	Sheet.version += 1
	task.spawn(function()
		task.wait() -- two frames, so nothing on screen still uses it
		task.wait()
		image:Destroy()
	end)
end

local refused = false -- the API itself is off
-- Returns nil when this device has no room left.
local function create(size: Vector2): any
	for _ = 1, 20 do
		local ok, image = pcall(function()
			return AssetService:CreateEditableImage({ Size = size })
		end)
		if ok and image then
			return image
		elseif not ok then
			refused = Sheet.version == 0
			warn("MORE ROUNDS! could not create an image: " .. tostring(image))
		end
		if baking == 0 then
			break
		end
		task.wait(0.1) -- another one is about to be freed
	end
	return nil
end

-- A new static image shows nothing until it has loaded once, so it loads on tiny labels behind everything first.
local warmer: ScreenGui? = nil
local patience = 4
local function warm(content: any): boolean
	if not warmer then
		local gui = Instance.new("ScreenGui")
		gui.Name = "Warmup"
		gui.DisplayOrder = -100
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		warmer = gui
	end
	local label = Instance.new("ImageLabel")
	label.Size = UDim2.fromOffset(4, 4)
	label.BackgroundTransparency = 1
	label.ImageContent = content
	label.Parent = warmer
	local from = os.clock()
	repeat
		task.wait()
	until label.IsLoaded or os.clock() - from > patience
	if not label.IsLoaded then
		patience = 1 -- this client may never tell: do not wait that long every time
	end
	return label.IsLoaded -- the label stays, so the image is not unloaded again
end

local canBake = true
local function bake(m: Made)
	if not canBake then
		return
	end
	baking += 1
	local ok, result, static = pcall(function(): (any, any)
		return AssetService:CreateDataModelContentAsync(Content.fromObject(m.image))
	end)
	if ok and result == Enum.CreateContentResult.Success and static then
		-- Never swap to something this client has not proven it can show.
		if warm(static) then
			settle(m, static)
		end
	else
		canBake = false
		warn("MORE ROUNDS! keeps its images editable: " .. tostring(result))
	end
	baking -= 1
end

-- Every other pixel, a quarter of the memory. Only for the double resolution sheets (3 and up).
local function halve(pixels: buffer, height: number): (buffer, number)
	local w, h = Art.Width // 2, math.ceil(height / 2)
	local out = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		local from, to = y * 2 * Art.Width * 4, y * w * 4
		for x = 0, w - 1 do
			buffer.writeu32(out, to + x * 4, buffer.readu32(pixels, from + x * 8))
		end
		rest()
	end
	return out, h
end

local function build(job: Job, step: ((number) -> ())?): boolean
	local i, kind = job.i, job.kind
	local sheet = source[i]
	if not sheet then
		sheet = require(script.Parent:WaitForChild("ArtSheet" .. i)) :: any
		source[i] = sheet
		rest()
	end
	local skin = Skins.get(kind)
	local pixels = decode(sheet, palette(sheet, kind, if skin then painter(skin) else nil), step)
	local size, shrink = Vector2.new(Art.Width, sheet.Height), 1
	-- Without static copies everything has to fit at once, so bosses are made small right away.
	local tight = not canBake and late[i] and i ~= CROWD
	local image = if tight then nil else create(size)
	if not image and i > 2 and kind ~= "white" and not refused then
		local small, h = halve(pixels, sheet.Height)
		pixels, size, shrink = small, Vector2.new(Art.Width // 2, h), 0.5
		image = create(size)
	end
	if not image then
		return false
	end
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	made[kind] = made[kind] or {}
	local m: Made = { content = Content.fromObject(image), shrink = shrink, image = image }
	made[kind][i] = m
	Sheet.version += 1
	task.spawn(bake, m)
	-- Never more than a few editable at once.
	while baking >= 3 do
		task.wait()
	end
	return true
end

---------------------------------------------------------------- loading

local function want(i: number, kind: string)
	asked[kind] = asked[kind] or {}
	if made[kind] and made[kind][i] then
		return
	end
	if not asked[kind][i] then
		asked[kind][i] = true
		table.insert(queue, { i = i, kind = kind })
	elseif kind == "color" and #queue > 1 and queue[1].i ~= i then
		-- Someone is looking at it right now: it goes next.
		for k, job in queue do
			if job.i == i and job.kind == kind then
				table.insert(queue, 1, table.remove(queue, k) :: Job)
				break
			end
		end
	end
end

-- The image to use for a sheet right now, how much smaller than normal it is, and whether it is the one asked for.
-- Until a silhouette or skin is ready you get the normal colors; until those are ready, nil. Ask again when `version` changes.
function Sheet.get(i: number, kind: string): (any, number, boolean)
	local m = made[kind] and made[kind][i]
	if m then
		return m.content, m.shrink, true
	end
	want(i, kind)
	local plain = made.color[i]
	if plain then
		return plain.content, plain.shrink, false
	end
	return nil, 1, false
end

local function load()
	local first = {}
	for i = 1, COUNT do
		if not late[i] and not made.color[i] then
			table.insert(first, i)
		end
	end
	for n, i in first do
		local fine, err = pcall(function()
			assert(build({ i = i, kind = "color" }, function(part)
				Sheet.progress = (n - 1 + part) / #first
			end), "no room")
		end)
		if not fine then
			warn(`MORE ROUNDS! has no art for sheet {i}: {err}`)
			if i == 1 then
				Sheet.failed = if refused
					then "The art could not load. The game owner needs to turn on Allow Mesh / Image APIs in the game settings."
					else "This device ran out of memory for images. Close other apps and join again."
				return
			end
		end
	end
	Sheet.progress, Sheet.ready = 1, true
	-- From here on somebody may be playing.
	slice = 0.004
	want(CROWD, "color")
	for i in late do
		want(i, "color")
	end
	want(CROWD, "white") -- regular enemies flash and have outlines from the first fight on
	while true do
		-- Real colors before silhouettes and skins, in case there is no room for everything.
		local job = queue[1]
		for _, other in queue do
			if other.kind == "color" then
				job = other
				break
			end
		end
		if job then
			local fine, result = pcall(build, job, nil)
			table.remove(queue, table.find(queue, job))
			if not fine or not result then
				warn(`MORE ROUNDS! could not make sheet {job.i} ({job.kind}): {if fine then "no room" else result}`)
				if job.kind == "color" then
					-- Enemies are boxes until this works.
					task.delay(10, function()
						table.insert(queue, job)
					end)
				end
			end
			task.wait()
		else
			task.wait(0.05)
		end
		sliceAt = os.clock()
	end
end

if #IDS == COUNT * 2 then
	for i = 1, COUNT do
		made.color[i] = { content = Content.fromUri(IDS[i * 2 - 1]), shrink = 1, image = nil }
		made.white[i] = { content = Content.fromUri(IDS[i * 2]), shrink = 1, image = nil }
	end
	Sheet.version = 1
end
task.spawn(load)

return Sheet
