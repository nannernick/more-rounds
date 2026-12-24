-- Invisible collision for the current room. Everything you see is drawn by client/World.luau.
local Tuning = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Tuning)

local Arena = {}
local folder = Instance.new("Folder")
folder.Name = "Arena"
folder.Parent = workspace

local function part(size: Vector3, pos: Vector3, parent: Instance?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Transparency = 1
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Parent = parent or folder
end

-- A floor and four walls.
local function shell(parent: Instance, y: number)
	local hx, hz = Tuning.Half.x, Tuning.Half.z
	part(Vector3.new(hx * 2 + 8, 4, hz * 2 + 8), Vector3.new(0, y - 2, 0), parent)
	for _, side in { -1, 1 } do
		part(Vector3.new(4, 30, hz * 2 + 8), Vector3.new(side * (hx + 2), y + 15, 0), parent)
		part(Vector3.new(hx * 2 + 8, 30, 4), Vector3.new(0, y + 15, side * (hz + 2)), parent)
	end
end

-- The training floor never has anything in it that blocks the way, so one empty room does for everybody.
function Arena.training(y: number)
	local room = Instance.new("Folder")
	room.Name = "Training"
	room.Parent = workspace
	shell(room, y)
end

function Arena.build(sim: any)
	local built = `{sim.floor}/{sim.room and sim.room.x or "-"}/{sim.room and sim.room.y or "-"}`
	if folder:GetAttribute("Built") == built then
		return
	end
	folder:SetAttribute("Built", built)
	folder:ClearAllChildren()
	shell(folder, 0)
	for _, b in sim.boxes do
		part(Vector3.new(b[3], 20, b[4]), Vector3.new(b[1], 10, b[2]))
	end
end

return Arena
