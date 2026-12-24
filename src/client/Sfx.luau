-- PLACEHOLDER SOUNDS: these ship with Roblox. Swap the ids for Creator Store sounds before launch.
local SoundService = game:GetService("SoundService")
local Settings = require(script.Parent.Settings)
local PING, SNAP, SWITCH, SLASH, BASS =
	"rbxasset://sounds/electronicpingshort.wav", "rbxasset://sounds/snap.mp3", "rbxasset://sounds/switch.wav",
	"rbxasset://sounds/swordslash.wav", "rbxasset://sounds/bass.wav"

local defs: { [string]: { id: string, volume: number, pitch: number, gap: number } } = {
	Fire = { id = SNAP, volume = 0.5, pitch = 0.55, gap = 0.05 },
	Frost = { id = PING, volume = 0.3, pitch = 0.7, gap = 0.05 },
	Storm = { id = SNAP, volume = 0.25, pitch = 1.7, gap = 0.05 },
	Steel = { id = SNAP, volume = 0.3, pitch = 1.1, gap = 0.05 },
	hit = { id = SWITCH, volume = 0.25, pitch = 1.6, gap = 0.04 },
	kill = { id = SNAP, volume = 0.4, pitch = 0.9, gap = 0.04 },
	boom = { id = BASS, volume = 0.6, pitch = 1, gap = 0.08 },
	dash = { id = SLASH, volume = 0.4, pitch = 1.3, gap = 0.05 },
	hurt = { id = BASS, volume = 0.7, pitch = 1.8, gap = 0.1 },
	ui = { id = SWITCH, volume = 0.4, pitch = 1, gap = 0.03 },
	hover = { id = SWITCH, volume = 0.15, pitch = 1.8, gap = 0.04 },
	clear = { id = PING, volume = 0.6, pitch = 1.2, gap = 0.2 },
	reload = { id = SWITCH, volume = 0.5, pitch = 0.7, gap = 0.1 },
	perfect = { id = PING, volume = 0.6, pitch = 1.8, gap = 0.1 },
	jam = { id = SWITCH, volume = 0.6, pitch = 0.4, gap = 0.1 },
	overheat = { id = BASS, volume = 0.7, pitch = 0.6, gap = 0.3 },
	coin = { id = PING, volume = 0.7, pitch = 2.2, gap = 0.1 },
	insert = { id = SNAP, volume = 0.8, pitch = 0.5, gap = 0.1 },
	item = { id = PING, volume = 0.7, pitch = 1.5, gap = 0.1 },
	door = { id = BASS, volume = 0.3, pitch = 1.4, gap = 0.2 },
}

local Sfx = {}
local pools: { [string]: { Sound } } = {}
local index: { [string]: number } = {}
local last: { [string]: number } = {}

function Sfx.play(name: string)
	local d = defs[name]
	if not d or Settings.sound <= 0 or os.clock() - (last[name] or 0) < d.gap then
		return
	end
	last[name] = os.clock()
	local pool = pools[name]
	if not pool then
		pool = {}
		for i = 1, 4 do
			local s = Instance.new("Sound")
			s.SoundId = d.id
			s.Volume = d.volume
			s.Parent = SoundService
			pool[i] = s
		end
		pools[name] = pool
	end
	local i = (index[name] or 0) % #pool + 1
	index[name] = i
	pool[i].Volume = d.volume * Settings.sound / 80
	pool[i].PlaybackSpeed = d.pitch * (0.93 + math.random() * 0.14)
	pool[i]:Play()
end

return Sfx
