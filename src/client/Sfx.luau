-- Sound effects. They sit in two uploaded files; Sounds.luau says where each one starts and how long it is.
local SoundService = game:GetService("SoundService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ids = require(Shared:WaitForChild("AudioIds"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Settings = require(script.Parent.Settings)
local Game = require(script.Parent.Game)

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
-- Used until effects2.ogg is uploaded: the older effect that fits best, volume, pitch.
local STAND_IN: { [string]: { any } } = {
	barrel_lit = { "burn", 1, 1.7 }, barrel_boom = { "boom", 1.1, 0.88 }, vent = { "burn", 1.2, 1.1 }, vent_frost = { "ice", 0.7, 0.85 }, beam_up = { "charge", 0.6, 1.6 }, beam = { "laser", 1.2, 1.15 },
	wave = { "lockdown", 0.8, 1.25 }, twist = { "boss_phase", 0.5, 1.1 }, blackout = { "overheat", 1, 0.6 }, bounty = { "coin", 1.1, 1 }, warp = { "teleport", 1.2, 0.7 },
	scrap_slide = { "hover", 1.6, 1.8 }, weapon = { "snap", 1, 0.9 }, weapon_drop = { "insert", 0.7, 0.8 }, lesson = { "heal", 1, 1.15 },
	lob = { "dash", 0.8, 0.75 }, blast = { "kill_big", 1, 1.15 }, turret_up = { "loaded", 1.3, 0.75 }, turret_shot = { "shot_Steel", 0.7, 1.4 }, wall_up = { "overcharge", 0.6, 1.4 },
	skitter = { "rattle", 0.8, 1.7 }, needles = { "enemy_shot", 1.2, 1.7 }, venom = { "enemy_shot", 1.4, 0.7 }, splat = { "rain", 1, 0.8 }, card = { "enemy_shot", 1, 2 }, saw = { "laser", 0.5, 2 },
	shield_up = { "heal", 0.7, 0.8 }, shield_down = { "ice", 0.45, 1.5 }, bomber = { "fuse", 1, 0.9 }, thud = { "door", 0.6, 1.6 }, slam = { "boom", 0.9, 0.8 },
	boss_wind = { "charge", 1, 0.85 }, boss_strike = { "kill_big", 1, 0.85 }, worm_dig = { "burn", 1.6, 0.5 }, worm_rise = { "boom", 1.1, 0.75 }, worm_leap = { "charge", 1.2, 0.6 }, quicksand = { "charge", 1, 0.5 },
	reels = { "rattle", 1, 1.3 }, reel_stop = { "loaded", 1.2, 1.2 }, jackpot = { "coin", 1.2, 1 },
	slash_1 = { "dash", 0.5, 1.35 }, slash_2 = { "dash", 0.5, 1.55 }, slash_3 = { "dash", 0.8, 1 }, slash_hit = { "kill", 0.65, 1.35 }, deflect = { "shield", 1.1, 1.3 },
	rage_up = { "ui", 0.7, 1.2 }, rage_full = { "level", 0.9, 0.8 }, super_start = { "kill_big", 1.1, 0.8 }, super_cut = { "dash", 0.8, 1.9 }, super_end = { "insert", 1, 1.1 }, taunt_Samurai = { "taunt_Frost", 1, 1.5 },
}
-- Seconds before the same sound may play again. Busy fights would turn into noise without this.
local GAP: { [string]: number } = {
	hit = 0.05, crit = 0.06, kill = 0.045, boom = 0.08, zap = 0.07, scrap = 0.04, enemy_shot = 0.07, spawn = 0.07, warn = 0.12, fuse = 0.15, hover = 0.04, burn = 0.3, ice = 0.1, rain = 0.06,
	barrel_boom = 0.07, vent = 0.1, vent_frost = 0.1, beam_up = 0.2, beam = 0.12, scrap_slide = 0.09, turret_shot = 0.1, skitter = 0.12, needles = 0.07, venom = 0.07, splat = 0.07, card = 0.06, saw = 0.08,
	shield_up = 0.15, shield_down = 0.1, bomber = 0.2, thud = 0.09, slam = 0.12, boss_wind = 0.25, boss_strike = 0.2, shot_Steel = 0.05, rage_up = 0.05,
}
-- Who gets a voice when there are too many: 3 always does and cuts through the noise, 2 warns you, 0 is background. The rest is 1.
local RANK: { [string]: number } = {}
for rank, names in {
	[0] = "hit kill spawn enemy_shot burn rain scrap scrap_slide turret_shot card needles thud splat zap hover shot_Storm shot_Steel",
	[2] = "crit boom warn fuse charge skitter venom beam_up beam bomber barrel_lit barrel_boom shield shield_up shield_down slam boss_wind boss_strike worm_dig worm_rise worm_leap quicksand reels reel_stop dash reload loaded wave teleport deflect super_cut",
	[3] = "hurt down revive perfect jam overheat heal lockdown overcharge boss_in boss_phase boss_die jackpot twist blackout bounty warp weapon weapon_drop lesson clear door ladder nightmare win lose level start item snap "
		.. "drop_common drop_rare drop_epic drop_legendary ui switch deny buy coin flip clink insert rattle burst tick rage_full super_start super_end",
} do
	for name in names:gmatch("%S+") do
		RANK[name] = rank
	end
end
-- Sounds that must come through clearly always play at their real pitch.
local STEADY: { [string]: boolean } = {
	clear = true, item = true, win = true, lose = true, level = true, perfect = true, start = true, coin = true, flip = true, burst = true, revive = true, heal = true, ladder = true,
	drop_common = true, drop_rare = true, drop_epic = true, drop_legendary = true, boss_in = true, boss_die = true, nightmare = true,
	bounty = true, lesson = true, jackpot = true, warp = true, weapon = true, twist = true, blackout = true, wave = true, beam_up = true, reels = true, reel_stop = true, bomber = true,
	rage_up = true, rage_full = true, super_start = true, super_end = true, taunt_Samurai = true,
}
-- Big moments: background sounds step back for this many seconds.
local BIG: { [string]: number } = { boss_in = 1.2, boss_die = 2.2, boss_phase = 1, worm_rise = 0.5, barrel_boom = 0.3, slam = 0.25, hurt = 0.25, super_start = 1.2, drop_epic = 1, drop_legendary = 1.5, nightmare = 1.4, win = 2, lose = 1.5 }

local Sfx = {}
local function group(name: string): SoundGroup
	local g = Instance.new("SoundGroup")
	g.Name, g.Volume = name, 0.5
	g.Parent = SoundService
	return g
end
-- Menus and big news stay clear; the fight goes behind a wall when you are down or paused.
local clear, fight = group("Effects"), group("Fight")
local muffle = Instance.new("EqualizerSoundEffect")
muffle.HighGain, muffle.MidGain, muffle.LowGain = 0, 0, 0
muffle.Parent = fight

type Voice = { sound: Sound, at: Attachment?, freeAt: number, rank: number }
local pools: { [string]: { Voice } } = {}
local last: { [string]: number } = {}
local quietUntil = 0
local streak, streakAt = 0, -9

-- Sounds from somewhere in the room come from a point just ahead of the camera, moved left or right. That only pans them:
-- loudness by distance is worked out below, so RollOff is pushed out of the way.
local EAR = Vector3.new(0, -3000, 0) -- where Main puts the camera, looking along -Z
local terrain = workspace:FindFirstChildOfClass("Terrain")
SoundService.DopplerScale = 0 -- voices jump from place to place, which must not bend their pitch

local function pool(file: string, room: boolean, count: number)
	local list: { Voice } = {}
	for i = 1, count do
		local s = Instance.new("Sound")
		if Ids[file] ~= 0 then
			s.SoundId = "rbxassetid://" .. Ids[file]
			s.PlaybackRegionsEnabled = true
		end
		local at: Attachment? = nil
		if room then
			local a = Instance.new("Attachment")
			a.Name = "Voice"
			a.Parent = terrain
			s.RollOffMinDistance, s.RollOffMaxDistance = 10000, 100000
			at = a
		end
		s.SoundGroup = if room then fight else clear
		s.Parent = at or SoundService
		list[i] = { sound = s, at = at, freeAt = 0, rank = 0 }
	end
	pools[file .. (if room then "@" else "")] = list
end
-- Made right away, so the files are loaded before the first click. "@" are the ones with a place in the room.
local NEW = (Ids.effects2 or 0) ~= 0
pool("effects", false, 14)
if terrain then
	pool("effects", true, 16)
end
if NEW then
	pool("effects2", false, 6)
	if terrain then
		pool("effects2", true, 12)
	end
end

-- volume and pitch multiply the sound's own. x, z: where in the room it happens, if anywhere.
function Sfx.play(name: string, volume: number?, pitch: number?, x: number?, z: number?)
	local now = os.clock()
	if Settings.sound <= 0 or now - (last[name] or -9) < (GAP[name] or 0.03) then
		return
	end
	local rank = RANK[name] or 1
	local loud, speed = (volume or 1) * Settings.sound / 80, (pitch or 1) * (if STEADY[name] then 1 elseif rank == 0 then 0.92 + math.random() * 0.16 else 0.95 + math.random() * 0.1)
	local file, where = "effects2", Sounds.Effects2[name]
	if not where or not NEW then
		file, where = "effects", Sounds.Effects[name]
		local old = STAND_IN[name]
		if not where and old then
			where, loud, speed = Sounds.Effects[old[1]], loud * old[2], speed * old[3]
		end
	end
	local stock = nil
	if Ids[file] == 0 then
		stock = BUILT_IN[name] or STAND_IN[name] and BUILT_IN[STAND_IN[name][1]]
	end
	if not where or Ids[file] == 0 and not stock then
		return
	end
	last[name] = now

	-- Scrap picked up in a row climbs in pitch.
	if name == "scrap" then
		streak = if now - streakAt < 0.7 then math.min(streak + 1, 12) else 0
		streakAt = now
		speed *= 1 + streak * 0.035
	end
	-- Farther away is quieter, but never gone: it may be coming for you.
	local pan = 0
	if x and z then
		local dx, dz = x - Game.pos.X, z - Game.pos.Z
		loud *= math.clamp(1.12 - math.sqrt(dx * dx + dz * dz) / 90, if rank >= 2 then 0.6 else 0.4, 1)
		pan = math.clamp(dx / 45, -1, 1)
	end

	-- A finished voice, or else the least important one, closest to finishing.
	local list, busy = x and pools[file .. "@"] or pools[file], 0
	local best: Voice? = nil
	for _, v in list do
		local left = v.freeAt - now
		if left > 0 then
			busy += 1
		end
		if left <= 0 or v.rank <= rank then
			local b = best
			if not b or math.max(0, left) + (if left > 0 then v.rank * 10 + 1 else 0) < math.max(0, b.freeAt - now) + (if b.freeAt > now then b.rank * 10 + 1 else 0) then
				best = v
			end
		end
	end
	-- Background sounds leave the last few voices alone, and get softer the more is going on.
	if not best or rank == 0 and busy > #list - 5 then
		return
	end
	if rank == 0 then
		loud *= 1 - 0.45 * math.clamp((busy - 5) / 10, 0, 1)
	end
	if rank <= 1 and now < quietUntil then
		loud *= 0.55
	end
	if BIG[name] then
		quietUntil = math.max(quietUntil, now + BIG[name])
	end

	local v = best :: Voice
	local s = v.sound
	s:Stop()
	v.rank = rank
	if v.at then
		v.at.Position = EAR + Vector3.new(pan * 4, 0, -5)
	else
		s.SoundGroup = if rank < 3 then fight else clear
	end
	if stock then
		s.SoundId = stock[1]
		s.Volume, s.PlaybackSpeed = stock[2] * loud, stock[3] * speed
		v.freeAt = now + 0.6
	else
		s.PlaybackRegion = NumberRange.new(where[1], where[1] + where[2] + 0.02)
		s.Volume, s.PlaybackSpeed = where[3] * loud, speed
		v.freeAt = now + where[2] / speed
	end
	s:Play()
end

-- Cuts off everything from the fight. Called when a run is left.
function Sfx.stop()
	for _, list in pools do
		for _, v in list do
			if v.sound.SoundGroup == fight and v.freeAt > os.clock() then
				v.sound:Stop()
				v.freeAt = 0
			end
		end
	end
end

-- Call every frame. muffled: 0 to 1, how far away the fight sounds.
function Sfx.step(dt: number, muffled: number)
	local k = math.min(1, dt * 9)
	muffle.HighGain += (-30 * muffled - muffle.HighGain) * k
	muffle.MidGain += (-8 * muffled - muffle.MidGain) * k
	fight.Volume += (0.5 * (1 - 0.45 * muffled) - fight.Volume) * k
end

Sfx.StandIn, Sfx.Rank = STAND_IN, RANK -- for the tests
return Sfx
