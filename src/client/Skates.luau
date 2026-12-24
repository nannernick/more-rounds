-- Ice Skates: you keep sliding. Changes the direction Roblox's control script gave the Humanoid, after that script has run, and never
-- goes past walking speed, so walls, doors and the server's speed check all work as usual.
local Players = game:GetService("Players")

local Skates = {
	x = 0, z = 0, -- which way you slide, 1 is full speed
	wish = Vector3.zero, -- where the player is steering
	coasting = false,
}
local PUSH, COAST, TURN = 3.6, 2, 5.5 -- per second: from standing to full speed, back to standing, and towards the opposite side
local lastX, lastZ, stuckX, stuckZ = 0, 0, 0, 0

-- The control script's own idea of where the player steers. Without it there is no sliding, only walking.
local controls: any = nil
task.spawn(function()
	pcall(function()
		local module = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")
		controls = (require(module) :: any):GetControls()
	end)
end)
function Skates.steer(): Vector3?
	local v = controls and controls:GetMoveVector()
	return if v then Vector3.new(v.X, 0, v.Z) else nil -- the camera never turns, so this is already in room directions
end

function Skates.stop()
	Skates.x, Skates.z, Skates.wish, Skates.coasting = 0, 0, Vector3.zero, false
end

-- One frame of sliding: from (x, z) towards where the player steers.
function Skates.glide(x: number, z: number, wx: number, wz: number, dt: number): (number, number)
	local size = math.sqrt(wx * wx + wz * wz)
	if size > 1 then
		wx, wz = wx / size, wz / size
	end
	local dx, dz = wx - x, wz - z
	local far = math.sqrt(dx * dx + dz * dz)
	local rate = if size < 0.1 then COAST elseif x * wx + z * wz < 0 then TURN else PUSH
	if far <= rate * dt then
		return wx, wz
	end
	return x + dx / far * rate * dt, z + dz / far * rate * dt
end

-- dash: the direction of the dash that is going on, if any. You slide out of it.
function Skates.step(humanoid: Humanoid, at: Vector3, dash: Vector3?, dt: number)
	local steer = Skates.steer()
	local walk = humanoid.WalkSpeed
	if not steer or walk <= 0 or dt <= 0 then
		Skates.stop()
		lastX, lastZ = at.X, at.Z
		return
	end
	Skates.wish = steer
	if dash then
		Skates.x, Skates.z = dash.X, dash.Z
		lastX, lastZ, stuckX, stuckZ = at.X, at.Z, 0, 0
		return
	end
	-- Ran into something: stop sliding that way, or you would stick to the wall.
	local mx, mz = at.X - lastX, at.Z - lastZ
	lastX, lastZ = at.X, at.Z
	stuckX = if math.abs(Skates.x) > 0.3 and mx * math.sign(Skates.x) < math.abs(Skates.x) * walk * dt * 0.2 then stuckX + dt else 0
	stuckZ = if math.abs(Skates.z) > 0.3 and mz * math.sign(Skates.z) < math.abs(Skates.z) * walk * dt * 0.2 then stuckZ + dt else 0
	if stuckX > 0.1 then
		Skates.x, stuckX = 0, 0
	end
	if stuckZ > 0.1 then
		Skates.z, stuckZ = 0, 0
	end
	Skates.x, Skates.z = Skates.glide(Skates.x, Skates.z, steer.X, steer.Z, dt)
	Skates.coasting = steer.Magnitude < 0.1 and Skates.x * Skates.x + Skates.z * Skates.z > 0.01
	humanoid:Move(Vector3.new(Skates.x, 0, Skates.z), false)
end

return Skates
