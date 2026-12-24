-- Music. Every song file holds a calm mix and a combat mix of the same loop. Both run together, so fading
-- between them never loses the beat.
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared:WaitForChild("AudioIds"))
local Songs = require(Shared:WaitForChild("Sounds")).Songs
local Settings = require(script.Parent.Settings)

local Music = {}
local group = Instance.new("SoundGroup")
group.Name = "Music"
group.Parent = SoundService
local muffle = Instance.new("EqualizerSoundEffect") -- pause and near death sound like they are behind a wall
muffle.HighGain, muffle.MidGain, muffle.LowGain = 0, 0, 0
muffle.Parent = group

type Track = { calm: Sound, combat: Sound, song: any, level: number, heat: number }
local tracks: { [string]: Track } = {}
local duck = 0

local function layer(name: string, from: number, length: number): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. Ids[name]
	s.SoundGroup = group
	s.Volume = 0
	s.Looped = true
	s.PlaybackRegionsEnabled = true
	s.PlaybackRegion = NumberRange.new(from, from + length)
	s.LoopRegion = NumberRange.new(from, from + length)
	s.Parent = SoundService
	return s
end

-- Drops the music for a moment so a big sound can land.
function Music.dip(time: number)
	duck = math.max(duck, time)
end

-- speed: 1 is normal; nightmare drags it down a little.
-- Call every frame. name: song to play ("" for silence), heat: 0 calm to 1 combat, muffled: 0-1.
function Music.step(dt: number, name: string, heat: number, muffled: number, speed: number)
	if name ~= "" and (Ids[name] or 0) == 0 then
		name = "foundry" -- not uploaded yet
	end
	if Songs[name] and Ids[name] and Ids[name] ~= 0 and not tracks[name] then
		local song = Songs[name]
		tracks[name] = { calm = layer(name, song.calm, song.length), combat = layer(name, song.combat, song.length), song = song, level = 0, heat = heat }
	end
	duck = math.max(0, duck - dt)
	local master = Settings.music / 100 * (if duck > 0 then 0.25 else 1)
	for id, t in tracks do
		local want = if id == name then 1 else 0
		t.level += math.clamp(want - t.level, -dt / 0.9, dt / 0.6)
		if want == 1 and not t.calm.IsPlaying and t.calm.IsLoaded and t.combat.IsLoaded then
			t.heat = heat
			t.calm:Play()
			t.combat:Play()
		elseif want == 0 and t.level <= 0 and t.calm.IsPlaying then
			t.calm:Stop()
			t.combat:Stop()
		end
		if t.calm.IsPlaying then
			t.calm.PlaybackSpeed, t.combat.PlaybackSpeed = speed, speed
			-- Line the silent mix up with the audible one just before it is needed.
			if t.heat == 0 and heat > 0 then
				t.combat.TimePosition = t.calm.TimePosition - t.song.calm + t.song.combat
			elseif t.heat == 1 and heat < 1 then
				t.calm.TimePosition = t.combat.TimePosition - t.song.combat + t.song.calm
			end
			t.heat += math.clamp(heat - t.heat, -dt / 1.6, dt / 0.35)
			-- Equal power, so the middle of the fade is not quieter.
			t.calm.Volume = master * t.level * math.cos(t.heat * math.pi / 2)
			t.combat.Volume = master * t.level * math.sin(t.heat * math.pi / 2)
		end
	end
	muffle.HighGain += (-34 * muffled - muffle.HighGain) * math.min(1, dt * 6)
	muffle.MidGain += (-9 * muffled - muffle.MidGain) * math.min(1, dt * 6)
end

return Music
