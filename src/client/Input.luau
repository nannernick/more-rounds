-- Mouse + keyboard, gamepad and touch, reduced to: aim, firing, actions and menu clicks.
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TextChatService = game:GetService("TextChatService")
local Draw = require(script.Parent.Draw)
local Game = require(script.Parent.Game)

local Input = {
	firing = false,
	mode = "keyboard", -- "keyboard" | "gamepad" | "touch"
	stick = nil :: Vector2?, -- aim direction from a stick (x right, y down)
	pointer = Vector2.zero, -- mouse or last touch, in art pixels
	click = nil :: Vector2?, -- set for one frame when a menu is clicked
	nav = nil :: Vector2?, -- d-pad press for menus, one frame
	down = false, -- mouse button or finger held, for sliders
	accept = false, -- gamepad A in menus, one frame
	action = function(_name: string) end,
	touchButtons = {} :: { any }, -- filled by Hud: { name, x, y, r }
	spots = {} :: { any }, -- filled by Hud: things on screen that explain themselves, { x, y, w, h }
	peek = nil :: Vector2?, -- where a finger is holding one of those
	stickFrom = nil :: Vector2?, -- where the touch aim stick started, for drawing
}

local KEYS: { [string]: string } = {
	Space = "dash", LeftShift = "dash", ButtonA = "dash", ButtonL2 = "dash",
	Q = "ability", ButtonL1 = "ability", E = "secondary", ButtonR1 = "secondary",
	R = "reload", ButtonB = "reload", F = "interact", ButtonX = "interact",
	One = "pick1", Two = "pick2", Three = "pick3", Four = "pick4", Five = "pick5", T = "taunt", DPadUp = "taunt", G = "build", DPadDown = "build", P = "pause", Tab = "pause", ButtonY = "pause",
}
local mouseDown, triggerDown = false, false
-- Shown on the controls page: { action, keyboard, gamepad, touch }
Input.guide = {
	{ "MOVE", "WASD", "LEFT STICK", "LEFT THUMB" }, { "AIM", "MOUSE", "RIGHT STICK", "RIGHT THUMB" }, { "SHOOT", "LEFT CLICK", "R2 OR AIM", "AIM" },
	{ "DASH", "SPACE / SHIFT", "A OR L2", "DASH" }, { "ABILITY", "Q", "LB", "ITS ICON" }, { "SECONDARY", "E / RIGHT CLICK", "RB", "ITS ICON" },
	{ "RELOAD", "R", "B", "R" }, { "INTERACT", "F", "X", "GOLD BUTTON" }, { "TAUNT", "T", "D-PAD UP", "-" }, { "GUN SETUP", "G", "D-PAD DOWN", "TAP THE GUN" }, { "PAUSE", "P / TAB", "Y", "II" },
}
local aimTouch: InputObject? = nil
local menuTouch: InputObject? = nil
local peekTouch: InputObject? = nil

local moveStick: Vector2? = nil -- left stick, which also moves through menus
local stickNavAt = 0

local function toArt(p: Vector3 | Vector2): Vector2
	return Vector2.new((p.X - Draw.origin.X) / Draw.scale, (p.Y - Draw.origin.Y) / Draw.scale)
end

-- Someone is writing in the chat or a text box, or Roblox's own menu is open: nothing here is meant for the game.
local function busy(): boolean
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
		return true
	end
	local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return bar ~= nil and bar.IsFocused
end

-- PlayStation has its own names for the buttons.
local PAD = { A = "A", B = "B", X = "X", Y = "Y", LB = "LB", RB = "RB" }
local padChecked = false
local function checkPad()
	if padChecked then
		return
	end
	padChecked = true
	if UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA) == "ButtonCross" then
		PAD = { A = "CROSS", B = "CIRCLE", X = "SQUARE", Y = "TRIANGLE", LB = "L1", RB = "R1" }
		for _, row in Input.guide do
			row[3] = (row[3]:gsub("%w+", function(word)
				return if #word <= 2 then (PAD :: any)[word] else nil
			end))
		end
	end
end

local function setMode(t: Enum.UserInputType)
	if t == Enum.UserInputType.Touch then
		Input.mode = "touch"
	elseif t.Name:find("Gamepad") then
		Input.mode = "gamepad"
		checkPad()
	elseif t == Enum.UserInputType.Keyboard or t.Name:find("Mouse") then
		Input.mode = "keyboard"
	end
end
UserInputService.LastInputTypeChanged:Connect(setMode)
setMode(UserInputService:GetLastInputType())
if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
	Input.mode = "touch"
end

UserInputService.InputBegan:Connect(function(input, processed)
	if busy() then
		return
	end
	local name = input.KeyCode.Name
	local action = KEYS[name]
	if input.UserInputType == Enum.UserInputType.Touch then
		local at = toArt(input.Position)
		if Game.menuOpen then
			Input.pointer, Input.click, Input.down, menuTouch = at, at, true, input
			return
		end
		for _, b in Input.touchButtons do
			if (b.x - at.X) ^ 2 + (b.y - at.Y) ^ 2 < (b.r + 4) ^ 2 then
				Input.action(b.name)
				return
			end
		end
		for _, s in Input.spots do
			if at.X >= s.x and at.X <= s.x + s.w and at.Y >= s.y and at.Y <= s.y + s.h then
				Input.peek, peekTouch = at, input
				return
			end
		end
		if at.X > Draw.width / 2 and not aimTouch then
			aimTouch, Input.stickFrom = input, at
		end
		return
	end
	-- Roblox's movement script may claim movement keys and the jump buttons as "processed". Menus still want them, and so does the dash.
	if processed and (input.UserInputType.Name:find("Mouse") or GuiService.SelectedObject or not Game.menuOpen and action ~= "dash") then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		Input.down = true
		if Game.menuOpen then
			Input.click = Input.pointer
		else
			mouseDown = true
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		Input.action("secondary")
	elseif name == "ButtonR2" then
		triggerDown = true
	elseif Game.menuOpen and name:sub(1, 4) == "DPad" then
		Input.nav = if name == "DPadLeft" then Vector2.new(-1, 0) elseif name == "DPadRight" then Vector2.new(1, 0) elseif name == "DPadUp" then Vector2.new(0, -1) else Vector2.new(0, 1)
	elseif Game.menuOpen and (name == "Left" or name == "A" or name == "Right" or name == "D") then
		Input.nav = Vector2.new(if name == "Left" or name == "A" then -1 else 1, 0)
	elseif Game.menuOpen and (name == "ButtonA" or name == "Return" or name == "Space") then
		Input.accept = true
	elseif Game.menuOpen and name == "ButtonB" then
		Input.action("back")
	elseif action then
		Input.action(action)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode.Name == "Thumbstick2" then
		local v = Vector2.new(input.Position.X, -input.Position.Y)
		-- Worn sticks do not rest at zero. Letting go is judged more strictly than starting, so aim does not flicker at the edge.
		Input.stick = if v.Magnitude > (if Input.stick then 0.2 else 0.3) then v else nil
	elseif input.KeyCode.Name == "Thumbstick1" then
		local v = Vector2.new(input.Position.X, -input.Position.Y)
		moveStick = if v.Magnitude > (if moveStick then 0.4 else 0.6) then v else nil
	elseif input == menuTouch then
		Input.pointer = toArt(input.Position)
	elseif input == aimTouch and Input.stickFrom then
		local v = toArt(input.Position) - Input.stickFrom
		Input.stick = if v.Magnitude > 4 then v / math.max(v.Magnitude, 24) else nil
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == aimTouch then
		aimTouch, Input.stickFrom, Input.stick = nil, nil, nil
	elseif input == peekTouch then
		Input.peek, peekTouch = nil, nil
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseDown, Input.down = false, false
	elseif input == menuTouch then
		menuTouch, Input.down = nil, false
	elseif input.KeyCode.Name == "ButtonR2" then
		triggerDown = false
	elseif input.KeyCode.Name == "Thumbstick2" then
		Input.stick = nil
	elseif input.KeyCode.Name == "Thumbstick1" then
		moveStick = nil
	end
end)
-- Alt-tab, a phone call or a dead controller battery: the release never arrives, so let go of everything.
local function letGo()
	mouseDown, triggerDown, Input.down = false, false, false
	aimTouch, menuTouch, peekTouch = nil, nil, nil
	Input.stick, Input.stickFrom, Input.peek, moveStick = nil, nil, nil, nil
end
UserInputService.WindowFocusReleased:Connect(letGo)
UserInputService.GamepadDisconnected:Connect(letGo)
GuiService.MenuOpened:Connect(letGo)

function Input.step()
	if Input.mode == "keyboard" then
		-- Unlike touches, GetMouseLocation counts from above the top bar.
		Input.pointer = toArt(UserInputService:GetMouseLocation() - (GuiService:GetGuiInset()))
	end
	if Game.menuOpen then
		mouseDown, triggerDown = false, false
		aimTouch, Input.stickFrom = nil, nil
		if Input.mode == "touch" then
			Input.stick = nil
		end
	end
	-- Pushing the left stick moves one button at a time, and keeps going while held.
	if not moveStick or not Game.menuOpen or Input.mode ~= "gamepad" then
		stickNavAt = 0
	elseif os.clock() >= stickNavAt then
		stickNavAt = os.clock() + (if stickNavAt == 0 then 0.4 else 0.16)
		local v = moveStick
		Input.nav = if math.abs(v.X) > math.abs(v.Y) then Vector2.new(math.sign(v.X), 0) else Vector2.new(0, math.sign(v.Y))
	end
	Input.firing = not Game.menuOpen and (
		(Input.mode == "keyboard" and mouseDown)
		or (Input.mode == "gamepad" and (triggerDown or (Input.stick ~= nil and Input.stick.Magnitude > 0.6)))
		or (Input.mode == "touch" and Input.stick ~= nil)
	)
end

-- Call at the end of a frame: clicks and presses only last one frame.
function Input.consume()
	Input.click, Input.nav, Input.accept = nil, nil, false
end

function Input.label(action: string): string
	local names: any = {
		keyboard = { dash = "SPACE", ability = "Q", secondary = "E", interact = "F", reload = "R", pause = "P", build = "G" },
		gamepad = { dash = PAD.A, ability = PAD.LB, secondary = PAD.RB, interact = PAD.X, reload = PAD.B, pause = PAD.Y, build = "D-PAD" },
		touch = { dash = "", ability = "", secondary = "", interact = "GRAB", reload = "", pause = "" },
	}
	return names[Input.mode][action] or ""
end

return Input
