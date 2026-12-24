-- Immediate-mode sprite drawing. Call sprite/rect/text every frame; unused labels hide themselves.
-- Positions are in art pixels. Draw.scale turns them into screen pixels.
local Players = game:GetService("Players")
local Art = require(script.Parent.Art)
local Sheet = require(script.Parent.Sheet)

local Draw = { scale = 4, width = 480, height = 270 }
Draw.__index = Draw
local WHITE = Color3.new(1, 1, 1)
local cache: { [string]: Color3 } = {}

function Draw.hex(h: string): Color3
	local c = cache[h]
	if not c then
		c = Color3.fromHex(h)
		cache[h] = c
	end
	return c
end

-- Art is designed for a 480x270 view. Whole-number scales keep pixels square where the screen allows it.
function Draw.resize(view: Vector2)
	local fit = math.min(view.X / 480, view.Y / 270)
	Draw.scale = if fit >= 3 then math.floor(fit) elseif fit >= 1.5 then math.floor(fit * 2) / 2 else math.max(0.5, math.floor(fit * 4) / 4)
	Draw.width, Draw.height = view.X / Draw.scale, view.Y / Draw.scale
end

function Draw.layer(name: string, order: number): any
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.DisplayOrder = order
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	-- zoom scales the whole layer around (zoomX, zoomY); x and y shift it.
	return setmetatable({ gui = gui, pools = {}, x = 0, y = 0, zoom = 1, zoomX = 0, zoomY = 0, lift = 0, alpha = 1 }, Draw)
end

function Draw:clear()
	for _, pool in self.pools do
		pool.used = 0
	end
end

function Draw:finish()
	for _, pool in self.pools do
		for i = pool.used + 1, pool.shown do
			pool[i].label.Visible = false
			pool[i].visible = false
		end
		pool.shown = pool.used
	end
end

function Draw:take(key: string, class: string): any
	local pool = self.pools[key]
	if not pool then
		pool = { used = 0, shown = 0 }
		self.pools[key] = pool
	end
	pool.used += 1
	local item = pool[pool.used]
	if not item then
		local label = Instance.new(class) :: any
		label.BorderSizePixel = 0
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		if class == "ImageLabel" then
			label.BackgroundTransparency = 1
			label.ResampleMode = Enum.ResamplerMode.Pixelated
		end
		label.Parent = self.gui
		item = { label = label, visible = true }
		pool[pool.used] = item
	end
	if not item.visible then
		item.visible = true
		item.label.Visible = true
	end
	pool.shown = math.max(pool.shown, pool.used)
	return item
end

-- Only touch properties that changed: setting them is the expensive part.
function Draw:place(item: any, x: number, y: number, w: number, h: number, z: number, rot: number, color: Color3, alpha: number, class: string)
	z += self.lift
	local s = Draw.scale * self.zoom
	x, y = (x + self.x - self.zoomX) * self.zoom + self.zoomX, (y + self.y - self.zoomY) * self.zoom + self.zoomY
	local sw, sh = math.max(1, math.floor(w * s + 0.5)), math.max(1, math.floor(h * s + 0.5))
	-- Snap the top-left corner to whole screen pixels, then position by center so rotation works.
	local px, py = math.floor(x * Draw.scale - sw / 2 + 0.5) + sw / 2, math.floor(y * Draw.scale - sh / 2 + 0.5) + sh / 2
	local label = item.label
	if item.px ~= px or item.py ~= py then
		item.px, item.py = px, py
		label.Position = UDim2.fromOffset(px, py)
	end
	if item.sw ~= sw or item.sh ~= sh then
		item.sw, item.sh = sw, sh
		label.Size = UDim2.fromOffset(sw, sh)
	end
	if item.z ~= z then
		item.z = z
		label.ZIndex = z
	end
	if item.rot ~= rot then
		item.rot = rot
		label.Rotation = rot
	end
	local clear = 1 - alpha * self.alpha
	if item.color ~= color or item.clear ~= clear then
		item.color, item.clear = color, clear
		if class == "ImageLabel" then
			label.ImageColor3, label.ImageTransparency = color, clear
		else
			label.BackgroundColor3, label.BackgroundTransparency = color, clear
		end
	end
end

function Draw.size(name: string): Vector2
	return Vector2.new(Art.Frames[name][2], Art.Frames[name][3])
end

function Draw.frames(name: string): number
	return (#Art.Frames[name] - 3) // 2
end

-- x, y is the sprite's center. o: frame (from 1), flip, rot (degrees), scale, sx, sy, tint, alpha, white (silhouette), skin,
-- cut { columns, rows, index from 0 }: only that piece of the picture, with x, y as the piece's center
function Draw:sprite(name: string, x: number, y: number, z: number, o: any?)
	local art = Art.Frames[name]
	if not art then
		error(`no sprite called {name}`)
	end
	local opt = o or {}
	if opt.cut then
		self:piece(art, x, y, z, opt)
		return
	end
	local item = self:take(if opt.white then name .. "*" elseif opt.skin then name .. "@" .. opt.skin else name, "ImageLabel")
	local label = item.label
	local w, h = art[2], art[3]
	local frame = (math.max(1, math.floor(opt.frame or 1)) - 1) % ((#art - 3) // 2)
	local flip = opt.flip or false
	if item.frame ~= frame or item.flip ~= flip then
		if item.frame == nil then
			label.ImageContent = if opt.white then Sheet.white[art[1]] else Sheet.color[art[1]]
			item.undyed = opt.skin ~= nil
		end
		item.frame, item.flip = frame, flip
		local fx, fy = art[4 + frame * 2], art[5 + frame * 2]
		label.ImageRectOffset = Vector2.new(if flip then fx + w else fx, fy)
		label.ImageRectSize = Vector2.new(if flip then -w else w, h)
	end
	if item.undyed then
		local content, ready = Sheet.dye(art[1], opt.skin)
		if ready then
			label.ImageContent = content
			item.undyed = false
		end
	end
	-- Sheets 3 and up hold players and enemies at double resolution.
	local scale = (opt.scale or 1) * (if art[1] >= 3 then 0.5 else 1)
	self:place(item, x, y, w * scale * (opt.sx or 1), h * scale * (opt.sy or 1), z, opt.rot or 0, opt.tint or WHITE, opt.alpha or 1, "ImageLabel")
end

function Draw:piece(art: any, x: number, y: number, z: number, opt: any)
	local item = self:take(if opt.white then `cut{art[1]}*` else `cut{art[1]}`, "ImageLabel")
	local label = item.label
	if not item.drawn then
		item.drawn = true
		label.ImageContent = if opt.white then Sheet.white[art[1]] else Sheet.color[art[1]]
	end
	local cols, rows, i = opt.cut[1], opt.cut[2], opt.cut[3]
	local frame = (math.max(1, math.floor(opt.frame or 1)) - 1) % ((#art - 3) // 2)
	local cx, cy = i % cols, i // cols
	local x0, y0 = math.floor(art[2] * cx / cols), math.floor(art[3] * cy / rows)
	local w, h = math.floor(art[2] * (cx + 1) / cols) - x0, math.floor(art[3] * (cy + 1) / rows) - y0
	local fx, fy, flip = art[4 + frame * 2] + x0, art[5 + frame * 2] + y0, opt.flip or false
	if item.fx ~= fx or item.fy ~= fy or item.w ~= w or item.h ~= h or item.flip ~= flip then
		item.fx, item.fy, item.w, item.h, item.flip = fx, fy, w, h, flip
		label.ImageRectOffset = Vector2.new(if flip then fx + w else fx, fy)
		label.ImageRectSize = Vector2.new(if flip then -w else w, h)
	end
	local scale = (opt.scale or 1) * (if art[1] >= 3 then 0.5 else 1)
	self:place(item, x, y, w * scale * (opt.sx or 1), h * scale * (opt.sy or 1), z, opt.rot or 0, opt.tint or WHITE, opt.alpha or 1, "ImageLabel")
end

-- x, y is the top-left corner.
function Draw:rect(x: number, y: number, w: number, h: number, color: Color3, z: number, alpha: number?)
	self:place(self:take("#", "Frame"), x + w / 2, y + h / 2, w, h, z, 0, color, alpha or 1, "Frame")
end

-- A thick line between two points.
function Draw:line(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, z: number, alpha: number?)
	local dx, dy = x2 - x1, y2 - y1
	self:place(self:take("#", "Frame"), (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy), thick, z, math.deg(math.atan2(dy, dx)), color, alpha or 1, "Frame")
end

-- Pixel-art panel: outline, bevel and fill.
function Draw:panel(x: number, y: number, w: number, h: number, z: number, edge: Color3?, fill: Color3?, alpha: number?)
	local e = edge or Draw.hex("#6d6486")
	if alpha and alpha < 1 then
		-- Stacked layers would show through each other, so see-through panels are flat.
		self:rect(x, y, w, h, Draw.hex("#0d0a12"), z, alpha)
		return
	end
	self:rect(x, y, w, h, Draw.hex("#0d0a12"), z, alpha)
	self:rect(x + 1, y + 1, w - 2, h - 2, e, z + 1, alpha)
	self:rect(x + 2, y + 2, w - 3, h - 3, e:Lerp(Draw.hex("#0d0a12"), 0.55), z + 2, alpha)
	self:rect(x + 2, y + 2, w - 4, h - 4, fill or Draw.hex("#1d182a"), z + 3, alpha)
end

---------------------------------------------------------------- text

function Draw.textWidth(text: string, size: number?): number
	local w = 0
	for i = 1, #text do
		w += (Art.FontWidths[string.byte(text, i) - 31] or 2) + 1
	end
	return math.max(0, w - 1) * (size or 1)
end

-- x is the left edge, or the center / right edge with align "c" / "r". y is the top of the letters.
function Draw:text(text: string, x: number, y: number, z: number, color: Color3?, o: any?)
	text = string.upper(text)
	local opt = o or {}
	local size = opt.size or 1
	local at = x
	if opt.align == "c" then
		at -= math.floor(Draw.textWidth(text, size) / 2)
	elseif opt.align == "r" then
		at -= Draw.textWidth(text, size)
	end
	local tint, alpha = color or WHITE, opt.alpha or 1
	for i = 1, #text do
		local code = string.byte(text, i) - 31
		local width = Art.FontWidths[code]
		if width and code > 1 then
			self:sprite("font", at + 2.5 * size, y + 4 * size, z, { frame = code, tint = tint, alpha = alpha, scale = size })
		end
		at += ((width or 2) + 1) * size
	end
end

function Draw.wrap(text: string, width: number, size: number?): { string }
	local lines, line = {}, ""
	for word in string.upper(text):gmatch("%S+") do
		local try = if line == "" then word else line .. " " .. word
		if Draw.textWidth(try, size) > width and line ~= "" then
			table.insert(lines, line)
			line = word
		else
			line = try
		end
	end
	table.insert(lines, line)
	return lines
end

function Draw:paragraph(text: string, x: number, y: number, width: number, z: number, color: Color3?, o: any?)
	for i, line in Draw.wrap(text, width, o and o.size) do
		self:text(line, x, y + (i - 1) * 10 * (o and o.size or 1), z, color, o)
	end
end

return Draw
