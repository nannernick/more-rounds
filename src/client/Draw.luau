-- Immediate-mode sprite drawing. Call sprite/rect/text every frame; unused labels hide themselves.
-- Positions are in art pixels. Draw.scale turns them into screen pixels.
local Players = game:GetService("Players")
local Art = require(script.Parent.Art)
local Sheet = require(script.Parent.Sheet)

local Draw = {
	scale = 4, width = 480, height = 270,
	origin = Vector2.zero, -- where the layers start, in the coordinates that touches and the mouse are reported in
	drawn = 0, -- labels used this frame, all layers
	top = 0, -- how far down Roblox's own buttons in the top left reach, in art pixels
}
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
-- gui: one of the layers. They stay clear of notches and rounded corners, so they can be smaller than the screen.
function Draw.resize(gui: ScreenGui, full: Vector2)
	local view = gui.AbsoluteSize
	if view.X < 1 or view.Y < 1 then
		view = full -- not laid out yet
	end
	Draw.origin = gui.AbsolutePosition
	local fit = math.min(view.X / 480, view.Y / 270)
	Draw.scale = if fit >= 3 then math.floor(fit) elseif fit >= 1.5 then math.floor(fit * 2) / 2 else math.max(0.5, math.floor(fit * 4) / 4)
	Draw.width, Draw.height = view.X / Draw.scale, view.Y / Draw.scale
	Draw.top = math.ceil(math.max(0, -Draw.origin.Y) / Draw.scale)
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
	return setmetatable({ gui = gui, list = {}, plain = {}, white = {}, skins = {}, count = 0, x = 0, y = 0, zoom = 1, zoomX = 0, zoomY = 0, lift = 0, alpha = 1 }, Draw)
end

function Draw:clear()
	self.count = 0
	for _, pool in self.list do
		pool.used = 0
	end
end

function Draw:finish()
	Draw.drawn += self.count
	for _, pool in self.list do
		for i = pool.used + 1, pool.shown do
			pool[i].label.Visible = false
			pool[i].visible = false
		end
		pool.shown = pool.used
	end
end

-- Labels are kept per sprite, so most of them already look right when they are used again.
local function poolIn(self: any, group: any, name: string, class: string): any
	local pool = group[name]
	if not pool then
		pool = { used = 0, shown = 0, class = class }
		group[name] = pool
		table.insert(self.list, pool)
	end
	return pool
end

function Draw:take(pool: any): any
	pool.used += 1
	self.count += 1
	local item = pool[pool.used]
	if not item then
		local label = Instance.new(pool.class) :: any
		label.BorderSizePixel = 0
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		if pool.class == "ImageLabel" then
			label.BackgroundTransparency = 1
			label.ResampleMode = Enum.ResamplerMode.Pixelated
		end
		label.Parent = self.gui
		item = { label = label, visible = true, version = -1 }
		pool[pool.used] = item
	end
	if not item.visible then
		item.visible = true
		item.label.Visible = true
	end
	pool.shown = math.max(pool.shown, pool.used)
	return item
end

-- Nothing of it would be on screen. Never leaves out something you could see: rotated sprites count as their full diagonal.
function Draw:hidden(x: number, y: number, w: number, h: number, rot: number, alpha: number): boolean
	if alpha * self.alpha <= 0.004 then
		return true
	end
	local zoom = self.zoom
	x, y = (x + self.x - self.zoomX) * zoom + self.zoomX, (y + self.y - self.zoomY) * zoom + self.zoomY
	w, h = math.abs(w) * zoom / 2, math.abs(h) * zoom / 2
	if rot ~= 0 then
		w += h
		h = w
	end
	return x + w < -1 or y + h < -1 or x - w > Draw.width + 1 or y - h > Draw.height + 1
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
	local image = class == "ImageLabel"
	if item.color ~= color then
		item.color = color
		label[if image then "ImageColor3" else "BackgroundColor3"] = color
	end
	if item.clear ~= clear then
		item.clear = clear
		label[if image then "ImageTransparency" else "BackgroundTransparency"] = clear
	end
end

-- Small decoration. When a frame already has more than Draw.limit labels, no more of it is added.
Draw.limit = 1500
local EXTRA: { [string]: boolean } = { px = true, puff = true, glow = true, spark = true, casing = true, ray = true }
local NONE: { [string]: any } = {}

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
	local opt = o or NONE
	if opt.cut then
		self:piece(art, x, y, z, opt)
		return
	end
	local sheet, w, h = art[1], art[2], art[3]
	-- Sheets 3 and up hold players and enemies at double resolution.
	local scale = (opt.scale or 1) * (if sheet >= 3 then 0.5 else 1)
	local dw, dh, rot, alpha = w * scale * (opt.sx or 1), h * scale * (opt.sy or 1), opt.rot or 0, opt.alpha or 1
	if self:hidden(x, y, dw, dh, rot, alpha) or self.count >= Draw.limit and EXTRA[name] then
		return
	end
	local white, skin = opt.white, opt.skin
	local pool
	if white then
		pool = poolIn(self, self.white, name, "ImageLabel")
	elseif skin then
		local group = self.skins[skin]
		if not group then
			group = {}
			self.skins[skin] = group
		end
		pool = poolIn(self, group, name, "ImageLabel")
	else
		pool = poolIn(self, self.plain, name, "ImageLabel")
	end
	if pool.version ~= Sheet.version then
		pool.version = Sheet.version
		pool.content, pool.shrink = Sheet.get(sheet, if white then "white" elseif skin then skin else "color")
	end
	local content, shrink = pool.content, pool.shrink
	if not content then
		-- Its art is still loading. Bodies are boxes until then, so nobody gets hit by something invisible.
		if Sheet.late[sheet] and not white then
			self:rect(x - dw * 0.3, y - dh * 0.3, dw * 0.6, dh * 0.6, Draw.hex("#0d0a12"), z, alpha)
			self:rect(x - dw * 0.3 + 2, y - dh * 0.3 + 2, dw * 0.6 - 4, dh * 0.6 - 4, Draw.hex("#8a3a4a"), z, alpha)
		end
		return
	end
	local item = self:take(pool)
	local label = item.label
	local frame = (math.max(1, math.floor(opt.frame or 1)) - 1) % ((#art - 3) // 2)
	local flip = opt.flip or false
	if item.content ~= content then
		item.content = content
		item.frame = nil
		label.ImageContent = content
	end
	if item.frame ~= frame or item.flip ~= flip then
		item.frame, item.flip = frame, flip
		local fx, fy = art[4 + frame * 2] * shrink, art[5 + frame * 2] * shrink
		w, h = w * shrink, h * shrink
		label.ImageRectOffset = Vector2.new(if flip then fx + w else fx, fy)
		label.ImageRectSize = Vector2.new(if flip then -w else w, h)
	end
	self:place(item, x, y, dw, dh, z, rot, opt.tint or WHITE, alpha, "ImageLabel")
end

-- All pieces from one sheet share their labels.
function Draw:piece(art: any, x: number, y: number, z: number, opt: any)
	local sheet = art[1]
	local cols, rows, i = opt.cut[1], opt.cut[2], opt.cut[3]
	local cx, cy = i % cols, i // cols
	local x0, y0 = math.floor(art[2] * cx / cols), math.floor(art[3] * cy / rows)
	local w, h = math.floor(art[2] * (cx + 1) / cols) - x0, math.floor(art[3] * (cy + 1) / rows) - y0
	local scale = (opt.scale or 1) * (if sheet >= 3 then 0.5 else 1)
	local dw, dh, rot, alpha = w * scale * (opt.sx or 1), h * scale * (opt.sy or 1), opt.rot or 0, opt.alpha or 1
	if self:hidden(x, y, dw, dh, rot, alpha) then
		return
	end
	local white, skin = opt.white, opt.skin
	local kind = if white then "white" else skin or "color"
	local pool = poolIn(self, self.plain, `cut{sheet}{kind}`, "ImageLabel")
	if pool.version ~= Sheet.version then
		pool.version = Sheet.version
		pool.content, pool.shrink = Sheet.get(sheet, kind)
	end
	local content, shrink = pool.content, pool.shrink
	if not content then
		return
	end
	local item = self:take(pool)
	local label = item.label
	if item.content ~= content then
		item.content = content
		item.fx = nil
		label.ImageContent = content
	end
	local frame = (math.max(1, math.floor(opt.frame or 1)) - 1) % ((#art - 3) // 2)
	local fx, fy, flip = art[4 + frame * 2] + x0, art[5 + frame * 2] + y0, opt.flip or false
	if item.fx ~= fx or item.fy ~= fy or item.w ~= w or item.h ~= h or item.flip ~= flip then
		item.fx, item.fy, item.w, item.h, item.flip = fx, fy, w, h, flip
		label.ImageRectOffset = Vector2.new((if flip then fx + w else fx) * shrink, fy * shrink)
		label.ImageRectSize = Vector2.new((if flip then -w else w) * shrink, h * shrink)
	end
	self:place(item, x, y, dw, dh, z, rot, opt.tint or WHITE, alpha, "ImageLabel")
end

-- x, y is the top-left corner.
function Draw:rect(x: number, y: number, w: number, h: number, color: Color3, z: number, alpha: number?)
	if not self:hidden(x + w / 2, y + h / 2, w, h, 0, alpha or 1) then
		self:place(self:take(poolIn(self, self.plain, "#", "Frame")), x + w / 2, y + h / 2, w, h, z, 0, color, alpha or 1, "Frame")
	end
end

-- A thick line between two points.
function Draw:line(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, z: number, alpha: number?)
	local dx, dy = x2 - x1, y2 - y1
	local x, y, long, rot = (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy), math.deg(math.atan2(dy, dx))
	if not self:hidden(x, y, long, thick, rot, alpha or 1) then
		self:place(self:take(poolIn(self, self.plain, "#", "Frame")), x, y, long, thick, z, rot, color, alpha or 1, "Frame")
	end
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

-- What does not change from frame to frame is only worked out once. Emptied now and then, because some texts are counters.
local function remember(make: (string) -> any): (string) -> any
	local known, count = {}, 0
	return function(key)
		local v = known[key]
		if v == nil then
			if count > 600 then
				table.clear(known)
				count = 0
			end
			v = make(key)
			known[key] = v
			count += 1
		end
		return v
	end
end
local upper = remember(string.upper)
local widthOf = remember(function(text)
	local w = 0
	for i = 1, #text do
		w += (Art.FontWidths[string.byte(text, i) - 31] or 2) + 1
	end
	return math.max(0, w - 1)
end)

function Draw.textWidth(text: string, size: number?): number
	return widthOf(text) * (size or 1)
end

local glyph = { frame = 1, tint = WHITE, alpha = 1, scale = 1 } -- one table for every letter

-- x is the left edge, or the center / right edge with align "c" / "r". y is the top of the letters.
function Draw:text(text: string, x: number, y: number, z: number, color: Color3?, o: any?)
	text = upper(text)
	local opt = o or NONE
	local size = opt.size or 1
	local at = x
	if opt.align == "c" then
		at -= math.floor(Draw.textWidth(text, size) / 2)
	elseif opt.align == "r" then
		at -= Draw.textWidth(text, size)
	end
	glyph.tint, glyph.alpha, glyph.scale = color or WHITE, opt.alpha or 1, size
	for i = 1, #text do
		local code = string.byte(text, i) - 31
		local width = Art.FontWidths[code]
		if width and code > 1 then
			glyph.frame = code
			self:sprite("font", at + 2.5 * size, y + 4 * size, z, glyph)
		end
		at += ((width or 2) + 1) * size
	end
end

local wrapped: { [number]: { [string]: { string } } } = {}
local wrappedCount = 0
function Draw.wrap(text: string, width: number, size: number?): { string }
	local most = width / (size or 1)
	if wrappedCount > 400 then
		table.clear(wrapped)
		wrappedCount = 0
	end
	local known = wrapped[most]
	if not known then
		known = {}
		wrapped[most] = known
	elseif known[text] then
		return known[text]
	end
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
	known[text] = lines
	wrappedCount += 1
	return lines
end

function Draw:paragraph(text: string, x: number, y: number, width: number, z: number, color: Color3?, o: any?)
	for i, line in Draw.wrap(text, width, o and o.size) do
		self:text(line, x, y + (i - 1) * 10 * (o and o.size or 1), z, color, o)
	end
end

return Draw
