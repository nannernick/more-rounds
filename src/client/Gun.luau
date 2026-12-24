-- Predicts your own gun: ammo, timed reload and heat, or the next swing of a blade or a glove. The server runs the same rules and corrects us if we drift.
local Game = require(script.Parent.Game)
local Sfx = require(script.Parent.Sfx)
local Clock = require(script.Parent.Clock)
local T = Game.Tuning

local Gun = {
	ammo = 0, reloadAt = nil :: number?, tried = false, jammed = false, power = false,
	heat = 0, overheatUntil = 0, lastShot = 0, nextShot = 0, shotId = 0, spin = 0,
	perfectAt = 0, combo = 0, send = function(_name: string, ...: any) end,
}
local mag = 0

function Gun.reset()
	Gun.reloadAt, Gun.tried, Gun.jammed, Gun.power = nil, false, false, false
	Gun.heat, Gun.overheatUntil, Gun.spin = 0, 0, 0
	mag = 0
end

-- New stats from the server: keep the magazine in step with its size.
function Gun.stats(stats: any)
	local new = stats.mag or 0
	if new ~= mag then
		Gun.ammo = if mag == 0 then new else math.clamp(Gun.ammo + new - mag, 1, new)
		mag = new
	end
end

function Gun.correct(d: any)
	Gun.ammo, Gun.power = d.ammo, d.power
	Gun.reloadAt = if d.reload then Clock.now() - d.reload else nil
end

local function startReload()
	Gun.reloadAt, Gun.tried, Gun.jammed = Clock.now(), false, false
	Sfx.play("reload")
end

function Gun.progress(): number?
	return if Gun.reloadAt then math.clamp((Clock.now() - Gun.reloadAt) / Game.state.stats.reload, 0, 1) else nil
end

-- Wearing boxing gloves: the gun is put away.
function Gun.fists(): boolean
	return Game.left(Game.state.gloves or 0) > 0
end

-- Attacks go through swings, without ammo or heat.
function Gun.melee(): boolean
	return Game.state.stats.melee ~= nil or Gun.fists()
end

function Gun.reload()
	local s = Game.state.stats
	if not s.mag or Gun.fists() then
		return
	end
	local at = Gun.progress()
	if not at then
		if Gun.ammo < s.mag then
			startReload()
			Gun.send("reload")
		end
	elseif not Gun.tried then
		Gun.tried = true
		Gun.send("reload")
		if at >= T.PerfectFrom and at <= T.PerfectTo then
			Gun.ammo, Gun.reloadAt, Gun.power = s.mag, nil, true
			Gun.perfectAt = Clock.now()
			Sfx.play("perfect")
		else
			Gun.jammed = true
			Sfx.play("jam")
		end
	end
end

function Gun.rate(): number
	local s = Game.state
	return if Game.left(s.rate) > 0 then s.rateMul else 1
end

-- Seconds between two swings, exactly like Sim:fireRate.
local function swingTime(): number
	local s = Game.state
	if Gun.fists() then
		local w = Game.Secondaries.Gloves
		return w.interval / (1 + (s.fury or 0) / 100 * w.faster)
	end
	local c = Game.Cores[s.core]
	return s.stats.interval / Gun.rate() / (if Game.left(s.super or 0) > 0 then c.super.rate else 1 + (s.rage or 0) / 100 * c.rage.faster)
end

-- Returns true when a shot goes off this frame.
function Gun.step(dt: number, firing: boolean): boolean
	local s, now = Game.state.stats, Clock.now()
	if Gun.melee() then
		Gun.reloadAt, Gun.heat, Gun.overheatUntil, Gun.spin = nil, 0, 0, 0
		if not firing or now < Gun.nextShot then
			return false
		end
		Gun.combo = if now - Gun.lastShot < 1 then Gun.combo % 3 + 1 else 1
		Gun.nextShot = math.max(now - 0.03, Gun.nextShot) + swingTime()
		Gun.lastShot = now
		Gun.shotId += 1
		return true
	end
	if Gun.reloadAt and now - Gun.reloadAt >= s.reload then
		Gun.ammo, Gun.reloadAt, Gun.power = s.mag, nil, false
		Sfx.play("loaded")
	end
	local locked = Game.left(Game.state.lock) > 0
	if locked then
		Gun.heat, Gun.overheatUntil = 0, 0
	elseif Gun.heat > 0 and now - Gun.lastShot > T.HeatCoolDelay then
		Gun.heat = math.max(0, Gun.heat - (s.cool or T.HeatCool) * dt)
	end
	Gun.spin = math.clamp(Gun.spin + (if firing and now >= Gun.overheatUntil then dt * 5 else -dt * 2), 0, 1)
	if not firing or now < Gun.nextShot or now < Gun.overheatUntil or Gun.reloadAt then
		return false
	end
	if s.mag then
		if Gun.ammo <= 0 then
			startReload()
			return false
		end
		Gun.ammo -= 1
	end
	Gun.nextShot = math.max(now - 0.03, Gun.nextShot) + s.interval / Gun.rate()
	Gun.lastShot = now
	Gun.shotId += 1
	if s.heat and not locked then
		Gun.heat += s.heat
		if Gun.heat >= 100 then
			Gun.send("overheat")
			if Game.state.unique == "Meltdown" then
				Gun.heat = 40
			else
				Gun.heat, Gun.overheatUntil = 0, now + s.overheat
				Sfx.play("overheat")
			end
		end
	end
	if s.mag and Gun.ammo <= 0 then
		startReload()
	end
	return true
end

return Gun
