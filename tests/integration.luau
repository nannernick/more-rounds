-- Runs the real server and client scripts together against Roblox's class database (through Lune), with a
-- simple auto-player. Catches wrong property names, bad types, remote mix-ups and runtime errors.
--   lune run tests/integration.luau            everything
--   lune run tests/integration.luau Fire 3     only one run: that character, that chapter
--   GEAR=Ball,Skates,Watch lune run ...        hands you these items (level 3) and secondaries (one after the other) in every fight
--   lune run tests/integration.luau Fire train only the training floor, once with each kind of controls
-- Screenshots go to /tmp/shots, or to the folder in the SHOTS environment variable.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local process = require("@lune/process")
local SHOTS = process.env.SHOTS or "/tmp/shots"
local Instance, Enum = roblox.Instance :: any, roblox.Enum :: any
local Vector3, CFrame, Vector2 = roblox.Vector3 :: any, roblox.CFrame :: any, roblox.Vector2 :: any

-- Lune's CFrame.lookAt returns a wrong rotation and lookAlong is missing, so both are replaced here.
local function lookAt(at: any, to: any): any
	local back = (at - to).Unit
	local up = if math.abs(back.Y) > 0.999 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
	local right = up:Cross(back).Unit
	local top = back:Cross(right)
	return CFrame.new(at.X, at.Y, at.Z, right.X, top.X, back.X, right.Y, top.Y, back.Y, right.Z, top.Z, back.Z)
end
local CFrameEnv = setmetatable({
	lookAt = lookAt,
	lookAlong = function(at, dir)
		return lookAt(at, at + dir)
	end,
}, { __index = CFrame })

local clock = 100
local sheets = 0
local editable, mostEditable = 0, 0 -- bytes of EditableImages
local writes = 0 -- label properties set by Draw
if not fs.isDir(SHOTS) then
	fs.writeDir(SHOTS)
end
local DEBUG = false
local VIEW = Vector2.new(1440, 810)
local function signal()
	local s: any = { list = {} }
	function s:Connect(fn)
		table.insert(self.list, fn)
		return { Disconnect = function() end }
	end
	function s:Fire(...)
		for _, fn in table.clone(self.list) do
			fn(...)
		end
	end
	return s
end

-- Per-instance storage for things Lune doesn't model (signals, live properties).
local nextBag = 0
local extra: { [any]: { [string]: any } } = {}
local function bag(o: any)
	local k = o:GetAttribute("TestId")
	if not k then
		nextBag += 1
		k = tostring(nextBag)
		o:SetAttribute("TestId", k)
	end
	extra[k] = extra[k] or {}
	return extra[k]
end
local function sig(class: string, name: string)
	roblox.implementProperty(class, name, function(o)
		local b = bag(o)
		b[name] = b[name] or signal()
		return b[name]
	end)
end
local function prop(class: string, name: string, default: any)
	roblox.implementProperty(class, name, function(o)
		local v = bag(o)[name]
		return if v == nil then (if type(default) == "function" then default(o) else default) else v
	end, function(o, v)
		bag(o)[name] = v
	end)
end
for _, n in { "MouseEnter", "MouseLeave", "SelectionGained", "SelectionLost", "InputBegan" } do
	sig("GuiObject", n)
end
sig("GuiButton", "Activated")
sig("Instance", "DescendantAdded")
sig("Player", "CharacterAdded")
sig("Players", "PlayerAdded")
sig("Players", "PlayerRemoving")
for _, n in { "Heartbeat", "PreSimulation" } do
	sig("RunService", n)
end
for _, n in { "InputBegan", "InputEnded", "InputChanged", "LastInputTypeChanged", "WindowFocusReleased", "GamepadDisconnected" } do
	sig("UserInputService", n)
end
sig("GuiService", "MenuOpened")
sig("MarketplaceService", "PromptGamePassPurchaseFinished")
sig("RemoteEvent", "OnServerEvent")
sig("RemoteEvent", "OnClientEvent")
sig("UnreliableRemoteEvent", "OnClientEvent")
prop("GuiBase2d", "AbsolutePosition", Vector2.new(0, 0))
prop("Camera", "ViewportSize", Vector2.new(1280, 720))
prop("Workspace", "CurrentCamera", nil)
prop("Players", "LocalPlayer", nil)
prop("Player", "Character", nil)
prop("Player", "DisplayName", "Tester")
prop("Humanoid", "MoveDirection", Vector3.new(0, 0, 0))
prop("BasePart", "AssemblyLinearVelocity", Vector3.new(0, 0, 0))
prop("UserInputService", "MouseIconEnabled", true)
prop("UserInputService", "TouchEnabled", false)
prop("UserInputService", "MouseEnabled", true)
prop("GuiService", "SelectedObject", nil)
prop("Sound", "Playing", false)
roblox.implementProperty("BasePart", "Position", function(o)
	return o.CFrame.Position
end, function(o, v)
	o.CFrame = CFrame.new(v)
end)
roblox.implementProperty("BasePart", "Orientation", function()
	return Vector3.new()
end, function(o, v)
	o.CFrame = CFrame.new(o.CFrame.Position) * CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end)
local method: any = roblox.implementMethod
method("Instance", "WaitForChild", function(o, name)
	return o:FindFirstChild(name) or error(`WaitForChild({name}) would hang on {o:GetFullName()}`)
end)
method("Instance", "GetPropertyChangedSignal", function()
	return signal()
end)
method("PVInstance", "PivotTo", function(o, cf)
	o:FindFirstChild("HumanoidRootPart").CFrame = cf
end)
local me: any -- always hand out this exact value: Lune userdata only match as table keys when identical
method("Players", "GetPlayers", function()
	return { me }
end)
local guids = 0
method("HttpService", "GenerateGUID", function()
	guids += 1
	return "guid" .. guids
end)
method("Player", "GetNetworkPing", function()
	return 0.06
end)
method("PhysicsService", "RegisterCollisionGroup", function() end)
method("PhysicsService", "CollisionGroupSetCollidable", function() end)
method("StarterGui", "SetCore", function() end)
method("StarterGui", "SetCoreGuiEnabled", function() end)
method("Humanoid", "SetStateEnabled", function() end)
local moved: any = nil -- what Ice Skates asked the character to do
method("Humanoid", "Move", function(_, v)
	assert(v.Magnitude <= 1.001, "faster than walking")
	moved = v
end)
local saved: { [string]: any } = {}
method("DataStoreService", "GetDataStore", function()
	return {
		GetAsync = function(_, key) return saved[key] end,
		UpdateAsync = function(_, key, fn) saved[key] = fn(saved[key]) or saved[key] end,
	}
end)
method("DataModel", "BindToClose", function() end)
local played: { [string]: number } = {}
method("Sound", "Play", function(s)
	s:SetAttribute("Playing", s.Looped)
	if s.Looped then
		s.TimePosition = s.PlaybackRegion.Min
	end
	local key = if s.Looped then s.Name .. "@" .. math.floor(s.PlaybackRegion.Min) else s.SoundId:match("%d+$") .. string.format("@%.3f", s.PlaybackRegion.Min)
	played[key] = (played[key] or 0) + 1
end)
method("Sound", "Stop", function(s)
	s:SetAttribute("Playing", false)
end)
method("Debris", "AddItem", function(_, o)
	o:Destroy()
end)
method("TweenService", "Create", function()
	return { Play = function() end }
end)
method("Workspace", "BulkMoveTo", function(_, parts, frames)
	assert(#parts == #frames)
	for i, p in parts do
		p.CFrame = frames[i]
	end
end)
local mouse = Vector2.new(640, 300)
method("UserInputService", "GetMouseLocation", function()
	return mouse
end)
method("UserInputService", "GetLastInputType", function()
	return Enum.UserInputType.MouseMovement
end)
method("UserInputService", "GetFocusedTextBox", function() end)
method("UserInputService", "GetStringForKeyCode", function()
	return "ButtonCross" -- a PlayStation pad
end)
method("GuiService", "GetGuiInset", function()
	return Vector2.new(0, 58), Vector2.new(0, 0)
end)
method("AssetService", "CreateEditableImage", function(_, o)
	assert(o.Size.X <= 1024 and o.Size.Y <= 1024, "image too large")
	-- The budget of a published game: about six big images.
	editable += o.Size.X * o.Size.Y * 4
	mostEditable = math.max(mostEditable, editable)
	assert(editable <= 25e6, "too many editable images at once")
	return { Destroy = function()
		editable -= o.Size.X * o.Size.Y * 4
	end, WritePixelsBuffer = function(self, _, size, pixels)
		assert(buffer.len(pixels) == size.X * size.Y * 4)
		sheets = sheets + 1
	end }
end)
method("AssetService", "CreateDataModelContentAsync", function(_, image)
	return "Success", { static = image }
end)
method("Camera", "ViewportPointToRay", function(o, x, y)
	local cf, h = o.CFrame, math.tan(math.rad(o.FieldOfView / 2))
	local c = table.pack(cf:GetComponents())
	local right, up, back = Vector3.new(c[4], c[7], c[10]), Vector3.new(c[5], c[8], c[11]), Vector3.new(c[6], c[9], c[12])
	local d = right * ((x / 1280 * 2 - 1) * h * 1280 / 720) - up * ((y / 720 * 2 - 1) * h) - back
	return { Origin = cf.Position, Direction = d.Unit }
end)
local renderStep: any
method("RunService", "BindToRenderStep", function(_, _, _, fn)
	renderStep = fn
end)

local game = Instance.new("DataModel")
local workspace = game:GetService("Workspace")
workspace.CurrentCamera = Instance.new("Camera")
Instance.new("Terrain").Parent = workspace
local players = game:GetService("Players")
me = Instance.new("Player")
me.Name = "Tester"
me.DisplayName = "Tester"
me.Parent = players
players.LocalPlayer = me
Instance.new("PlayerGui").Parent = me

-- Remotes deliver a few frames late, in order.
local queue: { any } = {}
local net, snap: any, any
local sent: { [string]: number } = {}
-- Remotes send copies, never live tables.
local function copy(v: any): any
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = copy(x)
	end
	return out
end
method("RemoteEvent", "FireClient", function(_, _plr, name, live)
	local data = copy(live)
	sent[name] = (sent[name] or 0) + 1
	table.insert(queue, { at = clock + 0.03, fn = function()
		net.OnClientEvent:Fire(name, data)
	end })
end)
method("RemoteEvent", "FireServer", function(_, ...)
	local args = table.pack(...)
	table.insert(queue, { at = clock + 0.03, fn = function()
		net.OnServerEvent:Fire(me, table.unpack(args, 1, args.n))
	end })
end)
method("UnreliableRemoteEvent", "FireClient", function(_, _plr, b)
	assert(buffer.len(b) <= 900, "snapshot too large for an unreliable remote")
	table.insert(queue, { at = clock + 0.03, fn = function()
		snap.OnClientEvent:Fire(b)
	end })
end)

local character = Instance.new("Model")
character.Name = "Tester"
for _, n in { "HumanoidRootPart", "RightHand", "LeftHand", "RightUpperArm", "LeftUpperArm" } do
	local p = Instance.new("Part")
	p.Name = n
	p.Parent = character
end
Instance.new("Humanoid").Parent = character
character.Parent = workspace
me.Character = character

for _, seed in {
	{ workspace.CurrentCamera, "ViewportSize", VIEW },
	{ character:FindFirstChild("Humanoid"), "MoveDirection", Vector3.new(0, 0, 0) },
	{ character:FindFirstChild("HumanoidRootPart"), "AssemblyLinearVelocity", Vector3.new(0, 0, 0) },
	{ game:GetService("GuiService"), "MenuIsOpen", false },
	{ game:GetService("UserInputService"), "TouchEnabled", false },
	{ game:GetService("UserInputService"), "MouseEnabled", true },
} :: { any } do
	seed[1][seed[2]] = seed[3]
end

---------------------------------------------------------------- threads

-- task.wait really waits: threads continue at the start of a later frame.
local parked: { any } = {}
local current: thread? = nil
local function resume(thread: thread, ...)
	local before = current
	current = thread
	local ok, err = coroutine.resume(thread, ...)
	current = before
	if not ok then
		error(`{err}\n{debug.traceback(thread)}`)
	end
end
local function wait(t: number?): number
	table.insert(parked, { at = clock + (t or 0), thread = current })
	local from = clock
	coroutine.yield()
	return clock - from
end
local function spawn(f, ...)
	resume(coroutine.create(f), ...)
end
-- Lune's own pcall loses threads that wait inside it.
local function guard(f, ...)
	local inner = coroutine.create(f)
	local result = table.pack(coroutine.resume(inner, ...))
	while result[1] and coroutine.status(inner) == "suspended" do
		result = table.pack(coroutine.resume(inner, coroutine.yield()))
	end
	return table.unpack(result, 1, result.n)
end
local function stepThreads()
	local due = {}
	for i = #parked, 1, -1 do
		if parked[i].at <= clock then
			table.insert(due, 1, table.remove(parked, i))
		end
	end
	for _, p in due do
		resume(p.thread)
	end
end

---------------------------------------------------------------- module loader

-- Read up front: Lune's file functions pause the thread they are called from.
local files: { [string]: string } = {}
for _, dir in { "src/client", "src/server", "src/shared" } do
	for _, name in fs.readDir(dir) do
		files[`{dir}/{name}`] = fs.readFile(`{dir}/{name}`)
	end
end
local cache: { [string]: any } = {}
local load: (string) -> any
local function folderProxy(dir: string)
	return setmetatable({
		WaitForChild = function(_, name)
			return { path = `{dir}/{name}` }
		end,
	}, { __index = function(_, name)
		return { path = `{dir}/{name}` }
	end })
end
local shared = folderProxy("src/shared")
local gameProxy = setmetatable({
	GetService = function(_, name)
		local s = game:GetService(name)
		if name ~= "ReplicatedStorage" then
			return s
		end
		return s
	end,
	BindToClose = function() end,
}, {})
load = function(path: string)
	if cache[path] ~= nil then
		return cache[path]
	end
	local dir = path:match("^(.*)/")
	local file = if files[path .. ".luau"] then path .. ".luau" elseif files[path .. ".server.luau"] then path .. ".server.luau" else path .. ".client.luau"
	local env = {
		game = gameProxy, workspace = workspace, script = { Parent = folderProxy(dir :: string) },
		os = { clock = function() return clock end, time = os.time },
		task = { wait = wait, spawn = spawn, delay = function(t, f)
			spawn(function()
				wait(t)
				f()
			end)
		end },
		pcall = guard,
		WROTE = function() writes += 1 end,
		require = function(target: any)
			return load(if type(target) == "string" then `{dir}/{target:sub(3)}` else target.path)
		end,
	} :: any
	env.CFrame = CFrameEnv
	env.ME = me -- the property would hand out a copy, which no table knows
	env.Content = { fromObject = function(o) return o end, fromUri = function(o) return o end }
	env.TweenInfo = { new = function() return {} end }
	for k, v in roblox :: any do
		if env[k] == nil and k:match("^%u") then
			env[k] = v
		end
	end
	local source = files[file]
	if file:find("shared/Run.luau") then
		source = if process.env.HUNT then source else source:gsub("Stages = 5", "Stages = 3") -- shorter chapters keep this test quick
	end
	if file:find("AudioIds") then
		source = source:gsub("= 0,", "= 1,") -- pretend everything is uploaded
	end
	source = source:gsub("Players%.LocalPlayer([^%w:])", "ME%1")
	-- The Shared folder is loaded from disk instead of ReplicatedStorage.
	source = source:gsub('game:GetService%("ReplicatedStorage"%):WaitForChild%("Shared"%)', "SHARED"):gsub('ReplicatedStorage:WaitForChild%("Shared"%)', "SHARED")
	source = source:gsub("plr%.UserId", "1234"):gsub("%.IsPlaying", ':GetAttribute("Playing")'):gsub("t%.%a+%.IsLoaded", "true"):gsub("label%.IsLoaded", "true"):gsub("gui%.AbsoluteSize", "full"):gsub("gui%.AbsolutePosition", "Vector2.new(0, -58)") -- Lune cannot read these
	-- Lune stores a part's CFrame but not its derived Position.
	for _, name in { "root", "r", "t%.head" } do
		source = source:gsub(`([^%w%.]){name}%.Position`, `%1{name:gsub("%%", "")}.CFrame.Position`)
	end
	-- Lune has no Content type: note which sheet a label uses instead.
	if file:find("Draw") then
		source = source:gsub("\n(\t+)label([%.%[])", "\n%1WROTE() label%2")
		source = source:gsub("label%.ImageContent = content", 'local _, _, exact = Sheet.get(sheet, if white then "white" else skin or "color") label:SetAttribute("White", white == true and exact) label:SetAttribute("Sheet", sheet) label:SetAttribute("Skin", if exact then skin else nil)')
	end
	source = source:gsub("Players%.LocalPlayer", "Players:GetPlayers()[1]") -- a property hands out a copy, which is another table key
	source = source:gsub("label%.ImageContent = content", ""):gsub("Enum%.CreateContentResult%.Success", '"Success"')
	env.SHARED = shared
	local result = luau.load(source, { debugName = file, environment = env })()
	cache[path] = if result == nil then true else result
	return cache[path]
end

load("src/server/Main")
local storage = game:GetService("ReplicatedStorage")
net, snap = storage:FindFirstChild("Net"), storage:FindFirstChild("Snap")
load("src/client/Main")

---------------------------------------------------------------- auto-player

local Game, World, Input, Draw, Menu, Gun, View = load("src/client/Game"), load("src/client/World"), load("src/client/Input"), load("src/client/Draw"), load("src/client/Menu"), load("src/client/Gun"), load("src/client/View")
local uis, run = game:GetService("UserInputService"), game:GetService("RunService")
local root = character:FindFirstChild("HumanoidRootPart")
local gui = me:FindFirstChildOfClass("PlayerGui")
local DT = 1 / 60

-- Writes every visible label to a file; tests/shots.py turns it into a PNG.
local function shot(name: string)
	local out = {}
	for order, layer in { gui:FindFirstChild("World"), gui:FindFirstChild("Hud") } do
		for i, o in layer:GetChildren() do
			if o.Visible and o.ClassName ~= "TextLabel" then
				local image = o.ClassName == "ImageLabel"
				local c = if image then o.ImageColor3 else o.BackgroundColor3
				local clear = if image then o.ImageTransparency else o.BackgroundTransparency
				table.insert(out, table.concat({
					order, o.ZIndex, i, if image then ((if o:GetAttribute("White") then "white" else "color") .. o:GetAttribute("Sheet") .. (if o:GetAttribute("Skin") then "@" .. o:GetAttribute("Skin") else "")) else "rect",
					o.Position.X.Offset, o.Position.Y.Offset, o.Size.X.Offset, o.Size.Y.Offset, o.Rotation, c.R, c.G, c.B, 1 - clear,
					if image then o.ImageRectOffset.X else 0, if image then o.ImageRectOffset.Y else 0, if image then o.ImageRectSize.X else 0, if image then o.ImageRectSize.Y else 0,
				}, " "))
			end
		end
	end
	fs.writeFile(`{SHOTS}/{name}.txt`, table.concat(out, "\n"))
end

local Sim = load("src/server/Sim")
local Server = nil :: any
local realStep = Sim.step
Sim.step = function(self, dt)
	Server = self
	realStep(self, dt)
end
-- Keep the tester alive so the whole run gets exercised, except in the last run.
local realHurt, mortal, damageTaken = Sim.hurt, false, 0
Sim.hurt = function(self, p, amount, x, z)
	damageTaken += amount
	realHurt(self, p, if mortal then amount else math.min(amount, math.max(0, p.hp - 5)), x, z)
end

local function point(x: number, y: number)
	mouse = Vector2.new(x * Draw.scale, y * Draw.scale)
end
local function press(key: string)
	uis.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = (Enum.KeyCode :: any)[key] }, false)
end
local function clickMouse(on: boolean)
	local input = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown }
	if on then
		uis.InputBegan:Fire(input, false)
	else
		uis.InputEnded:Fire(input)
	end
end

local STEP = { N = { 0, -1 }, S = { 0, 1 }, E = { 1, 0 }, W = { -1, 0 } }
local function route(): string?
	for _, allowBoss in { false, true } do
		local queue, from = { Server.room }, { [Server.room] = "" } :: any
		while #queue > 0 do
			local room = table.remove(queue, 1)
			if not room.seen and (allowBoss or room.kind ~= "boss") then
				return from[room]
			end
			if room.seen then
				for _, dir in { "N", "S", "E", "W" } do
					local n = Server:neighbor(room, dir)
					if n and not from[n] then
						from[n] = if from[room] == "" then dir else from[room]
						table.insert(queue, n)
					end
				end
			end
		end
	end
	return nil
end

local frames, lastClick, runs, seen, taken, firing = 0, 0, 0, {} :: { [string]: number }, {} :: { [string]: boolean }, false
local function once(name: string, when: boolean)
	if when and not taken[name] then
		taken[name] = true
		shot(name)
	end
end
local gearItems, gearSeconds, gearNext, heading = {}, {}, 1, Vector3.new(0, 0, 0)
for id in (process.env.GEAR or ""):gmatch("%w+") do
	if Game.Secondaries[id] then
		table.insert(gearSeconds, id)
	else
		assert(Game.Items[id], id)
		table.insert(gearItems, { id = id, level = 3 })
	end
end
load("src/client/Skates").steer = function()
	return heading
end
local labels = 0
local cost = { frames = 0, labels = 0, writes = 0, most = 0, mostWrites = 0, seconds = 0 } -- of drawing, during fights
-- Runs 1-4 exercise the menus, then one run per later chapter. The last one is allowed to die.
local CORES = { "Fire", "Storm", "Frost", "Steel", "Blood", "Blood", "Fire", "Frost", "Storm", "Blood", "Steel", "Fire" }
local CHAPTER = { 1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 8 }
CORES[6] = "Samurai"
local ONE = process.args[1] ~= nil
if ONE then
	CORES, CHAPTER = { process.args[1] }, { tonumber(process.args[2]) or 1 }
end
local RUNS = #CORES
-- The training floor comes first: once per kind of controls, or skipped when only one run was asked for.
local LEARN = if process.args[2] == "train" then { "keyboard", "gamepad", "touch" } elseif ONE then {} else { "keyboard", "gamepad", "touch" }
if process.args[2] == "train" then
	RUNS = 0
end
-- HUNT=1 lune run tests/integration.luau Fire <1|2|3>: nobody has been found yet, and the player goes after whoever is in that chapter.
local HUNT = process.env.HUNT ~= nil
local toured, tourAt, joins = 0, 0, 0
local learned, learnAt, spots = 0, 0, {} :: any
local PAD = { dash = "ButtonA", ability = "ButtonL1", secondary = "ButtonR1", reload = "ButtonB", interact = "ButtonX" }
local KEY = { dash = "Space", ability = "Q", secondary = "E", reload = "R", interact = "F" }
local function touchAt(x: number, y: number): any
	return Vector3.new(x * Draw.scale + Draw.origin.X, y * Draw.scale + Draw.origin.Y, 0)
end
local function tap(x: number, y: number)
	local finger = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown, Position = touchAt(x, y) }
	uis.InputBegan:Fire(finger, false)
	uis.InputEnded:Fire(finger)
end
local function pad(key: string)
	uis.InputBegan:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = (Enum.KeyCode :: any)[key], Position = Vector3.new() }, false)
end
local function act(name: string)
	if Input.mode == "keyboard" then
		press((KEY :: any)[name])
	elseif Input.mode == "gamepad" then
		pad((PAD :: any)[name])
	else
		for _, b in table.clone(Input.touchButtons) do
			if b.name == name then
				tap(b.x, b.y)
				return
			end
		end
	end
end
local thumb: any = nil
-- Points the gun at a place and holds the trigger, or lets go of it.
local function shootAt(x: number?, z: number?)
	if not x or not z then
		if Input.mode == "keyboard" then
			clickMouse(false)
		elseif Input.mode == "gamepad" then
			uis.InputEnded:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.Thumbstick2, Position = Vector3.new() })
		elseif thumb then
			uis.InputEnded:Fire(thumb)
			thumb = nil
		end
		return
	end
	local at = root.CFrame.Position
	local dir = Vector2.new(x - at.X, z - at.Z).Unit
	if Input.mode == "keyboard" then
		point(View.screen(x, z))
		clickMouse(true)
	elseif Input.mode == "gamepad" then
		uis.InputChanged:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.Thumbstick2, Position = Vector3.new(dir.X, -dir.Y, 0) })
	else
		if not thumb then
			thumb = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown, Position = touchAt(Draw.width - 150, 130) }
			uis.InputBegan:Fire(thumb, false)
		end
		thumb.Position = touchAt(Draw.width - 150 + dir.X * 30, 130 + dir.Y * 30)
		uis.InputChanged:Fire(thumb)
	end
end

-- Does what the lesson on screen says, through the real controls. Returns where to walk.
local function learn(screen: string, s: any, info: any): (number, number)
	local now, mode = clock, LEARN[learned + 1]
	local cx = Draw.width / 2
	local calm = now - learnAt > 0.7
	if screen == "arcade" then
		if not Menu.coinBusy() and Menu.selected() ~= CORES[1] then
			if frames % 20 == 0 then
				press("D")
				learnAt = now
			end
		elseif not Menu.coinBusy() and calm then
			learnAt = now
			if learned == 0 then
				point(cx, Draw.height - 64) -- the coin, like anybody would
			else
				once("menu_training", true)
				point(Draw.width - 43, 64)
			end
			clickMouse(true)
			clickMouse(false)
		end
	elseif screen == "first" then
		once("first", now - learnAt > 0.6)
		if calm then
			learnAt = now
			point(cx - 100, 150)
			clickMouse(true)
			clickMouse(false)
		end
	elseif screen == "trained" then
		if not spots.home then
			spots.home, learnAt = true, now
		elseif calm then
			once("trained_" .. mode, now - learnAt > 1.5)
			if now - learnAt > 1.6 then
				local mine = Server.players[me].progress
				assert(mine.trained == 1 and mine.ticketsEarned == 5, "training pays 5 tickets, once")
				assert(mine.xp.Fire == 0 and next(mine.parts) == nil and Game.phase.phase == "lobby" and not Server.training, "training left something behind")
				uis.LastInputTypeChanged:Fire(Enum.UserInputType.MouseMovement)
				point(cx - 150, 228)
				clickMouse(true)
				clickMouse(false)
				learned += 1
				learnAt = now
				spots = {}
			end
		end
	elseif not info.training or not s then
		return 0, 0
	else
		if Input.mode ~= mode then
			uis.LastInputTypeChanged:Fire(({ keyboard = Enum.UserInputType.MouseMovement, gamepad = Enum.UserInputType.Gamepad1, touch = Enum.UserInputType.Touch } :: any)[mode])
			return 0, 0
		end
		local t = Server.training
		local step = t and t.step and t.step.id
		assert(step == nil or now - (spots.at or now) < 40, `stuck in training at {step} on {mode}`)
		if screen == "choice" then
			shootAt()
			if now - Menu.introStart() > 3 and calm then
				learnAt = now
				once("learn_card_" .. mode, true)
				if mode == "gamepad" then
					pad("ButtonA")
				elseif mode == "touch" then
					tap(cx, 140)
				else
					point(cx, 140)
					clickMouse(true)
					clickMouse(false)
				end
			end
			return 0, 0
		elseif screen == "shop" then
			if calm then
				learnAt = now
				local bought = next(s.shop) ~= nil
				if mode == "gamepad" then
					pad(if bought then "ButtonB" else "ButtonA")
				else
					local x, y = if bought then cx else cx - 156, if bought then 222 else 130
					if mode == "touch" then
						tap(x, y)
					else
						point(x, y)
						clickMouse(true)
						clickMouse(false)
					end
				end
			end
			return 0, 0
		elseif screen ~= "" or not step then
			return 0, 0
		end
		if spots.step ~= t.at then
			spots = { step = t.at, at = now }
			shootAt()
		end
		once(`learn_{step}_{mode}`, now - spots.at > 0.5)
		once("learn_done", t.doneAt ~= nil and Server.time - t.doneAt > 0.3)
		if t.doneAt then
			shootAt()
			return 0, 0
		end
		local pos = root.CFrame.Position
		local again_ = frames % 30 == 0
		local function go(x: number, z: number, near: number): (number, number)
			local dx, dz = x - pos.X, z - pos.Z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < near then
				return 0, 0
			end
			return dx / d, dz / d
		end
		if step == "move" then
			return go(t.mark[1], t.mark[2], 1)
		elseif step == "dash" then
			local side = if pos.X < -8 then -1 else 1
			if math.abs(pos.X + 8) > 7 then
				return go(-8, 0, 1)
			end
			character:FindFirstChild("Humanoid").MoveDirection = Vector3.new(-side, 0, 0)
			if again_ then
				act("dash")
			end
		elseif step == "shoot" or step == "fight" or step == "heat" or step == "rage" then
			local best, bestD = nil, 1e9
			for _, e in World.enemies do
				local d = math.sqrt((e.x - pos.X) ^ 2 + (e.z - pos.Z) ^ 2)
				if d < bestD then
					best, bestD = e, d
				end
			end
			spots.cool = spots.cool or step == "heat" and Gun.heat > 75
			if best and not spots.cool then
				shootAt(best.x, best.z)
				return go(best.x, best.z, if s.stats.melee then 6 else 13)
			end
			shootAt()
		elseif step == "reload" then
			local at = Gun.progress()
			if not at and again_ or at and at > 0.55 and at < 0.62 and not Gun.tried then
				act("reload")
			end
		elseif step == "barrel" then
			local _, b = next(Game.barrels)
			if b then
				shootAt(b.x, b.z)
				return go(b.x, b.z, if s.stats.melee then 5 else 17)
			end
		elseif step == "ability" then
			if math.abs(pos.X) + math.abs(pos.Z) > 2 then
				return go(0, 0, 1)
			elseif again_ then
				act("ability")
			end
		elseif step == "take" or step == "chest" or step == "shop" then
			if again_ and now - spots.at > 1.5 and calm then
				act("interact")
			end
			return go(t.mark[1], t.mark[2] + 3, 2)
		elseif step == "throw" then
			if again_ then
				if mode == "keyboard" then
					point(View.screen(4, -17))
				else
					Game.aim = math.atan2(-17 - pos.Z, 4 - pos.X)
				end
				act("secondary")
			end
		elseif step == "scrap" then
			return go(-24, 0, 1)
		else
			return go(60, 0, 1)
		end
	end
	return 0, 0
end
local nearFor = 0
local function quietFor(t: number): boolean
	return clock - Game.phaseAt > t
end
local GIVE = process.args[3] -- a secondary to carry all the time
local SPOT = { Fire = { -178, 88 }, Storm = { 178, 88 }, Frost = { -178, 192 }, Steel = { 178, 192 }, Blood = { 0, 192 } }
local arcadeAt = clock
local lastScreen = ""
local dark, stepped, rack = false, false, 0
local resting, tauntAt, tauntedOn = -9, -9, {} :: { [string]: boolean }
local gots, gotAt, partCount, partAt = 0, -9, 0, -99
local pauseFrames, frozenAt, bench = 0, 0, 0
local offerSeen = 0
local offers, offerId, wasWorn, answered = 0, 0, nil :: string?, nil :: any
local cheated, cheatedToo, leaving = false, false, false
local warping, warped, warpFrames, step2 = nil :: any, false, 0, 0
while (runs < RUNS or learned < #LEARN) and frames < 60 * 60 * 200 do
	frames += 1
	if process.env.WATCH and frames % 1800 == 0 then
		print(frames // 60, runs, Menu.current(), Game.phase.phase, Game.phase.kind, Game.phase.floor, Game.state and Game.state.core, World and next(World.enemies))
	end
	clock += DT
	while queue[1] and queue[1].at <= clock do
		table.remove(queue, 1).fn()
	end
	stepThreads()
	local pos = root.CFrame.Position
	local gx, gz = 0, 0
	local screen, s, info = Menu.current(), Game.state, Game.phase
	seen[screen .. "/" .. info.phase .. "/" .. info.kind] = (seen[screen .. "/" .. info.phase .. "/" .. info.kind] or 0) + 1
	local core = CORES[runs + 1] or CORES[1]
	if answered and clock - answered.at > 0.4 then
		if s and s.core then
			local has = Server.players[me].progress.loadout[s.core][answered.slot]
			if has ~= answered.want then
				local mine = Server.players[me]
				print("OFFER", Server.phase, "asked", answered.id, "now", s.choice and s.choice.id, "server has", #mine.choices, mine.choices[1] and mine.choices[1].id, mine.choices[1] and mine.choices[1].options[1], "picks", sent.pick, answered.picks, "mouse", answered.x, Menu.dbg, answered.dbg, Game.menuOpen, Input.mode, frames % 2400)
			end
			assert(has == answered.want, `{answered.slot} wants {answered.want} has {has}, screen {screen}, phase {info.phase}: the answer to an offer did not count`)
		end
		answered = nil
	end
	if leaving and runs == 0 and info.phase == "lobby" then
		runs = sent.results
	end
	-- The first run opens a slot early and finds two parts, one of them on the results screen.
	if learned == #LEARN and runs == 0 and s and s.core == "Fire" and not cheated and info.phase == "clear" and info.kind == "combat" then
		cheated = true
		Server:addXp(Server.players[me], 700)
		Server:givePart(me, "Brake", 2)
	elseif cheated and not cheatedToo and info.phase == "results" then
		cheatedToo = true
		Server:givePart(me, "Long", 3)
	end
	if not warped and not warping and runs == 1 and screen == "" and info.phase == "clear" and info.kind == "combat" and clock - Game.phaseAt > 1 then
		for _, r in info.map do
			if r.seen and (r.x ~= info.x or r.y ~= info.y) then
				warping = r
			end
		end
	end
	if warping and info.x == warping.x and info.y == warping.y then
		warping, warped = nil, true
		if screen == "pause" then
			Menu.open("")
			screen = Menu.current()
		end
	end
	if (sent.part or 0) ~= partCount then
		partCount, partAt = sent.part, clock
	end
	local intro = load("src/client/Clock").now() - load("src/client/Hud").bossAt
	once("intro_" .. (info.boss or ""), info.boss ~= nil and intro > 0.8 and intro < 1)
	local act = World.actor(me)
	once("land_" .. core, act.dropAt ~= nil and load("src/client/Clock").now() - act.dropAt > 0.26 and load("src/client/Clock").now() - act.dropAt < 0.32)
	once("won_" .. core, act.winAt ~= nil and load("src/client/Clock").now() - act.winAt > 0.15 and load("src/client/Clock").now() - act.winAt < 0.25)
	-- Stand still in a cleared room now and then: fidget, then taunt.
	if screen == "" and info.phase == "clear" and info.kind == "start" and info.floor == 1 then
		local a = World.actor(me)
		if clock - Game.phaseAt < 9 and runs < 4 then
			resting = clock
		end
		once("quirk_" .. core, a.busyAt ~= nil and load("src/client/Clock").now() - a.busyAt > 4.5 and load("src/client/Clock").now() - a.busyAt < 5.4)
		if a.busyAt and load("src/client/Clock").now() - a.busyAt > 5.8 and not tauntedOn[core] then
			tauntedOn[core] = true
			press("T")
			tauntAt = clock
		end
		once("taunt_" .. core, tauntAt > 0 and clock - tauntAt > 0.4 and clock - tauntAt < 1.2)
	end
	for i, at in { 1.2, 2, 2.85, 3.6 } do
		once(`drop{i}_{runs}`, clock - partAt > at and clock - partAt < at + 0.2)
	end
	if learned < #LEARN then
		gx, gz = learn(screen, s, info)
		if learned == #LEARN then
			arcadeAt = clock
		end
	elseif screen == "first" then -- whoever knows how it works skips it
		once("first", clock - lastClick > 0.6)
		if clock - lastClick > 0.8 then
			point(Draw.width / 2 + 100, 150)
			clickMouse(true)
			lastClick = clock
		end
	elseif screen == "milestone" and Game.opened[1].who then
		if screen ~= lastScreen then
			lastScreen, lastClick = screen, clock
		end
		local since = clock - lastClick
		once("joined_a_" .. Game.opened[1].core, since > 0.8)
		once("joined_b_" .. Game.opened[1].core, since > 1.3)
		once("joined_c_" .. Game.opened[1].core, since > 3)
		if since > 3.2 then
			assert(Server.players[me].progress.cores[Game.opened[1].core], "announced somebody who did not join")
			point(Draw.width / 2, 245)
			clickMouse(true)
			lastScreen = ""
			joins += 1
			runs = RUNS -- that is all we came for
		end
	elseif screen == "milestone" then
		if screen ~= lastScreen then
			lastScreen, lastClick = screen, clock
		end
		local since = clock - lastClick
		once("slot_shut", since > 0.8)
		once("slot_open", since > 1.2)
		once("slot_" .. info.phase, since > 2.4)
		if since > 2.6 then
			point(Draw.width / 2, 240)
			clickMouse(true)
			lastScreen = ""
		end
	elseif screen == "offer" then
		if offerId ~= s.choice.id or frames > offerSeen + 1 then -- new, or back from behind something
			offerId, lastClick, wasWorn = s.choice.id, clock, Game.loadout(s.core)[Game.Parts.get(s.choice.options[1]).slot]
			offers += 1
		end
		offerSeen = frames
		-- Take the first, refuse the second, and so on.
		local take, since = offers % 2 == 1, clock - lastClick
		local id = s.choice.options[1]
		if since > 0.8 and since < 0.9 then
			point(Draw.width / 2, 20)
		elseif since > 1 and since < 1.4 then
			once("offer_" .. info.phase .. (if wasWorn then "_swap" else ""), true)
			assert(Game.loadout(s.core)[Game.Parts.get(id).slot] == wasWorn, "a part went on by itself")
			point(Draw.width / 2 + (if take then 120 else -120), 236)
		elseif since > 1.4 and since < 1.4 + DT * 1.5 then
			once("offer_yes", take)
			once("offer_no", not take)
			clickMouse(true)
			answered = { slot = Game.Parts.get(id).slot, want = if take then id else wasWorn, at = clock, id = s.choice.id, picks = sent.pick, x = info.phase .. Server.phase, dbg = tostring(Menu.dbg) .. tostring(Game.menuOpen) }
		elseif since > 3 then
			error("the offer did not go away")
		end
	elseif screen ~= "" then
		if firing then
			firing = false
			clickMouse(false)
		end
		local since = clock - lastClick
		if screen == "arcade" and not HUNT and Game.progress and not Game.has("Steel") then
			for _, data in { Server.players[me].progress, Game.progress } do
				data.cores = { Steel = true, Blood = true, Samurai = true }
			end
		end
		if screen == "arcade" and HUNT and toured < 7 and not Menu.coinBusy() then
			-- Past everybody, trying the coins of those who are not here yet.
			local id = Menu.selected()
			local t = clock - tourAt
			point(Draw.width / 2, Draw.height - 64)
			if t > 1.2 and Game.progress then
				once("who_" .. id, true)
				if not Game.has(id) and t < 1.2 + DT * 1.5 then
					clickMouse(true)
				elseif t > 1.5 then
					once("who_no_" .. id, not Game.has(id))
					assert(not Menu.coinBusy(), "started a run with somebody who is not here yet")
					press("D")
					toured += 1
					tourAt = clock
				end
			end
		elseif screen == "arcade" then
			if not Menu.coinBusy() then
				if arcadeAt == 0 then
					arcadeAt = clock
				end
				once("menu_idle", clock - arcadeAt > 1.4)
				if clock - arcadeAt > 1.5 and (clock - arcadeAt < 2.4 or runs == 2 and bench == 0 or runs == 3 and rack == 0) then
					if runs == 1 and since > 0.4 and not dark then -- second run: chapter 1 again, on nightmare
						lastClick = clock
						if stepped then
							once("menu_nightmare", true)
							point(60, 54 + Draw.top)
							dark = true
						else
							point(17, 25 + Draw.top)
							stepped = true
						end
						clickMouse(true)
					elseif runs == 3 and rack == 0 and since > 0.3 then
						point(Draw.width / 2 - math.min(172, Draw.width / 2 - 62), Draw.height - 60) -- the character
						lastClick = clock
						clickMouse(true)
					elseif runs == 2 and bench == 0 and Game.progress and since > 0.3 then
						if Menu.selected() ~= "Frost" then
							press("D")
						else
							once("menu_gun", true)
							point(Draw.width / 2 + math.min(172, Draw.width / 2 - 62), Draw.height - 270 + 161) -- the gun itself
							clickMouse(true)
						end
						lastClick = clock
					end
				elseif clock - arcadeAt > 2.5 then
					point(Draw.width / 2, Draw.height - 64)
					if Menu.selected() ~= core then
						if since > 0.3 then
							lastClick = clock
							once("menu_switch", true)
							if runs % 2 == 0 then
								press("D")
							else
								point(Draw.width / 2 + 103, Draw.height - 64)
								clickMouse(true)
							end
						end
					else
						if CHAPTER[runs + 1] > 1 then
							local mine = Server.players[me].progress
							mine.best = math.max(mine.best, CHAPTER[runs + 1] - 1)
							Game.progress.best = mine.best
							Menu.chapterUnlocked(CHAPTER[runs + 1])
						end
						once("menu_" .. core .. CHAPTER[runs + 1], since > 0.9)
						if since > 1 then
							clickMouse(true)
							lastClick = clock
							arcadeAt = 0
						end
					end
				end
			else
				local t = clock - lastClick
				once("coin_a_" .. core, t > 0.3)
				once("coin_b_" .. core, t > 0.68)
				once("coin_c_" .. core, t > 1.25)
				once("coin_d_" .. core, t > 1.7)
			end
		elseif screen == "skins" then
			-- Open every crate, buy a skin with tickets, wear it.
			if since > 0.5 then
				lastClick = clock
				rack += 1
				local cx, mine = Draw.width / 2, Server.players[me].progress
				if rack == 1 then
					once("skins", true)
					mine.ticketsEarned += 3000
					mine.cratesEarned += 6
					Server.emit("progress", mine, me)
				elseif rack == 2 then
					Menu.openSkins("Storm")
				elseif rack == 3 then
					point(cx + 100, 75 + 3 * 30 + 10) -- RED ALERT
					clickMouse(true)
				elseif rack == 4 then
					point(cx + 100, 75 + 3 * 30 + 12)
					clickMouse(true)
				elseif rack == 5 then
					once("skins_worn", true)
					assert(mine.skins.RedAlert and mine.wearing.Storm == "RedAlert", "buying and wearing a skin through the menu failed")
				elseif rack < 70 and mine.cratesOpened < mine.cratesEarned or rack % 6 ~= 0 then
					if rack % 6 == 0 then
						point(cx - 228 + 140, 214)
						clickMouse(true)
					elseif rack % 6 == 2 then
						shot("crate_a" .. rack)
					elseif rack % 6 == 5 then
						shot("crate_b" .. rack)
						clickMouse(true)
					end
				elseif rack > 90 then
					error("skins page did not close")
				else
					assert(mine.cratesOpened == mine.cratesEarned, "crates did not open")
					point(cx, 252)
					clickMouse(true)
				end
			end
		elseif screen == "parts" and not Game.playing() then
			-- Slot a full set into Mortician's gun through the real buttons.
			if since > 0.5 then
				lastClick = clock
				bench += 1
				local cx = Draw.width / 2
				local mine = Server.players[me].progress
				if bench == 1 then
					once("parts_new", true)
					mine.xp.Frost = 11000 -- all four slots
					for id, rarity in { Casket = 4, Avalanche = 3, Heavy = 1, Bayonet = 4, Vented = 2, Extended = 3, Leech = 2, Stock = 2, Coil = 4 } do
						Server:givePart(me, id, rarity)
					end
				elseif bench == 2 then
					point(cx + 100, 88 + 37 + 10) -- second core: Open Casket
					clickMouse(true)
				elseif bench == 3 then
					once("parts_core", true)
					point(cx - 228 + 200, 75 + 15) -- barrel slot
					clickMouse(true)
				elseif bench == 4 then
					point(cx + 160, 88 + 29 + 10) -- Bayonet
					clickMouse(true)
				elseif bench == 5 then
					once("parts_barrel", true)
					point(cx - 228 + 200, 75 + 70) -- mag slot
					clickMouse(true)
				elseif bench == 6 then
					point(cx + 50, 88 + 10) -- Long Mag
					clickMouse(true)
				elseif bench == 7 then
					point(cx - 228 + 15, 75 + 70) -- grip slot
					clickMouse(true)
				elseif bench == 8 then
					point(cx + 50, 88 + 29 + 10) -- Charge Coil
					clickMouse(true)
				elseif bench == 9 then
					once("parts_full", true)
					local l = mine.loadout.Frost
					assert(l.core == "Casket" and l.barrel == "Bayonet" and l.mag == "Extended" and l.grip == "Coil", "slotting parts through the menu failed")
					point(cx, 250)
					clickMouse(true)
				elseif bench > 12 then
					error("the back button did not close the parts page")
				end
			end
		elseif warping then
			-- Click another room on the pause screen's map.
			if screen ~= "pause" and warpFrames < 40 then
				Menu.open("pause")
				warpFrames = 0
			end
			warpFrames += 1
			local x1, x2, y1, y2 = 99, -99, 99, -99
			for _, r in info.map do
				x1, x2, y1, y2 = math.min(x1, r.x), math.max(x2, r.x), math.min(y1, r.y), math.max(y2, r.y)
			end
			local cw, ch = math.clamp(148 // (x2 - x1 + 1), 12, 26), math.clamp(96 // (y2 - y1 + 1), 10, 20)
			point(Draw.width / 2 - 156 + (warping.x - (x1 + x2) / 2) * cw, 166 + (warping.y - (y1 + y2) / 2) * ch)
			if warpFrames == 40 then
				once("pause_map", true)
				clickMouse(true)
				clickMouse(false)
				step2 = clock
			elseif warpFrames > 400 then
				print("WARP", Input.mode, frames % 2400, screen, info.phase, Server.phase, Server.paused, Server.time, Server.lootUntil, "to", warping.x, warping.y, "at", info.x, info.y, "sent", sent.teleport, s.choice and s.choice.kind, x1, x2, y1, y2, cw, ch)
				error("teleporting from the pause map did not work")
			end
		elseif screen == "pause" or screen == "parts" and Game.playing() or screen == "settings" or screen == "controls" or screen == "book" or screen == "quit" then
			pauseFrames += 1
			if pauseFrames == 1 then
				frozenAt = Server.time
			end
			if screen == "pause" and pauseFrames == 40 then
				once("pause", true)
				local count = #s.items
				for _ in Game.loadout(s.core) do
					count += 1
				end
				count += if s.secondary then 2 else 1
				point(Draw.width / 2 + count * 15 - 15, 66) -- the last one: a gun part
			elseif pauseFrames == 60 then
				once("pause_item", true)
				assert(Server.paused and Server.time - frozenAt < 0.2, "solo pause must freeze the game")
				Menu.toggleBuild()
				point(Draw.width / 2 + 60, 100)
			elseif pauseFrames == 85 then
				once("build", true)
				assert(screen == "parts", "the gun setup did not open")
				clickMouse(true) -- must not change anything
			elseif pauseFrames == 92 then
				Menu.open("settings")
			elseif pauseFrames == 100 then
				point(Draw.width / 2 + 60, 32 + 23 + 4) -- drag the sound slider
				clickMouse(true)
			elseif pauseFrames == 110 then
				clickMouse(false)
				assert(load("src/client/Settings").sound ~= 80, "slider did not move")
				once("settings", true)
				Menu.open("controls")
			elseif pauseFrames == 140 then
				once("controls", true)
				Menu.open("quit")
			elseif pauseFrames == 170 then
				once("quit", true)
				Menu.open("book")
				point(Draw.width / 2 - 100, 44) -- the bosses
			elseif pauseFrames == 192 then
				clickMouse(true)
			elseif pauseFrames == 204 then
				once("book", true)
				point(Draw.width / 2, 250) -- back
			elseif pauseFrames == 208 then
				clickMouse(true)
			elseif pauseFrames == 212 then
				assert(screen == "pause", "the collection did not go back to the pause menu")
				Menu.open("")
			elseif pauseFrames > 214 then
				Menu.open("")
			end
		elseif screen ~= lastScreen then
			lastScreen, lastClick = screen, clock
		elseif screen == "choice" and s.choice.chest and clock - Menu.introStart() < 2.1 then
			local t = clock - Menu.introStart()
			for i, at in { 0.2, 0.8, 1.06, 1.2, 1.45, 1.62 } do
				once("chest_" .. i, t > at)
			end
			lastClick = clock
		elseif since > 0.75 then
			lastClick = clock
			if screen == "results" then
				once("results_" .. runs, true)
				point(Draw.width / 2 - 170, 244) -- main menu
				if cheatedToo and not leaving then
					leaving = true -- a part is still waiting: it has to be offered first, then the menu follows by itself
					clickMouse(true)
				elseif not cheatedToo or runs > 0 then
					runs = sent.results
					if runs < RUNS then
						clickMouse(true)
					end
				end
			elseif screen == "choice" then
				once("choice_" .. s.choice.kind, true)
				-- give the cards time to land first
				local n = #s.choice.options
				local w = if n > 3 then 86 else 122
				point(Draw.width / 2 - (n * (w + 6) - 6) / 2 + (math.random(1, n) - 1) * (w + 6) + w / 2, 140)
				clickMouse(true)
			elseif screen == "shop" then
				once("shop", true)
				if math.random() < 0.3 then
					point(Draw.width / 2, 222)
				else
					point(Draw.width / 2 - 206 + math.random(0, 3) * 104 + 50, 130)
				end
				clickMouse(true)
			end
		end
	elseif info.phase == "combat" and s then
		lastScreen = ""
		if pauseFrames == 0 and info.floor == 2 and clock - Game.phaseAt > -1e9 and #s.items > 0 then
			press("P")
		end
		mortal = not HUNT and (runs >= RUNS - 1 or info.floor >= 5)
		local owner = Server.players[me]
		if #gearItems > 0 and not owner.levels[gearItems[1].id] then
			owner.items = copy(gearItems)
			Server:recompute(owner)
			owner.dirty = true
		end
		if #gearSeconds > 0 and Server.time > owner.secondaryAt and clock - Game.phaseAt > 1.5 and frames % 40 == 1 then
			owner.secondary, owner.secondaryAt, owner.dirty = gearSeconds[gearNext], 0, true
			gearNext = gearNext % #gearSeconds + 1
		elseif #gearSeconds > 0 then
			owner.secondaryAt = math.min(owner.secondaryAt, Server.time + 3.4)
		end
		if process.env.GEAR then
			local C, a = load("src/client/Clock"), World.actor(me)
			local chord, thrown = C.now() - (a.chordAt or -9), C.now() - (a.throwAt or -9)
			for i = 1, 4 do
				once(`gear_chord{i}`, sent.chord == i and chord > 0.12 and chord < 0.2)
			end
			for i, left in { 2.93, 1.7, 0.4 } do
				once(`gear_stop{i}`, C.stopped() > 0 and C.stopped() < left)
			end
			once("gear_thaw", taken.gear_stop3 and C.stopped() <= 0)
			once("gear_saw_out", s.secondary == "Saw" and sent.saw ~= nil and thrown > 0.35 and thrown < 0.45)
			once("gear_saw_back", s.secondary == "Saw" and sent.saw ~= nil and thrown > 0.8 and thrown < 0.9)
			once("gear_mines", (sent.mine or 0) > (sent.unmine or 0) and s.secondary == "Mines" and thrown > 1)
			once("gear_skates", a.skates ~= nil and a.speed > 20)
			once("gear_magnet", load("src/client/Bullets").look.Magnet ~= nil and clock - Game.phaseAt > 3 and C.now() - a.shotAt > 0.05 and C.now() - a.shotAt < 0.12)
			once("gear_ball", sent.ball ~= nil and clock - Game.phaseAt > 2.5)
		end
		if HUNT and info.guest then
			local g, t = info.guest, clock - Game.phaseAt
			once("guest_fight_" .. g.id, t > 5)
			if g.id == "Samurai" then
				Server.players[me].safeUntil = Server.time + 1 -- a very careful player
			end
			local b = World.boss
			for i = 1, 6 do
				once("duel_" .. i, b ~= nil and t > 1 + i * 2.1)
			end
			once("duel_dash", b ~= nil and b.flags // 32 % 2 == 1)
			once("duel_beam", (sent.line or 0) > 0)
			once("duel_late", b ~= nil and b.hp < 0.4)
		end
		local best, bestD = nil, 1e9
		for _, e in World.enemies do
			local d = math.sqrt((e.x - pos.X) ^ 2 + (e.z - pos.Z) ^ 2)
			if d < bestD then
				best, bestD = e, d
			end
		end
		if best then
			point(View.screen(best.x, best.z))
			if not firing then
				firing = true
				clickMouse(true)
			end
			if frames % 40 == 0 then
				press("Q")
				press("E")
			end
			if frames % 90 == 0 then
				press("Space")
			end
			local at = Gun.progress()
			if at and at > 0.55 and not Gun.tried and math.random() < 0.6 then
				press("R")
			end
			if GIVE and s.secondary ~= GIVE then
				Server.players[me].secondary = nil
				Server:takeSecondary(Server.players[me], GIVE, 0, 0)
			end
			local flow = Server:steer({ x = pos.X, z = pos.Z, radius = 1.4 }, best.x, best.z)
			if bestD > (if Gun.melee() then best.radius + 5 else 13) then
				gx, gz = Server:steer({ x = pos.X, z = pos.Z, radius = 1.4 }, best.x, best.z)
			end
			assert(flow)
			local count = 0
			for _ in World.enemies do
				count += 1
			end
			once("wave_two", sent.wave ~= nil and count >= 5)
			once(`fight_{core}`, count >= 7 and clock - Game.phaseAt > 2.4 and s.core == core)
			once("turret", core == "Steel" and Game.left(s.lock) > 2 and Game.left(s.lock) < 3.4)
			once(`mod_{info.mod}`, info.mod ~= nil and count >= 5 and clock - Game.phaseAt > 2.8)
			once(`layout_{info.layout % 100}`, info.layout % 100 >= 24 and count >= 4 and clock - Game.phaseAt > 2.8)
			once(`zone_{Game.zone().id}`, count >= 7 and clock - Game.phaseAt > 2.6)
			assert(Game.zone(CHAPTER[runs + 1]).id == Game.zone().id, "playing the wrong chapter")
			for _, foe in World.enemies do
				seen["fought " .. foe.kind] = 1
			end
			once(`floor{info.floor}`, count >= 6 and clock - Game.phaseAt > 2.2)
			if World.boss then
				once("boss_" .. info.boss, clock - Game.phaseAt > 7)
				once("boss_late_" .. info.boss, World.boss.hp < 0.3)
			end
			for _, foe in World.enemies do
				once("burning", foe.status % 16 >= 3 and foe.status // 16 == 0)
				once("frozen", foe.flags // 2 % 2 == 1)
			end
			local mine = World.actor(me)
			for _, foe in World.enemies do
				once("wind_" .. foe.kind, not foe.def.boss and foe.wasWind and foe.windAt ~= nil and load("src/client/Clock").now() - foe.windAt > 0.35)
				once("strike_" .. foe.kind, (foe.kind == "Icebox" or foe.kind == "Boombox") and foe.lungeAt ~= nil and load("src/client/Clock").now() - foe.lungeAt < 0.12)
				once("hyped", foe.hypeUntil ~= nil and foe.hypeUntil > load("src/client/Clock").now() + 2.9)
				once("lunge", foe.lungeAt ~= nil and load("src/client/Clock").now() - foe.lungeAt < 0.1)
			end
			local b = World.boss
			if b then
				local now = load("src/client/Clock").now()
				once("wind_" .. info.boss, b.windAt ~= nil and now - b.windAt > 0.25 and now - b.windAt < 0.35 and b.wasWind)
				once("hit_" .. info.boss, b.lungeAt ~= nil and now - b.lungeAt < 0.1)
				once("reel_spin", b.rollAt ~= nil and now - b.rollAt > 0.15 and now - b.rollAt < 0.3)
				once("reel_two", b.rollAt ~= nil and now - b.rollAt > 0.65 and now - b.rollAt < 0.78)
				once("reel_land", b.rollAt ~= nil and now - b.rollAt > 0.95 and now - b.rollAt < 1.2)
				once("reel_after", b.roll ~= nil and now - b.rollAt > 0.5 + b.roll * 0.55 + 1.4)
				once("worm_under", b.hidden)
				once("worm_rise", b.roseAt ~= nil and now - b.roseAt > 0.1 and now - b.roseAt < 0.2)
				once("worm_dive", b.kind == "SandWorm" and b.wasCharging)
				once("dazed_" .. b.kind, now < (b.dazedUntil or 0) - 0.5)
			end
			once("boss_hurt_" .. (info.boss or ""), World.boss ~= nil and World.boss.hp < 0.3 and World.boss.flags // 8 % 2 == 1)
			do -- melee
				if core == "Samurai" and (mine.stepUntil or 0) > 0 and clock > mine.stepUntil + 0.15 and mine.checked ~= mine.stepUntil then
					mine.checked = mine.stepUntil
					local p = Server.players[me]
					assert((p.x - pos.X) ^ 2 + (p.z - pos.Z) ^ 2 < 25, "Last Step was undone by the movement check")
				end
				local t, sw = load("src/client/Clock").now(), mine.swing
				local n = 0
				for _, foe in World.enemies do
					n += if (foe.x - pos.X) ^ 2 + (foe.z - pos.Z) ^ 2 < 196 then 1 else 0
				end
				if sw then
					local kind = if sw.fist then "punch" elseif sw.super then "super_cut" else "cut"
					for i, k in { 0.15, 0.45, 0.8 } do
						once(`{kind}{sw.n}{("abc"):sub(i, i)}_{core}`, n >= 2 and (t - sw.at) / sw.time > k and (t - sw.at) / sw.time < k + 0.25)
					end
				end
				for i, at in { 0.3, 0.66, 0.8 } do
					once(`super{i}_{core}`, mine.superAt ~= nil and t - mine.superAt > at and t - mine.superAt < at + 0.1)
				end
				once("super_end_" .. core, mine.sheatheAt ~= nil and t - mine.sheatheAt > 0.2)
				once("rage_" .. core, (s.rage or 0) > 85 and s.super <= 0)
				once("furious_" .. core, s.gloves > 0 and s.fury >= 100)
				for i, at in { 0.02, 0.12, 0.2, 0.37, 0.45 } do
					once(`step{i}_{core}`, mine.stepUntil ~= nil and mine.castAt ~= nil and t - mine.castAt > at and t - mine.castAt < at + 0.05 and n >= 1)
				end
			end
			once("dash_" .. core, load("src/client/Clock").now() - mine.dashAt < 0.12)
			once("unique_" .. (s.unique or "none"), s.unique ~= nil and count >= 4 and clock - lastClick > 1.5)
			local gameNow = load("src/client/Clock").now()
			local cast = gameNow - (World.actor(me).castAt or -99)
			local thrown = gameNow - (World.actor(me).throwAt or -99)
			once("throw_" .. core, thrown > 0.02 and thrown < 0.07)
			once("flinch_" .. core, gameNow - World.actor(me).hurtAt > 0.09 and gameNow - World.actor(me).hurtAt < 0.15)
			once("perfect_" .. core, gameNow - Gun.perfectAt > 0.05 and gameNow - Gun.perfectAt < 0.12)
			for i, t in { 0.12, 0.25, 0.4 } do
				once(`cast{i}_{core}`, cast > t and cast < t + 0.08 and count >= 2)
			end
			if (sent.got or 0) ~= gots then
				gots, gotAt = sent.got, clock
			end
			once("got", clock - gotAt > 0.45 and clock - gotAt < 0.7)
			once("reload_" .. core, at ~= nil and at > 0.4 and at < 0.55)
			once("overheat", Gun.overheatUntil > clock + 1)
		end
	elseif s and Server.room then
		if firing then
			firing = false
			clickMouse(false)
		end
		local goal: any = nil
		once("lesson_1", runs == 0 and screen == "" and info.phase ~= "lobby" and clock - Game.phaseAt > 0.6)
		once("card_part", (sent.part or 0) > 0 and clock - partAt > 3.6 and clock - partAt < 4.6 and screen == "")
		once("found", (sent.found or 0) > 0 and clock - Game.phaseAt > 1.2 and screen == "")
		once("card", sent.weapon ~= nil and clock - lastClick > 1 and screen == "")
		-- Point at the HUD for a moment in every cleared room.
		local quiet = clock - Game.phaseAt
		if quiet < 1.6 and #s.items > 0 then
			point(if quiet < 0.8 then 20 else Draw.width - 60, if quiet < 0.8 then Draw.height - 60 else Draw.height - 40)
			once("tip_item", quiet > 0.6 and quiet < 0.8)
			once("tip_gun", quiet > 1.4)
		end
		if info.kind == "item" and not s.looted then
			goal = { x = 0, z = 3 }
			once("item_room", clock - Game.phaseAt > 1)
		elseif info.kind == "shop" and not taken["shopped" .. info.floor .. runs] then
			goal = { x = 0, z = 3 }
			once("shop_room", clock - Game.phaseAt > 1)
		end
		local g = HUNT and info.guest
		if g then
			local t = load("src/client/Clock").now() - (g.at or -99)
			once(`guest_{g.id}`, g.state == "waiting" and quiet > 1.2)
			for i, at in { 0.5, 1.15, 1.6, 2.2 } do
				once(`guest_{g.state}{i}`, t > at and t < at + 0.2)
			end
			if g.state == "waiting" and (g.id == "Blood" or s.secondary == "Battery" or g.id == "Steel" and not taken.guest_near) then
				goal = { x = g.x, z = g.z + 4 }
				if (goal.x - pos.X) ^ 2 + (goal.z - pos.Z) ^ 2 < 9 then
					once("guest_near", true)
					once(`guest_ask_{g.id}`, g.id == "Blood" or s.secondary == "Battery")
					nearFor += 1
					if nearFor > 30 then
						press("F")
					end
				end
			end
		end
		for _, pk in Game.pickups do
			if not s.secondary or HUNT and pk.kind == "Battery" then
				goal = pk
			end
			once("guest_battery", pk.kind == "Battery" and (pk.x - pos.X) ^ 2 + (pk.z - pos.Z) ^ 2 < 25)
			once(if s.secondary then "offer_swap" else "offer", (pk.x - pos.X) ^ 2 + (pk.z - pos.Z) ^ 2 < 25)
		end
		for _, pile in Game.scrap do
			goal = goal or pile
			once("scrap", true)
		end
		if goal and (goal.x - pos.X) ^ 2 + (goal.z - pos.Z) ^ 2 < 25 and frames % 20 == 0 then
			press("F")
			if info.kind == "shop" then
				taken["shopped" .. info.floor .. runs] = true
			end
		end
		if not goal then
			local dir = route()
			if dir then
				local d = STEP[dir]
				goal = { x = d[1] * 46.5, z = d[2] * 26.5 }
			else
				goal = Game.Tuning.Exit
				once("hatch", clock - Game.phaseAt > 1.5)
			end
		end
		gx, gz = Server:steer({ x = pos.X, z = pos.Z, radius = 1.4 }, goal.x, goal.z)
		if clock - Game.phaseAt > 90 then
			local rooms = {}
			for _, r in Server.rooms do
				table.insert(rooms, `{r.kind}@{r.x},{r.y}{if r.seen then " seen" else ""}{if r.cleared then " cleared" else ""}`)
			end
			error(`stuck in {info.kind} {info.x},{info.y} at {pos} going to {goal.x},{goal.z} by {gx},{gz}; route {route()}, menu "{screen}", warping {warping ~= nil}, piles {#Game.scrap}, rooms {table.concat(rooms, "; ")}`)
		end
	end
	if HUNT and s and s.secondary == "Battery" and info.phase == "clear" and info.kind ~= "start" and quietFor(1.5) then
		Server:warp(me, 0, 0)
	end
	if resting == clock then
		gx, gz = 0, 0
	end
	-- Stand-in for Roblox physics.
	local walk = character:FindFirstChild("Humanoid").WalkSpeed
	heading = Vector3.new(gx, 0, gz)
	root.AssemblyLinearVelocity = if moved then Vector3.new(moved.X * walk, 0, moved.Z * walk) else Vector3.new(gx * walk, 0, gz * walk)
	moved = nil
	run.PreSimulation:Fire(DT)
	local v = root.AssemblyLinearVelocity
	local x, z = Game.Geo.resolve(pos.X + v.X * DT, pos.Z + v.Z * DT, 1.4, Game.boxes, Game.Tuning.Half)
	root.CFrame = CFrame.new(x, 3, z)
	writes = 0
	local from = os.clock()
	renderStep(DT)
	if Game.phase.phase == "combat" and Menu.current() == "" then
		local count = Draw.drawn
		cost.frames += 1
		cost.labels += count
		cost.writes += writes
		cost.seconds += os.clock() - from
		cost.most = math.max(cost.most, count)
		cost.mostWrites = math.max(cost.mostWrites, writes)
	end
	run.Heartbeat:Fire(DT)
	if frames % 300 == 0 then
		local n = 0
		for _, layer in gui:GetChildren() do
			n += #layer:GetChildren()
		end
		labels = math.max(labels, n)
	end
	-- Exercise touch and gamepad drawing briefly.
	if learned < #LEARN then
		continue
	elseif frames % 2400 == 0 and screen == "" then
		uis.LastInputTypeChanged:Fire(Enum.UserInputType.Touch)
		Input.stick, Input.stickFrom = Vector2.new(0.7, -0.4), Vector2.new(Draw.width - 90, Draw.height - 70)
	elseif frames % 2400 == 40 and Input.mode == "touch" then
		once("touch", Input.mode == "touch" and screen == "")
		-- Not on a menu: a gamepad there would swallow the mouse clicks this test relies on.
		uis.LastInputTypeChanged:Fire(if screen == "" then Enum.UserInputType.Gamepad1 else Enum.UserInputType.MouseMovement)
	elseif frames % 2400 == 80 then
		uis.LastInputTypeChanged:Fire(Enum.UserInputType.MouseMovement)
		Input.stick, Input.stickFrom = nil, nil
	end
end
assert(learned == #LEARN, "training did not finish")
assert(HUNT or not cheatedToo or offers >= 3, "not every part was offered")
assert(runs >= RUNS, `only finished {runs} runs, stuck in {Menu.current()} {Game.phase.phase}/{Game.phase.kind} floor {Game.phase.floor}`)
local names = {}
for k, n in sent do
	table.insert(names, `{k}={n}`)
end
table.sort(names)
print(`{RUNS} runs in {math.round((clock - 100) / 60)} simulated minutes, damage taken {math.floor(damageTaken)}, most labels created {labels}`)
print(`training finished {learned} times, {offers} parts offered`)
cost.frames = math.max(1, cost.frames)
print(`fights: {cost.labels // cost.frames} labels and {cost.writes // cost.frames} property writes a frame, at most {cost.most} and {cost.mostWrites}; {string.format("%.1f", cost.seconds / cost.frames * 1000)} ms in this simulator`)
print(`{sheets} images made, never more than {math.floor(mostEditable / 1e6)} MB of them editable`)
assert(not HUNT or joins == 1, "nobody joined")
assert(next(saved), "nothing was saved")
for _, data in saved do
	assert(RUNS == 0 or next(data.progress.seen), "the collection was not saved")
	local count = 0
	for _ in data.progress.parts do
		count += 1
	end
	assert(ONE or count >= 9 and data.progress.loadout.Frost.core == "Casket", "parts were not saved")
	print(`saved: Cinder XP {data.progress.xp.Fire}, {count} parts, sound {data.settings and data.settings.sound}`)
end
local silent = {}
for file, effects in { effects = load("src/shared/Sounds").Effects, effects2 = load("src/shared/Sounds").Effects2 } do
	for name, where in effects do
		if not played[load("src/shared/AudioIds")[file] .. string.format("@%.3f", where[1])] then
			table.insert(silent, name)
		end
	end
end
table.sort(silent)
print("sounds never heard: " .. table.concat(silent, " "))
for key, n in played do
	if key:find("^%a") then
		print(`song {key} started {n} times`)
	end
end
print("events: " .. table.concat(names, " "))
local list = {}
for k in seen do
	table.insert(list, k)
end
table.sort(list)
print("screens: " .. table.concat(list, ", "))
