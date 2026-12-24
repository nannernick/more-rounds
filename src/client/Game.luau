-- State every client module reads. Main.client.luau fills it from server events.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Game = {
	Tuning = require(Shared:WaitForChild("Tuning")) :: any,
	Cores = require(Shared:WaitForChild("Cores")) :: any,
	Secondaries = require(Shared:WaitForChild("Secondaries")) :: any,
	Items = require(Shared:WaitForChild("Items")) :: any,
	Enemies = require(Shared:WaitForChild("Enemies")) :: any,
	Run = require(Shared:WaitForChild("Run")) :: any,
	Rooms = require(Shared:WaitForChild("Rooms")) :: any,
	Geo = require(Shared:WaitForChild("Geo")) :: any,

	state = nil :: any, -- private player state (see Sim:playerState)
	stateAt = 0,
	phase = { phase = "lobby", kind = "lobby", floor = 0, floors = 3, doors = {}, map = {}, layout = 0, x = 0, y = 0 } :: any,
	phaseAt = 0,
	boxes = {} :: { { number } },
	pickups = {} :: { [number]: any },
	cores = {} :: { [any]: string }, -- every player's character
	downed = {} :: { [any]: boolean },
	menuOpen = false, -- a screen has taken over the mouse
	shopOpen = false,
	exitUntil = nil :: number?,
	-- Set by Main each frame:
	pos = Vector3.zero,
	aim = 0,
	moving = false,
}

function Game.color(core: string?): Color3
	local c = core and Game.Cores[core]
	return Color3.fromHex(if c then c.color else "#ffffff")
end

function Game.setPhase(info: any)
	Game.phase, Game.phaseAt = info, os.clock()
	Game.exitUntil = nil
	Game.boxes = if info.kind == "combat" then Game.Rooms.Layouts[info.layout] or {} elseif info.kind == "boss" then Game.Rooms.Boss else {}
end

function Game.playing(): boolean
	local p = Game.phase.phase
	return Game.state ~= nil and Game.state.core ~= nil and (p == "combat" or p == "clear")
end

function Game.canAct(): boolean
	return Game.playing() and not Game.state.down
end

-- Seconds left on a cooldown that was `left` when the last state arrived.
function Game.left(left: number): number
	return math.max(0, left - (os.clock() - Game.stateAt))
end

return Game
