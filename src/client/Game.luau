-- State every client module reads. Main.client.luau fills it from server events.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Clock = require(script.Parent.Clock)
local Art = require(script.Parent.Art)
local Game = {
	Tuning = require(Shared:WaitForChild("Tuning")) :: any,
	Cores = require(Shared:WaitForChild("Cores")) :: any,
	Secondaries = require(Shared:WaitForChild("Secondaries")) :: any,
	Items = require(Shared:WaitForChild("Items")) :: any,
	Enemies = require(Shared:WaitForChild("Enemies")) :: any,
	Run = require(Shared:WaitForChild("Run")) :: any,
	Rooms = require(Shared:WaitForChild("Rooms")) :: any,
	Geo = require(Shared:WaitForChild("Geo")) :: any,
	Parts = require(Shared:WaitForChild("Parts")) :: any,
	Skins = require(Shared:WaitForChild("Skins")) :: any,
	Zones = require(Shared:WaitForChild("Zones")) :: any,
	Progress = (require(Shared:WaitForChild("Progress")) :: any).use(require(Shared:WaitForChild("Parts")), require(Shared:WaitForChild("Skins")), { Enemies = require(Shared:WaitForChild("Enemies")), Items = require(Shared:WaitForChild("Items")), Secondaries = require(Shared:WaitForChild("Secondaries")), Cores = require(Shared:WaitForChild("Cores")) }),

	state = nil :: any, -- private player state (see Sim:playerState)
	stateAt = 0,
	phase = { phase = "lobby", kind = "lobby", floor = 0, floors = 3, doors = {}, map = {}, layout = 0, x = 0, y = 0 } :: any,
	phaseAt = 0,
	boxes = {} :: { { number } },
	pickups = {} :: { [number]: any },
	barrels = {} :: { [number]: any }, -- { id, x, z, litAt }
	cores = {} :: { [any]: string }, -- every player's character
	downed = {} :: { [any]: boolean },
	scrap = {} :: { [number]: any },
	uniques = {} :: { [any]: string }, -- core part in each player's gun: decides how they look
	skins = {} :: { [any]: string }, -- skin each player is wearing
	tickets = 0, -- earned this run
	beaten = nil :: any, -- { chapter, new, crates } after beating a chapter
	progress = nil :: any, -- XP, owned parts and loadouts
	found = {} :: { any }, -- parts dropped this run
	opened = {} :: { any }, -- gun slots that opened this run and still have to be celebrated: { slot, core, part, rarity, new }
	fresh = {} :: { [string]: boolean }, -- parts not looked at yet
	unread = {} :: { [string]: boolean }, -- discoveries not looked at in the collection yet
	lootUntil = 0, -- parts are still flying around; screens wait for this
	xp = nil :: any, -- { amount, total, level, up } from the last floor
	bossPhase = 1,
	menuOpen = false, -- a screen has taken over the mouse
	shopOpen = false,
	exitUntil = nil :: number?,
	leaving = nil :: any, -- { name, at }: a teammate is waiting in a door
	-- Set by Main each frame:
	pos = Vector3.zero,
	aim = 0,
	moving = false,
}

function Game.color(core: string?): Color3
	local c = core and Game.Cores[core]
	return Color3.fromHex(if c then c.color else "#ffffff")
end

-- Gun parts, by rarity: progress.parts[id] = rarity, progress.loadout[core][slot] = id
function Game.loadout(core: string?): { [string]: string }
	return core and Game.progress and Game.progress.loadout[core] or {}
end

function Game.rarity(id: string): number
	return Game.progress and Game.progress.parts[id] or 0
end

-- Whether you can play this character. Anybody you still have to find may only be shown as a silhouette with a clue.
function Game.has(core: string): boolean
	return Game.Progress.has(Game.progress, core)
end

-- Whether you have discovered this enemy, item, secondary or part. Anything you have not may only be shown as a silhouette and "???".
function Game.known(id: string): boolean
	return Game.progress ~= nil and Game.Progress.known(Game.progress, id)
end

function Game.rarityColor(rarity: number): Color3
	local r = Game.Parts.Rarities[rarity]
	return Color3.fromHex(if r then r.color else "#5a5270")
end

-- The zone a chapter takes place in; the current one by default.
function Game.zone(chapter: number?): any
	return Game.Zones[((chapter or Game.phase.chapter or 1) - 1) % #Game.Zones + 1]
end

-- What you wear yourself, from the saved data.
function Game.skin(core: string?): string?
	return core and Game.progress and Game.progress.wearing[core] or nil
end

function Game.itemColor(id: string): Color3
	if Game.Parts.get(id) then
		return Game.rarityColor(math.max(1, Game.rarity(id)))
	end
	return Color3.fromHex(Art.ItemColors[id] or "#c8d0e0")
end

function Game.setPhase(info: any)
	local old = Game.phase
	if info.guest and old.guest and old.floor == info.floor and old.x == info.x and old.y == info.y and old.guest.state == info.guest.state then
		info.guest.at = old.guest.at
	end
	Game.phase, Game.phaseAt = info, Clock.now()
	Game.exitUntil = nil
	Game.boxes = Game.Rooms.boxes(info.kind, info.layout or 0)
	table.clear(Game.barrels)
	for _, b in info.barrels or {} do
		Game.barrels[b.id] = b
	end
end

function Game.playing(): boolean
	local p = Game.phase.phase
	return Game.state ~= nil and Game.state.core ~= nil and (p == "combat" or p == "clear")
end

function Game.canAct(): boolean
	return Game.playing() and not Game.state.down and not Clock.paused
end

-- Seconds left on a cooldown that was `left` when the last state arrived.
function Game.left(left: number): number
	return math.max(0, left - (Clock.now() - Game.stateAt))
end

return Game
