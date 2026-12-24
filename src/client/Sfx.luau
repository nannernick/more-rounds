-- Sound effects. They are all in one uploaded file; Sounds.luau says where each one starts and how long it is.
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared:WaitForChild("AudioIds"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Settings = require(script.Parent.Settings)

-- Used until effects.ogg is uploaded: file, volume, pitch.
local PING, SNAP, SWITCH, SLASH, BASS =
	"rbxasset://sounds/electronicpingshort.wav", "rbxasset://sounds/snap.mp3", "rbxasset://sounds/switch.wav",
	"rbxasset://sounds/swordslash.wav", "rbxasset://sounds/bass.wav"
local BUILT_IN: { [string]: { any } } = {
	shot_Fire = { SNAP, 0.4, 0.55 }, shot_Frost = { PING, 0.25, 0.7 }, shot_Storm = { SNAP, 0.2, 1.5 }, shot_Steel = { SNAP, 0.25, 1 }, shot_Blood = { SNAP, 0.35, 0.8 },
	hit = { SWITCH, 0.2, 1.6 }, crit = { SWITCH, 0.4, 2 }, kill = { SNAP, 0.35, 0.9 }, kill_big = { BASS, 0.5, 1.2 }, boom = { BASS, 0.5, 1 }, dash = { SLASH, 0.35, 1.3 },
	hurt = { BASS, 0.6, 1.8 }, ui = { SWITCH, 0.35, 1 }, hover = { SWITCH, 0.12, 1.8 }, clear = { PING, 0.5, 1.2 }, reload = { SWITCH, 0.4, 0.7 }, loaded = { SWITCH, 0.4, 1 },
	perfect = { PING, 0.5, 1.8 }, jam = { SWITCH, 0.5, 0.4 }, overheat = { BASS, 0.6, 0.6 }, coin = { PING, 0.5, 2.2 }, flip = { PING, 0.4, 2.6 }, clink = { SWITCH, 0.4, 2 },
	insert = { SNAP, 0.6, 0.5 }, start = { PING, 0.6, 1.4 }, item = { PING, 0.6, 1.5 }, scrap = { PING, 0.25, 2.4 }, buy = { PING, 0.5, 1.7 }, door = { BASS, 0.25, 1.4 },
	burst = { BASS, 0.6, 1.2 }, win = { PING, 0.7, 1.2 }, lose = { BASS, 0.7, 0.7 }, boss_in = { BASS, 0.8, 0.5 }, boss_die = { BASS, 0.9, 0.7 }, level = { PING, 0.6, 1.6 },
}
-- Seconds before the same sound may play again. Busy fights would turn into noise without this.
local GAP: { [string]: number } = {
	hit = 0.05, crit = 0.06, kill = 0.045, boom = 0.08, zap = 0.07, scrap = 0.04, enemy_shot = 0.07, spawn = 0.07, warn = 0.12, fuse = 0.15, hover = 0.04, burn = 0.3, ice = 0.1, rain = 0.06,
}
-- Sounds that must come through clearly always play at their real pitch.
local STEADY: { [string]: boolean } = {
	clear = true, item = true, win = true, lose = true, level = true, perfect = true, start = true, coin = true, flip = true, burst = true, revive = true, heal = true, ladder = true,
	drop_common = true, drop_rare = true, drop_epic = true, drop_legendary = true, boss_in = true, boss_die = true, nightmare = true,
}

local Sfx = {}
local group = Instance.new("SoundGroup")
group.Name = "Effects"
group.Parent = SoundService
local pool: { Sound } = {}
local freeAt: { number } = {}
local last: { [string]: number } = {}

-- volume and pitch multiply the sound's own.
function Sfx.play(name: string, volume: number?, pitch: number?)
	local now = os.clock()
	if Settings.sound <= 0 or now - (last[name] or -9) < (GAP[name] or 0.03) then
		return
	end
	local where, stock = Sounds.Effects[name], BUILT_IN[name]
	local uploaded = Ids.effects ~= 0 and where ~= nil
	if not uploaded and not stock then
		return
	end
	last[name] = now
	-- Take a finished voice, or the one closest to finishing.
	local best = 1
	for i = 1, 20 do
		if not pool[i] then
			local s = Instance.new("Sound")
			s.SoundGroup = group
			if Ids.effects ~= 0 then
				s.SoundId = "rbxassetid://" .. Ids.effects
				s.PlaybackRegionsEnabled = true
			end
			s.Parent = SoundService
			pool[i], freeAt[i] = s, 0
		end
		if freeAt[i] < freeAt[best] then
			best = i
		end
	end
	local s = pool[best]
	local speed = (pitch or 1) * (if STEADY[name] then 1 else 0.95 + math.random() * 0.1)
	local loud = (volume or 1) * Settings.sound / 80
	if uploaded then
		s.PlaybackRegion = NumberRange.new(where[1], where[1] + where[2] + 0.02)
		s.Volume, s.PlaybackSpeed = where[3] * loud, speed
		freeAt[best] = now + where[2] / speed
	else
		s.SoundId = stock[1]
		s.Volume, s.PlaybackSpeed = stock[2] * loud, stock[3] * speed
		freeAt[best] = now + 0.6
	end
	s:Play()
end

return Sfx
