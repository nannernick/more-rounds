-- Mouse + keyboard, gamepad and touch, reduced to: aim, firing, actions and menu clicks.
local UserInputService = game:GetService("UserInputService")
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
local pushed = false -- left stick is already pushed over: one menu step per push

local function toArt(p: Vector3 | Vector2): Vector2
	local inset = game:GetService("GuiService"):GetGuiInset()
	return Vector2.new(p.X / Draw.scale, (p.Y + inset.Y) / Draw.scale)
end

local function setMode(t: Enum.UserInputType)
	if t == Enum.UserInputType.Touch then
		Input.mode = "touch"
	elseif t.Name:find("Gamepad") then
		Input.mode = "gamepad"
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
	if UserInputService:GetFocusedTextBox() then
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
	-- Movement keys count as "processed" by Roblox, but menus still want them.
	if processed and not (Game.menuOpen and input.UserInputType == Enum.UserInputType.Keyboard) then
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
	elseif action then
		Input.action(action)
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode.Name == "Thumbstick2" then
		local v = Vector2.new(input.Position.X, -input.Position.Y)
		Input.stick = if v.Magnitude > 0.25 then v else nil
	elseif input.KeyCode.Name == "Thumbstick1" then
		local x, y = input.Position.X, -input.Position.Y
		local far = math.max(math.abs(x), math.abs(y))
		if far > 0.65 and not pushed and Game.menuOpen then
			Input.nav = if math.abs(x) > math.abs(y) then Vector2.new(math.sign(x), 0) else Vector2.new(0, math.sign(y))
		end
		pushed = if far > 0.65 then true elseif far < 0.4 then false else pushed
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
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	mouseDown, triggerDown, Input.down = false, false, false
end)

function Input.step()
	if Input.mode == "keyboard" then
		-- GetMouseLocation already includes the top bar.
		local m = UserInputService:GetMouseLocation()
		Input.pointer = Vector2.new(m.X / Draw.scale, m.Y / Draw.scale)
	end
	if Game.menuOpen then
		mouseDown, triggerDown = false, false
		aimTouch, Input.stickFrom = nil, nil
		if Input.mode == "touch" then
			Input.stick = nil
		end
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
		gamepad = { dash = "A", ability = "LB", secondary = "RB", interact = "X", reload = "B", pause = "Y", build = "D-PAD" },
		touch = { dash = "", ability = "", secondary = "", interact = "GRAB", reload = "", pause = "" },
	}
	return names[Input.mode][action] or ""
end

return Input
